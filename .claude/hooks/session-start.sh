#!/bin/bash
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

echo '{"async": true, "asyncTimeout": 300000}'

ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/android-sdk}"
CMDLINE_TOOLS_VERSION="11076708"
CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_TOOLS_VERSION}_latest.zip"

PLATFORM_API="android-34"
BUILD_TOOLS_VERSION="34.0.0"

export ANDROID_HOME="$ANDROID_SDK_ROOT"
export ANDROID_SDK_ROOT
export PATH="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH"

persist_env() {
  if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
    {
      echo "export ANDROID_HOME=\"$ANDROID_SDK_ROOT\""
      echo "export ANDROID_SDK_ROOT=\"$ANDROID_SDK_ROOT\""
      echo "export PATH=\"$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:\$PATH\""
    } >> "$CLAUDE_ENV_FILE"
  fi
}

if [ -x "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ] \
  && [ -d "$ANDROID_SDK_ROOT/platforms/$PLATFORM_API" ] \
  && [ -d "$ANDROID_SDK_ROOT/build-tools/$BUILD_TOOLS_VERSION" ] \
  && [ -d "$ANDROID_SDK_ROOT/platform-tools" ]; then
  echo "Android SDK already installed at $ANDROID_SDK_ROOT" >&2
  persist_env
  exit 0
fi

mkdir -p "$ANDROID_SDK_ROOT/cmdline-tools"

if [ ! -x "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ]; then
  echo "Downloading Android command-line tools..." >&2
  TMPZIP="$(mktemp --suffix=.zip)"
  trap 'rm -f "$TMPZIP"' EXIT
  curl -fsSL -o "$TMPZIP" "$CMDLINE_TOOLS_URL"

  TMPDIR_EXTRACT="$(mktemp -d)"
  unzip -q "$TMPZIP" -d "$TMPDIR_EXTRACT"
  rm -rf "$ANDROID_SDK_ROOT/cmdline-tools/latest"
  mv "$TMPDIR_EXTRACT/cmdline-tools" "$ANDROID_SDK_ROOT/cmdline-tools/latest"
  rm -rf "$TMPDIR_EXTRACT"
fi

SDKMANAGER="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"

echo "Accepting Android SDK licenses..." >&2
yes | "$SDKMANAGER" --licenses > /dev/null 2>&1 || true

echo "Installing platform-tools, platforms;$PLATFORM_API, build-tools;$BUILD_TOOLS_VERSION..." >&2
"$SDKMANAGER" --install \
  "platform-tools" \
  "platforms;$PLATFORM_API" \
  "build-tools;$BUILD_TOOLS_VERSION" > /dev/null

persist_env

echo "Android SDK ready at $ANDROID_SDK_ROOT" >&2
