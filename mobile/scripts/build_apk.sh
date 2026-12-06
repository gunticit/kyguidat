#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# shellcheck source=_android_env.sh
source "$SCRIPT_DIR/_android_env.sh"
ensure_android_toolchain

cd "$MOBILE_DIR"
if [[ ! -f "$MOBILE_DIR/android/key.properties" ]]; then
  echo "⚠️  Chưa có android/key.properties — đang ký tạm bằng debug key (chỉ dùng để test, không up lên Google Play)."
  echo "👉 Xem hướng dẫn tại mobile/android/key.properties.example để tạo release keystore."
fi

echo "🤖 Đang build Android APK release có bật R8 + Dart obfuscation (Kho Đất — com.khodat.app)..."
flutter build apk --release \
  --obfuscate \
  --split-debug-info=build/app/outputs/symbols

APK_PATH="$MOBILE_DIR/build/app/outputs/flutter-apk/app-release.apk"
echo ""
echo "✅ Build thành công!"
echo "📦 File APK: $APK_PATH"
echo "🔐 Debug symbols lưu tại: $MOBILE_DIR/build/app/outputs/symbols"
open -R "$APK_PATH" 2>/dev/null || true
