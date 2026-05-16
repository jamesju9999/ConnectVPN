import XCTest
import SwiftUI
@testable import ConnectVPN

final class VPNManagerTests: XCTestCase {
    func testVPNStatusDisplayText() {
        XCTAssertEqual(VPNStatus.disconnected.displayText, "未連線")
        XCTAssertEqual(VPNStatus.connecting.displayText, "連線中...")
        XCTAssertEqual(VPNStatus.connected.displayText, "已連線")
    }

    func testVPNStatusMenuBarIcon() {
        XCTAssertEqual(VPNStatus.disconnected.menuBarIcon, "lock.open")
        XCTAssertEqual(VPNStatus.connecting.menuBarIcon, "lock.open")
        XCTAssertEqual(VPNStatus.connected.menuBarIcon, "lock")
    }

    @MainActor func testInitialState() {
        let manager = VPNManager()
        XCTAssertEqual(manager.status, .disconnected)
        XCTAssertEqual(manager.logOutput, "")
        XCTAssertEqual(manager.vpnIP, "")
        XCTAssertEqual(manager.connectedDuration, 0)
    }
}
