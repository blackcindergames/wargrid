#!/bin/sh
# usage: sh tools/check_godot.sh ENGINE: fails unless ENGINE is the official build of the Godot version CI pins, so no run mixes engines.
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
pin=$(sed -n 's/^  GODOT_VERSION: *//p' "$repo_root/.github/workflows/ci.yml" | tr '-' '.')
[ -n "$pin" ] || { echo "check_godot: no GODOT_VERSION in ci.yml"; exit 1; }
got=$("$1" --version 2>/dev/null) || { echo "check_godot: cannot run $1"; exit 1; }
case $got in "$pin".official.*) exit 0 ;; esac
# An engine comparison names the exact build it runs, so a stale override cannot admit another one.
if [ -n "${WARGRID_GODOT_OVERRIDE:-}" ] && [ "$got" = "$WARGRID_GODOT_OVERRIDE" ]; then
	echo "check_godot: WARNING $1 is $got, not the pinned $pin (WARGRID_GODOT_OVERRIDE)" >&2
	exit 0
fi
echo "WRONG GODOT: $1 is $got, the repository pins the official $pin (set GODOT_BIN or install it, docs/development.md)"
exit 1
