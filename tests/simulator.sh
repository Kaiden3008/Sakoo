#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
shots="$PWD/shots"
mkdir -p "$shots"
work=$(mktemp -d)
id=""
cleanup() {
  if [[ -n "$id" ]]; then xcrun simctl delete "$id" || true; fi
  rm -rf "$work"
}
trap cleanup EXIT
cp -R ios "$work/"
cd "$work"
xcrun simctl list devices available
xcrun simctl list devices available -j | python3 -c '
import sys,json
for runtime,devices in json.load(sys.stdin)["devices"].items():
    if "SimRuntime.iOS-" not in runtime: continue
    for d in devices:
        if d["name"].startswith("iPhone"):
            print(runtime.split(".")[-1],d["deviceTypeIdentifier"],d["name"])
' | sort -rV > devices.txt
# Latest installed minor of each target major, including runtimes without a default device.
xcrun simctl list runtimes available -j | python3 -c '
import json,sys
runtimes=[r for r in json.load(sys.stdin)["runtimes"] if r["identifier"].split(".")[-1].startswith("iOS-") and r["isAvailable"]]
for major in ("16","17","18","26"):
    matches=[r for r in runtimes if r["version"].split(".")[0]==major]
    if matches:
        print(max(matches,key=lambda r:tuple(map(int,r["version"].split("."))))["identifier"].split(".")[-1])
    else:
        print(f"::notice::iOS {major} runtime unavailable",file=sys.stderr)
' > runtimes.txt
if [[ ${TRANSFER18:-false} == true ]]; then
  grep -q '^iOS-18-6 ' devices.txt || { echo "::error::iOS 18.6 unavailable"; exit 1; }
  echo iOS-18-6 > runtimes.txt
fi
test -s runtimes.txt
# Instrument only the test build, never the IPA.
python3 - <<'PYTHON'
from pathlib import Path
p = Path("ios/Sakoo.swift")
s = p.read_text()
marker = "self.launching = false"
assert s.count(marker) == 1
probe = '''
            let script = #"""
            (() => {
              const q = s => document.querySelector(s)
              const button = label => [...document.querySelectorAll('button')].find(b => b.textContent.trim() === label)
              const v = visualViewport, root = document.documentElement
              if (root.scrollWidth > innerWidth || matchMedia('(prefers-color-scheme: dark)').matches !== DARK_MODE)
                throw Error('width or appearance')
              switch (STEP) {
                case 0:
                  if (!q('.welcome .tryDemo')?.offsetWidth || !button('Lewati tur')) return 'waiting'
                  button('Lewati tur').click()
                  return 'welcome'
                case 1:
                  if (!button('Lanjut sebagai Tamu')) return 'waiting'
                  button('Lanjut sebagai Tamu').click()
                  return 'guest'
                case 2:
                  if (button('Langsung mulai dengan Rp0')) { button('Langsung mulai dengan Rp0').click(); return 'waiting' }
                  if (!button('Transfer')) return 'waiting'
                  button('Transfer').click()
                  return 'transfer'
                case 3:
                  if (!q('dialog summary')) return 'waiting'
                  document.activeElement.blur()
                  q('dialog summary').click()
                  return 'details'
              }
              const d = q('dialog[open]'), note = d.querySelector('[name=note]')
              const save = d.querySelector('form .primary'), r = save.getBoundingClientRect()
              const n = note.getBoundingClientRect(), fields = d.querySelector('.entryFields').getBoundingClientRect()
              // SwiftUI resizes the WKWebView itself when the software keyboard opens.
              const keyboard = WINDOW_HEIGHT - v.height
              const metricsOffset = v.offsetTop
              if (STEP === 4 && document.activeElement.matches('input')) {
                document.activeElement.blur()
                return 'waiting'
              }
              if (STEP === 6) { note.blur(); return 'blur' }
              if (STEP !== 5 && keyboard > 1) return 'waiting'
              const top = d.getBoundingClientRect().top
              const checks = {
                safeTop: top >= v.offsetTop + TOP_INSET - 1,
                saveBounds: r.bottom <= v.offsetTop + Math.min(v.height, WINDOW_HEIGHT - BOTTOM_INSET) + 1 &&
                  fields.bottom <= r.top && r.left >= 0 && r.right <= innerWidth,
                saveHit: save.textContent.startsWith('Simpan') &&
                  save.contains(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2)),
                noteVisible: STEP !== 5 || (note === document.activeElement && n.top >= fields.top-1 && n.bottom <= fields.bottom+1)
              }
              const metrics = JSON.stringify({height:v.height,keyboard,metricsOffset,top,inset:TOP_INSET,
                header:d.querySelector('header').getBoundingClientRect().top,
                save:r.bottom,focus:note===document.activeElement,...checks})
              if (!Object.values(checks).every(Boolean)) return 'unstable '+metrics
              if (STEP === 4) { note.focus(); return 'before '+metrics }
              if (STEP === 5) return (keyboard > 100 ? 'keyboard-visible ' : 'keyboard-unconfirmed ')+metrics
              if (note === document.activeElement) return 'waiting'
              return 'closed '+metrics
            })()
            """#
            let dir = NSTemporaryDirectory()
            func check(_ step: Int, _ retries: Int = 10) {
                DispatchQueue.main.asyncAfter(deadline: .now()+1.5) {
                    let safe = webView.window?.safeAreaInsets ?? webView.safeAreaInsets
                    let height = webView.window?.bounds.height ?? webView.bounds.height
                    let js = script.replacingOccurrences(of:"WINDOW_HEIGHT",with:String(Double(height)))
                        .replacingOccurrences(of:"STEP",with:String(step))
                        .replacingOccurrences(of:"TOP_INSET",with:String(Double(safe.top)))
                        .replacingOccurrences(of:"BOTTOM_INSET",with:String(Double(safe.bottom)))
                        .replacingOccurrences(of:"DARK_MODE",with:String(ProcessInfo.processInfo.environment["QA_MODE"] == "dark"))
                    webView.evaluateJavaScript(js) { result, error in
                        let value = result as? String ?? String(describing:error)
                        try? Data(value.utf8).write(to:URL(fileURLWithPath:dir+"step-"+String(step)),options:.atomic)
                        // Bound the wait for the keyboard animation, retaining the last geometry.
                        if value.hasPrefix("unstable ") && retries > 8 { check(step,retries-1); return }
                        if value == "waiting" && retries > 0 { check(step,retries-1); return }
                        let ok = result is String && value != "waiting" && !value.hasPrefix("unstable ")
                        if step == 5 {
                            // Keep focus for a simulator screenshot, even on failure.
                            FileManager.default.createFile(atPath:dir+"focused",contents:Data())
                            DispatchQueue.main.asyncAfter(deadline:.now()+3) { check(6) }
                            return
                        }
                        if ok && step < 7 { check(step+1); return }
                        FileManager.default.createFile(atPath:dir+(ok ? "ready" : "failed"),contents:Data())
                    }
                }
            }
            check(0)
'''
p.write_text(s.replace(marker,marker+probe))
PYTHON
bash ios/build.sh --simulator
app=Payload/Sakoo.app
codesign -s - --force "$app"
tested=0
failed=0
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false
while read -r runtime; do
grep "^$runtime " devices.txt > available.txt || { echo "::warning::No iPhone for $runtime"; continue; }
for pattern in 'SE|mini|16e|17e' 'Pro Max'; do
  line=$(grep -E "$pattern" available.txt | head -1 || true)
  if [[ -z "$line" ]]; then continue; fi
  read -r os type device <<< "$line"
  if [[ ${TRANSFER18:-false} == true && "$device" != "iPhone 16 Pro Max" ]]; then continue; fi
  # Only install on a test device created by this run.
  id=$(xcrun simctl create "Sakoo QA $device" "$type" "com.apple.CoreSimulator.SimRuntime.$os")
  echo "Testing $device on $os"
  xcrun simctl boot "$id"
  # Simulator services accept install before the optional system app migrations finish.
  sleep 12
  for mode in light dark; do
    xcrun simctl install "$id" "$app"
    xcrun simctl ui "$id" appearance "$mode"
    SIMCTL_CHILD_QA_MODE="$mode" xcrun simctl launch "$id" app.sakoo.journal
    sandbox=$(xcrun simctl get_app_container "$id" app.sakoo.journal data)
    for attempt in {1..60}; do
      if [[ -f "$sandbox/tmp/focused" && ! -f "$shots/$os-$device-$mode-focus.png" ]]; then
        xcrun simctl io "$id" screenshot "$shots/$os-$device-$mode-focus.png"
      fi
      if [[ -f "$sandbox/tmp/ready" || -f "$sandbox/tmp/failed" ]]; then break; fi
      sleep 2
    done
    xcrun simctl io "$id" screenshot "$shots/$os-$device-$mode.png"
    echo "Results $device $os $mode"
    for report in "$sandbox"/tmp/step-*; do
      if [[ -f "$report" ]]; then echo "$(basename "$report") $(cat "$report")"; fi
    done
    if [[ ! -f "$sandbox/tmp/ready" ]] || ! grep -Eq '^keyboard-(visible|unconfirmed) ' "$sandbox/tmp/step-5"; then
      echo "::error::$device $os $mode failed"
      failed=1
    elif grep -q keyboard-unconfirmed "$sandbox/tmp/step-5"; then
      echo "::warning::$device $os $mode keyboard not confirmed"
    else
      echo "::notice::Transfer OK $device $os $mode"
    fi
    xcrun simctl terminate "$id" app.sakoo.journal || true
    xcrun simctl uninstall "$id" app.sakoo.journal
    tested=$((tested+1))
  done
  xcrun simctl shutdown "$id"
  xcrun simctl delete "$id"
  id=""
done
done < runtimes.txt
test "$tested" -gt 0 && test "$failed" -eq 0
