#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
TMP_PROJECT_DIR="/tmp/smart_study_planner_ios_device_run"
DEVICE_ID="${1:-00008150-00095DC21A69401C}"

export HOME="/Users/kolbothoutdom"
export PUB_CACHE="$HOME/.pub-cache"

mkdir -p "$TMP_PROJECT_DIR"

rsync -a --delete \
  --exclude ".git" \
  --exclude ".dart_tool" \
  --exclude "build" \
  --exclude "ios/Pods" \
  --exclude "ios/.symlinks" \
  --exclude "ios/Flutter/Generated.xcconfig" \
  --exclude "ios/Flutter/flutter_export_environment.sh" \
  --exclude "ios/build" \
  --exclude "macos/build" \
  "$PROJECT_DIR"/ "$TMP_PROJECT_DIR"/

cd "$TMP_PROJECT_DIR"

xattr -cr "$TMP_PROJECT_DIR" 2>/dev/null || true

flutter pub get
flutter run -d "$DEVICE_ID"
