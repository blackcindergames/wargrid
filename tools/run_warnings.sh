#!/bin/sh
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
log_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$log_dir"' EXIT HUP INT TERM
export LOG_DIR="$log_dir" GODOT_ENGINE="${GODOT_BIN:-godot}"
sh "$repo_root/tools/check_godot.sh" "$GODOT_ENGINE" || exit 1
cd "$repo_root" || exit 1
# --check-only resolves class_name only through the import's class cache.
if [ ! -f game/.godot/global_script_class_cache.cfg ]; then
	"$GODOT_ENGINE" --headless --path game --import >"$log_dir/import.log" 2>&1 || { cat "$log_dir/import.log"; exit 1; }
fi
count=$(git ls-files -co --exclude-standard 'game/*.gd' | wc -l | tr -d ' ')
[ "$count" -gt 0 ] || { echo "no .gd files found" >&2; exit 1; }
# shellcheck disable=SC2016 # the sh -c body expands its own variables
git ls-files -co --exclude-standard 'game/*.gd' | xargs -n1 -P4 sh -c '
	out="$LOG_DIR/$(echo "$1" | tr / _).log"
	"$GODOT_ENGINE" --headless --path game --check-only --verbose --script "res://${1#game/}" >"$out" 2>&1 || { cat "$out"; exit 255; }
' _ || exit 1
if cat "$log_dir"/*.log | grep -E -A1 'ERROR:'; then exit 1; fi
echo "WARNINGS CHECKED $count FILES"
