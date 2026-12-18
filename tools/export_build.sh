#!/bin/sh
[ "$#" -eq 2 ] || { echo "usage: sh tools/export_build.sh PRESET OUT_PATH" >&2; exit 2; }
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
# Godot resolves a relative export path against game/, not the caller's directory.
case "$2" in /*) out=$2 ;; *) out=$(pwd)/$2 ;; esac
# Without the gitignored pack a build silently falls back to the old synth sounds (F65); CI and trace compares opt out.
[ -n "$WARGRID_SYNTH_AUDIO" ] || [ -s "$repo_root/game/audio/licensed/sfx/impact.wav" ] || {
	echo "export_build: game/audio/licensed/ is missing; copy ~/projects/wargrid-private/audio/ there, or set WARGRID_SYNTH_AUDIO=1 for a build without it" >&2; exit 1; }
mkdir -p "$(dirname -- "$out")" || exit 1
# Shown in the playtest helper's build id; a failing git writes nothing. Removed on exit so a later direct launch shows no stale commit.
trap 'rm -f "$repo_root/game/build_commit.txt" "$repo_root/game/rules_fingerprint.txt"' EXIT HUP INT TERM
if commit=$(git -C "$repo_root" rev-parse --short HEAD 2>/dev/null); then
	[ -z "$(git -C "$repo_root" status --porcelain)" ] || commit=$commit-dirty
	printf '%s\n' "$commit" > "$repo_root/game/build_commit.txt"
fi
sh "$repo_root/tools/check_godot.sh" "${GODOT_BIN:-godot}" || exit 1
"${GODOT_BIN:-godot}" --headless --path "$repo_root/game" --script res://scripts/net/fingerprint.gd || exit 1
[ -s "$repo_root/game/rules_fingerprint.txt" ] || exit 1
"${GODOT_BIN:-godot}" --headless --path "$repo_root/game" --export-release "$1" "$out" || exit 1
[ -e "$out" ] || { echo "export produced no file: $out" >&2; exit 1; }
