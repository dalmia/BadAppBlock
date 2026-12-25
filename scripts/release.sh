#!/usr/bin/env bash
# Builds BadAppBlock.dmg signed with Developer ID, checked by Apple, ready to download.
# Signs directly with Developer ID, so it runs on any Mac, including GitHub's, without a
# testing signature. Used by .github/workflows/release.yml and by hand on a Mac.
#
# Needs, as environment variables:
#   APP_PROFILE, FILTER_PROFILE  paths to the Developer ID provisioning profiles
#   Either NOTARY_PROFILE        a notarytool keychain profile name (on your Mac)
#   or ASC_KEY_PATH, ASC_KEY_ID, ASC_ISSUER_ID  an App Store Connect API key (on GitHub)
# The Developer ID Application certificate must be in the keychain.
set -euo pipefail
cd "$(dirname "$0")/.."

# Team ID and app ID come from the one settings file, mac/Config.xcconfig.
setting() { sed -n "s/^$1 = //p" mac/Config.xcconfig; }
TEAM="$(setting DEVELOPMENT_TEAM)"
BUNDLE_ID="$(setting BUNDLE_ID)"
IDENTITY="${IDENTITY:-Developer ID Application}"
OUT="${OUT:-build/release}"
rm -rf "$OUT" && mkdir -p "$OUT"

step() { printf '\n==> %s\n' "$1"; }

step "Build the app with no signature"
xcodebuild build -project mac/BadAppBlock.xcodeproj -scheme BadAppBlock -configuration Release \
  -derivedDataPath "$OUT/dd" CODE_SIGNING_ALLOWED=NO -quiet
APP="$OUT/dd/Build/Products/Release/BadAppBlock.app"
EXT="$APP/Contents/Library/SystemExtensions/$BUNDLE_ID.filter.systemextension"

step "Put the signing files inside the app"
cp "$APP_PROFILE" "$APP/Contents/embedded.provisionprofile"
cp "$FILTER_PROFILE" "$EXT/Contents/embedded.provisionprofile"

step "Sign the blocker, then the app, with Developer ID"
fill() { sed -e "s/__TEAM__/$TEAM/g" -e "s/__BUNDLE_ID__/$BUNDLE_ID/g" "mac/Release/$1.entitlements" > "$OUT/$1.entitlements"; }
fill Filter && fill App
sign() { codesign --force --options runtime --timestamp --sign "$IDENTITY" --entitlements "$1" "$2"; }
sign "$OUT/Filter.entitlements" "$EXT"
sign "$OUT/App.entitlements" "$APP"
codesign --verify --deep --strict "$APP"

step "Send it to Apple to check"
ditto -c -k --keepParent "$APP" "$OUT/BadAppBlock.zip"
if [ -n "${NOTARY_PROFILE:-}" ]; then
  auth=(--keychain-profile "$NOTARY_PROFILE")
else
  auth=(--key "$ASC_KEY_PATH" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID")
fi
xcrun notarytool submit "$OUT/BadAppBlock.zip" "${auth[@]}" --wait | tee "$OUT/notarize.log"
grep -q "status: Accepted" "$OUT/notarize.log"
xcrun stapler staple "$APP"

step "Make the dmg"
mkdir "$OUT/dmg"
cp -R "$APP" "$OUT/dmg/"
ln -s /Applications "$OUT/dmg/Applications"
hdiutil create -volname BadAppBlock -srcfolder "$OUT/dmg" -ov -format UDZO "$OUT/BadAppBlock.dmg" -quiet
codesign --sign "$IDENTITY" --timestamp "$OUT/BadAppBlock.dmg"
echo "Done: $OUT/BadAppBlock.dmg"
