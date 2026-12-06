#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo 127.0.0.1)"
PROXY_PORT="${PROXY_PORT:-8098}"
WEB_PORT="${WEB_PORT:-8099}"

echo "=================================================="
echo "  Kho Đất — Test nhanh trên điện thoại qua Wi-Fi"
echo "=================================================="
echo "  1) Đảm bảo điện thoại & máy Mac cùng mạng Wi-Fi"
echo "  2) Mở trên điện thoại:  http://${LAN_IP}:${WEB_PORT}"
echo "  3) Quét mã QR tại:      http://localhost:${PROXY_PORT}/qr"
echo "=================================================="

LAN_IP="$LAN_IP" PROXY_PORT="$PROXY_PORT" WEB_PORT="$WEB_PORT" \
  node "$SCRIPT_DIR/dev_cors_proxy.mjs" &
PROXY_PID=$!

cleanup() {
  kill "$PROXY_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Mở trang QR ngay trên trình duyệt máy Mac để quét bằng điện thoại
sleep 1
open "http://localhost:${PROXY_PORT}/qr" 2>/dev/null || true

cd "$MOBILE_DIR"
flutter run -d web-server \
  --web-hostname 0.0.0.0 \
  --web-port "$WEB_PORT" \
  --dart-define="BACKEND_API_URL=http://${LAN_IP}:${PROXY_PORT}/api" \
  --dart-define="PUBLIC_API_URL=http://${LAN_IP}:${PROXY_PORT}/api"
