import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
    }
}
