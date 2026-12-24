#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -version
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
app=Payload/Sakoo.app
mkdir -p "$app"
cp -R ios/Web "$app/"
xcrun --sdk iphoneos swiftc -swift-version 5 -parse-as-library -O -target arm64-apple-ios16.0 -sdk "$sdk" ios/Sakoo.swift ios/Drive.swift -o "$app/Sakoo" 2>swift.log || {
  cat swift.log >&2
  grep 'error:' swift.log | head -12 | while IFS= read -r diagnostic; do
    echo "::error::$diagnostic"
  done
  exit 1
}
for size in 120 180; do sips -z "$size" "$size" ios/Icon.png --out "$app/Icon$size.png";done
python3 - <<'PY'
import plistlib,os
info=dict(CFBundleIdentifier='app.sakoo.journal',CFBundleName='Sakoo',CFBundleExecutable='Sakoo',
 CFBundleShortVersionString='1.2.2',CFBundleVersion=os.getenv('GITHUB_RUN_NUMBER','1'),CFBundlePackageType='APPL',CFBundleDevelopmentRegion='id',
 CFBundleSupportedPlatforms=['iPhoneOS'],UIDeviceFamily=[1],MinimumOSVersion='16.0',LSRequiresIPhoneOS=True,
 UILaunchScreen={},UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],
 CFBundleIconFiles=['Icon120.png','Icon180.png'],NSFaceIDUsageDescription='Buka jurnal dan konfirmasi perubahan keamanan Sakoo.',
 UIApplicationSceneManifest=dict(UIApplicationSupportsMultipleScenes=False))
import re
client=os.getenv('GOOGLE_IOS_CLIENT_ID','').strip()
if client:
    if not re.fullmatch(r'[0-9]+-[a-zA-Z0-9_-]+\.apps\.googleusercontent\.com',client):
        raise SystemExit('Expected iOS OAuth Client ID')
    info['GoogleClientID']=client
    info['CFBundleURLTypes']=[dict(CFBundleURLSchemes=['.'.join(reversed(client.split('.')))])]
# Show the installed build even after a local re-sign.
from pathlib import Path
page=Path('Payload/Sakoo.app/Web/index.html')
# Lazy PDF and plugin imports must not bootstrap a second (browser) journal.
bundle=page.with_name('bundle.js').read_text()
if 'init_index_vault3' in bundle or bundle.count('.createRoot(document.getElementById("root"))') != 1:
    raise SystemExit("Expected one Sakoo application root in the iOS bundle")
version=info['CFBundleShortVersionString']
build=info['CFBundleVersion']
info['SakooBuild']=f"v{version} ({build})"
page.write_text(page.read_text().replace('</head>',f'<meta name="sakoo-build" content="{version} ({build})"></head>'))
with open('Payload/Sakoo.app/Info.plist','wb') as f:plistlib.dump(info,f)
PY
plutil -lint "$app/Info.plist"
file "$app/Sakoo" | grep arm64
zip -qr Sakoo.ipa Payload
unzip -tq Sakoo.ipa
