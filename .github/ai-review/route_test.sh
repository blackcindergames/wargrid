#!/usr/bin/env bash
set -euo pipefail
route="$(dirname "$0")/route.sh"
fail=0
diff=$(mktemp)
trap 'rm -f "$diff"' EXIT

route_output() {
  printf '%b' "$3" > "$diff"
  printf '%b' "$2" | "$route" "$1" "${4:-1}" "$diff"
}

check() {
  local name=$1 label=$2 expected=$3 want=$4 input=$5 sim_diff=${6:-}
  local got
  got=$(route_output "$label" "$input" "$sim_diff" "$expected" | sed -n 's/^model=//p')
  if [[ $got != "$want" ]]; then
    echo "FAIL $name: got $got, want $want"
    fail=1
  fi
}

check_reason() {
  local name=$1 want=$2 input=$3 expected=$4
  if ! route_output auto "$input" "" "$expected" | grep -q "^reason=.*$want"; then
    echo "FAIL $name: reason lacks '$want'"
    fail=1
  fi
}

opus=claude-opus-5-5
fable=claude-fable-5-2
check "routine presentation file" auto 1 $opus '40\tgame/scripts/presentation/hud.gd\t\n'
check "small simulation change" auto 1 $opus '3\tgame/scripts/simulation/combat.gd\t\n'
check "relay" auto 1 $opus '3\trelay/main.go\t\n'
check "workflow" auto 1 $opus '1\t.github/workflows/ci.yml\t\n'
check "size threshold" auto 2 $opus '300\tgame/scripts/a.gd\t\n200\ttools/b.py\t\n'
check "assets excluded from size" auto 2 $opus '900\tprotocol/vectors/x.json\t\n400\tgame/art/x.png\t\n'
check "review prompt is not docs" auto 1 $opus '3\t.github/ai-review/prompt.md\t\n'
check "docs only skipped" auto 3 skip '5\tREADME.md\t\n9\tdocs/STATUS.md\t\n2\twarroom/rounds/x.yaml\t\n'
check "images and sound skipped" auto 2 skip '0\tdocs/images/x.webp\t\n0\tgame/audio/x.ogg\t\n'
check "warroom code reviewed" auto 1 $opus '5\twarroom/internal/web/x.go\t\n'
check "docs only, label forces review" label 1 $opus '5\tREADME.md\t\n'
check "incomplete list never skips" auto 3 $opus '5\tREADME.md\t\n'
check "code renamed into docs" auto 1 $opus '0\tdocs/combat.gd\tgame/scripts/simulation/combat.gd\n'
check "big simulation change" auto 1 $fable '100\tgame/scripts/simulation/combat.gd\t\n' "$(printf '%.0s+\tvar x := 1\n' $(seq 100))"
check "wall clock in simulation" auto 1 $fable '2\tgame/scripts/simulation/combat.gd\t\n' '+\tvar t := Time.get_ticks_msec()\n'
check "engine rand in simulation" auto 1 $fable '2\tgame/scripts/simulation/combat.gd\t\n' '+\tvar r := randi() % 4\n'
check "rng object in simulation" auto 1 $fable '2\tgame/scripts/simulation/combat.gd\t\n' '+\tvar rng := RandomNumberGenerator.new()\n'
check "thread in simulation" auto 1 $fable '2\tgame/scripts/simulation/combat.gd\t\n' '+\tvar t := Thread.new()\n'
check "own xorshift is fine" auto 1 $opus '2\tgame/scripts/simulation/combat.gd\t\n' '+\tvar r := next_random()\n'
check "removed hazard is fine" auto 1 $opus '2\tgame/scripts/simulation/combat.gd\t\n' '-\tvar r := randi() % 4\n'
check_reason "size warning" "500 changed lines" '300\tgame/scripts/a.gd\t\n200\ttools/b.py\t\n' 2
check_reason "netplay is Fable-worthy" "netplay: protocol/conformance/run.py" '3\tprotocol/conformance/run.py\t\n' 1
move_out=$(printf '%.0s-\tvar x := 1\n' $(seq 100))
check "script moved out of simulation" auto 1 $fable '0\tgame/scripts/match/combat.gd\tgame/scripts/simulation/combat.gd\n' "--- a/game/scripts/simulation/combat.gd\n+++ /dev/null\n$move_out"
check "deep label" deep 1 $fable '1\tREADME.md\t\n'

[[ $fail == 0 ]] && echo "route_test: ok"
exit $fail
