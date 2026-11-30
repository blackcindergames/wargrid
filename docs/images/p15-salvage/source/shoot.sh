#!/bin/sh
# Shoots the P15 salvage round's pictures: headless Firefox on salvage.html, then lossless WebP into docs/images/p15-salvage/.
# Usage: [SCALE=1|2] [EXTRA='&zoom=0.5'] sh shoot.sh [state ...]   (needs `python3 docs/images/map-art/source/server.py` running)
set -eu
src=$(cd "$(dirname "$0")" && pwd)
scale=${SCALE:-1}
extra=${EXTRA:-}
ff=/Applications/Firefox.app/Contents/MacOS/firefox
cwebp=$(command -v cwebp || echo /opt/homebrew/bin/cwebp)
url=http://127.0.0.1:8769/docs/images/p15-salvage/source/salvage.html
names=${*:-crate-today crate-a crate-b crate-c tier-today tier-a tier-b}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for n in $names; do
  png="$tmp/$n.png"
  rm -rf "$tmp/profile"
  mkdir -p "$tmp/profile"
  "$ff" --headless --no-remote --profile "$tmp/profile" --window-size="$((1280 * scale)),$((720 * scale))" \
    --screenshot "$png" "$url#pic=$n&scale=$scale$extra" >/dev/null 2>&1 &
  pid=$!
  i=0
  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 60 ]; do sleep 1; i=$((i + 1)); done
  if kill -0 "$pid" 2>/dev/null; then kill "$pid"; echo "firefox hung on $n" >&2; exit 1; fi
  [ -s "$png" ] || { echo "no screenshot for $n" >&2; exit 1; }
  "$cwebp" -quiet -lossless -z 9 -exact "$png" -o "$src/../$n.webp"
done
