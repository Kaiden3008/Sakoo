#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -version
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
app=Payload/Sakoo.app
mkdir -p "$app"
cp -R ios/Web "$app/"
xcrun --sdk iphoneos swiftc -swift-version 5 -parse-as-library -O -target arm64-apple-ios16.0 -sdk "$sdk" ios/Sakoo.swift -o "$app/Sakoo"
for size in 120 180; do sips -z "$size" "$size" ios/Icon.png --out "$app/Icon$size.png";done
python3 - <<'PY'
import plistlib,os
info=dict(CFBundleIdentifier='app.sakoo.journal',CFBundleName='Sakoo',CFBundleExecutable='Sakoo',
 CFBundleShortVersionString='1.1.1',CFBundleVersion=os.getenv('GITHUB_RUN_NUMBER','1'),CFBundlePackageType='APPL',CFBundleDevelopmentRegion='id',
 CFBundleSupportedPlatforms=['iPhoneOS'],UIDeviceFamily=[1],MinimumOSVersion='16.0',LSRequiresIPhoneOS=True,
 UILaunchScreen={},UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],
 CFBundleIconFiles=['Icon120.png','Icon180.png'],NSFaceIDUsageDescription='Buka jurnal dan konfirmasi perubahan keamanan Sakoo.',
 UIApplicationSceneManifest=dict(UIApplicationSupportsMultipleScenes=False))
with open('Payload/Sakoo.app/Info.plist','wb') as f:plistlib.dump(info,f)
PY
plutil -lint "$app/Info.plist"
file "$app/Sakoo" | grep arm64
zip -qr Sakoo.ipa Payload
unzip -tq Sakoo.ipa
