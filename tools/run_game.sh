#!/bin/sh
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
# Shown in the playtest helper's build id; a failing git writes nothing. Rewritten on each launch, so exec keeps Godot the signalled process.
if commit=$(git -C "$repo_root" rev-parse --short HEAD 2>/dev/null); then
	[ -z "$(git -C "$repo_root" status --porcelain)" ] || commit=$commit-dirty
	# Written whole, so a second window launched at the same moment never reads half a build id.
	printf '%s\n' "$commit" > "$repo_root/game/build_commit.txt.tmp" && mv "$repo_root/game/build_commit.txt.tmp" "$repo_root/game/build_commit.txt"
fi
# A new worktree has no licensed sounds (gitignored), and every cue would fall back to its placeholder.
licensed_src="${WARGRID_LICENSED_AUDIO:-$HOME/projects/wargrid-private/audio}"
if [ ! -s "$repo_root/game/audio/licensed/sfx/impact.wav" ] && [ -d "$licensed_src" ]; then
	mkdir -p "$repo_root/game/audio/licensed" && cp -R "$licensed_src/." "$repo_root/game/audio/licensed/" && echo "run_game: copied licensed audio from $licensed_src" >&2
fi
[ -s "$repo_root/game/audio/licensed/sfx/impact.wav" ] || echo "run_game: no licensed audio; placeholder sounds will play" >&2
[ "$#" -eq 0 ] && set -- res://scenes/launcher.tscn
engine=$(command -v "${GODOT_BIN:-godot}") || { echo "run_game: no ${GODOT_BIN:-godot}"; exit 1; }
sh "$repo_root/tools/check_godot.sh" "$engine" || exit 1
# Started through a symlink outside its .app, macOS Godot draws about a third of the frames (2026-12-12).
exec "$(realpath "$engine")" --path "$repo_root/game" "$@"
