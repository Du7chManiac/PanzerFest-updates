#!/bin/bash
# Plays the released app on a real Mac with real mouse and keyboard input: mac-test/run.sh gate|play|battle
# UPDATE_DIR=folder serves another latest.json and update, to try a version before it is out.
# Pictures and logs land in out/. Made for GitHub's Macs: it removes the game's settings first.
O=$PWD/out; mkdir -p "$O"; W=$(mktemp -d); U="$HOME/Library/Application Support/Godot/app_userdata/PanzerFest"
rm -rf "$U"; T0=$SECONDS
swiftc -O mac-test/input.swift -o "$W/input" || exit 1
now() { perl -MTime::HiRes=time -e 'printf "%.1f", time-'"${Z:-0}"; }
say() { echo "[$((SECONDS - T0)) s] $*"; }
shot() { screencapture -x "$O/$1.png"; }
pids() { pgrep -x PanzerFest | xargs; }
# film NAME SECONDS: small pictures as fast as they come, to see what the player sees while something loads
film() { local e=$((SECONDS + $2)); Z=$(perl -MTime::HiRes=time -e 'print time'); while [ $SECONDS -lt $e ]; do local n; n=$(now); screencapture -x -t jpg "$W/f.jpg"; sips -Z 480 "$W/f.jpg" --out "$O/film-$1-$(printf %05.1f "$n").jpg" >/dev/null 2>&1; done; Z=0; }
big() { screencapture -x "$W/b.png"; [ "$(stat -f %z "$W/b.png")" -gt 600000 ]; }   # A drawn scene makes a big picture.
up() { local t=$SECONDS; until big; do sleep 0.3; [ $((SECONDS - t)) -gt "$2" ] && { say "$1: FAIL nothing after $2 s"; shot "$1"; return 1; }; done; say "$1: drawn after $((SECONDS - t)) s, pid $(pids)"; shot "$1"; }
# The deploy screen is a picture of middling size: more than the word Loading, less than a scene.
deploy() { local t=$SECONDS n; while :; do screencapture -x "$W/b.png"; n=$(stat -f %z "$W/b.png"); [ "$n" -gt 110000 ] && [ "$n" -lt 600000 ] && break; sleep 0.3; [ $((SECONDS - t)) -gt 90 ] && { say "$1: FAIL no deploy screen"; shot "$1"; return 1; }; done; say "$1: deploy screen after $((SECONDS - t)) s more"; sleep 1; shot "$1"; }
start() { open "$A" --args --print-fps -- $ARGS; }
restart() { local p t; p=$(pids); t=$SECONDS; while [ "$(pids)" = "$p" ] || [ -z "$(pids)" ]; do sleep 0.3; [ $((SECONDS - t)) -gt 120 ] && { say "FAIL no restart"; return 1; }; done; say "restarted: $p to $(pids)"; }
i() { "$W/input" "$@"; }
# at X Y: a place in the 1280x720 layout, measured from the right and bottom edge when negative
at() { perl -e '($w,$h,$x,$y)=@ARGV; $s=$w/1280<$h/720?$w/1280:$h/720; $x*=$s;$y*=$s; $x+=$w if $x<0; $y+=$h if $y<0; printf "%d %d",$x,$y' $SIZE "$1" "$2"; }
press() { i click $(at "$1" "$2") 200; }
quit() { osascript -e 'tell application "PanzerFest" to quit' 2>/dev/null; local t=$SECONDS; while [ -n "$(pids)" ]; do sleep 0.5; [ $((SECONDS - t)) -gt 15 ] && { say "FAIL did not quit"; pkill -x PanzerFest; sleep 1; }; done; say "quit after $((SECONDS - t)) s"; }

curl -sSL -o "$W/a.zip" https://github.com/Du7chManiac/PanzerFest-updates/raw/main/PanzerFest-macOS.zip
mkdir -p ~/Downloads; rm -rf ~/Downloads/PanzerFest.app; ditto -xk "$W/a.zip" ~/Downloads; A=~/Downloads/PanzerFest.app
[ -n "$UPDATE_DIR" ] && { (cd "$UPDATE_DIR" && exec python3 -m http.server 8917 >/dev/null 2>&1) & ARGS=--update-url=http://127.0.0.1:8917; sleep 1; }
SIZE=$(i size | head -1); say "$(sw_vers -productVersion), screen $SIZE"

case $1 in
gate)     # What a player meets with a downloaded app, and an update of an app that still carries the download mark.
  i modes
  xattr -w com.apple.quarantine "0081;$(printf %x "$(date +%s)");Safari;$(uuidgen)" "$A"
  open "$A"; sleep 6; shot 01-first-open; say "pids: $(pids)"
  i key 36; sleep 1; pkill -x PanzerFest; pkill -x CoreServicesUIAgent
  xattr -w com.apple.quarantine "00c1;$(printf %x "$(date +%s)");Safari;$(uuidgen)" "$A"
  open "$A"; sleep 5; shot 02-allowed; ps -axo pid,args | grep '[P]anzerFest.app'
  restart; ps -axo pid,args | grep '[P]anzerFest.app'; up 03-updated 60; quit
  cat "$U/update/state.json"; echo;;
play)
  start; (sleep 1; sample PanzerFest 15 -file "$O/sample-start.txt" >/dev/null 2>&1) & film start 30; restart; up 01-updated 60; sleep 2; quit
  say "second start"; start; film again 20; up 02-again 40; sleep 3
  press -215 293; sleep 2; shot 03-settings; i key 53; sleep 1; shot 04-settings-closed
  i key 36; (sample PanzerFest 15 -file "$O/sample-battle.txt" >/dev/null 2>&1) & film battle 15; deploy 05-deploy
  press -194 -59; sleep 3; shot 06-battle
  i move $(at 900 200); i key 13 3000; shot 07-drive; i click $(at 900 200); sleep 0.25; shot 08-fire
  i move $(at 640 0); sleep 2; shot 08b-aim-at-top; i move $(at 900 200)
  i key 20; sleep 1; shot 09-shell-3; i pan 20; sleep 1; shot 10-pan-up; i pan -40; sleep 1; shot 11-pan-down
  (i key 48 1500) & sleep 0.8; shot 12-scores; wait $!
  osascript -e 'tell application "Finder" to activate'; sleep 4; shot 13-finder; i move 300 300; sleep 1; shot 14-finder-mouse
  osascript -e 'tell application "PanzerFest" to activate'; sleep 4; shot 15-back
  i key 53; sleep 1; shot 16-pause; i key 53; sleep 1; shot 17-resumed
  i key 53; sleep 1; shot 18-pause; quit
  say "winter"; start; up 20-menu 40; sleep 3; press 600 -192; sleep 1; shot 21-hungary; i key 36; deploy 22-deploy; press -194 -59; sleep 4; shot 23-winter; i key 13 4000; shot 24-winter-drive; quit;;
battle)   # A whole battle without touching anything: memory, crashes and the result screen
  start; restart; up 01-updated 60; sleep 3; i key 36; sleep 2; deploy 02-deploy; press -194 -59; sleep 3; shot 03-battle
  for m in $(seq 1 50); do sleep 30; say "$(ps -axo pid,pcpu,rss,comm | grep '[P]anzerFest' | awk '{print $1, $2 "%", int($3/1024) " MB"}')"; [ -z "$(pids)" ] && { say "FAIL gone"; break; }; press -194 -59; [ $((m % 4)) = 0 ] && shot "b-$(printf %02d "$m")"; grep -q '"battles":1' "$U/settings.json" && { sleep 6; shot result; break; }; done
  quit;;
esac
echo; ls "$U" "$U/update"; for f in "$U"/logs/*; do cp "$f" "$O"; echo "== $(basename "$f")"; grep -v 'Project FPS' "$f"; grep -o 'Project FPS: [0-9]*' "$f" | awk '{print $3}' | xargs; done
cp ~/Library/Logs/DiagnosticReports/PanzerFest* "$O" 2>/dev/null && say "FAIL it crashed"; true
