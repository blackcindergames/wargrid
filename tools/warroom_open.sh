#!/bin/sh
# Rounds are often answered on a server started from a branch worktree, so its picks file holds the answers.
# With round ids as arguments it prints their raw picks instead, so briefs quote the owner's pick and note, not a summary.
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
cd "$repo_root/warroom" || exit 1
git worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r tree; do
	[ -f "$tree/warroom/picks.json" ] || continue
	echo "== $tree"
	if [ $# -gt 0 ]; then
		for round in "$@"; do
			jq -r --arg r "$round:" 'to_entries[] | select(.key | startswith($r))
				| [.key, (.value.pick // "-"), (.value.name // ""), (.value.note // ""), (.value.value // {} | tojson)] | @tsv' \
				"$tree/warroom/picks.json" || exit 1
		done
	else
		WARROOM_PICKS="$tree/warroom/picks.json" WARROOM_ROUNDS="$tree/warroom/rounds" go run . open || exit 1
	fi
done
