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
# Instrument only the test build, never the IPA.
python3 - <<'PYTHON'
from pathlib import Path
p = Path("ios/Sakoo.swift")
s = p.read_text()
marker = "self.launching = false"
assert s.count(marker) == 1
p.write_text(s.replace(marker,marker+"""
            DispatchQueue.main.asyncAfter(deadline: .now()+2) {
                webView.evaluateJavaScript("document.querySelector('.welcome .tryDemo')?.offsetWidth > 0 && document.documentElement.scrollWidth <= innerWidth") { result, _ in
                    if result as? Bool == true {
                        FileManager.default.createFile(atPath: NSTemporaryDirectory() + "ready", contents: Data())
                    }
                }
            }
"""))
PYTHON
bash ios/build-sim.sh
app=Payload/Sakoo.app
codesign -s - --force "$app"
for pattern in 'SE|mini|16e|17e' 'Pro Max'; do
  line=$(grep -E "$pattern" available.txt | head -1 || true)
  if [[ -z "$line" ]]; then continue; fi
  read -r os id device <<< "$line"
  echo "Testing $device on $os"
  xcrun simctl boot "$id"
  # Simulator services accept install before the optional system app migrations finish.
  sleep 12
  xcrun simctl install "$id" "$app"
  for mode in light dark; do
    xcrun simctl ui "$id" appearance "$mode"
    pid=$(xcrun simctl launch "$id" app.sakoo.journal | awk '{print $NF}')
    sandbox=$(xcrun simctl get_app_container "$id" app.sakoo.journal data)
    for attempt in {1..45}; do
      if [[ -f "$sandbox/tmp/ready" ]]; then break; fi
      sleep 2
    done
    kill -0 "$pid"
    xcrun simctl io "$id" screenshot "shots/$os-$device-$mode.png"
    test -f "$sandbox/tmp/ready" || { echo "::error::$device $os did not render"; exit 1; }
    mv "$sandbox/tmp/ready" "$sandbox/tmp/checked-$mode"
    xcrun simctl terminate "$id" app.sakoo.journal
    echo "::notice::Launched $device $os $mode"
  done
  xcrun simctl shutdown "$id"
done
test -n "$(ls shots)"
