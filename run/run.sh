#!/usr/bin/env bash
# usage: ./run.sh <file.asm> ['[[ms,keycode],...]'] [virtual-time-budget-ms]
#        ./run.sh --live <file.asm>     open in your browser, no demo keys, play it
# keycodes: 13 enter (start)  112 p (autopilot)  119/97/115/100 wasd
set -euo pipefail
cd "$(dirname "$0")"

if [ "${1:-}" = "--live" ]; then
  asm=${2:?usage: ./run.sh --live <file.asm>}
  name=$(basename "$asm" .asm)
  python3 build.py "$asm" "page_$name.html" '[]' >/dev/null
  xdg-open "$PWD/page_$name.html"
  exit 0
fi

asm=${1:?usage: ./run.sh <file.asm> ['[[ms,key],...]'] [budget]}
keys=${2:-'[[1600,13],[2600,112]]'}
budget=${3:-400000}
name=$(basename "$asm" .asm)

python3 build.py "$asm" "page_$name.html" "$keys" >/dev/null
google-chrome --headless --no-sandbox --disable-gpu --hide-scrollbars \
  --window-size=560,760 --virtual-time-budget="$budget" \
  --screenshot="shot_$name.png" "file://$PWD/page_$name.html" 2>&1 | grep -v mime || true
echo "$PWD/shot_$name.png"
