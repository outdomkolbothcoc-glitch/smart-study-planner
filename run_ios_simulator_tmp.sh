#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
TMP_PROJECT_DIR="/Users/kolbothoutdom/CodexTemp/smart_study_planner_ios_run"

default_simulator_id() {
  xcrun simctl list devices available | awk -F '[()]' '/iPhone/ { print $2; exit }'
}

SIMULATOR_ID="${1:-$(default_simulator_id)}"

if [[ -z "$SIMULATOR_ID" ]]; then
  echo "No available iPhone simulator found."
  exit 1
fi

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
xcrun simctl boot "$SIMULATOR_ID" >/dev/null 2>&1 || true
flutter run -d "$SIMULATOR_ID"
