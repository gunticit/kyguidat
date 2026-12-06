#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo "🔍 Chạy flutter analyze & unit tests..."
flutter analyze
flutter test

echo "🍎 Đang build iOS IPA (Apple App Store compliant + Dart obfuscation)..."
flutter build ipa \
  --release \
  --obfuscate \
  --split-debug-info=build/ios/symbols \
  --dart-define=STORE_SAFE_PAYMENTS=true \
  "$@"

echo "✅ Hoàn tất! Mở build/ios/ipa/ hoặc Xcode Organizer để tải lên App Store Connect."
