import AppKit
import SwiftUI
import Combine

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var sudoersWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    let vpnManager = VPNManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        setupStatusBar()
        setupPopover()
        checkSudoers()
        copyCommandIfNeeded()
    }

    // MARK: - Status Bar

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.image = NSImage(systemSymbolName: "lock.open", accessibilityDescription: "VPN")
        button.action = #selector(togglePopover)
        button.target = self

        vpnManager.$status
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                self?.statusItem.button?.image = NSImage(
                    systemSymbolName: status.menuBarIcon,
                    accessibilityDescription: "VPN"
                )
            }
            .store(in: &cancellables)
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 300, height: 430)
        popover.behavior = .transient
        // contentViewController is set lazily in togglePopover to avoid
        // macOS 26 NSHostingView constraint assertion before first display.
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            if popover.contentViewController == nil {
                popover.contentViewController = NSHostingController(
                    rootView: PopoverView().environmentObject(vpnManager)
                )
            }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    // MARK: - Settings Window

    func openSettings() {
        popover.performClose(nil)
        if let window = settingsWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 420),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: true
        )
        window.isReleasedWhenClosed = false
        window.center()
        window.title = "ConnectVPN 設定"
        let hostingView = NSHostingView(
            rootView: SettingsView(onDismiss: { [weak window] in window?.close() })
        )
        if #available(macOS 13, *) { hostingView.sizingOptions = [] }
        window.contentView = hostingView
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification,
                                                object: window,
                                                queue: .main) { [weak self] _ in
            self?.settingsWindow = nil
        }
        settingsWindow = window
    }

    // MARK: - Sudoers (implemented in Task 9)

    func checkSudoers() {
        let sudoersFile = "/etc/sudoers.d/openfortivpn"
        guard !FileManager.default.fileExists(atPath: sudoersFile) else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self else { return }
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 220),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: true
            )
            window.isReleasedWhenClosed = false
            window.center()
            window.title = "首次設定"
            let hostingView = NSHostingView(
                rootView: SudoersSetupView(onDismiss: { [weak window] in window?.close() })
            )
            if #available(macOS 13, *) { hostingView.sizingOptions = [] }
            window.contentView = hostingView
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification,
                                                    object: window,
                                                    queue: .main) { [weak self] _ in
                self?.sudoersWindow = nil
            }
            self.sudoersWindow = window
        }
    }

    // MARK: - Command file (implemented in Task 8)

    func copyCommandIfNeeded() {
        let destinationPath = "/Applications/MyAutomatorApp/Connect2ARESVPN.command"
        guard !FileManager.default.fileExists(atPath: destinationPath) else { return }

        guard let source = Bundle.main.url(forResource: "Connect2ARESVPN", withExtension: "command") else {
            print("Warning: Connect2ARESVPN.command not found in app bundle")
            return
        }

        let destination = URL(fileURLWithPath: destinationPath)
        do {
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try FileManager.default.copyItem(at: source, to: destination)
            try FileManager.default.setAttributes(
                [.posixPermissions: NSNumber(value: 0o755)],
                ofItemAtPath: destinationPath
            )
        } catch {
            print("Failed to copy Connect2ARESVPN.command: \(error)")
        }
    }
}
