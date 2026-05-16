import SwiftUI

struct PopoverView: View {
    @EnvironmentObject var vpnManager: VPNManager

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider()
            infoRows
            Divider()
            logArea
            Divider()
            actionButtons
        }
        .frame(width: 300)
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Status bar

    private var statusBar: some View {
        HStack {
            Circle()
                .fill(vpnManager.status.statusColor)
                .frame(width: 10, height: 10)
                .shadow(color: vpnManager.status.statusColor, radius: 3)
            Text(vpnManager.status.displayText)
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            if vpnManager.status == .connected {
                Text(durationText)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Info rows

    private var infoRows: some View {
        VStack(spacing: 6) {
            infoRow(label: "伺服器", value: serverDisplay)
            infoRow(label: "VPN IP", value: vpnManager.vpnIP.isEmpty ? "—" : vpnManager.vpnIP)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 11))
                .foregroundColor(.primary)
        }
    }

    // MARK: - Log area

    private var logArea: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("LOG 輸出")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
            ScrollViewReader { proxy in
                ScrollView {
                    Text(vpnManager.logOutput.isEmpty ? "（等待連線...）" : vpnManager.logOutput)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(vpnManager.logOutput.isEmpty ? .secondary : .green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id("logBottom")
                }
                .frame(height: 80)
                .background(Color.black.opacity(0.85))
                .cornerRadius(4)
                .onChange(of: vpnManager.logOutput) { _ in
                    proxy.scrollTo("logBottom", anchor: .bottom)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Action buttons

    private var actionButtons: some View {
        HStack(spacing: 8) {
            connectButton
            Spacer()
            Button("⚙ 設定") {
                AppDelegate.shared.openSettings()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            Button("結束") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var connectButton: some View {
        switch vpnManager.status {
        case .disconnected:
            Button("連線") { vpnManager.connect() }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .controlSize(.small)
        case .connecting:
            Button(action: {}) {
                HStack(spacing: 4) {
                    ProgressView().controlSize(.mini)
                    Text("連線中")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(true)
            .controlSize(.small)
        case .connected:
            Button("斷線") { vpnManager.disconnect() }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .controlSize(.small)
        }
    }

    // MARK: - Helpers

    private var serverDisplay: String {
        let host = UserDefaults.standard.string(forKey: "vpnHost") ?? "—"
        let port = UserDefaults.standard.string(forKey: "vpnPort") ?? "443"
        return "\(host):\(port)"
    }

    private var durationText: String {
        let total = Int(vpnManager.connectedDuration)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}
