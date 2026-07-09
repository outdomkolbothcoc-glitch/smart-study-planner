#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

default_simulator_id() {
  xcrun simctl list devices available | awk -F '[()]' '/iPhone/ { print $2; exit }'
}

SIMULATOR_ID="${1:-$(default_simulator_id)}"

if [[ -z "$SIMULATOR_ID" ]]; then
  echo "No available iPhone simulator found."
  exit 1
fi

cd "$PROJECT_DIR"

# This project lives under Desktop, so generated Flutter/iOS artifacts can pick
# up macOS extended attributes that break simulator codesigning.
xattr -cr "$PROJECT_DIR/.dart_tool" 2>/dev/null || true
xattr -cr "$PROJECT_DIR/build" 2>/dev/null || true
xattr -cr "$PROJECT_DIR/ios" 2>/dev/null || true

xcrun simctl boot "$SIMULATOR_ID" >/dev/null 2>&1 || true
flutter run -d "$SIMULATOR_ID"
