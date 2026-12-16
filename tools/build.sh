#!/bin/zsh
# Builds TabView into build.noindex/ (kept out of Spotlight and Launch Services, so the
# system only sees the copy installed in /Applications).
# Usage: tools/build.sh [Release|Debug]        (default: Release, signed with Developer ID)
# Without the maintainer's certificates, sign ad hoc: TABVIEW_ADHOC=1 tools/build.sh
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG=${1:-Release}
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
SIGNING=()
[[ "${TABVIEW_ADHOC:-0}" == 1 ]] && SIGNING=(CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= OTHER_CODE_SIGN_FLAGS=)

xcodegen generate >/dev/null
xcodebuild -project TabView.xcodeproj -scheme TabView -configuration "$CONFIG" \
  -derivedDataPath build.noindex build -quiet "${SIGNING[@]}"
APP="$PWD/build.noindex/Build/Products/$CONFIG/TabView.app"
# xcodebuild registers every build with Launch Services; keep only the installed copy known.
"$LSREGISTER" -u "$APP" >/dev/null 2>&1 || true
codesign --verify --deep --strict "$APP"
echo "✓ $APP"
