import SwiftUI

struct SudoersSetupView: View {
    var onDismiss: () -> Void = {}
    @State private var copied = false

    private var sudoersCommand: String {
        let user = NSUserName()
        let path = UserDefaults.standard.string(forKey: "openfortivpnPath")
            ?? "/opt/homebrew/bin/openfortivpn"
        return "echo \"\(user) ALL=(ALL) NOPASSWD: \(path)\" | sudo tee /etc/sudoers.d/openfortivpn"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("首次設定：免密碼 sudo")
                .font(.headline)

            Text("ConnectVPN 需要以 sudo 執行 openfortivpn。請在 Terminal 中執行以下指令，完成後點「已完成」：")
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 8) {
                Text(sudoersCommand)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.green)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.85))
                    .cornerRadius(4)

                Button(copied ? "✓ 已複製" : "複製") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(sudoersCommand, forType: .string)
                    copied = true
                }
                .buttonStyle(.bordered)
            }

            HStack {
                Spacer()
                Button("稍後再說") { onDismiss() }
                Button("已完成") { onDismiss() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 520)
    }
}
