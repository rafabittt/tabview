#!/bin/zsh
# Distribution build of TabView outside the App Store:
#   archive (Release, Developer ID, Hardened Runtime) → export → DMG → notarization → staple
#   → checks → Sparkle update feed (appcast.xml).
#
# One-time prerequisites:
#   1. The "Developer ID Application: Rafael Bittencourt (2V59R8969W)" certificate in the Keychain.
#   2. Notarization credentials stored in the Keychain under a profile name (default legroom-notary):
#        xcrun notarytool store-credentials legroom-notary \
#          --apple-id YOUR_APPLE_ID --team-id 2V59R8969W --password APP_SPECIFIC_PASSWORD
#   3. Sparkle's EdDSA key in the login Keychain (account "legroom", made with Sparkle's
#      generate_keys). Its public half is SUPublicEDKey in project.yml. The script never
#      reads the key: Sparkle's sign_update uses it from the Keychain.
#
# Usage: tools/release.sh             → notarized dist/<version>/TabView.dmg + appcast.xml entry
#        tools/release.sh --no-notary → archive + export + DMG only (to test the pipeline)
#
# Publishing = GitHub Release v<version> with dist/<version>/TabView.dmg, then commit and
# push appcast.xml. The download link https://github.com/rafabittt/tabview/releases/latest/download/TabView.dmg
# always points to the newest release because the file name never changes.
set -euo pipefail
cd "$(dirname "$0")/.."

IDENTITY="Developer ID Application: Rafael Bittencourt (2V59R8969W)"
PROFILE=${NOTARY_PROFILE:-legroom-notary}
NOTARIZE=1
[[ "${1:-}" == "--no-notary" ]] && NOTARIZE=0

if ! grep -qF "$IDENTITY" <<<"$(security find-identity -v -p codesigning)"; then
  echo "✗ No '$IDENTITY' certificate in the Keychain." >&2
  exit 1
fi

xcodegen generate >/dev/null   # Info.plist (and the version) comes from project.yml
VERSION=$(sed -n 's/^ *MARKETING_VERSION: *"\(.*\)"/\1/p' project.yml)
BUILD=$(sed -n 's/^ *CURRENT_PROJECT_VERSION: *"\(.*\)"/\1/p' project.yml)
[[ -n $VERSION && -n $BUILD ]] || { echo "✗ version not found in project.yml" >&2; exit 1; }
DIST=dist/$VERSION
ARCHIVE=$DIST/TabView.xcarchive
EXPORT=$DIST/export.noindex   # .noindex: keeps the exported app out of Spotlight
STAGE=$DIST/stage.noindex
DMG=$DIST/TabView.dmg
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
mkdir -p "$DIST"
rm -rf "$ARCHIVE" "$EXPORT" "$STAGE" "$DMG"

echo "▸ tests"
xcodebuild test -project TabView.xcodeproj -scheme TabView -derivedDataPath build.noindex \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= -quiet

echo "▸ archive $VERSION ($BUILD)"
xcodebuild -project TabView.xcodeproj -scheme TabView -configuration Release \
  -derivedDataPath build.noindex -archivePath "$ARCHIVE" archive -quiet

echo "▸ export (Developer ID)"
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$EXPORT" \
  -exportOptionsPlist tools/ExportOptions.plist -quiet
APP="$EXPORT/TabView.app"

echo "▸ checking the app"
SHORT=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")
BUNDLE_BUILD=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")
[[ $SHORT == "$VERSION" && $BUNDLE_BUILD == "$BUILD" ]] || { echo "✗ app says $SHORT ($BUNDLE_BUILD), expected $VERSION ($BUILD)" >&2; exit 1; }
codesign --verify --deep --strict --verbose=2 "$APP"
SIGNATURE=$(codesign -dvv "$APP" 2>&1)   # captured first: `| grep -q` + pipefail fails on SIGPIPE
grep -E "^(Authority=Developer ID Application|TeamIdentifier|Runtime Version|Timestamp)" <<<"$SIGNATURE"
grep -q "flags=.*runtime" <<<"$SIGNATURE" || { echo "✗ Hardened Runtime missing" >&2; exit 1; }
codesign -dvv "$APP/Contents/Frameworks/Sparkle.framework" 2>&1 | grep -E "^Authority=Developer ID Application"

echo "▸ DMG"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/TabView.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "TabView" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
codesign --sign "$IDENTITY" --timestamp "$DMG"
hdiutil verify "$DMG" >/dev/null

if [[ $NOTARIZE == 1 ]]; then
  echo "▸ notarization (may take a few minutes)"
  xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
  echo "▸ staple"
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
  echo "▸ Gatekeeper"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
  echo "▸ appcast (Sparkle update feed)"
  NOTES=$DIST/notes.html
  if [[ -f $NOTES ]]; then tools/appcast.py "$DMG" "$VERSION" "$BUILD" --notes "$NOTES"
  else tools/appcast.py "$DMG" "$VERSION" "$BUILD"; fi
fi

rm -rf "$STAGE"
# Only the /Applications copy should be visible to the system.
"$LSREGISTER" -u "$PWD/$APP" >/dev/null 2>&1 || true
find "$PWD/build.noindex" -name "TabView.app" -maxdepth 8 -exec "$LSREGISTER" -u {} \; >/dev/null 2>&1 || true
echo "  size $(stat -f %z "$DMG") bytes, sha256 $(shasum -a 256 "$DMG" | cut -d' ' -f1)"
echo "✓ $DMG"
if [[ $NOTARIZE == 1 ]]; then
  echo "  to ship it: gh release create v$VERSION $DMG, then commit and push appcast.xml"
fi
