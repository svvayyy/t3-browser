#!/bin/zsh
# Builds a signed, notarized T3 Browser disk image: TEAM_ID=XXXXXXXXXX release/release.sh
# DRAFT=1 skips Apple and makes an unsigned image, for checking the window.
# Needs an Apple Developer account signed in to Xcode. Apple holds the Developer ID key, so none is stored here.
set -euo pipefail
export PATH=/opt/homebrew/bin:$PATH
cd ${0:a:h}/..
: ${TEAM_ID:?Set TEAM_ID to your Apple Developer team}
out=build/release; app="$out/notarized/T3 Browser.app"
limit() { perl -e 'alarm shift; exec @ARGV' "$@" }
rm -rf $out; mkdir -p $out
xcodegen generate >/dev/null
limit 560 xcodebuild archive -quiet -project T3Browser.xcodeproj -scheme T3Browser -configuration Release -derivedDataPath build \
  -archivePath $out/T3Browser.xcarchive -destination "generic/platform=macOS" ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" DEVELOPMENT_TEAM=$TEAM_ID ENABLE_HARDENED_RUNTIME=YES \
  CODE_SIGN_ENTITLEMENTS=release/T3Browser.entitlements -allowProvisioningUpdates
if [[ -n ${DRAFT:-} ]]; then
  mkdir -p $out/notarized; ditto "$out/T3Browser.xcarchive/Products/Applications/T3 Browser.app" "$app"
else
cat > $out/options.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>method</key><string>developer-id</string><key>destination</key><string>upload</string><key>signingStyle</key><string>automatic</string><key>teamID</key><string>$TEAM_ID</string></dict></plist>
PLIST
limit 560 xcodebuild -exportArchive -archivePath $out/T3Browser.xcarchive -exportOptionsPlist $out/options.plist -exportPath $out/upload -allowProvisioningUpdates
echo "Uploaded. Waiting for Apple to check it."
for try in {1..40}; do
  xcodebuild -exportNotarizedApp -archivePath $out/T3Browser.xcarchive -exportPath $out/notarized >$out/notary.log 2>&1 && break
  sleep 15
done
codesign --verify --deep --strict "$app"
xcrun stapler validate "$app"
spctl --assess --type execute -vv "$app"
fi
swift release/background.swift $out
tiffutil -cathidpicheck $out/background.png $out/background@2x.png -out $out/background.tiff 2>/dev/null
python3 -m venv $out/venv && $out/venv/bin/pip -q install dmgbuild==1.6.5
version=$(defaults read "$PWD/$app/Contents/Info.plist" CFBundleShortVersionString)
$out/venv/bin/dmgbuild -s release/dmg.py -D app="$app" -D background=$out/background.tiff "T3 Browser" "$out/T3-Browser-$version${DRAFT:+-draft}.dmg"
shasum -a 256 "$out/T3-Browser-$version${DRAFT:+-draft}.dmg"
