import Foundation
import SwiftUI
import Combine

enum VPNStatus: Equatable {
    case disconnected
    case connecting
    case connected

    var displayText: String {
        switch self {
        case .disconnected: return "未連線"
        case .connecting: return "連線中..."
        case .connected: return "已連線"
        }
    }

    var statusColor: Color {
        switch self {
        case .disconnected: return .red
        case .connecting: return .yellow
        case .connected: return .green
        }
    }

    var menuBarIcon: String {
        switch self {
        case .disconnected, .connecting: return "lock.open"
        case .connected: return "lock"
        }
    }
}

@MainActor
class VPNManager: ObservableObject {
    @Published var status: VPNStatus = .disconnected
    @Published var logOutput: String = ""
    @Published var connectedDuration: TimeInterval = 0
    @Published var vpnIP: String = ""

    private var process: Process?
    private var timer: Timer?
    private var connectTime: Date?

    // MARK: - Public interface

    func connect() {
        Task { await connectAsync() }
    }

    private func connectAsync() async {
        guard status == .disconnected else { return }

        let defaults = UserDefaults.standard
        let host = defaults.string(forKey: "vpnHost") ?? ""
        let port = defaults.string(forKey: "vpnPort") ?? "443"
        let user = defaults.string(forKey: "vpnUser") ?? ""
        let binaryPath = defaults.string(forKey: "openfortivpnPath") ?? "/opt/homebrew/bin/openfortivpn"

        guard !host.isEmpty, !user.isEmpty else {
            appendLog("錯誤：請先在設定中填入 VPN Host 與帳號")
            return
        }
        guard let staticPass = KeychainHelper.load(key: "staticPass"),
              let otpSecret = KeychainHelper.load(key: "otpSecret") else {
            appendLog("錯誤：請先在設定中填入固定密碼與 OTP Secret")
            return
        }
        let otp = await Task.detached { self.generateOTP(secret: otpSecret) }.value
        guard let otp else {
            appendLog("錯誤：無法產生 OTP，請確認 oathtool 已安裝（brew install oath-toolkit）")
            return
        }

        status = .connecting
        logOutput = ""
        vpnIP = ""

        let fullPassword = staticPass + otp
        appendLog("正在計算 OTP...")
        appendLog("準備連線到 \(host):\(port) ...")

        // Write temp config file (not visible in ps)
        let tmpConfig = FileManager.default.temporaryDirectory
            .appendingPathComponent("connectvpn_\(UUID().uuidString).conf")
        let configContent = "host = \(host)\nport = \(port)\nusername = \(user)\npassword = \(fullPassword)\n"
        do {
            try configContent.write(to: tmpConfig, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes(
                [.posixPermissions: NSNumber(value: 0o600)],
                ofItemAtPath: tmpConfig.path
            )
        } catch {
            appendLog("錯誤：無法建立暫存設定檔：\(error.localizedDescription)")
            status = .disconnected
            return
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        proc.arguments = [binaryPath, "--config", tmpConfig.path]

        // Clean up temp file after process ends
        let tmpConfigPath = tmpConfig.path

        let pipe = Pipe()
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = pipe
        proc.standardError = pipe

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            let lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
            Task { @MainActor [weak self] in
                lines.forEach { self?.processLogLine($0) }
            }
        }

        proc.terminationHandler = { [weak self] _ in
            try? FileManager.default.removeItem(atPath: tmpConfigPath)
            Task { @MainActor [weak self] in
                self?.process = nil
                self?.status = .disconnected
                self?.stopTimer()
                self?.vpnIP = ""
                self?.appendLog("連線已結束")
            }
        }

        do {
            try proc.run()
            self.process = proc
        } catch {
            appendLog("錯誤：無法啟動 openfortivpn：\(error.localizedDescription)")
            status = .disconnected
        }
    }

    func disconnect() {
        // Update UI immediately — don't wait for terminationHandler
        status = .disconnected
        stopTimer()
        vpnIP = ""
        appendLog("正在斷線...")

        // Send SIGTERM first (graceful), then SIGINT as fallback.
        // Keep process reference so terminationHandler can still fire for cleanup.
        process?.terminate()
        process?.interrupt()
    }

    // MARK: - Private helpers

    private nonisolated func generateOTP(secret: String) -> String? {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        proc.arguments = ["oathtool", "--totp", "-b", secret]
        let outPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            guard proc.terminationStatus == 0 else { return nil }
            let data = outPipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }

    private func processLogLine(_ line: String) {
        appendLog(line)

        // Detect connected state
        let lower = line.lowercased()
        if lower.contains("tunnel is up") || lower.contains("tunnel is running") {
            status = .connected
            startTimer()
        }

        // Parse IP: openfortivpn logs "Got address X.X.X.X"
        if line.contains("Got address") {
            let parts = line.components(separatedBy: " ")
            if let ip = parts.last?.trimmingCharacters(in: .whitespacesAndNewlines),
               ip.split(separator: ".").count == 4 {
                vpnIP = ip
            }
        }
    }

    private func appendLog(_ text: String) {
        logOutput += text + "\n"
        // Keep last 200 lines to prevent unbounded memory growth
        let lines = logOutput.components(separatedBy: "\n")
        if lines.count > 200 {
            logOutput = lines.suffix(200).joined(separator: "\n")
        }
    }

    private func startTimer() {
        guard timer == nil else { return }
        connectTime = Date()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self, let start = self.connectTime else { return }
            Task { @MainActor in
                self.connectedDuration = Date().timeIntervalSince(start)
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        connectTime = nil
        connectedDuration = 0
    }
}
