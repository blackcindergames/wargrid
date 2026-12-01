#!/bin/sh
# Shoots the P15 laser round's pictures: headless Firefox on laser.html, then lossless WebP into docs/images/p15-laser/.
# Usage: [SCALE=1|2] sh shoot.sh   (needs `python3 docs/images/map-art/source/server.py` running)
set -eu
src=$(cd "$(dirname "$0")" && pwd)
scale=${SCALE:-2}
ff=/Applications/Firefox.app/Contents/MacOS/firefox
cwebp=$(command -v cwebp || echo /opt/homebrew/bin/cwebp)
url=http://127.0.0.1:8769/docs/images/p15-laser/source/laser.html
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
shots="beam-today:pic=beam-today beam-a:pic=beam-a beam-b:pic=beam-b beam-c:pic=beam-c
beam-today-far:pic=beam-today&zoom=0.63 beam-a-far:pic=beam-a&zoom=0.63 beam-b-far:pic=beam-b&zoom=0.63 beam-c-far:pic=beam-c&zoom=0.63
beam-a-far-keep:pic=beam-a&zoom=0.63&far=keep beam-a-neon:pic=beam-a&teal=neon
beam-d:pic=beam-d beam-d-far:pic=beam-d&zoom=0.63 beam-d-far-neon:pic=beam-d&zoom=0.63&teal=neon
beam-d-flash2:pic=beam-d&flash=2 beam-d-flash3:pic=beam-d&flash=3 beam-d-flash4:pic=beam-d&flash=4 beam-d-flash5:pic=beam-d&flash=5"
for shot in $shots; do
  out=${shot%%:*}
  png="$tmp/$out.png"
  rm -rf "$tmp/profile"
  mkdir -p "$tmp/profile"
  "$ff" --headless --no-remote --profile "$tmp/profile" --window-size="$((1280 * scale)),$((720 * scale))" \
    --screenshot "$png" "$url#${shot#*:}&scale=$scale" >/dev/null 2>&1 &
  pid=$!
  i=0
  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 60 ]; do sleep 1; i=$((i + 1)); done
  if kill -0 "$pid" 2>/dev/null; then kill "$pid"; echo "firefox hung on $out" >&2; exit 1; fi
  [ -s "$png" ] || { echo "no screenshot for $out" >&2; exit 1; }
  "$cwebp" -quiet -lossless -z 9 -exact "$png" -o "$src/../$out.webp"
done
