#!/bin/sh
# usage: sh tools/check_godot.sh ENGINE: fails unless ENGINE is the Godot version CI pins, so no run mixes engines.
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
pin=$(sed -n 's/^  GODOT_VERSION: *//p' "$repo_root/.github/workflows/ci.yml" | tr '-' '.')
[ -n "$pin" ] || { echo "check_godot: no GODOT_VERSION in ci.yml"; exit 1; }
got=$("$1" --version 2>/dev/null) || { echo "check_godot: cannot run $1"; exit 1; }
case $got in "$pin".*) exit 0 ;; esac
echo "WRONG GODOT: $1 is $got, the repository pins $pin (set GODOT_BIN or install it, docs/development.md)"
exit 1
