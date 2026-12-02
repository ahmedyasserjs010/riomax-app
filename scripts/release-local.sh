#!/usr/bin/env bash
set -euo pipefail

# Riomax Mobile App - Local EAS Build & Store Submit Script (0 Expo Cloud Credits)
# Usage:
#   ./scripts/release-local.sh ios [--no-submit]
#   ./scripts/release-local.sh android [--no-submit]
#   ./scripts/release-local.sh all [--no-submit]

PLATFORM="${1:-ios}"
SUBMIT_FLAG="${2:---submit}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACTS_DIR="$APP_DIR/build-artifacts"

export EXPO_APPLE_TEAM_ID="675NCSL443"
export EXPO_APPLE_TEAM_TYPE="INDIVIDUAL"

cd "$APP_DIR"
mkdir -p "$ARTIFACTS_DIR"

echo "=================================================="
echo "  Riomax Local Release Pipeline (0 Build Credits)"
echo "  Platform: $PLATFORM | Submit: $SUBMIT_FLAG"
echo "=================================================="

echo ""
echo "1) Running TypeScript check..."
npm run typecheck

echo ""
echo "2) Checking Expo authentication..."
if ! eas whoami >/dev/null 2>&1; then
  echo "You are not logged in to EAS CLI. Please run: eas login"
  exit 1
fi
eas whoami

build_android() {
  if [ -z "${ANDROID_HOME:-}" ] && [ ! -d "$HOME/Library/Android/sdk" ]; then
    echo ""
    echo "Android SDK was not found locally on this Mac."
    echo "Tip: Run the 'EAS CI/CD' GitHub Actions workflow with android_build_mode=local"
    echo "to build the Android .aab for FREE on GitHub's Ubuntu runner!"
    return 1
  fi

  if [ -z "${ANDROID_HOME:-}" ] && [ -d "$HOME/Library/Android/sdk" ]; then
    export ANDROID_HOME="$HOME/Library/Android/sdk"
    export PATH="$PATH:$ANDROID_HOME/platform-tools"
  fi

  local out_file="$ARTIFACTS_DIR/riomax-android.aab"
  echo ""
  echo "Building Android (.aab) locally..."
  eas build --platform android --profile production --local --output "$out_file"

  if [ "$SUBMIT_FLAG" != "--no-submit" ]; then
    echo ""
    echo "Submitting Android (.aab) to Google Play..."
    eas submit --platform android --profile production --path "$out_file" --non-interactive --no-wait
  fi
}

build_ios() {
  if [ "$(uname -s)" != "Darwin" ]; then
    echo "iOS local builds require macOS with Xcode."
    return 1
  fi

  if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "Xcode is required for local iOS builds."
    return 1
  fi

  if ! command -v fastlane >/dev/null 2>&1; then
    echo "Fastlane is not installed. Installing via Homebrew (recommended for eas build --local)..."
    if command -v brew >/dev/null 2>&1; then
      brew install fastlane
    else
      echo "Please install fastlane first: brew install fastlane"
      return 1
    fi
  fi

  local out_file="$ARTIFACTS_DIR/riomax-ios.ipa"
  echo ""
  echo "Building iOS (.ipa) locally..."
  eas build --platform ios --profile production --local --output "$out_file"

  if [ "$SUBMIT_FLAG" != "--no-submit" ]; then
    echo ""
    echo "Submitting iOS (.ipa) to App Store Connect..."
    eas submit --platform ios --profile production --path "$out_file" --non-interactive --no-wait
  fi
}

case "$PLATFORM" in
  android)
    build_android
    ;;
  ios)
    build_ios
    ;;
  all|both)
    build_ios
    build_android
    ;;
  *)
    echo "Invalid platform: $PLATFORM"
    echo "Usage: $0 [ios|android|all] [--no-submit]"
    exit 1
    ;;
esac

echo ""
echo "Done! Artifacts saved in: $ARTIFACTS_DIR"
