# P23 straight routes verification

Re-pin record for the route straightening on branch `p23-straight-routes` (code at `2a94c49a`). Package state lives in [STATUS](../STATUS.md); the determinism rules in [determinism rules](determinism-rules.md); the earlier re-pin format in [flatter worst ticks verification](flatter-worst-ticks-verification.md).

## What changed

`_assign_route` in `game/scripts/simulation/simulation.gd` now straightens each A* route (`route_straightener.gd`), so a unit follows long straight segments instead of grid lines (mean segment about 1 cell before, about 6.8 cells after on the 2v2 match). The only simulation change; every moved value below moved because routes straightened. The view-rows test samples the hordes scene at tick 1100 instead of 1500.

Decided at build (the one page leaves both open): non-strict at exactly the radius, so a segment whose gap to a blocked cell equals `r` passes (`_gap_squared < r²`, no test pins the boundary); no segment-length cap. Cost on a 256 by 256 open map, cross-map route of 456 grid waypoints, dev machine, host under load: 1.1 ms (infantry) to 1.6 ms (tank) per route, about 30 times the A* search; the budget is still charged the A* count. Hardening replaced the per-cell `is_walkable(Vector2)` with an integer `is_cell_open` (output-identical, 15-30 % faster). The rest was the bisect phase's full-length probes on open ground and short failing probes beside walls; hardening added the output-identical `rect_open` area filter and `clearance_squared` end-point check (see Benchmark status). A cheaper search changes which waypoint is kept and is not done.

## Owner rulings

- VR2 `vr2_states` hordes sample tick 1500 -> 1100 (user, 2026-11-28).
- 2v2 team match (TT1) winner 2 @28061 -> 1 @27109 accepted (user, 2026-11-28).
- 3v3 team match winner 2 @40182 -> 1 @29150 accepted (user, 2026-11-28), without a separate diagnosis; the 2v2 diagnosis's mechanism (earlier openings, then a snowball) is assumed, not tested.

## Pinned values

| Pin | File | Old | New |
|---|---|---|---|
| `FINAL_DIGEST` (TB3) | `game/tests/test_team_match.gd` | `c9bdc710874637a5` | `93dd98337780f9e4` |
| `TEAM_CORE_SERIES` (TB4) | `game/tests/test_team_match.gd` | `1689024008192241881` | `8147557950903801954` |
| `DUO_TERMINAL_TICK` / `DUO_WINNER` (TT1) | `game/tests/test_team_match.gd` | `28061` / `2` | `27109` / `1` |
| `DUO_CORE_SERIES` (TT1) | `game/tests/test_team_match.gd` | `1493862968646511655` | `2123563044326788629` |
| `TERMINAL_TICK` / `WINNER` (S1) | `game/tests/test_skirmish_match.gd` | `9765` / `1` | `8964` / `1` |
| `S1_CORE_SERIES` | `game/tests/test_skirmish_match.gd` | `8946823222927603917` | `4584527326384753183` |
| `CHINA_TERMINAL_TICK` / `CHINA_WINNER` (Cs1) | `game/tests/test_skirmish_match.gd` | `29122` / `1` | `15908` / `1` |
| `FRC_TERMINAL_TICK` / `FRC_WINNER` (Fm1) | `game/tests/test_skirmish_match.gd` | `28171` / `2` | `26904` / `2` |
| `PINNED` (H1) | `game/tests/test_state_hash.gd` | `8248d9c74bdd4dfb` | `42c086ed4bdd4dfb` |
| `EXPECTED_DIGEST` (VR1) | `game/tests/test_view_rows.gd` | `0f6f0648eca07d66c16ddcf173c5dd075e978d4fd5c56ecea7209147c18e1370` | `3b1467020997b06903ac30c6aeef48ed627277ccc1a2cc3844c6913cac2ca871` |
| `HUD_TEXTS` (HUD1) | `game/tests/test_skirmish_scene.gd` | `Rifleman · 146 / 180`, helicopter 2 `TO PILE` | `Rifleman · 142 / 180`, helicopter 2 `LOADING` |
| C11 heading | `game/tests/test_simulation.gd` | `[-0.7071067690849304, -0.7071067690849304]` | `[0.70689582824707031, 0.70731765031814575]` (float32 heading, full float64 digits; position, `move_after`, `repath_tick`, `rng` unchanged) |
| netplay terminal tick | `tools/run_netplay.sh` | `9746` | `9904` |
| `TEAM_PIN` (tick 6000) | `tools/run_netplay.sh` | `3f515e4b795fc678` | `255bc28909643658` |
| team match line | `tools/run_team_match.sh` | `won tick=40182 winner=2 units_peak=314` | `won tick=29150 winner=1 units_peak=298` |

Not moved: `SS6_PINNED`, `IC1_ROWS`, `IC2_ROWS`; VR2's checks are unchanged once its sample tick moved (battle ends by about tick 1400 now). The S1 core series is the value over the new length (`TERMINAL_TICK + 1` ticks), not the one measured over the old length in the diagnosis run.

## Winners

| Match | Old | New | Status |
|---|---|---|---|
| S1 skirmish | 1 @9765 | 1 @8964 | kept (window 7000-17999) |
| Cs1 China | 1 @29122 | 1 @15908 | kept (cap 45000) |
| Fm1 FRC | 2 @28171 | 2 @26904 | kept (cap 50000) |
| TT1 2v2 | 2 @28061 | 1 @27109 | flipped, owner-accepted |
| 3v3 `run_team_match.sh` | 2 @40182 | 1 @29150 | flipped, owner-accepted |
| netplay match, rematch, lobby | 1 @9746 | 1 @9904 | kept |

The 2v2 flip: all four opening builders get straighter routes from tick 464, every seat's third to fifth building and first infantry come 100-200 ticks earlier, and one fight near tick 10000-12000 decides a match that was even in the midgame.

## Inline against worker

`sh tools/run_tests.sh` and `WARGRID_SIM_THREAD=1 sh tools/run_tests.sh` both pass with the new pins: inline `CASES 1853 CHECKS 165907 FAILURES 0`, worker `CASES 1853 CHECKS 165900 FAILURES 0`. The check counts differ by wall-clock-driven scene checks (inline varies run to run too). Before the re-pin the 13 red lines were byte-identical in both modes.

## Checks (tree: branch tip `2a94c49a` plus the re-pin edits)

`run_tests.sh` and the worker run exit 0 with `TESTS PASSED`; `run_team_match.sh` exit 0 (`TEAM MATCH won tick=29150 winner=1 units_peak=298`, `TEAM PATHS PASS capped_ticks=1462 max_cells=594 ceiling=804`); `run_netplay.sh` match, team, rematch and lobby `NETPLAY PASSED`; `run_checks.sh` exit 0.

## Benchmark status

The hordes300 p99 pair gate against `2cd94feb` is exceeded: median ratio 1.0664 against the 1.025 limit. A zero-cost straightener still leaves 1.044-1.053, so the excess is behaviour (straighter routes change the crowd's movement), not the straightener's cost. Recorded as exceeded, nothing loosened (user, 2026-11-28). **Ruling (user, 2026-11-29), after the owner's match:** P23 ships with the hordes300 p99 pair gate exceeded; lever 4 (re-plan on the unit's own repath slot) is not run. Hardening rerun 2026-11-29 against `419b6ec4`: median 1.0799 (ratios 1.1718 / 1.0799 / 1.0307, load 1.6-1.9), limit unchanged.

Movement benchmark (`run_movement.gd`, hardening, interleaved with `419b6ec4`, host under load 3.6-5.9): open p95 0.85-0.93 -> 1.58 ms, p99 0.97-1.04 -> 2.04-2.07; dense p99 1.0 -> 2.1; p50 unchanged, so the cost sits on the path-queue drain ticks. Budget not exceeded. A last-waypoint probe after the doubling cut open p95 to 1.02 but moved TB3, TB4, TT1, Fm1 (winner 2 -> 1) and the S1 core series, so it was reverted. Merge held for a cheaper straightener (user, 2026-11-29). Scratch research (private `p23-movement-cost-report.md`) measured, four interleaved rounds, ms, main `419b6ec4` / branch `f450f8df` / with the area filter and end-point check: open p95 0.81-0.82 / 1.50-1.51 / 0.82-0.84, open p99 0.89-0.90 / 1.90-1.91 / 1.11-1.12, dense p99 0.92-0.96 / 2.04-2.06 / 1.55-1.58, Ashfall (headless scratch runner) p99 0.97-0.98 / 1.74-1.80 / 1.33-1.34; an equivalence harness found 0 mismatches against the unfiltered test, and the suite moved no pin. Caps, a greedy pass and end-first probing all moved match-trace pins without making dense cheaper. Dense p99 at about 1.56 ms counts as done for P23 (user, 2026-11-29). Tests: NI1 now also compares `clearance_squared` and `rect_open` after incremental changes, NI5 checks `rect_open` across 64-cell words, SR8 compares `straighten` with a plain capsule scan on random 63/64/65-wide maps at four radii (red for a wrong clearance centre and for a narrowed row scan). Package-gate benchmark row 2026-11-29 (`PERF_REF=HEAD`, load 1.4-1.6): movement open p95 / p99 0.812 / 1.106, dense 0.804 / 1.524; `BUDGET EXCEEDED open hordes300` as on main. Rendered rerun 2026-11-29 (`movement_benchmark.tscn`, 1280x720, vsync off), back to back with the merge-base `419b6ec4` on the same host: both `RENDERED BENCHMARK PASSED 4`; frame interval p95 main / branch ms: open 0.511 / 0.318, dense 0.694 / 0.528, ashfall 2.296 / 2.452 (guard 3.3), horde 0.373 / 1.206, team2v2 2.300 / 2.149; tick p95 within 0.12 ms on every layout. An earlier single branch run failed the Ashfall guard (8.8 ms, dense tick p50 4.65); the A/B did not reproduce it and the cause is not known.
