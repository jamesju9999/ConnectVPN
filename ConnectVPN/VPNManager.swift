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

    // Implemented in Task 7
    func connect() {}
    func disconnect() {}
}
