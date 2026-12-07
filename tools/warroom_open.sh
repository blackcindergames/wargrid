#!/bin/sh
# Rounds are often answered on a server started from a branch worktree, so its picks file holds the answers.
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
cd "$repo_root/warroom" || exit 1
git worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r tree; do
	[ -f "$tree/warroom/picks.json" ] || continue
	echo "== $tree"
	WARROOM_PICKS="$tree/warroom/picks.json" WARROOM_ROUNDS="$tree/warroom/rounds" go run . open || exit 1
done
