#!/bin/bash

# ================= 設定區 (請修改這裡) =================

# 1. VPN 伺服器位址 (Host) 與 連接埠 (Port)
VPN_HOST="vpn.example.com"
VPN_PORT="443"

# 2. VPN 帳號
VPN_USER="your_username"

# 3. 固定密碼 (前半段不變的密碼)
STATIC_PASS="your_static_password"

# 4. OTP Secret Key (請填入您的密鑰)
OTP_SECRET="YOUR_OTP_SECRET_KEY"

# 5. 伺服器憑證指紋 (第一次執行若不知道，請先留空，看報錯訊息後再填入)
# 格式範例: "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
TRUSTED_CERT=""

# 6. openfortivpn 執行檔路徑
# 您指定的路徑 (建議使用 Homebrew 的通用連結，以免版本更新後路徑失效)
# 如果您堅持用特定版本，請保留您的路徑，否則建議用 "/opt/homebrew/bin/openfortivpn"
VPN_BINARY="/opt/homebrew/bin/openfortivpn"

# ================= 程式邏輯區 =================

# 檢查 openfortivpn 是否存在
if [ ! -f "$VPN_BINARY" ]; then
    echo "錯誤：找不到 openfortivpn 執行檔。"
    echo "路徑: $VPN_BINARY"
    echo "建議檢查路徑，或改用 /opt/homebrew/bin/openfortivpn"
    exit 1
fi

# 檢查 oathtool
if ! command -v oathtool &> /dev/null; then
    echo "錯誤：未安裝 oathtool (用於計算 OTP)。"
    echo "請執行: brew install oath-toolkit"
    exit 1
fi

echo "正在計算 OTP..."
# 計算 OTP
OTP_CODE=$(oathtool --totp -b "$OTP_SECRET")

# 組合密碼 (固定密碼 + OTP)
FULL_PASSWORD="${STATIC_PASS}${OTP_CODE}"

echo "準備連線到 $VPN_HOST:$VPN_PORT ..."
echo "注意：openfortivpn 需要 root 權限，請輸入您的 Mac 登入密碼："

# 組合指令參數
CMD_ARGS=("$VPN_HOST:$VPN_PORT" "-u" "$VPN_USER" "-p" "$FULL_PASSWORD")

# 如果有設定憑證指紋，則加入參數
if [ -n "$TRUSTED_CERT" ]; then
    CMD_ARGS+=("--trusted-cert" "$TRUSTED_CERT")
fi

# 執行 openfortivpn (使用 sudo)
sudo "$VPN_BINARY" "${CMD_ARGS[@]}"