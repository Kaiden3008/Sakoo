#!/bin/bash
set -euo pipefail
mkdir -p shots
xcrun simctl list devices available
xcrun simctl list devices available -j | python3 -c '
import sys,json
for runtime,devices in json.load(sys.stdin)["devices"].items():
    if "SimRuntime.iOS-" not in runtime: continue
    for d in devices:
        if d["name"].startswith("iPhone"):
            print(runtime.split(".")[-1],d["udid"],d["name"])
' | sort -rV > devices.txt
runtime=$(head -1 devices.txt | cut -d" " -f1)
test -n "$runtime"
grep "^$runtime " devices.txt > available.txt
arch=$(uname -m)
sed -e 's/iphoneos/iphonesimulator/g' -e "s/arm64-apple-ios16.0/$arch-apple-ios16.0-simulator/" -e '/^file /,$d' ios/build.sh > ios/build-sim.sh
bash ios/build-sim.sh
app=Payload/Sakoo.app
codesign -s - --force "$app"
for pattern in 'SE|mini|16e|17e' 'Pro$' 'Pro Max' 'iPhone [0-9]+$'; do
  line=$(grep -E "$pattern" available.txt | head -1 || true)
  if [[ -z "$line" ]]; then continue; fi
  read -r os id device <<< "$line"
  echo "Testing $device on $os"
  xcrun simctl boot "$id"
  xcrun simctl bootstatus "$id" -b
  xcrun simctl install "$id" "$app"
  for mode in light dark; do
    xcrun simctl ui "$id" appearance "$mode"
    pid=$(xcrun simctl launch "$id" app.sakoo.journal | awk '{print $NF}')
    sleep 9
    kill -0 "$pid"
    xcrun simctl io "$id" screenshot "shots/$os-$device-$mode.png"
    xcrun simctl terminate "$id" app.sakoo.journal
    echo "::notice::Launched $device $os $mode"
  done
  xcrun simctl shutdown "$id"
done
test -n "$(ls shots)"
