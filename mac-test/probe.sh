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
for i in $(seq 1 30); do
  echo "$i s: pids $(pgrep -x PanzerFest | tr '\n' ' ') state $(head -c 120 "$U/update/state.json" 2>/dev/null)"
  case $i in 3|6|10|15|20|30) shot "01-start-$i";; esac; sleep 1
done
"$W/input" key 36; sleep 12; shot 02-after-return
read -r SX SY < <("$W/input" size)
"$W/input" click $((SX - 120)) $((SY - 60)); sleep 4; shot 03-after-deploy
"$W/input" move $((SX / 2 + 200)) $((SY / 2 - 150)); "$W/input" key 13 6000; shot 04-drive
"$W/input" click $((SX / 2 + 200)) $((SY / 2 - 150)); sleep 0.3; shot 05-fire
sleep 20; shot 06-later; "$W/input" key 53; sleep 3; shot 07-pause
ps -axo pid,pcpu,rss,etime,comm | grep PanzerFest
pkill -x PanzerFest; sleep 2
ls -lR "$U"; for f in "$U"/logs/*; do echo "== $f"; cat "$f"; done
cp ~/Library/Logs/DiagnosticReports/PanzerFest* "$O" 2>/dev/null; ls "$O"
