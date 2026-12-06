#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

DEVICE_NAME="${1:-iPhone 17 Pro}"

echo "📱 Đang khởi động iOS Simulator: $DEVICE_NAME ..."
UDID="$(xcrun simctl list devices available | grep -m1 "$DEVICE_NAME (" | sed -E 's/.*\(([0-9A-F-]+)\).*/\1/')"

if [[ -z "$UDID" ]]; then
  echo "⚠️  Không tìm thấy '$DEVICE_NAME', mở Simulator mặc định..."
  open -a Simulator
else
  xcrun simctl boot "$UDID" 2>/dev/null || true
  open -a Simulator --args -CurrentDeviceUDID "$UDID"
fi

sleep 3
cd "$MOBILE_DIR"
flutter run -d "${UDID:-ios}"
