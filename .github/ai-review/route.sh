#!/usr/bin/env bash
# Picks the review model: Opus by default, Fable on the ai-review-deep label or a clear simulation risk,
# skip for docs/assets-only PRs.
# stdin: one TSV line per file: additions+deletions, filename, previous_filename (may be empty).
# args: REQUEST (auto, label or deep), EXPECTED_FILES (the PR's changed_files count),
#       SIM_DIFF (file with the PR's diff of game/scripts/simulation/*.gd, without rename detection).
# stdout: model=... (or model=skip) and reason=... lines for $GITHUB_OUTPUT.
set -euo pipefail

request=$1
expected=$2
sim_diff=$3
standard=claude-opus-5-5
deep=claude-fable-5-2
size_limit=500
sim_limit=100
# Wall clock, unseeded randomness or threads in the simulation desync lockstep peers (docs/reference/determinism-rules.md).
hazard='^\+.*(\b(Time|OS|Engine)\.|\b(randi|randf|randi_range|randf_range|randfn|randomize)\(|\bRandomNumberGenerator\b|\b(Thread|Mutex|Semaphore|WorkerThreadPool)\b)'

reasons=""
reviewable=0
count=0
lines=0
while IFS=$'\t' read -r changes file previous; do
  count=$((count + 1))
  for path in "$file" ${previous:+"$previous"}; do
    case $path in
      game/scripts/simulation/*) reasons+="simulation: $path; " ;;
      game/scripts/net/* | relay/* | protocol/*) reasons+="netplay: $path; " ;;
      .github/workflows/* | .github/ai-review/*) reasons+="CI: $path; " ;;
    esac
  done
  for path in "$file" ${previous:+"$previous"}; do
    case $path in
      .github/ai-review/*) reviewable=$((reviewable + 1)) ;;
      *.md | docs/* | warroom/rounds/* | *.png | *.webp | *.jpg | *.svg | *.ogg | *.wav | *.import | LICENSE*) ;;
      *) reviewable=$((reviewable + 1)) ;;
    esac
  done
  case $file in
    go.sum | protocol/vectors/* | *.png | *.webp | *.jpg | *.svg | *.ogg | *.wav | *.import | *.uid) ;;
    *) lines=$((lines + changes)) ;;
  esac
done

if [[ $request == auto && $reviewable == 0 && $count == "$expected" ]]; then
  echo "model=skip"
  echo "reason=docs or assets only ($count files)"
  exit 0
fi
if ((lines >= size_limit)); then reasons+="$lines changed lines; "; fi
if ((count != expected)); then reasons+="file list incomplete ($count of $expected); "; fi

hazards=$(grep -cE "$hazard" "$sim_diff" || true)
# From the diff, not the file list, so a script moved out of simulation/ still counts.
sim_lines=$(grep -cE '^[+-]' "$sim_diff" || true)
sim_lines=$((sim_lines - $(grep -cE '^(\+\+\+|---) ' "$sim_diff" || true)))
auto_deep=""
if ((sim_lines >= sim_limit)); then auto_deep+="$sim_lines changed simulation lines; "; fi
if ((hazards > 0)); then auto_deep+="$hazards added simulation lines use wall clock, engine randomness or threads; "; fi

if [[ $request == deep ]]; then
  echo "model=$deep"
  echo "reason=ai-review-deep label" | cut -c1-300
elif [[ -n $auto_deep ]]; then
  echo "model=$deep"
  echo "reason=${auto_deep%; }" | cut -c1-300
elif [[ -n $reasons ]]; then
  echo "model=$standard"
  echo "reason=Fable-worthy, add ai-review-deep for a deeper review: ${reasons%; }" | cut -c1-300
else
  echo "model=$standard"
  echo "reason=routine change ($lines lines, $count files)"
fi
