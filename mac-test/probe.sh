#!/bin/bash
# First look at what a cloud Mac can do with the released app.
O=$PWD/out; mkdir -p "$O"; W=$(mktemp -d); U="$HOME/Library/Application Support/Godot/app_userdata/PanzerFest"
swiftc -O mac-test/input.swift -o "$W/input" || exit 1
shot() { screencapture -x "$O/$1.png" || echo "no picture $1"; }
sw_vers; sysctl -n machdep.cpu.brand_string; system_profiler SPDisplaysDataType SPAudioDataType; "$W/input" size
curl -sSL -o "$W/a.zip" https://github.com/Du7chManiac/PanzerFest-updates/raw/main/PanzerFest-macOS.zip
ditto -xk "$W/a.zip" "$W/app"; A=$W/app/PanzerFest.app
codesign --verify --deep --strict --verbose=2 "$A"; spctl --assess -vv "$A"; lipo -archs "$A/Contents/MacOS/PanzerFest"
shot 00-desktop
open "$A" || echo "OPEN FAILED"
big() { screencapture -x "$W/b.png"; [ "$(stat -f %z "$W/b.png")" -gt 600000 ]; }   # A drawn scene makes a big picture.
up() { local t=$SECONDS; until big; do sleep 1; [ $((SECONDS - t)) -gt "$2" ] && { echo "$1: nothing after $2 s"; break; }; done; echo "$1 after $((SECONDS - t)) s, pid $(pgrep -x PanzerFest | xargs)"; shot "$1"; }
P=$(pgrep -x PanzerFest); up 01-first-start 60
T=$SECONDS; while [ "$(pgrep -x PanzerFest)" = "$P" ] && [ $((SECONDS - T)) -lt 90 ]; do sleep 0.5; done
echo "restart after $((SECONDS - T)) s: $P to $(pgrep -x PanzerFest)"; sleep 3; up 02-updated 60; sleep 4
read -r SX SY < <("$W/input" size); "$W/input" size
"$W/input" click 60 250; sleep 2; shot 03-clicked-tank; "$W/input" size
"$W/input" key 36; sleep 8; shot 04-return
"$W/input" click $((SX - 120)) $((SY - 60)) 300; sleep 10; shot 05-click-battle
osascript -e 'tell application "System Events" to get name of first process whose frontmost is true'
osascript -e 'tell application "System Events" to click at {900, 700}'; sleep 5; shot 06-osascript
"$W/input" click $((SX - 120)) $((SY - 60)) 300; sleep 5; shot 07-click-deploy
"$W/input" key 13 4000; shot 08-drive
ps -axo pid,pcpu,rss,etime,comm | grep PanzerFest
osascript -e 'tell application "PanzerFest" to quit'; sleep 4; pgrep -x PanzerFest && pkill -x PanzerFest
ls -l "$U" "$U/update"; cat "$U/update/state.json" "$U/settings.json"; for f in "$U"/logs/*; do echo "== $f"; cat "$f"; done
cp ~/Library/Logs/DiagnosticReports/PanzerFest* "$O" 2>/dev/null; ls "$O"
