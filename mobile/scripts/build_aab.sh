#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# shellcheck source=_android_env.sh
source "$SCRIPT_DIR/_android_env.sh"
ensure_android_toolchain

cd "$MOBILE_DIR"

if [ ! -f "android/key.properties" ]; then
  echo "❌ Thiếu file mobile/android/key.properties để ký bản phát hành Google Play!"
  echo "   Sao chép android/key.properties.example -> android/key.properties và điền thông tin keystore thật."
  exit 1
fi

echo "🔍 Chạy flutter analyze & unit tests..."
flutter analyze
flutter test

echo "📦 Đang build Android App Bundle (.aab) có mã hóa R8 + Dart obfuscation..."
flutter build appbundle \
  --release \
  --obfuscate \
  --split-debug-info=build/app/outputs/symbols \
  "$@"

echo "✅ Hoàn tất! File tải lên Google Play Console:"
echo "   build/app/outputs/bundle/release/app-release.aab"
echo "📌 Nhớ tải thêm debug symbols (build/app/outputs/symbols) lên Play Console để giải mã crash stacktrace."
