#!/usr/bin/env bash
# Shared Java + Android SDK auto-detection helper for Android build scripts.

detect_java_home() {
  if [[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/java" ]]; then
    return 0
  fi

  local candidates=(
    "/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
    "/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
    "/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  )

  local c
  for c in "${candidates[@]}"; do
    if [[ -x "$c/bin/java" ]]; then
      export JAVA_HOME="$c"
      export PATH="$JAVA_HOME/bin:$PATH"
      return 0
    fi
  done

  if /usr/libexec/java_home -v 17 >/dev/null 2>&1; then
    JAVA_HOME="$(/usr/libexec/java_home -v 17)"
    export JAVA_HOME
    export PATH="$JAVA_HOME/bin:$PATH"
    return 0
  fi

  return 1
}

detect_android_sdk() {
  local sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [[ -n "$sdk" && -d "$sdk" ]]; then
    export ANDROID_HOME="$sdk"
    export ANDROID_SDK_ROOT="$sdk"
    return 0
  fi

  local candidates=(
    "$HOME/Library/Android/sdk"
    "/opt/homebrew/share/android-commandlinetools"
    "/usr/local/share/android-commandlinetools"
  )

  local c
  for c in "${candidates[@]}"; do
    if [[ -d "$c/platforms" || -d "$c/platform-tools" || -d "$c/cmdline-tools" ]]; then
      export ANDROID_HOME="$c"
      export ANDROID_SDK_ROOT="$c"
      return 0
    fi
  done

  return 1
}

ensure_android_toolchain() {
  local missing=0

  if ! detect_java_home; then
    echo "❌ Máy chưa cài Java JDK 17 (bắt buộc để Gradle build Android)."
    missing=1
  fi

  if ! detect_android_sdk; then
    echo "❌ Máy chưa cài Android SDK (chưa có ~/Library/Android/sdk và chưa đặt ANDROID_HOME)."
    missing=1
  fi

  if [[ "$missing" -eq 1 ]]; then
    echo ""
    echo "👉 Cách cài nhanh không cần mở Android Studio (qua Homebrew):"
    echo "   1. brew install --cask zulu@17"
    echo "   2. brew install --cask android-commandlinetools"
    echo "   3. mkdir -p ~/Library/Android/sdk/cmdline-tools"
    echo "   4. sdkmanager --sdk_root=\"\$HOME/Library/Android/sdk\" \"platform-tools\" \"platforms;android-35\" \"build-tools;35.0.0\""
    echo "   5. flutter config --android-sdk \"\$HOME/Library/Android/sdk\""
    echo ""
    echo "👉 Hoặc cài Android Studio (https://developer.android.com/studio) rồi mở lên 1 lần để tự tải SDK."
    exit 1
  fi
}
