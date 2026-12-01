#!/bin/sh
# Shoots the P15 Sapper round's pictures: headless Firefox on sapper.html, then lossless WebP into docs/images/p15-sapper/.
# Usage: [SCALE=1|2] sh shoot.sh   (needs `python3 docs/images/map-art/source/server.py` running)
set -eu
src=$(cd "$(dirname "$0")" && pwd)
scale=${SCALE:-2}
ff=/Applications/Firefox.app/Contents/MacOS/firefox
cwebp=$(command -v cwebp || echo /opt/homebrew/bin/cwebp)
url=http://127.0.0.1:8769/docs/images/p15-sapper/source/sapper.html
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
shots="sapper-a:pic=sapper-a sapper-b:pic=sapper-b sapper-c:pic=sapper-c sapper-d:pic=sapper-d
sapper-a-z2:pic=sapper-a&zoom=2 sapper-b-z2:pic=sapper-b&zoom=2 sapper-c-z2:pic=sapper-c&zoom=2 sapper-d-z2:pic=sapper-d&zoom=2
sapper-a-far:pic=sapper-a&zoom=0.5 sapper-b-far:pic=sapper-b&zoom=0.5 sapper-c-far:pic=sapper-c&zoom=0.5 sapper-d-far:pic=sapper-d&zoom=0.5
sapper-b-a4:pic=sapper-b&a4=on sapper-c-a4:pic=sapper-c&a4=on"
for shot in $shots; do
  out=${shot%%:*}
  png="$tmp/$out.png"
  rm -rf "$tmp/profile"
  mkdir -p "$tmp/profile"
  "$ff" --headless --no-remote --profile "$tmp/profile" --window-size="$((940 * scale)),$((720 * scale))" \
    --screenshot "$png" "$url#${shot#*:}&scale=$scale" >/dev/null 2>&1 &
  pid=$!
  i=0
  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 60 ]; do sleep 1; i=$((i + 1)); done
  if kill -0 "$pid" 2>/dev/null; then kill "$pid"; echo "firefox hung on $out" >&2; exit 1; fi
  [ -s "$png" ] || { echo "no screenshot for $out" >&2; exit 1; }
  "$cwebp" -quiet -lossless -z 9 -exact "$png" -o "$src/../$out.webp"
done
