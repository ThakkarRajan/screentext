#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

xcodebuild test \
  -project ScreenText.xcodeproj \
  -scheme ScreenText \
  -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath build \
  "$@"