import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var vpnHost = UserDefaults.standard.string(forKey: "vpnHost") ?? ""
    @State private var vpnPort = UserDefaults.standard.string(forKey: "vpnPort") ?? "443"
    @State private var vpnUser = UserDefaults.standard.string(forKey: "vpnUser") ?? ""
    @State private var openfortivpnPath = UserDefaults.standard.string(forKey: "openfortivpnPath") ?? "/opt/homebrew/bin/openfortivpn"
    @State private var staticPass = KeychainHelper.load(key: "staticPass") ?? ""
    @State private var otpSecret = KeychainHelper.load(key: "otpSecret") ?? ""
    @State private var validationError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section("VPN 伺服器") {
                    HStack {
                        TextField("Host", text: $vpnHost)
                        TextField("Port", text: $vpnPort)
                            .frame(width: 70)
                    }
                }

                Section("帳號資訊") {
                    TextField("VPN 帳號", text: $vpnUser)
                    SecureField("固定密碼 🔒 Keychain", text: $staticPass)
                    SecureField("OTP Secret Key 🔒 Keychain", text: $otpSecret)
                }

                Section("進階") {
                    TextField("openfortivpn 路徑", text: $openfortivpnPath)
                        .font(.system(.body, design: .monospaced))
                }
            }
            .formStyle(.grouped)

            if let error = validationError {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 4)
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("儲存") { save() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
            .padding(20)
        }
        .frame(width: 420)
    }

    private func save() {
        guard !vpnHost.isEmpty, !vpnUser.isEmpty, !staticPass.isEmpty, !otpSecret.isEmpty else {
            validationError = "Host、帳號、固定密碼與 OTP Secret 為必填"
            return
        }
        validationError = nil
        UserDefaults.standard.set(vpnHost, forKey: "vpnHost")
        UserDefaults.standard.set(vpnPort, forKey: "vpnPort")
        UserDefaults.standard.set(vpnUser, forKey: "vpnUser")
        UserDefaults.standard.set(openfortivpnPath, forKey: "openfortivpnPath")
        KeychainHelper.save(key: "staticPass", value: staticPass)
        KeychainHelper.save(key: "otpSecret", value: otpSecret)
        dismiss()
    }
}
