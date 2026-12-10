# Unit avoidance spike: evidence note (2026-11-09)

Restored on 2026-12-10 from the local tag `archive/spike-avoidance`, which is not on the remote (owner decision of 2026-12-10, Q11 in the [consolidation plan](../audits/knowledge-portability/consolidation-plan.md#owner-decisions)). A record, not a design: paths into code, logs and screenshots name the spike branch or its working directories, which a clone does not have; the conclusions are in [experiments](experiments.md).

Status: **MEASURED, EVIDENCE ONLY. No design decision, nothing merged, nothing on main.** Branch `spike-avoidance`, base main `07c3ab6`. The spec is the research prompt `unit-avoidance-research-prompt.txt` (private) ("Output" paragraph); the user's answers are in [design answers](design-answers-2026-11-08.md#unit-avoidance-scope) ([behaviour](design-answers-2026-11-08.md#unit-avoidance-behaviour), [spike](design-answers-2026-11-08.md#avoidance-spike-night-of-2026-11-08)); the milestone entry is in the [blueprint](../blueprint.md) (§7, "Unit avoidance milestone"). The prototypes are not production code and are not meant to be merged. **Round 2 is appended below** (heading "Round 2 (2026-11-10)"); this part is round 1 and keeps its original numbers.

Neither approach meets the user's cost cap (about +0.5 ms p95 on the 300-unit benchmark) cleanly, and neither completes the packed 300-unit moves the way main does. Details, and what each would need, below.

## Where everything lives

Numbers in this note come only from the raw results and logs of the night, which are **outside the repo** (user rule: nothing from the night goes into the repo). `AW`, `AW2`, `AW3` and `AW4` name the per-round working directories of raw logs, scripts and screenshots cited below; they were never in the repo (they are in the owner's night work folder, private), so a path under one of them cannot be followed from a clone.

| What | Path |
|---|---|
| Experiment plan | `AW/plan.md` |
| Per-experiment results | `AW/results/E0.txt` (main baseline), `E1.txt` (A), `E2.txt` (B), `E3.txt` (harness), `E4.txt` (browser), `E5.txt` (screenshots) |
| Raw logs | `AW/logs/E0` to `E5` |
| Determinism traces | `AW/traces/` |
| Measured tree copies | `AW/trees/main`, `AW/trees/yield`, `AW/trees/reserve` |
| Browser runs | `AW/web/<label>-<n>/`, table `AW/logs/E4/web-table.txt` |
| Screenshots | `AW/shots/` |

Host for every number: Apple M6, macOS, Godot 4.7.2 (official, headless unless stated), 1-minute load 1.05 to 2.8 during timed runs, never above 3.0 there (the untimed E2 suite runs reached 3.10, v1 3.30; per-run values in the logs). Calibration run on main: p50 0.698, p95 0.718, p99 0.729 ms (`AW/logs/E0/calibration.log`). Cross-platform (Linux, Windows) determinism is **not verified** (no CI run without a push).

## What was built (shared)

Commits on `spike-avoidance`:

| Commit | Content |
|---|---|
| `3014dcf` | Jam scenario harness: `game/scripts/debug/avoidance_scenarios.gd`, `game/benchmarks/run_avoidance.gd` |
| `041408b` | Approach A and the shared code |
| `d34512e` | Approach B (small change to the shared code, see below) |

Shared code (`041408b`): `game/scripts/simulation/avoidance.gd` (mode switch, per-tick cell grids, pass-through rules, side-cell search, last resort, counters), a hook of 7 changed lines in `simulation.gd`, and `route_avoiding` (12 lines) in `grid_navigation.gd`. `git diff --stat 07c3ab6 HEAD` over `game/` shows 12 files and 1106 added lines in total, including the harness and the generated `.uid` files.

- **Mode switch.** `static var mode: String = ""` in `avoidance.gd` (committed value; `""` = today's movement, `"yield"` = A, `"reserve"` = B). The committed tree behaves as main. Measured copies set the mode with one asserted edit of that line.
- **Per-unit state** is `sim._avoid` (a Dictionary keyed by id, plus `stats` counters). It is **not snapshotted and not hashed**. A production version would have to be (see open questions).
- **Pass-through rules** (same in both approaches, so only the core rule differs): infantry through infantry; supply trucks on a supply run through everyone (others still treat them as solid, so the exact-position dock admission is untouched); crushers through enemy infantry (the kill itself is **not prototyped**, only the counter `would_crush`); units boarding a carrier, air, and units inside containers; a unit in the last-resort ghost state.
- **Last resort** (both): a unit blocked more than 150 consecutive ticks ignores all blockers for 60 ticks.
- **Side-cell search** (both): fixed order, four neighbours, then four straight cells at distance 2; no diagonals.
- **Local re-route**: `route_avoiding` marks a given set of cells solid in the shared `AStarGrid2D`, routes, and restores exactly those cells in the same call; at most 8 per tick, a failed one waits 30 ticks.

### Approach A: Zero Hour style yielding (`041408b`, `avoid_yield.gd`, 48 lines)

Wraps the unchanged `_advance`: if the unit would enter a cell held by a solid other, it restores position, route, status and order, sets `speed = 0.0` and runs the yielding rules, in this order: ignore the blocker within one cell of the destination (Zero Hour: `GeneralsMD/Code/GameEngine/Source/GameLogic/Object/Update/AIUpdate.cpp:1303-1311`, checked at 0a05454); vehicle vs idle friendly infantry (infantry sidesteps); a standing non-busy friend steps aside (its destination becomes the side cell); no side cell or enemy or busy blocker: re-route at once around the standing units within 2 cells; head-on: the lower right of way sidesteps (builder over non-builder, vehicle over infantry, then the unit in front, then id; Zero Hour's order: `GeneralsMD/Code/GameEngine/Source/GameLogic/Object/Update/AIUpdate.cpp:1215-1253`, checked at 0a05454); otherwise wait, re-route after 60 blocked ticks. Zero Hour's step-aside depth cap of 2 is `GeneralsMD/Code/GameEngine/Source/GameLogic/AI/AIPathfind.cpp:10125` (`m_moveAlliesDepth > 2`, checked at 0a05454); A resolves chains one hop per tick instead (E1.txt:255). The rule-by-rule Zero Hour pointers are in the Zero Hour research note [avoidance-zh](../questions/avoidance-zh.md), whose other cites were not all re-checked. A sidestepping unit resumes its saved order.

Bugs found and fixed during the build: re-sidestepping an already sidestepping unit every tick (counter 4184 in `dw_choke`, 66 after the fix) and re-route spam after 60 ticks (now only when `blocked % 60 == 0`).

### Approach B: OpenRA style reservation (`d34512e`, `avoid_reserve.gd`, 167 lines)

`avoidance.gd` changed by +6/-1 lines (const `Reserve`, three record keys, the `Reserve.begin_tick` call, the dispatch at the top of `advance`); A's code is untouched. A moving unit must hold a claim on the cell of its next waypoint before it calls `_advance`; the claim is rebuilt each tick into per-class grids and dropped when the unit stops or re-routes. Blocked sequence: immovable blocker (standing enemy, busy friend, or a standing friend with no free side cell) means re-route at once; otherwise nudge a standing friend and wait 40 ticks; a moving blocker means wait 40 more, once; then re-route with every solid-to-me unit cell in a window of 10 cells solid (shortcut: a window, not the whole map); no route means sidestep if my cell is claimed by someone, else **give up** (order null, status `arrived`, destination left as is).

Two variants were built. v1 re-checked the held cell every tick (kept in `AW/logs/E2/avoid_reserve.v1.gd`); v2 (committed) skips the check while the claim on that cell is already held, which cut `cell_checks` from 222059 to 14669 in the `hordes300` window. All B numbers below are v2 unless marked v1.

## Method and gates

- **Cost**: interleaved main, X, main, X, main, X (3 runs each), median of 3, delta X minus main, main-vs-main spread = max minus min of the 3 main runs. The cap is the user's: delta p95 at most +0.5 ms on the 300-unit rows (movement open, movement dense, `hordes300`).
- **`sh tools/run_benchmark.sh` stops early on both approaches** (`run_movement.gd:82`, "Benchmark leg exceeded 3000 ticks", exit 1; main passes: E0 ran it 3 times, all gates passed). Per the plan the fallback is used: HEADLESS rows from `res://benchmarks/bench_runner.gd` and COMBAT rows from `res://benchmarks/run_combat.gd`, same workloads, no arrival check. Main medians from that path match E0 within the spread.
- **`hordes300` is all infantry**, so with infantry passing through infantry it measures the wrapper cost only, not blocking.
- **Activity inside the timed window** (harness counters, ticks 300 to 2099): in `move_open` and `move_dense` the mechanics ran under both A and B. In `docks` and `hordes300` only the wrapper ran (`cell_checks` only): A `docks` 264, `hordes300` 14122; B `docks` 262, `hordes300` 14669.
- **Budgets** are 1.82 ms p95 / 3.64 ms p99 (the 300-unit stress rows use `STRESS_CEILING` in `run_combat.gd:10`), see [performance ledger](performance.md#budgets). On this host main already exceeds the combat `open` p95 budget (E0: 1.853 against 1.82; known and accepted per the perf spike) and `hordes300` p95 (2.815, within its ceiling).
- **Main baseline** (E0, `AW/results/E0.txt`): movement open p95 0.681 / p99 0.849, dense 0.676 / 0.875, `hordes300` 2.815 / 3.311, docks 0.553 / 0.571.

## Approach A: results

### Cost, native (headless, ms)

| Row | main p95 | A p95 | delta p95 | main p99 | A p99 | delta p99 |
|---|---|---|---|---|---|---|
| HEADLESS open (300) | 0.690 | 1.560 | **+0.870** | 0.848 | 1.625 | +0.777 |
| HEADLESS dense (300) | 0.682 | 1.877 | **+1.195** | 0.887 | 1.971 | +1.084 |
| COMBAT hordes300 (300) | 2.834 | 3.220 | **+0.386** | 3.303 | 3.708 | +0.405 |
| COMBAT open | 1.864 | 2.487 | +0.623 | 2.197 | 2.720 | +0.523 |
| COMBAT dense | 1.790 | 2.566 | +0.776 | 2.094 | 2.819 | +0.725 |
| COMBAT contact | 1.152 | 1.284 | +0.132 | 1.604 | 1.915 | +0.311 |
| COMBAT skirmish3v3 | 1.298 | 1.534 | +0.236 | 1.464 | 1.709 | +0.245 |
| COMBAT transports | 1.073 | 1.188 | +0.115 | 1.163 | 1.273 | +0.110 |
| COMBAT defences | 0.785 | 0.871 | +0.086 | 2.081 | 2.203 | +0.122 |
| COMBAT docks | 0.558 | 0.608 | +0.050 | 0.577 | 0.625 | +0.048 |
| COMBAT ramp | 0.649 | 0.805 | +0.156 | 1.207 | 1.373 | +0.166 |
| COMBAT frc | 0.826 | 1.266 | +0.440 | 1.142 | 1.798 | +0.656 |

Main-vs-main p95 spread on the 300-unit rows: 0.014 (open), 0.004 (dense), 0.008 (`hordes300`); largest p95 spread on any row 0.020. Loads 1.5 to 2.5. Raw: `AW/logs/E1/cost-{main,yield}-{1,2,3}.log`.

- **Cap**: movement open FAIL (+0.870), movement dense FAIL (+1.195), `hordes300` PASS (+0.386).
- **Budget status**: movement open 1.560 / 1.625 within 1.82 / 3.64; movement dense p95 1.877 exceeds 1.82 (p99 1.971 within); `hordes300` p95 3.220 exceeds its ceiling 3.07 (p99 3.708 within 4.05); COMBAT open 2.487 / 2.72 exceeds its ceiling 2.10 / 2.59; COMBAT dense 2.566 / 2.819 within its ceiling 2.64 / 3.95; the other rows are within their budgets.
- **`run_combat.gd` exits 1 on A**: STRESS FAIL open, STRESS FAIL `hordes300`, and the validity check "never retaliated inside the timed window for skirmish3v3" fails (behaviour changed when units block each other).
- **Where the cost comes from** (E1's reading of the counters; the per-unit figure is the builder's arithmetic, not a separate measurement): `hordes300` has zero blocking (`blocked_ticks` 0, `cell_checks` 14122 in the window) and still costs +0.386 p95, so that is the fixed wrapper cost (grid fill in `begin_tick` for about 300 units plus the per-unit wrapper), about 1.3 microseconds per unit per tick. The movement rows add blocked retries: `blocked_ticks` 127185 (open) and 226653 (dense) over 1800 ticks, about 70 and 126 blocked units per tick, each re-running the step, the blocker lookup and the yielding rules every tick, plus `reroutes` 1263 / 2793 inside `step.advance`. **No optimisation pass was done.** E1 expects the fixed cost to be reducible and the blocked-retry cost less so; that is an expectation, not a measurement.

### Cost, browser (Mac Firefox 159.0.1, no-threads Web Bench export, `crossOriginIsolated` 1, 30 ticks/frame, release web export, median of 3)

A was outside the native cap (it failed it), measured because it cost only 3 extra runs. See the shared browser table below for all rows; A deltas p95: HEADLESS open +1.18, dense +1.66, `hordes300` +0.60.

### Jams (one run, deterministic; cap 6000 ticks)

| Scenario | completion main / A | blocked>150 units / episodes (near goal) | deadlocks | last resort veh / inf | overlap pair-ticks (peak), main / A | step_asides / sidesteps / reroutes / reroute_fail |
|---|---|---|---|---|---|---|
| move_open | 2331 / cap | 131 / 449 (28) | 60 | 449 / 0 | 94951 (123) / 120968 (70) | 214 / 265 / 3027 / 667 |
| move_dense | 2369 / cap | 252 / 1281 (27) | 50 | 1281 / 0 | 1639208 (1891) / 747081 (609) | 262 / 273 / 5436 / 301 |
| docks | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 380 (2) / 380 (2) | 0 / 0 / 0 / 0 |
| docks_traffic | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 16435 (25) / 1191 (4) | 12 / 1 / 44 / 0 |
| hordes300 | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 0 / 0 | 0 / 0 / 0 / 0 |
| dw_exits | 1095 / 1778 | 2 / 2 (0) | 0 | 2 / 0 | 1389 (8) / 171 (1) | 15 / 14 / 20 / 2 |
| dw_docks | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 9194 (18) / 841 (5) | 1 / 9 / 25 / 0 |
| dw_choke | 1220 / 1588 | 3 / 3 (0) | 0 | 3 / 0 | 908 (11) / 289 (3) | 7 / 66 / 54 / 0 |
| dw_group50 | 2823 / cap | 6 / 7 (1) | 2 | 5 / 2 | 14499 (19) / 1074 (3) | 27 / 59 / 125 / 27 |

On main every blocked and deadlock column is 0 (units pass through each other); overlap is the signal there. Main's `status_blocked_units` is 0 everywhere. Docks: credits 4500 / 900 (`dw_docks`) and waiting ticks identical to main in `docks`, `docks_traffic` and `dw_docks`. `off_goal` (ordered units more than 2.5 cells from their chosen destination at the end): `dw_exits` 1, `dw_group50` 4 (main 0). Builder last resorts and `would_crush`: 0 everywhere.

### Determinism

- Harness `--mode yield` twice in separate processes with `--trace`: `diff -r` identical (9 files) (`AW/traces/E1-yield-1`, `E1-yield-2`).
- Mode `""` (hook compiled in, `begin_tick` returns false) vs main: traces identical (`AW/traces/E1-off` vs the E3 main traces); suite on the committed tree: CASES 559, CHECKS 136844, FAILURES 0.
- **Float operations in the new code** (line numbers as in `d34512e`): `avoid_yield.gd:43,46` (`*`, `+`, `-` and comparisons on heading and position in the right-of-way test), `avoid_yield.gd:47,48` (`== 0.0` and `< 0.0` compares); `avoidance.gd:69,76,82,85` (`floori` on the float64 position or destination), `avoidance.gd:218` (`cell + 0.5`), `avoidance.gd:144` (`unit.speed = 0.0`, assignment), `avoidance.gd:222` (`speed == 0.0`), `avoidance.gd:236,237` (`Vector2(...)` float32 cast before `navigation.route_avoiding`, the same cast `simulation._assign_route` does). No `sqrt`, `sin`, `cos`, `atan2` or `pow` in the new files. Decisions iterate the sorted ids or fixed orders (the four directions, a 5x5 scan y then x); Dictionaries are only read with `get`/`has`. The heading values come from the existing `Locomotion`. Cross-platform: **not verified**.

### Suite with A active (`AW/logs/E1/suite-yield.log`)

CASES 559, CHECKS 669307, FAILURES 17, exit 1. One of the 17 is an archive artifact (W3 vector files: the E1 tree copy had no `protocol/vectors`; it passes in the worktree), so 16 real. Failing: BM5 per-unit and snapshot node ceilings (open, dense), BM6 settled predicate, Cs1, Fm1, S1 (two lines), TB3 and TB4 pins, G3 arrives within 1800 ticks (two lines), P3 (two lines), S8 occupied toggle setup. Pins and traces are the expected re-pin scope. G3, P3, S8 and BM6 are behaviour tests (units now block each other) and need a look in a real milestone. Not fixed or re-pinned.

### Failure cases seen

- **Packed 300-unit moves do not finish.** `move_open` and `move_dense` hit the 6000-tick cap (main: 2331 and 2369). Destinations are 300 unique cells in one blob and the start is a full 20x15 block. Standing arrivals have no free side cell (every neighbour is occupied or reserved), so crossers re-route (the re-route fails), wait 150 ticks, then ghost through for 60 ticks. Numbers: 131 and 252 units reach more than 150 blocked ticks, 449 and 1281 vehicle last resorts (a pass-through storm), 60 and 50 deadlocks. Only 28 and 27 episodes are within 4 cells of the goal, so most of it is transit jam in the packed start and crossing, not arrival alone. In `move_open`, overlap pair-ticks are *higher* than main (120968 vs 94951): the last resort lets units through each other again. E1 saw 14 units still moving at tick 14000 in a scratch run.
- **`dw_group50` never finishes** (cap): one unit (id 35) circles the goal area for thousands of ticks re-routing around standing arrivals; `route_avoiding` only knows standing units within 2 cells of the mover, and `blocked` resets whenever the unit enters a new cell, so the 150-tick last resort never fires (counted as deadlocks = 2).
- **`run_benchmark.sh` fails** on `run_movement.gd:82` ("leg exceeded 3000 ticks"), so A cannot pass the real gate as is.
- Yielding costs wall time: `dw_exits` 1778 vs 1095 ticks (+683), `dw_choke` 1588 vs 1220 (+368).
- Step-aside from a packed block moves destinations (`off_goal` 1 and 4).
- Combat-mode validity changes (the skirmish3v3 retaliation check, above).

### Hard to implement, and why

- **"Units step aside a cell or two / go around"** with one-cell units and a fully packed benchmark destination: there is no free cell to step into. The design needs looser destination packing or a stronger crossing rule than Zero Hour's one-cell goal ignore (`GeneralsMD/Code/GameEngine/Source/GameLogic/Object/Update/AIUpdate.cpp:1303-1311`).
- **"Last resort after about 5 s"**: the timer counts continuous blocking and resets on any new cell, so a unit circling an obstacle never trips it.
- **"A fast unit behind a slower friend slows and follows"**: not prototyped (speed matching); stop-and-go keeps many units in the blocked state every tick, which is what drives the movement-row cost.

## Approach B: results

### Cost, native (headless, ms)

| Row | main p95 | B p95 | delta p95 | main p99 | B p99 | delta p99 |
|---|---|---|---|---|---|---|
| HEADLESS open (300) | 0.693 | 0.996 | **+0.303** | 0.847 | 1.079 | +0.232 |
| HEADLESS dense (300) | 0.685 | 0.577 | **-0.108** (artifact, below) | 0.881 | 0.763 | -0.118 |
| COMBAT hordes300 (300) | 2.836 | 3.475 | **+0.639** | 3.327 | 3.960 | +0.633 |
| COMBAT open | 1.869 | 2.464 | +0.595 | 2.206 | 2.715 | +0.509 |
| COMBAT dense | 1.801 | 2.520 | +0.719 | 2.109 | 2.976 | +0.867 |
| COMBAT contact | 1.157 | 1.316 | +0.159 | 1.604 | 1.744 | +0.140 |
| COMBAT skirmish3v3 | 1.299 | 1.568 | +0.269 | 1.461 | 1.715 | +0.254 |
| COMBAT transports | 1.070 | 1.252 | +0.182 | 1.161 | 1.336 | +0.175 |
| COMBAT defences | 0.785 | 0.931 | +0.146 | 2.081 | 2.301 | +0.220 |
| COMBAT docks | 0.558 | 0.628 | +0.070 | 0.576 | 0.646 | +0.070 |
| COMBAT ramp | 0.648 | 0.814 | +0.166 | 1.214 | 1.399 | +0.185 |
| COMBAT frc | 0.824 | 1.251 | +0.427 | 1.147 | 1.753 | +0.606 |

Main-vs-main p95 spread on the 300-unit rows: 0.004 (open), 0.003 (dense), 0.018 (`hordes300`); the largest p95 spread on any row is 0.047 (COMBAT dense). Raw: `AW/logs/E2/cost-{main,reserve}-{1,2,3}.log`, table `AW/logs/E2/cost-table.txt`. v1 deltas p95 for the cap rows: open +0.363, dense -0.088, `hordes300` +0.772.

- **Cap**: movement open PASS (+0.303), movement dense PASS (-0.108), `hordes300` **FAIL** (+0.639). **The two passes are not wins.** In the HEADLESS rows, B completes 1 leg in the timed window and main 2: units give up, leg 2 never starts, so B does less movement work. The dense row is cheaper than main because of that, not because the mechanics are cheap.
- **Budget status**: movement open 0.996 / 1.079 and dense 0.577 / 0.763 within 1.82 / 3.64; `hordes300` p95 3.475 exceeds its ceiling 3.07 (p99 3.960 within 4.05); COMBAT open 2.464 / 2.715 exceeds its ceiling 2.10 / 2.59; COMBAT dense 2.520 / 2.976 within its ceiling 2.64 / 3.95; the other rows are within their budgets.
- **`run_combat.gd` exits 1 on B**: STRESS FAIL open (p95 2.464) and `hordes300` (p95 3.475). The skirmish3v3 retaliation validity check does *not* fail on B (it failed on A).
- **Fixed wrapper cost** is higher than A's for infantry (`hordes300` +0.639 vs +0.386 p95): per-unit record lookup, the claim-rebuild loop over all ids, the per-cell holder test. Only wrapper work ran in the `hordes300` window (`cell_checks` 14669).

### Cost, browser (Mac Firefox 159.0.1, same export and method as above)

B deltas p95: HEADLESS open +0.42, dense -0.14, `hordes300` +0.94 (cap FAIL, +0.5); same shape as native, scaled up about 1.4 to 1.5x (E4's reading; web main is 1.4 to 1.5x the native main row, for example open 1.00 vs 0.681 and `hordes300` 4.00 vs 2.815). B still gives up in the browser (legs 1 vs main 2 on both movement rows), so the movement rows are cheaper or dearer than main for the wrong reason.

### Jams (v2, one run, deterministic; cap 6000 ticks)

| Scenario | completion main / B | blocked>150 units / episodes (near goal) | deadlocks | last resort veh / inf | overlap pair-ticks (peak), main / B | nudges / reroutes / reroute_fail = gave_up | off_goal |
|---|---|---|---|---|---|---|---|
| move_open | 2331 / cap | 19 / 20 (6) | 2 | 20 / 0 | 94951 (123) / 10287 (6) | 125 / 2009 / 168 | not recorded |
| move_dense | 2369 / 2601 | 5 / 5 (1) | 1 | 5 / 0 | 1639208 (1891) / 173 (1) | 102 / 343 / 245 | not recorded |
| docks | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 380 (2) / 380 (2) | 0 / 0 / 0 | n/a |
| docks_traffic | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 16435 (25) / 1477 (4) | 20 / 22 / 5 | n/a |
| hordes300 | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 0 / 0 | 0 / 0 / 0 | n/a |
| dw_exits | 1095 / 1331 | 0 / 0 | 0 | 0 / 0 | 1389 (8) / 0 (0) | 8 / 11 / 7 | 7 |
| dw_docks | fixed / fixed | 0 / 0 | 0 | 0 / 0 | 9194 (18) / 429 (4) | 4 / 19 / 2 | n/a |
| dw_choke | 1220 / 2041 | 5 / 5 (0) | 1 | 4 / 1 | 908 (11) / 50 (1) | 20 / 83 / 13 | 13 |
| dw_group50 | 2823 / cap | 0 / 0 (0) | 2 | 0 / 0 | 14499 (19) / 0 (0) | 11 / 281 / 25 | 29 |

Docks: credits and waiting ticks identical to main in `docks`, `docks_traffic` and `dw_docks`. `sidesteps` is 0 in every B scenario (the `UnblockDestination` sidestep never fired). `move_dense` completes at 2601 only because 245 units gave up (their orders ended); in v1 it hit the cap.

### Determinism

- Harness `--mode reserve` twice in separate processes with `--trace`: `diff -r` identical (9 files), for v1 (`AW/traces/v1-E2-reserve-1`, `-2`) and v2 (`AW/traces/E2-reserve-1`, `-2`).
- Shared code changed for B, so neutrality was re-checked: mode `""` traces identical to main (`AW/traces/E2-off`, `E2-off-v2`), suite in the worktree CASES 559, CHECKS 136844, FAILURES 0.
- **Float operations in `avoid_reserve.gd`**: `:88` and `:163` `unit.speed = 0.0` (assignment); `:122` and `:125` `Vector2(...)` float32 cast before `navigation.route_avoiding` (same as A and `simulation._assign_route`). No `+ - * / sqrt` on floats, no `sin`, `cos`, `atan2`, `pow` (the integer index arithmetic at `:14` and `:144` is not a float operation). Cells come from `floori` in `avoidance.gd` (lines above). Decisions iterate the sorted ids and a fixed y-then-x scan; no Dictionary iteration. Cross-platform: **not verified**.

### Suite with B active (`AW/logs/E2/suite-reserve.log`)

CASES 559, CHECKS 568890, FAILURES 17, exit 1 (v1: 17, same names). Failing: S8 (4 lines), Fm1, TB3, S1 (2 lines), TB4, P3, G3, BM5 (4 lines), Cs1, BM6. W3 passes (this copy had `protocol/`). E2 diagnosed the lines A left uninvestigated, and showed that the mode-off wrapper is not the cause (main copy and worktree with mode `""` both give 0 failures with identical counts):

- G3 (30 units to one point): after 1800 ticks 29 arrived and 1 still moving in the rectangle layout (11 gave up with status `arrived`); the test needs all 30.
- BM5: the tick-38 snapshot has more nodes with avoidance (scratch measurement: 84215 to 84980 open, 85079 to 85844 dense, busiest unit 339 to 342 against ceiling 336). Re-routes change route lengths: a pin, not a defect.
- BM6: 0 mismatches but 0 flips; the workload never settles in 1500 ticks per layout and the test needs at least one flip.
- P3 (reasoned from code, not run in isolation): the test allows 20 ticks for the first exit to free; B's nudge plus 40-tick wait is longer.
- S8 (reasoned from code, not reproduced headless): unit 1 must reach exactly (10.5, 5.5) within 250 physics ticks; under avoidance it does not.

### Failure cases seen

- **Units give up and never resume.** `gave_up` equals `reroute_fail` in every scenario: every failed re-route ends in a give-up. A given-up unit stands still with order null, status `arrived` and its destination left behind: `move_open` 168 units, `move_dense` 245, `docks_traffic` 5, `dw_exits` 7, `dw_docks` 2, `dw_choke` 13, `dw_group50` 25. With 300 unique destination cells packed in a blob (and a 50-unit group to a blob, and start blocks packed solid) some unit's destination is enclosed by standing units, so there is no route with all units solid and it gives up.
- **No 300-unit move completes in the sense `run_movement.gd` needs.** `move_open` hits the cap; `move_dense` ends at 2601 only because 245 units abandoned their orders. `run_benchmark.sh` fails on `run_movement.gd:82` (leg over 3000 ticks).
- **Livelock at the cap** in `move_open` and `dw_group50`: two infantry in the start cluster ping-pong between re-routes around given-up tanks that stand in the start block (an immovable-blocker re-route avoids only that one cell, the next given-up tank blocks again). `blocked150` never trips because `blocked` resets on every new cell (the same hole as A's circling unit).
- Slower than main in transit: `dw_exits` 1331 vs 1095 (+236), `dw_choke` 2041 vs 1220 (+821; A +368).
- v1 `move_dense` hit the cap; v2 ends at 2601 with 245 gave-ups.

### Hard to implement, and why

- **Units give way and keep their orders** (a consequence of the "Units step aside" and "re-route" answers in [design answers](design-answers-2026-11-08.md#unit-avoidance-behaviour), not a quoted answer; the answers contain no give-up rule): B's prototype gives up when no route exists (`avoid_reserve.gd`, E2.txt:113). OpenRA's own give-up is its "close enough" rule at the destination (`OpenRA.Mods.Common/Activities/Move/Move.cs:265-289`, spot-checked at OpenRA `9636b63eae`); whether OpenRA gives up when there is no route at all is unverified. With unique destination cells packed into a blob there is always a unit whose destination is enclosed. It needs looser packing, a "stop near enough" rule, or Zero Hour's goal-ignore rule (excluded from B by the plan to keep only the core rule different).
- **"Last resort after about 5 s"**: the blocked counter resets on each cell entered, so units cycling between cells never reach it (both approaches).
- **"Step aside a cell or two" for tanks**: the nudge fires only on standing blockers; moving blockers get no help (plan), so head-on convoys resolve only by waiting and re-routing.

## Browser numbers (Mac Firefox 159.0.1, Web Bench export, no threads, median of 3, interleaved main, A, B)

Same asserted edit in all three tree copies: `game/benchmarks/bench_runner.gd:29` combat list `["open","dense","contact","skirmish3v3"]` plus `"docks","hordes300"` (the committed tree does not have it). Engine 4.7.2, `crossOriginIsolated` 1. Main-vs-main p95 spread at most 0.02 on every row. Table: `AW/logs/E4/web-table.txt`.

| Row (p95 / p99 ms) | main | A | B | delta p95 A | delta p95 B |
|---|---|---|---|---|---|
| HEADLESS open | 1.00 / 1.22 | 2.18 / 2.26 | 1.42 / 1.54 | +1.18 | +0.42 |
| HEADLESS dense | 0.96 / 1.26 | 2.62 / 2.76 | 0.82 / 1.08 | +1.66 | -0.14 |
| COMBAT hordes300 | 4.00 / 4.76 | 4.60 / 5.32 | 4.94 / 5.66 | +0.60 | +0.94 |
| COMBAT open | 2.66 / 3.12 | 3.54 / 3.86 | 3.50 / 3.86 | +0.88 | +0.84 |
| COMBAT dense | 2.54 / 2.98 | 3.64 / 4.02 | 3.60 / 4.28 | +1.10 | +1.06 |
| COMBAT contact | 1.62 / 2.28 | 1.82 / 2.76 | 1.86 / 2.46 | +0.20 | +0.24 |
| COMBAT skirmish3v3 | 1.84 / 2.08 | 2.20 / 2.46 | 2.24 / 2.44 | +0.36 | +0.40 |
| COMBAT docks | 0.80 / 0.82 | 0.88 / 0.92 | 0.90 / 0.92 | +0.08 | +0.10 |
| TEAM MATCH (to the 45000-tick cap) | 1.86 / 4.08 | 2.20 / 4.20 | 2.34 / 4.50 | +0.34 | +0.48 |

Both A and B complete 1 movement leg vs main 2 in both movement rows (`legs=`), so those two rows measure a run that ends its work earlier. `bench_runner.gd` checks neither arrival nor any other validity, so a jam is invisible there except through `legs=`. The team match hit its cap (45000 ticks) on all three trees, so there is no differing end tick. Mac Firefox only: Chrome, Safari and the Deck are not measured. Each run left its Firefox tab open (9 tabs in the user's Firefox window; close by hand).

## Screenshots

Taken windowed on Dry Wells (`dw_choke`, `dw_docks`), 1280x720, fixed camera per scenario (`dw_choke` focus (40,44), `dw_docks` focus (26,7), zoom 1.5), at the tick of the highest blocked count (A, B) or the highest shared-cell count (main, which has no blocked counter) and 300 ticks later. Not copied into the repo. Each exists as `<name>.png` and `<name>_marked.png` (debug rings: yellow = blocked, magenta = last-resort ghost, red = gave up). All in `AW/shots/` (outside the repository):

| File (without `.png`) | What it shows |
|---|---|
| `main_dw_choke_t378` | Two 25-unit groups passing through each other in a blob of about 10 cells, rectangles drawn on top of one another; nobody stopped |
| `main_dw_choke_t678` | Groups have swapped sides, strung out; 4 units still overlapping |
| `yield_dw_choke_t578` | One tight mass of about 30 blocked units head-on in the middle, one ghost; almost no overlap; no give-ups |
| `yield_dw_choke_t878` | Jam fully dissolved, both groups past each other |
| `reserve_dw_choke_t701` | About 30 blocked units queueing in two arcs, one ghost, 8 given-up units standing short of their goals |
| `reserve_dw_choke_t1001` | Queues mostly dissolved, 7 given-up units frozen in place (5 of them from t701) |
| `main_dw_docks_t498` | The 10 shuttling tanks stacked in a clump of 4 to 5 cells south of the pile |
| `main_dw_docks_t798` | 5 trucks on the dock ring (docked 1, waiting 4), tanks passed |
| `yield_dw_docks_t597` | The tanks in a tight 2-cell blob of 8 blocked tanks east of the pile, waiting for each other |
| `yield_dw_docks_t897` | Trucks on the ring undisturbed; 4 tanks still waiting in a small cluster to the east |
| `reserve_dw_docks_t67` | Start-up congestion: 8 tanks queue in a row at the west waypoint cell right after spawning; not a dock jam |
| `reserve_dw_docks_t367` | Two given-up tanks at the west waypoint cell next to the ridge, one blocked tank on the ring's south corner; the pile label is drawn over a tank |

Caveats (E5): units are placeholder rectangles, all owner 1 and the same blue, so tanks vs infantry vs trucks differ only in size and the two head-on `dw_choke` groups cannot be told apart by colour; the pile label draws over units standing on it; vsync was not disabled (irrelevant for stills). Windowed Dry Wells rendering from a `SceneTree` script (a `WorldView` node plus a `Camera2D`) works with Dummy audio.

## Comparison

All figures p95 deltas against main, native unless stated; "cap" = +0.5 ms on the 300-unit rows.

| | A (yield) | B (reserve) |
|---|---|---|
| Cap, movement open | FAIL, +0.870 | pass, +0.303 (units give up; 1 leg vs 2) |
| Cap, movement dense | FAIL, +1.195 | pass, -0.108 (artifact of give-ups) |
| Cap, `hordes300` (wrapper only) | pass, +0.386 | FAIL, +0.639 |
| Browser, open / dense / `hordes300` | +1.18 / +1.66 / +0.60 | +0.42 / -0.14 / +0.94 |
| `run_benchmark.sh` | fails (leg over 3000 ticks) | fails (leg over 3000 ticks) |
| `run_combat.gd` | exit 1: open and `hordes300` over ceiling, skirmish3v3 validity fails | exit 1: open and `hordes300` over ceiling |
| Packed 300-unit move | cap (`move_open`, `move_dense`); 449 / 1281 vehicle last resorts | cap (`move_open`); `move_dense` 2601 with 245 units given up |
| Units abandon their orders | no (`gave_up` 0) | yes: `move_open` 168, `move_dense` 245, `docks_traffic` 5, `dw_exits` 7, `dw_docks` 2, `dw_choke` 13, `dw_group50` 25 |
| Overlap, non-packed scenarios (main to X) | `docks_traffic` 16435 to 1191, `dw_docks` 9194 to 841, `dw_exits` 1389 to 171, `dw_choke` 908 to 289, `dw_group50` 14499 to 1074 | `docks_traffic` 16435 to 1477, `dw_docks` 9194 to 429, `dw_exits` 1389 to 0, `dw_choke` 908 to 50, `dw_group50` 14499 to 0 (units given up stand still, so part of this is inactivity) |
| Overlap, packed moves | `move_open` worse than main (120968 vs 94951), `move_dense` 747081 (45 % of main) | `move_open` 10287, `move_dense` 173 |
| Transit time vs main | `dw_exits` +683, `dw_choke` +368 | `dw_exits` +236, `dw_choke` +821 |
| Docks credits / waiting | identical to main | identical to main |
| Determinism | identical across two runs; neutral at mode `""` | identical across two runs (v1, v2); neutral at mode `""` |
| Suite with the mode active | 17 failures (16 real) | 17 failures |
| Fixed wrapper cost (infantry pass-through, `hordes300`) | +0.386 | +0.639 |

What the numbers say:

- Both approaches remove most vehicle overlap where the scene is not a packed 300-unit move, and both leave docks credits untouched.
- Neither can move 300 units into a block of 300 unique destination cells. A fails by a deadlock/last-resort spiral; B fails by giving up. This is the user's "arrival spreading keeps today's reserved destination cells" scope answer meeting a benchmark that packs the destinations; see the open questions.
- B's apparent cap passes on the movement rows are an artifact of giving up, not of cheap mechanics.
- A is the more expensive on the rows where blocking happens; B is the more expensive where nothing blocks.

## Recommendation (a proposal; the user decides)

**Neither passes the cap cleanly, and neither is ready to become the milestone as built.**

- **A** is the one that matches the user's answers (right of way, standing friends step aside, head-on sidestep, last resort, re-route timing; they came from Zero Hour). It misses the cap on both movement rows by a wide margin (+0.870 and +1.195 against +0.5), keeps only about 0.11 ms of the 0.5 ms for any real work (inference: 0.5 minus the wrapper's +0.386 on `hordes300`, which assumes the infantry-only wrapper cost equals the vehicle-row wrapper cost), does not finish packed moves, and its failures are mechanical (a 150-tick timer that resets, a re-route that sees only 2 cells). To become a candidate it needs: (1) the wrapper and blocked-retry cost cut, for example no per-tick retry for blocked units and a cheaper infantry path (**untried**; E1's expectation is that the fixed cost is reducible and the blocked-retry cost less so); (2) a decision on arrival packing (open question 1); (3) a last-resort timer that counts no progress towards the goal, not consecutive blocked ticks; (4) the unprototyped pieces that change the cost profile (speed matching, column group moves) before the cost is trusted.
- **B** gives the cleanest result on overlap, but only by units that stop and never resume. It misses the cap on `hordes300` (+0.639), and its movement-row passes are not valid evidence. To become a candidate it needs: no give-up (Zero Hour's goal-ignore rule or an OpenRA "near enough" rule, both excluded from the prototype; given-up units must resume or be replaced by something else), a re-route that does not use a 10-cell window, and a wrapper cheap enough to get under the cap with room left for the blocking work. It is also not one of the user's answers (the answers are Zero Hour rules).
- **If one is to continue**, my reading (inference, not tested) is A's rule set as the base with B's idea of claiming the next cell tried only where A's retry cost shows up. A hybrid is a hypothesis; nothing in the results tests it.
- **The cap itself** is only meaningful if it is clear which rows it applies to: `hordes300` is all infantry and measures pure wrapper cost, while the two movement rows are where blocking happens. I applied it to all three rows as the plan says; this is for the user to confirm (open question 2).

### Steam Deck estimate (UNMEASURED, inferred)

Not measured on the Deck. Inference only: the ledger's browser factor F = 5.5 ([ledger](performance.md#target-factor-measurement-2026-11-06), Deck Firefox p95 against the Mac editor build, 4.9 to 5.45 across the rows then) applied to the native p95 deltas above:

| Row | A (native delta x 5.5) | B (native delta x 5.5) |
|---|---|---|
| movement open | about +4.8 ms | about +1.7 ms |
| movement dense | about +6.6 ms | about -0.6 ms (give-up artifact) |
| `hordes300` | about +2.1 ms | about +3.5 ms |

Compare with the 10 ms target-device budget (1.82 x 5.5). The web-on-Mac deltas measured in E4 are 1.3 to 1.55x the native ones on the three cap rows, so the Deck figure cannot be reconstructed from the Mac web numbers alone; this table is arithmetic on one factor and nothing else. A real Deck run needs the user (Deck, Desktop Mode, plugged in, per the ledger's Steam Deck section in [performance.md](performance.md)).

## What was NOT prototyped

- Crushing kills (only the pass-through and the counter `would_crush`; it stayed 0 in every scenario because no scenario has mixed owners, so the crush path was never exercised).
- Column group moves (infantry 3 wide, vehicles 2 wide, one shared route), the factory-exit special case (the generic step-aside stands in for it), the building-placement move-away, multi-cell vehicle footprints (one cell per unit).
- Speed matching ("a fast unit behind a slow friend follows"); it is stop-and-go in A, and B has no equivalent.
- Step-aside depth cap 2 (in A chains resolve one hop per tick); A's shortcut that units sharing a cell are invisible to the per-tick grids (first writer wins); the grids' reserved map holds destinations only.
- B: OpenRA's near-enough / give-up-at-destination rule, nudge depth, notifying a moving blocker; a moving unit with order null that gets a sidestep would not resume (not exercised).
- Combat guard interaction (`combat.gd:101`) for stepped-aside or nudged units: reasoned from the code, not exercised in an armed fight.
- Snapshot and hash of `sim._avoid`; aircraft (unchanged); fog; the "keep formation" command.
- No optimisation pass on either approach.
- Not measured: Steam Deck, Chrome, Safari, Linux/Windows determinism, a rendered benchmark.

## Open questions for the brainstorm

1. **Arrival packing.** The scope answer keeps today's reserved destination cells, so 300 units are sent to 300 unique cells in one blob. Both prototypes fail on it (A spirals into last resorts, B gives up). Keep unique cells and relax something else (a larger goal-ignore radius, "stop near enough", fan-out slots), or change the benchmark's destinations? Which one is a design decision, not a tuning one.
2. **What the 0.5 ms cap covers.** It is about 28 % of the 1.82 ms budget on a row where main is at 0.69. Does it apply to `hordes300` (wrapper cost only, all infantry) as well as to the movement rows? With the current wrapper both approaches use 0.39 to 0.64 ms there before any blocking.
3. **`dw_choke` is not a bottleneck.** On the Dry Wells route the narrowest cross-section is 20 cells wide at (40,44), route index 21 of 62. The scenario is two 25-unit groups head-on in a 20-wide lane, so the screenshots show head-on mixing in open ground. Is there a real choke on Dry Wells or on a converted map (bridge, ramp) to use instead? I did not check which map has one.
4. **Per-unit state is not hashed.** `sim._avoid` is outside snapshot and state hash; the trace column only sums the counters. The determinism result above holds for two runs from the same start in one build. A production version must serialise it (late join, replays, rollback of any kind), which adds cost on top of the numbers here.
5. **Last-resort timer.** It resets on every new cell, so circling units escape it in both approaches. Count "no progress towards the goal for N ticks" instead? The user's "about 5 s" says nothing about this.
6. **Give-up policy.** Zero Hour's goal-ignore versus OpenRA's give-up; and what a unit that cannot reach its cell should do (stop, repath to a nearby cell, wait).
7. **Cost shape.** A's blocked units re-run the step every tick (about 70 to 126 per tick in the movement rows). Is stop-and-go acceptable, or does speed matching have to be part of the first version because of cost, not only feel?
8. **Crushing and mixed-owner scenarios.** The crush path never ran. Add a mixed-owner scenario before any decision on its cost.
9. **Pins and behaviour tests.** Besides the expected trace and pin re-pins, G3, P3, S8 and BM6 fail under an active mode because behaviour changed. Which of them should be rewritten and which reflect behaviour the user does not want?
10. **Screenshots.** Units are same-coloured placeholders; if the screenshots will be used to judge feel, should the shot script colour by group or role?
11. **Browser and Deck.** Only Mac Firefox was measured, and the Deck estimate above is unmeasured.

## Reproduce

All commands run from the spike worktree unless stated. One Godot process at a time (the night used a lock directory `AW/godot.lock`, taken with `mkdir` and released with `rmdir`). Every suite or benchmark call: output to a file, tool timeout 600000 ms.

**Trees.**

```sh
# main baseline (07c3ab6); copy the two harness files in for the jam baseline
mkdir -p $AW/trees/main && git archive 07c3ab6 game tools protocol | tar -x -C $AW/trees/main
cp game/scripts/debug/avoidance_scenarios.gd $AW/trees/main/game/scripts/debug/
cp game/benchmarks/run_avoidance.gd $AW/trees/main/game/benchmarks/

# A and B: archive the commit, set the mode with an asserted edit of one line
mkdir -p $AW/trees/yield && git archive 041408b game tools protocol | tar -x -C $AW/trees/yield
mkdir -p $AW/trees/reserve && git archive d34512e game tools protocol | tar -x -C $AW/trees/reserve
F=$AW/trees/yield/game/scripts/simulation/avoidance.gd   # same for reserve
grep -c 'static var mode: String = ""' $F                # must print 1
sed -i '' 's/static var mode: String = ""/static var mode: String = "yield"/' $F   # "reserve" for B
grep -c 'static var mode: String = "yield"' $F           # must print 1
```

The measured copies of the night were built from the working trees at the time and so differ from a plain archive in places (the E1 copy had no `protocol/`, which made W3 fail as an artifact; main's copy got `protocol/`). Neutral mode `""` on the committed tree gives identical traces to main.

**Jam harness** (headless; `--mode off|yield|reserve`, `--only a,b`, `--trace ABS_DIR`; prints one `AVOID <mode> <scenario> ...` line per scenario and `AVOID HARNESS COMPLETE`):

```sh
godot --headless --path <tree>/game --import
godot --headless --path <tree>/game --script res://benchmarks/run_avoidance.gd -- --mode yield --trace $AW/traces/mine-1 > $AW/logs/mine-1.log 2>&1
godot --headless --path <tree>/game --script res://benchmarks/run_avoidance.gd -- --mode yield --trace $AW/traces/mine-2 > $AW/logs/mine-2.log 2>&1
diff -r $AW/traces/mine-1 $AW/traces/mine-2        # determinism: no output
```

**Cost** (per tree, three interleaved rounds over main and the approach; the night's script is `AW/logs/E1/cost.sh`):

```sh
godot --headless --path <tree>/game --script res://benchmarks/bench_runner.gd  > cost-<tree>-<n>.log 2>&1   # HEADLESS rows
godot --headless --path <tree>/game --script res://benchmarks/run_combat.gd   >> cost-<tree>-<n>.log 2>&1   # COMBAT rows
godot --headless --path <tree>/game --script res://benchmarks/run_movement.gd > movement-gate-<tree>.log 2>&1   # real gate: fails on A and B
sh <tree>/tools/run_benchmark.sh > bench-<tree>.log 2>&1                        # full gate: passes on main only
```

**Suite** (once per tree; mode `""` passes, A and B fail 17 lines each as above):

```sh
(cd <tree> && sh tools/run_tests.sh > suite.log 2>&1; echo "exit=$?" >> suite.log)
```

**Browser** (per tree, after the asserted `bench_runner.gd:29` edit):

```sh
cd <tree>
sed -n 29p game/benchmarks/bench_runner.gd                                          # the combat layout list: open, dense, contact, skirmish3v3
# edit game/benchmarks/bench_runner.gd:29 so the list also holds "docks", "hordes300"
sh tools/export_build.sh "Web Bench" build/web-bench/index.html
python3 -I tools/serve_web_bench.py build/web-bench <result-dir> &     # the night used AW/web/serve_once.py, a copy that exits after the first POST /result
open -a Firefox http://127.0.0.1:8060/                                  # tab in front; wait for the result log
```

The night's driver scripts are `AW/web/run1.sh <label> <n>` and `AW/web/driver.sh`; the table script is `AW/web/table.py`.

**Screenshots** (windowed; the scratch scripts `avoid_shot.gd` and `avoid_shot_overlay.gd` were kept in `AW/logs/E5/`: copy them into `game/`, run, then delete them and their `.uid` files). `--ticks peak,peak+300` makes the script search ticks 0 to 2099 for the peak itself; `--mode ""` is main:

```sh
sh tools/run_game.sh --audio-driver Dummy --script res://avoid_shot.gd -- --mode yield --scenario dw_choke --focus 40,44 --zoom 1.5 --ticks peak,peak+300
sh tools/run_game.sh --audio-driver Dummy --script res://avoid_shot.gd -- --mode reserve --scenario dw_docks --focus 26,7 --zoom 1.5 --ticks peak,peak+300
```

The peaks found on the night: `dw_choke` main 378, A 578, B 701; `dw_docks` main 498, A 597, B 67 (the script writes to its `OUT` constant, the night's `AW/shots/`; change it to avoid overwriting).

**Lint** before handing back GDScript: `sh tools/run_lint.sh` and `sh tools/run_warnings.sh` (both passed on the E1 and E2 trees; `run_warnings.sh` skips untracked files, so `--check-only` was also run on the new files).

---

# Round 2 (2026-11-10)

Status: **MEASURED, EVIDENCE ONLY. No design decision, nothing merged, nothing pushed, nothing on main.** Branch `spike-avoidance`, rebased onto main `ea1fe2b` (round 1's base `07c3ab6` is an older ancestor; main has moved on since, now `a5073b4`). The spec is the round 2 handoff `avoidance-round2-prompt.txt` (private); the user's answers are in [design answers](design-answers-2026-11-08.md#unit-avoidance-behaviour) (behaviour, including the 17 follow-up answers) and [scope](design-answers-2026-11-08.md#unit-avoidance-scope). The prototypes are not production code and are not meant to be merged.

Result against the cap (+0.5 ms p95 on every 300-unit row), measured on the quiet-baseline machine: **no variant meets it.** R1 (Zero Hour style yielding, refined) misses by up to 0.13 ms (four of the six rows in every quiet run, five in two of three; `COMBAT dense` sits on the line); R2 (R1 plus claimed cells) costs +0.02 to +0.07 ms more than R1 on every row; R3 (R1 plus near-enough stop) costs the same as R1 within 0.006 ms. On `hordes300` (no blocking) the whole overage is fixed per-tick cost (grid rebuild and the per-unit wrapper). On the movement rows the profile shows both parts: fixed cost and blocked-unit work (0.13 to 0.23 ms) are each larger than the 0.01 to 0.13 ms overage, so removing either might suffice; nothing tested that. None of the three finishes the packed 300-unit moves inside `run_benchmark.sh`'s leg limit. Details, the two rule conflicts, and open questions below. "Quiet" here means "no other heavy load, desktop-baseline load about 1.4", see Units and method.

## Where everything lives (round 2)

Numbers in this part come only from the raw results and logs, which are **outside the repo** (nothing from the night goes into the repo). `AW2` is round 2's working directory (see Where everything lives).

| What | Path |
|---|---|
| Execution plan | `AW2/plan.md` |
| Per-task results | `AW2/results/passages.txt`, `R0.txt`, `cost-quiet.txt`, `R1.txt`, `R2.txt`, `R3.txt`, `web.txt`, `shots.txt`, `windows.txt` |
| Raw logs | `AW2/logs/<R0,R1,R2,R3,cost-quiet,web,shots>/` (cost tables `cost-table.txt` / `table.txt`, jam tables `jam-1.log`, profiles `profile.log`, suites `suite*.log`, bench `bench.log`) |
| Determinism traces | `AW2/traces/<label>-<n>/` |
| Measured tree copies | `AW2/trees/<label>` (`TREE` file holds the SHA and mode) |
| Check scripts (scratch, not in the repo) | `AW2/checks/avoid_r1_check.gd`, `avoid_r2_check.gd`, `avoid_r3_check.gd`, `avoid_shot.gd`, `avoid_shot_overlay.gd` |
| Helper scripts | `AW2/scripts/` (`mktree.sh`, `cost1.sh`, `costq.sh`, `table.py`, `narrowest.py`, `web1.sh`, `shots.sh`, `jamtab.py`, ...) |
| Browser runs | `AW2/web/<label>-<n>/`, table `AW2/logs/web/web-table.txt` |
| Screenshots | `AW2/shots/` |

## Commits

On `spike-avoidance` (all local, none pushed):

| Commit | Content | Mode edit of the measured copy |
|---|---|---|
| `4223b55` | T1: harness scenarios `gap2`, `gap3`, `real_pass`, `crush_mix`; new keys (`orders_dropped`, `stall150_*`, `final_overlap_pairs`, `crushed_*`, `legs`, `hash_ms_*`, `snapshot_entity_keys`, `--profile`); trace column is the full state digest | none (`""`) |
| `93866c6` | R1: approach A refined (`avoidance.gd` rewritten, `avoid_yield.gd`, `simulation.gd` 5 lines: `_advance` optional `kind_def`, crush flush; `avoid_reserve.gd` deleted) | `static var mode: String = "r1"` |
| `bca8316` | R2: R1 plus claimed cells (mode `"r2"`; `avoidance.gd`, `avoid_yield.gd`) | `"r2"` |
| `8c2aa35` | R3: R1 plus near-enough stop (mode `"r3"`; `avoidance.gd` +38/-1) | `"r3"` |

The committed value of `static var mode` is `""` (main behaviour) in every commit. Neutrality is checked per variant (see each Determinism part).

**Measured copies were dangling commits with the same trees.** The subagents did not commit, so each measured tree was built from a dangling commit (`4c7dfaeb` for R1, `b0d4d8e2` for R2, `e79520bd` for R3). `git rev-parse <sha>^{tree}` gives the same tree as the branch commit: `93866c6` = `4c7dfaeb` (`eae2a26`), `bca8316` = `b0d4d8e` (`e3fb7b9`), `8c2aa35` = `e79520b` (`6fadd77`) (checked 2026-11-10). The `R1.txt`, `R2.txt`, `R3.txt` files name the dangling SHAs.

**Round 1 SHAs after the rebase.** The rebase onto `ea1fe2b` rewrote the three round 1 code commits. Mapping (verified with `git log`, same subjects): `e9f82ed` is now `3014dcf` (jam harness), `344b1f3` is now `041408b` (approach A), `d319b5a` is now `d34512e` (approach B); `9f7659e` (round 1 note) is the rebased copy of `a9a0e3c` (same subject). The round 1 part above has been updated to the new SHAs; the old ones still resolve as objects in this clone but are no longer on the branch. Line numbers cited "as in `d319b5a`" refer to the code of that commit, which is `d34512e` now. Round 1's measured numbers were taken on the old base `07c3ab6`; round 2's on `ea1fe2b` (converted maps, wave targeting) so the two are not exactly comparable (see the comparison).

## Units and method

- **Units.** Simulation positions are in cells (`grid_navigation.gd:19`, 4-connected, one route waypoint per cell). 1 cell = 25 Zero Hour world units (inferred from range ratios, [verification](zero-hour-verification.md); the map converter uses the same, `tools/zh_map/convert.py:18`), so widths are given as "N cells (N x 25 wu)". 30 ticks per second (`game/project.godot:45`): 150 ticks = 5 s, 60 = 2 s, 900 = 30 s, 6000 = 200 s. Cost is `tick_ms`, p95/p99 over 1800 ticks after a 300-tick warm-up.
- **Cap rows.** The user's answer (design answers, "scope", written down on main in `a5073b4`, which is not in this branch's copy of the file yet) names: HEADLESS movement open and dense, docks, COMBAT open and dense (150 v 150), COMBAT `hordes300`. The text says "five rows" and lists six; the plan's cost tool used five (without docks). This part reports **all six**; `docks` passes everywhere, so the verdicts do not depend on how it is counted (open question 1). The same answer says a miss on COMBAT open or dense counts as a movement-row miss for the near-enough fallback (R3 gate).
- **Margin** (plan-defined, not a user number): "meets the cap with margin" = delta p95 at most +0.40 ms on all cap rows. It decided whether R2 was built (it was).
- **Interleaving.** Median of 3, labels interleaved per round (R1: r0, off, r1, r1off; R2: r0, r1, r2; R3: r0, r1, r3), delta = variant median minus r0 median, r0 spread = max minus min of the 3 r0 runs. Spread rule: a row with p95 spread over 0.5 ms would be rerun; none came near (largest 0.059).
- **Load.** `uptime` and a `pgrep` for other heavy processes before and after every timed run (per-run values in the logs). **Quiet in the plan meant 1-minute load below 1.0. That was unreachable on this machine**: after the other load was stopped, the 1-minute load stayed 1.1 to 2.2 for the whole night (desktop processes and the agent session; `ps` top 8 per run in `AW2/logs/cost-quiet/load.txt`). The user accepted this as the quiet baseline. The R1 profile run (20:22, load about 1.7) carries no load label. Every number tagged "quiet" below is therefore **"no other heavy load, desktop-baseline load about 1.4"**, not load below 1.0.
- **Loaded era.** Another heavy program ran during R0 (load 3.3 to 6.0) and the start of R1 (load 1.4 to 3.4); `R1.txt` records it as running throughout the R1 cost runs; it was closed about 20:15. Numbers from that era appear only labelled "loaded". The cap is judged only on the quiet numbers.
- **Host.** Same Apple M6, macOS, Godot 4.7.2 headless as round 1. Cross-platform determinism is not verified (no CI run without a push).
- **Hash cost** is not part of `tick_ms` (`bench_runner.gd:47` snapshots after the timer stops). The harness measures `StateHash.digest(sim.snapshot())` every 30th tick separately (`hash_ms`). The digest today is `Dictionary.hash()` plus `core_check`; the planned own FNV hash does not exist yet.

## Passages found

`AW2/results/passages.txt`, script `AW2/scripts/narrowest.py` (self-checked on a toy 2-cell gap): the three converted maps, on-route cross-sections for every pair of key points, border cells excluded.

| Map | Narrowest on-route place off the border | Width |
|---|---|---|
| `ashfall` | cell (92,107), route index 191 of 284 | **5 cells (125 x 25 wu)**; also (169,151) 5 cells |
| `broken_crown` | (67,74) | 14 cells (350 x 25 wu); the literal minimum, 1 cell at (44,0), is on the map border and excluded |
| `dry_wells` | (8,43) and (70,60) | 8 cells (200 x 25 wu) |

Chosen for `real_pass` (user: keep it): `ashfall.json` cell (92,107), width 5 cells, anchors a=(86,101) and b=(103,108). This is narrower than 6 cells, so the "nothing narrower than about 6 cells" case does not apply. Round 1's `dw_choke` (20 cells wide) was not a choke.

## R0 baseline

Tree `r0` = main `ea1fe2b` plus the two harness files, identical to `4223b55` (diffed). Main now has 609 suite cases (round 1: 559).

**Cost, quiet** (`cost-quiet.txt`, median of 3 runs, p95 / p99 ms, no other heavy load, load about 1.4):

| Row | r0 p95 / p99 | r0 spread (p95) |
|---|---|---|
| HEADLESS open (300) | 0.701 / 0.848 | 0.009 |
| HEADLESS dense (300) | 0.687 / 0.885 | 0.007 |
| COMBAT open (300) | 1.873 / 2.230 | 0.009 |
| COMBAT dense (300) | 1.811 / 2.108 | 0.007 |
| COMBAT docks | 0.557 / 0.576 | 0.002 |
| COMBAT `hordes300` (300) | 2.825 / 3.326 | 0.027 |

**Loaded first pass (other heavy load running, load 3.3 to 6.0; `R0.txt`).** Calibration p50 0.793, p95 0.980, p99 1.152 ms (round 1 on a calmer machine: 0.698 / 0.718 / 0.729). `run_benchmark.sh` on r0, three times: exit 1 each time, the movement benchmark passed (2 legs) every time, and the combat stage failed `STRESS` on `open` (3 of 3), `hordes300` (3 of 3) and `dense` (1 of 3), so the later stages did not run. Combat rows spread up to 1.1 ms p95 across the three r0 runs. This is the host load, not the code: in the quiet interleaves `run_combat.gd` exits 0 on r0 in all runs (`cost-quiet.txt`). Quiet rerun of `run_benchmark.sh` on r0 (2026-11-10 00:15, no other heavy load, load 1.45 before, 1.55 after): exit 0, movement `BENCHMARK PASSED 2`, `COMBAT BENCHMARK PASSED 10`, `LOCKSTEP BENCHMARK PASSED 1` (`AW2/logs/R0q/bench.log`), so the loaded exit 1 was host load. No ceiling was changed.

**Jams on r0** (mode `""`, deterministic, counters do not depend on load): every blocked, deadlock and last-resort column is 0 (units pass through each other); overlap is the signal. See the `r0` rows in the jam tables below. `hordes300` shows `orders_dropped` 79 on r0 already: combat clears move orders on chase, so 79 is the baseline for that row. `real_pass` shows `stall150` 5 on r0 (straight-line distance grows on a detour, not a jam).

**Determinism and neutrality.** Harness twice, full-digest traces (13 files): `diff -r` empty. Committed tree at mode `""` against r0: traces identical; suite CASES 609, CHECKS 137307, FAILURES 0 on both. Round 1 traces used `core_check` only and are not comparable to round 2's full digest.

## R1: approach A refined (`93866c6`)

### What was built

Mechanics, all in mode `"r1"` (mode `""` creates no `avoid` key; byte-identical to main, checked):

- **State in snapshot and hash.** The per-unit record is `unit.avoid` (plain values only: `blocked`, `ghost_until`, `best_left`, `since`, `wait_cell`, `wait_holder`, `retry_tick`, `follow`, `side`, `order` and `resume` as deep copies), so `snapshot()` and `StateHash.digest` include it. Counters stay in `sim._avoid.stats` (not hashed).
- **Cheap path.** A mover whose next cell holds no solid other calls `_advance` directly: no save/restore, no counter.
- **No per-tick retry for blocked units.** On a block the unit stores `wait_cell` and `wait_holder`, runs the yield rules once, and later ticks cost one array read until the cell frees or a timer (re-route every 60 blocked ticks) fires.
- **Squeeze-in** (within 1 cell of the destination, Zero Hour `AIUpdate.cpp:1303-1311`) kept; units keep their reserved destination cells. **Spread afterwards:** a unit that arrives onto a standing friendly, non-busy unit with a different destination makes that unit sidestep (`spreads`).
- **Last resort on no progress**: progress is `route.size()` falling below `best_left`; 150 ticks without progress means 60 ticks of ghosting through blockers. A re-route success raises `best_left` to the new route size so a detour does not fake a last resort (deviation, not in the plan).
- **Never gives up**: nothing sets `order = null` but normal arrival; a failed re-route waits 30 ticks and tries again.
- **Crushing** (Zero Hour `GeneralsMD/Code/GameEngine/Source/GameLogic/Object/Collide/SquishCollide.cpp:97-131`, start of the range spot-checked at `0a05454`): a crusher entering a cell kills every non-allied infantry in it, via a flush after `Combat.fire_defences`; death event `cause == "crush"`. Crushers: `usa_tank`, `china_tank`, `china_light_vehicle` (added; round 1 omitted it), `frc_tank`, `china_collector`, `usa_builder`, `china_builder`. `usa_collector` is a helicopter and `frc_builder` is infantry: not crushers. No hero kind exists in Wargrid, so "never heroes" cannot be exercised. Shortcut (commented in `avoidance.gd`): infantry that walk into the crusher's cell later are blocked, not crushed, and a crushed unit still acts for the rest of its tick. `Salvage.on_death` is not called (it returns at once for non-vehicles and only infantry are crushed).
- **Speed matching** (Zero Hour `GeneralsMD/Code/GameEngine/Source/GameLogic/Object/Update/AIUpdate.cpp:1258-1292`, `calculateMaxBlockedSpeed`, start spot-checked at `0a05454`): a friendly moving, not head-on, slower blocker makes the mover `follow` it at the leader's speed (`_advance(unit, capped_def)`, the only change to main's hot path); after 60 blocked ticks the re-route (leader's cell solid) is the "way past".
- **Profiler zones** `avoid.begin_tick`, `avoid.cheap`, `avoid.guarded`, `avoid.rules`, `avoid.crush`.
- Removed from round 1 A: counters `cell_checks`, `blocked_ticks`, `nudges`, `gave_up`, `would_crush`. `avoid_reserve.gd` deleted (B stays reproducible from `d34512e`). A debug flag `Avoidance.follow_enabled` (static, default true) exists only so the check can switch speed matching off.
- Check script: `AW2/checks/avoid_r1_check.gd` prints `R1 CHECK PASSED 26`; it was red on the T1 tree first (parse errors, mode unknown).

New float operations: `minf(speed, leader speed)` in `capped_def` only (exact); everything else is integer or grid arithmetic; the dot products in `avoid_yield.gd` are round 1's. Cross-platform: not verified.

### Cost (quiet, `cost-quiet.txt`, no other heavy load, load about 1.4; median of 3, interleaved r0, off, r1, r1off)

| Row | r0 p95 | r1 p95 | delta p95 | r1 p99 | delta p99 | r0 spread | Cap (+0.5) | Margin (+0.40) |
|---|---|---|---|---|---|---|---|---|
| HEADLESS open | 0.701 | 1.214 | **+0.513** | 1.258 | +0.410 | 0.009 | FAIL | no |
| HEADLESS dense | 0.687 | 1.310 | **+0.623** | 1.382 | +0.497 | 0.007 | FAIL | no |
| COMBAT open | 1.873 | 2.388 | **+0.515** | 2.634 | +0.404 | 0.009 | FAIL | no |
| COMBAT dense | 1.811 | 2.309 | **+0.498** | 2.637 | +0.529 | 0.007 | pass, no margin | no |
| COMBAT docks | 0.557 | 0.623 | +0.066 | 0.642 | +0.066 | 0.002 | pass | yes |
| COMBAT `hordes300` | 2.825 | 3.400 | **+0.575** | 3.897 | +0.571 | 0.027 | FAIL | no |

- `COMBAT dense` sits on the cap line: +0.498 here, +0.513 in the R2 interleave, +0.520 in the R3 interleave (all quiet). It is not decidable within about +-0.03.
- **Mode off is noise level.** `off` (round 1 code at mode `""`) deltas -0.015 to +0.011; `r1off` (R1 code at mode `""`) +0.001 to +0.029 (largest `hordes300`). The wrapper compiled in but inactive costs nothing measurable.
- `run_combat.gd` exits 1 for r1 in all 3 runs (existing regression ceilings: `open` 2.10 p95, `hordes300` 3.07); r0, off and r1off exit 0. Exceeded, recorded, nothing loosened. The other rows are in the R2 and R3 cost parts (quiet interleaves).
- For the record, **loaded** (loaded era, `R1.txt` first pass, load 1.4 to 3.4): r1 deltas +0.524 / +0.613 / +0.515 / +0.510 / +0.569 (open, dense, COMBAT open, COMBAT dense, `hordes300`); the quiet numbers agree within 0.012 on every row.
- **Both HEADLESS rows run 1 leg in r1 against 2 on r0**: the packed 300-unit move does not finish, so `bench_runner` times a run that ends its work early.

**R2 gate:** margin not met on any row, cap missed on four (five in the loaded first pass) -> R2 built.

### What costs most (`logs/R1/profile.log`, ticks 300 to 2099, own run; each Profiler zone adds about 1 to 2 microseconds per call)

| Scenario | `step.advance` | `avoid.cheap` | `avoid.begin_tick` | `avoid.guarded` | `avoid.rules` |
|---|---|---|---|---|---|
| `move_dense` | 1.032 ms (93 % of step) | 0.254 (23 %) | 0.156 (14 %) | 0.144 (13 %) | 0.083 (8 %) |
| `move_open` | 0.915 (92 %) | 0.288 (29 %) | 0.158 (16 %) | 0.097 (10 %) | 0.032 (3 %) |
| `hordes300` | 1.520 (59 %) | 0.515 (20 %) | 0.172 (7 %) | none | none |

**These shares come from a run with the Profiler enabled** (`Profiler.enabled` is false in the benchmarks, `game/scripts/debug/profiler.gd:6`), so every zone call carries about 1 to 2 microseconds of timer cost. With 246 cheap-path calls per tick in `hordes300`, 0.25 to 0.5 ms of the cheap-path figure may be that overhead, and removing the zone calls would save less than the profile suggests. The profile run (20:22) has `uptime` lines only (load 1.5 to 1.8 at start and end) and no check for other load and no load label; the time the other load stopped is the user's, about 20:15.

Reading (`R1.txt`, one run): `begin_tick` (grid rebuild) is a fixed 0.16 to 0.17 ms on every 300-unit row; the cheap path is 0.25 to 0.52 ms (246 calls per tick in `hordes300`, about 2 microseconds each including the Profiler zone call); blocked-unit work (`guarded` + `rules`) is 0.13 to 0.23 ms on the move rows and absent in `hordes300`. Trimming the zone calls in the cheap path was not tried, to keep R1 as specified. **Crush cost:** `avoid.crush` in `crush_mix` has mean 0.0002 ms, p95 0.001 ms (0.51 calls per tick; profile run), negligible; `crush_mix` `tick_ms` p95 is 0.256 ms in the first jam run (loaded era, load about 3.7; 0.198 in the profile run). Snapshot cost, `hash_ms` p50/p95 (every 30th tick): r1 `move_open` 1.72 / 2.25 against r0 1.30 / 1.68, `move_dense` 1.84 / 3.94 against 1.23 / 1.48 (loaded; noisy). `snapshot_entity_keys` 5100 against 4800 in the packed moves (+6 %).

### `run_benchmark.sh`

Exit 1 on r1, first failing line `ERROR: Benchmark leg exceeded 3000 ticks` at `run_movement.gd:82` (`_valid`, called from `_measure:58`), `logs/R1/bench.log`. Same finding as round 1 for A and B, and the same on r2 and r3: **the real gate (`sh tools/run_benchmark.sh`) fails for every avoidance variant** because the packed 300-unit leg takes more than 3000 ticks (100 s; main needs about 2300). The fallback HEADLESS and COMBAT rows above run without that arrival check.

### Jams (cap 6000 ticks, one deterministic run, `logs/R1/jam-1.log`)

"Dropped" is `orders_dropped` (a move order went to null more than 1 cell from its destination). `hordes300`'s 79 is combat chase and equals r0. Off-goal: ordered units more than 2.5 cells from their chosen destination at the end (not printed for the two packed moves).

| Scenario | completion r0 / r1 | blocked>150 units / episodes / near goal | stall150 units | deadlocks | last resorts | overlap pair-ticks (peak) r0 / r1 | final overlap r1 | dropped | off-goal |
|---|---|---|---|---|---|---|---|---|---|
| `move_open` | 2331 / cap | 143 / 380 / 16 | 152 | 121 | 66 | 94951 (123) / 14845 (11) | 3 | 0 | - |
| `move_dense` | 2369 / cap | 244 / 978 / 6 | 247 | 116 | 60 | 1639208 (1891) / 9629 (7) | 1 | 0 | - |
| `docks` | fixed | 0 / 0 / 0 | 0 | 0 | 0 | 380 (2) / 380 (2) | 0 | 0 | - |
| `docks_traffic` | fixed | 1 / 1 / 0 | 12 | 0 | 2 | 16435 (25) / 1785 (4) | 1 | 0 | - |
| `hordes300` | fixed | 0 / 0 / 0 | 1 | 0 | 11 | 0 / 0 | 0 | 79 | - |
| `dw_exits` | 1038 / 2287 | 10 / 12 / 0 | 18 | 1 | 21 | 4116 (15) / 322 (1) | 0 | 0 | 0 |
| `dw_docks` | fixed | 0 / 0 / 0 | 10 | 0 | 3 | 9700 (19) / 1454 (3) | 1 | 0 | - |
| `dw_choke` | 1220 / 1706 | 2 / 2 / 0 | 29 | 0 | 78 | 908 (11) / 208 (1) | 0 | 0 | 0 |
| `dw_group50` | 2736 / cap | 5 / 5 / 0 | 28 | 2 | 138 | 23187 (27) / 585 (3) | 0 | 0 | 2 |
| `gap2` | 1231 / cap | 46 / 66 / 0 | 50 | 50 | 38 | 5427 (38) / 23541 (7) | 5 | 0 | 50 |
| `gap3` | 1231 / cap | 39 / 58 / 0 | 45 | 41 | 69 | 5018 (31) / 16973 (14) | 14 | 0 | 41 |
| `real_pass` | 1557 / cap | 40 / 90 / 0 | 48 | 39 | 63 | 14353 (58) / 15880 (7) | 5 | 0 | 32 |
| `crush_mix` | 1366 / 2017 | 1 / 1 / 0 | 16 | 0 | 5 | 4294 (8) / 326 (3) | 0 | 0 | 0 |

- Docks: credits and waiting ticks identical to r0 in `docks`, `docks_traffic` and `dw_docks` (4500 / 4500 / 2700; `waiting_unit_ticks` 10271 / 10271 / 4268).
- No order is dropped anywhere (`orders_dropped` 0 except the chase baseline).
- **Packed 300-unit moves still do not finish**, as with round 1's A. The swaps through a 2-cell gap, a 3-cell gap and the real 5-cell passage also hit the cap: 39 to 46 units blocked over 150 ticks, mutual last resorts, 2130 re-routes in `gap2`. Their overlap is *higher* than r0 in `gap2`/`gap3` (the last resort lets groups through each other again); `real_pass` is roughly level (15880 against 14353) with a lower peak (7 against 58).
- `follows` / `follow_passes`: `gap2` 206 / 197, `gap3` 143 / 122, `real_pass` 105 / 82, `dw_exits` 8 / 5, `dw_choke` 12 / 3. `spreads` is 0 in every scenario: arriving onto a standing friend never happened in these scenarios (only the check case exercises it). `goal_ignores`: 126 and 68 in the two packed moves.
- **Crush works:** `crush_mix` crushed 42 enemy infantry and 0 friendly (the ally and own blobs are untouched). Tanks finish later than r0 (2017 against 1366 ticks).
- `dw_exits` takes 2287 ticks against 1038 on r0 (+1249), `dw_choke` 1706 against 1220: yielding costs transit time, more than round 1's A on `dw_exits` (+683).

### Determinism

Harness twice in mode `r1` with full-digest traces (13 files): `diff -r` empty. Neutrality: `r1off` traces equal r0's, suite on `r1off` CASES 609, CHECKS 137307, FAILURES 0. Cross-platform: not verified.

### Suite with `r1` compiled in (`logs/R1/suite.log`)

CASES 609, CHECKS 669807, **FAILURES 17**, exit 1. No test was changed. For each failure, what changed and a proposed rewrite (a proposal; the user decides per test):

| Test (file:line) | What changed | Proposed rewrite |
|---|---|---|
| S8 occupied toggle setup (`test_scene.gd:267`) | unit 1 still moving at tick 250, at (10.5, 5.327): start-block neighbours had to step aside | step until `status == arrived` (cap 1000) before asserting the position |
| G3 arrives within 1800 ticks, x2 (`test_groups.gd:91`) | 30 units sent to one blob do not all arrive | assert arrival only with a cap the final mechanics meet, or assert no order was dropped |
| P3 first free exit spawns once, and remaining cancellation (`test_production.gd:104`, `:107`) | the first exit unit does not leave its cell within 20 ticks (ring around the factory) | wait as long as the final mechanics need, assert `next_entity_id == next + 1`, drop the fixed 20 |
| BM6 settled equals snapshot predicate (`test_benchmark.gd:257`) | 0 mismatches but 0 flips: no leg settles in 1500 ticks (`legs=1`) | compare the predicates on a workload that settles, or run to settled with a cap; keep mismatches at 0 |
| BM5 snapshot node ceiling and per-unit ceiling, open and dense (`test_benchmark.gd:98`, `:99`) | 92042 / 92906 nodes against 84119 / 84983 (+9 %); busiest unit 372 against 336 (the record adds about 33 nodes) | raise the ceilings deliberately with a [performance ledger](performance.md) row, or trim the record (the `order` copy) first |
| C11 full final state (`test_simulation.gd:217`) | pinned unit snapshot gains the `avoid` key | re-pin with the record, or compare without the key |
| S1 outcome and core series, Cs1, Fm1, TB3, TB4 (`test_skirmish_match.gd:26,99,138,180`, `test_team_match.gd:84,95`) | pinned outcomes and series change (S1 tick 9039, Cs1 15697, Fm1 41961, TB3 `546f0ad928303221`) | pin: re-pin at the end (the scope answer re-pins once) |

Round 1's G3, P3, S8 and BM6 all still fail; new against round 1's list: BM5 (4 lines), C11 and the six pins.

## R2: R1 plus claimed cells (`bca8316`)

Gate result: build (R1 margin not met on any row). Hypothesis (user's): claim the next cell only where R1's blocked-retry cost shows up.

### What was built

- **Where blocked units cost most** (R1 profile above): blocked-unit work (`avoid.guarded` + `avoid.rules`) is 0.227 ms on `move_dense` (20 % of the step), 0.129 ms on `move_open`, zero on `hordes300`. Only 3 to 5 of the 35 to 45 guarded calls per tick end in a block; the rest are "unit stands in the next cell but passes". The biggest R1 costs are the cheap path and `begin_tick`, not blocked retries, so the claim targets the smaller cost (`R2.txt`).
- **Mechanics** (mode `"r2"` only; mode `"r1"` paths unchanged): a unit that waits for a cell held by a unit claims that cell in a per-class claim grid (first waiter wins, ids iterated sorted; `claims`, `claim_blocks`); `begin_tick` rebuilds both claim grids and re-marks every record with a claim whose unit still has that cell at `route[0]`; any other mover treats a foreign claim like the claimant standing there (same pass-through rules). Claim dropped on entry, re-route, sidestep, order change, ghost start. Nothing else from B: no give-up, no 10-cell window, no nudge. `unit.avoid` gets a `claim` key in mode r2 only.
- **Check** (`avoid_r2_check.gd`): corridor with a plug removed at tick 120, queue of two plus a side newcomer with the lowest id: r1 lets the newcomer enter first (121), r2 lets the waiter (121, newcomer 146). `claims` 3 (the plan said 1; the three-tank layout gives 3), `claim_blocks` 2. `R2 CHECK PASSED 12`; R1's check still `PASSED 26`. Red first (3 FAIL lines).
- New float operations: none in simulation state (`index / float(width)` only builds a stub cell position that goes through `floori`).

### Cost (quiet, `R2.txt`, no other heavy load, load 1.13 to 1.74; median of 3, interleaved r0, r1, r2)

| Row | r0 p95 / p99 | r1 p95 | r2 p95 / p99 | delta r1 | delta r2 | r2 minus r1 | Cap r1 / r2 |
|---|---|---|---|---|---|---|---|
| HEADLESS open | 0.699 / 0.847 | 1.220 | 1.263 / 1.302 | +0.521 | **+0.564** | +0.043 | FAIL / FAIL |
| HEADLESS dense | 0.684 / 0.885 | 1.317 | 1.339 / 1.439 | +0.633 | **+0.655** | +0.022 | FAIL / FAIL |
| COMBAT open | 1.879 / 2.219 | 2.399 | 2.446 / 2.773 | +0.520 | **+0.567** | +0.047 | FAIL / FAIL |
| COMBAT dense | 1.803 / 2.119 | 2.316 | 2.370 / 2.572 | +0.513 | **+0.567** | +0.054 | FAIL / FAIL |
| COMBAT docks | 0.556 | 0.621 | 0.629 | +0.065 | +0.073 | +0.008 | pass / pass |
| COMBAT `hordes300` | 2.834 / 3.326 | 3.406 | 3.479 / 3.992 | +0.572 | **+0.645** | +0.073 | FAIL / FAIL |

Max p95 spread over 3 runs 0.037; no extra runs, no inconclusive row. **R2 costs +0.02 to +0.07 ms more than R1 on every cap row**: `begin_tick` grows from 0.157 to 0.214 to 0.234 ms (two more grid fills plus a per-unit record lookup), more than the retry work it saves. Other rows, p95 r0 -> r1 -> r2: COMBAT contact 1.149 -> 1.334 -> 1.342, skirmish3v3 1.300 -> 1.597 -> 1.601, transports 1.070 -> 1.235 -> 1.249, defences 0.793 -> 0.928 -> 0.948, ramp 0.656 -> 0.804 -> 0.821, frc 0.826 -> 1.229 -> 1.248, TEAM 2.160 -> 2.775 -> 2.884 (p99 6.762 -> 7.603 -> 7.801). `run_combat.gd` exit 1 for r1 and r2 in all 3 runs (`open` 2.399 / 2.446 against 2.10, `hordes300` 3.406 / 3.479 against 3.07). `run_benchmark.sh` on r2: exit 1, `leg exceeded 3000 ticks` (`logs/R2/bench.log`).

### Jams (`logs/R2/jam-1.log`, same columns as R1; r1 values in the R1 table above)

| Scenario | completion | blocked>150 units / episodes / near goal | stall150 | deadlocks | last resorts | overlap pair-ticks (peak) | final overlap | claims / claim blocks | off-goal |
|---|---|---|---|---|---|---|---|---|---|
| `move_open` | cap | 150 / 497 / 20 | 175 | 130 | 88 | 28475 (14) | 8 | 9844 / 201 | - |
| `move_dense` | cap | 251 / 1006 / 4 | 253 | 123 | 50 | 11462 (8) | 6 | 12315 / 321 | - |
| `docks` | fixed | 0 / 0 / 0 | 0 | 0 | 0 | 380 (2) | 0 | 0 / 0 | - |
| `docks_traffic` | fixed | 0 / 0 / 0 | 14 | 0 | 0 | 1221 (3) | 0 | 154 / 6 | - |
| `hordes300` | fixed | 0 / 0 / 0 | 1 | 0 | 11 | 0 (0) | 0 | 0 / 0 | - |
| `dw_exits` | 2734 | 9 / 11 / 0 | 18 | 1 | 17 | 441 (2) | 0 | 110 / 5 | 0 |
| `dw_docks` | fixed | 0 / 0 / 0 | 10 | 0 | 6 | 1582 (4) | 0 | 101 / 4 | - |
| `dw_choke` | 2294 | 12 / 14 / 0 | 32 | 1 | 94 | 372 (2) | 0 | 278 / 27 | 0 |
| `dw_group50` | cap | 8 / 11 / 2 | 27 | 2 | 137 | 778 (2) | 0 | 528 / 18 | 2 |
| `gap2` | cap | 48 / 101 / 0 | 50 | 45 | 61 | 40722 (17) | 17 | 1890 / 56 | 44 |
| `gap3` | cap | 31 / 84 / 0 | 44 | 25 | 105 | 25313 (15) | 0 | 1113 / 54 | 11 |
| `real_pass` | cap | 39 / 78 / 0 | 49 | 30 | 84 | 6496 (3) | 3 | 1468 / 65 | 25 |
| `crush_mix` | 2405 | 5 / 5 / 0 | 17 | 0 | 18 | 445 (2) | 0 | 168 / 3 | 0 |

`orders_dropped` 0 everywhere except `hordes300` (79 = r0). Docks credits and waiting ticks equal r0. `crush_mix`: 51 enemy infantry crushed (r1 42), 0 friendly. Observations, no decision: R2 does not make the packed 300-unit moves finish; the three scenarios that were already slower than r0 are slower than under r1 (`dw_exits` +447 ticks, `dw_choke` +588, `crush_mix` +388); overlap and deadlocks are mixed (deadlocks `gap3` 41 -> 25, `real_pass` 39 -> 30, `gap2` 50 -> 45, `move_open` and `move_dense` up 9 and 7, `dw_choke` up 1, `dw_group50` unchanged; `gap2` overlap 40722 against 23541); `claim_blocks` are only 1 to 3 % of claims, so most claims never hold anyone back. **No evidence R2 reduces blocking or overlap where it costs.**

### Determinism and suite

Two harness runs in mode `r2`: `diff -r` empty. Neutrality: `r2off` equals r0 traces, suite on `r2off` 0 failures; `r2as1` (R2 code, mode `r1`) equals R1's traces, so R1 behaviour is unchanged. Suite with `r2` compiled in (`logs/R2/suite-r2.log`): CASES 609, CHECKS 669807, **FAILURES 17**, the same 17 lines as R1 (only the pinned values differ: Cs1 19684, Fm1 tick 14495 winner 2, TB3 `fba6ebbc66015f77`, S1 tick 8814); BM5 gains one `claim` key per record (+1 node per record). Causes and proposed rewrites as in the R1 table; G3, P3, S8, BM6 all fail with the same assertions.

**R3 gate:** both R1 and R2 miss in the R2 interleave; best = R1 (fewer or equal failing rows, lower largest delta); R1 misses on movement rows -> build R3 on R1, not R2.

## R3: R1 plus near-enough stop (`8c2aa35`)

Built on R1 as a separate variant next to it (mode `"r3"`; claims stay off, claiming is mode `"r2"` only). `hordes300` does not count for the gate (user answer); three of four movement rows missed in the quiet-only R1 run -> build.

### What was built

- **Rule** (OpenRA, spot-checked at `9636b63eae`: `OpenRA.Mods.Common/Activities/Move/Move.cs:266-295`; player moves use `nearEnough = WDist.FromCells(8)`, `OpenRA.Mods.Common/Traits/Mobile.cs:951`): in `Avoidance._guarded`, on the first blocked tick and each re-block after a wake, a unit with a plain move order (not busy, so combat chases and supply runs never stop; not sidestepping) within squared Euclidean cell distance 64 of its destination cell: if `route.size() < 2` stop; else stop unless a 4-neighbour of the wait cell (not its own cell) is open, empty, not reserved by another unit and not farther from the goal than the wait cell. Stop = order null, status `arrived`, destination = centre of its own cell (frees its reserved cell); counters `near_stops`, `near_stops_far` (stops more than 1 cell from the goal; the harness also counts these in `orders_dropped`).
- **Deviations and limits.** (1) OpenRA exempts moving friendly "temporary blockers"; R3 does not, so it also stops behind a moving friend. (2) The `route.size() < 2` branch is effectively unreachable: squeeze-in already passes a unit through units in the last cells. (3) The 8-cell radius is OpenRA's default for player moves, **not a user number**. (4) Combat-chase moves are excluded on purpose.
- Check `avoid_r3_check.gd`: `R3 CHECK PASSED 13` (red first, 3 FAIL lines): a tank 3 cells out boxed in by two enemy tanks stops with `near_stops` 1, order null, destination = own cell; the same plug 10 cells out does not stop; an open field does not stop; mode `r1` never stops. R1's check still passes. New float operations: none.

### Cost (quiet, `R3.txt`, no other heavy load, load 1.17 to 2.15; median of 3, interleaved r0, r1, r3)

| Row | r0 p95 / p99 | r1 p95 | r3 p95 / p99 | delta r1 | delta r3 | r3 minus r1 | Cap r1 / r3 |
|---|---|---|---|---|---|---|---|
| HEADLESS open | 0.689 / 0.848 | 1.213 | 1.218 / 1.256 | +0.524 | **+0.529** | +0.005 | FAIL / FAIL |
| HEADLESS dense | 0.682 / 0.876 | 1.307 | 1.313 / 1.379 | +0.625 | **+0.631** | +0.006 | FAIL / FAIL |
| COMBAT open | 1.865 / 2.198 | 2.368 | 2.372 / 2.638 | +0.503 | **+0.507** | +0.004 | FAIL / FAIL |
| COMBAT dense | 1.794 / 2.104 | 2.314 | 2.320 / 2.652 | +0.520 | **+0.526** | +0.006 | FAIL / FAIL |
| COMBAT docks | 0.555 | 0.622 | 0.620 | +0.067 | +0.065 | -0.002 | pass / pass |
| COMBAT `hordes300` | 2.816 / 3.305 | 3.411 | 3.407 / 3.920 | +0.595 | **+0.591** | -0.004 | FAIL / FAIL |

Max p95 spread of any row 0.059. The rule runs only on a block, so it adds nothing measurable (+0.004 to +0.006). Other rows p95 r0 -> r1 -> r3: contact 1.155 -> 1.328 -> 1.321, skirmish3v3 1.298 -> 1.593 -> 1.591, transports 1.071 -> 1.233 -> 1.226, defences 0.784 -> 0.922 -> 0.922, ramp 0.648 -> 0.797 -> 0.797, frc 0.827 -> 1.230 -> 1.242, TEAM 2.164 -> 2.756 -> 2.725 (p99 6.826 -> 7.517 -> 7.435). `run_combat.gd` exit 1 for r1 and r3 (`open` 2.372, `hordes300` 3.407 against 2.10 / 3.07). `run_benchmark.sh` on r3: exit 1, `leg exceeded 3000 ticks` (`logs/R3/bench.log`): near stops do not make the packed move finish in time.

### Jams (`logs/R3/jam-1.log`)

"Dropped" here **includes near stops** that ended more than 1 cell from the goal; the column after it is the near stops count.

| Scenario | completion | blocked>150 units / episodes | stall150 | deadlocks | last resorts | overlap pair-ticks (peak) | final overlap | dropped (already = near stops far) | off-goal r3 [r1] |
|---|---|---|---|---|---|---|---|---|---|
| `move_open` | cap | 137 / 389 | 148 | 91 | 61 | 58300 (18) | 15 | 138 | - |
| `move_dense` | cap | 242 / 867 | 245 | 79 | 51 | 11703 (12) | 12 | 113 | - |
| `docks` | fixed | 0 / 0 | 0 | 0 | 0 | 380 (2) | 0 | 0 | - |
| `docks_traffic` | fixed | 0 / 0 | 9 | 0 | 0 | 2689 (5) | 1 | 34 | - |
| `hordes300` | fixed | 0 / 0 | 1 | 0 | 11 | 0 (0) | 0 | 79 (= r0) | - |
| `dw_exits` | 2287 | 10 / 12 | 18 | 1 | 21 | 669 (1) | 1 | 6 | 5 [0] |
| `dw_docks` | fixed | 0 / 0 | 9 | 0 | 2 | 1355 (3) | 0 | 12 | - |
| `dw_choke` | 1638 | 1 / 1 | 26 | 0 | 82 | 686 (2) | 0 | 4 | 4 [0] |
| `dw_group50` | 3104 | 5 / 5 | 22 | 0 | 128 | 149 (1) | 0 | 22 | 20 [2] |
| `gap2` | cap | 46 / 66 | 50 | 50 | 38 | 23541 (7) | 5 | 0 | 50 [50] |
| `gap3` | cap | 40 / 75 | 43 | 41 | 75 | 17164 (8) | 8 | 7 | 44 [41] |
| `real_pass` | 4903 | 31 / 51 | 45 | 15 | 86 | 2266 (8) | 0 | 16 | 15 [32] |
| `crush_mix` | 1912 | 1 / 1 | 16 | 0 | 5 | 600 (2) | 1 | 6 | 4 [0] |

`orders_dropped` excluding near stops is 0 in every scenario except `hordes300` (79 = r0). Docks credits and waiting ticks equal r0. `crush_mix` 42 enemy crushed, 0 friendly. Observations, no decision (`R3.txt`):

- Two scenarios that R1 left at the cap now complete: `dw_group50` (3104 ticks) and `real_pass` (4903); `dw_choke`, `crush_mix` end sooner than under R1. The packed 300-unit moves still hit the cap; 138 and 113 units stop short instead.
- Units end off the goal (table). In the packed rows overlap is worse than R1 (`move_open` 58300 pair-ticks, peak 18, final 15 against R1's 14845, 11, 3; `move_dense` final 12 against 1): stopped units keep their own cell as destination, so a late arriver whose allocated slot is that cell squeezes in and stands in the same cell. `real_pass` overlap falls (2266 against 15880). Mixed.
- Deadlocks fall: `move_open` 121 -> 91, `move_dense` 116 -> 79, `real_pass` 39 -> 15, `dw_group50` 2 -> 0.

### Determinism and suite

Two harness runs in mode `r3`: `diff -r` empty. Neutrality: `r3off` equals r0 traces, suite on `r3off` 0 failures; `r3as1` (R3 code, mode `r1`) equals R1's traces. Suite with `r3` compiled in (`logs/R3/suite-r3.log`): CASES 609, CHECKS 199752, **FAILURES 199**, exit 1. Against R1's 17 lines the same 15 fail plus:

- G3 "arrives within 1800 ticks" (x2) now **passes** (stopped units count as arrived).
- NEW `test_groups.gd:86` **"G3 unique reserved cells": 183 failing checks.** A near-stopped unit's destination becomes its own cell, which another unit's allocated slot can equal. Proposed rewrite: assert unique reserved cells only for units with an active move order; a stopped unit's destination is its cell by design.
- NEW `test_skirmish_match.gd:179` "Fm1 frc match ends won inside the cap": status "ongoing" (R1 only needed a re-pin, ended at 41961). With near stops the frc match does not finish within the cap. Proposed rewrite: none until the final mechanics are chosen; if near stops are kept the match scenario needs a look (stopping short of targets may stall the AI) or the cap rises. Flagged, not decided.
- Pins differ again (Cs1 tick 20101 winner 1, TB3 `d8a7f6665af80659`, S1 tick 8728): re-pin at the end. S8, P3 x2, BM6, BM5 x4, C11: same assertions and rewrites as R1. 15 + 183 + Fm1 = 199.

## Rule conflicts, as found (not decided)

Both were built as planned (user: "build as planned, report both with observations, decide neither").

**(a) "A unit that stepped aside stays there" against "each unit keeps its own reserved destination cell".** Zero Hour's step-aside moves an already arrived friendly off its reserved destination cell; the scope answer keeps today's reserved cells. R1 follows the plan: squeeze-in and reserved cells stay, and when an arriving unit lands on a standing friend with a different destination, the standing one sidesteps (`spreads`). Observations: `spreads` is 0 in every scenario (the case never arose), so the conflict was exercised only by the check case; `step_asides` and `sidesteps` ran in the movement scenarios (R1 `move_open` 176 / 120, `move_dense` 161 / 96; `dw_choke` 12 / 53); `off_goal` at the end (R1) is 0 in `dw_exits`, `dw_choke` and `crush_mix`, 2 in `dw_group50`, and 32 to 50 in the capped `gap2`/`gap3`/`real_pass` (units still travelling at the cap are counted there). So the data does not show whether stepped-aside units end off their cell outside the capped scenarios.

**(b) R3's near-enough stop against "never give up an order while a path exists".** R3 reports `orders_dropped` 0 excluding near stops, but 138 (`move_open`) and 113 (`move_dense`) units stop short of their goal in the packed moves, 4 to 34 per scenario elsewhere (`off_goal` 4 to 20 in `dw_exits`, `dw_choke`, `dw_group50`, `crush_mix`, `real_pass` 15), and Fm1's frc match no longer ends. The stop is a deliberate give-up by OpenRA's rule, with OpenRA's radius of 8 cells, not a number from the user. See also the suite: the unique-cells test (183 checks) and the Fm1 end.

## Browser numbers (Mac Firefox 159.0.1, Web Bench, `AW2/results/web.txt`)

Method as round 1 (no-threads Web Bench export, `crossOriginIsolated` 1 in every run, `bench_runner.gd:29` list extended by the asserted edit to include `docks` and `hordes300`), but each run in a **dedicated Firefox profile** (`AW2/web/ff-profile`, `-no-remote`), killed by PID afterwards. Labels `r0`, `off`, `r1`, `r1off`, `r2`, `r3`, `r3off`, `r3as1` (R3 code in mode `r1`), 3 runs each, interleaved. Load: no other heavy load before or after any run, 1-minute load 1.24 to 2.19 (tag "no other heavy load, desktop-baseline load about 1.4"). No p95 row spread above 0.04. The cap is native; the web flag is reported only.

| p95 median ms (delta against r0) | r0 | r1 | r2 | r3 | all "off" modes |
|---|---|---|---|---|---|
| HEADLESS open | 1.02 | 1.72 (+0.70) | 1.80 (+0.78) | 1.72 (+0.70) | 1.02 to 1.04 |
| HEADLESS dense | 0.98 | 1.84 (+0.86) | 1.88 (+0.90) | 1.84 (+0.86) | 0.98 to 1.00 |
| COMBAT open | 2.66 | 3.38 (+0.72) | 3.48 (+0.82) | 3.38 (+0.72) | 2.66 to 2.68 |
| COMBAT dense | 2.56 | 3.28 (+0.72) | 3.36 (+0.80) | 3.30 (+0.74) | 2.56 |
| COMBAT `hordes300` | 4.04 | 4.86 (+0.82) | 4.96 (+0.92) | 4.86 (+0.82) | 4.02 to 4.04 |

- All five rows exceed +0.5 in the browser for every avoidance-on variant (`r3as1` equals r1 within 0.02). `off`, `r1off` and `r3off` stay within +0.02 of r0. r3 equals r1 within 0.02; r2 is the highest (+0.08 to +0.10 over r1). Web deltas are about +0.1 to +0.3 larger than the native ones. Round 1's A in the browser (older base): +1.18 / +1.66 / +0.60 on open / dense / `hordes300`.
- Other rows (r1 / r2 / r3 delta p95): skirmish3v3 +0.40 / +0.42 / +0.40, contact +0.24 / +0.26 / +0.24, docks +0.10 / +0.12 / +0.10; TEAM p95 +0.90 / +1.04 / +0.86.
- `legs=` on the HEADLESS rows: 2 for r0 and all "off" modes, 1 for r1, r2, r3 and `r3as1` (the movement rows time a run that ends early). TEAM end tick: r0 and the "off" modes hit the 45000-tick cap; r1 won at 40830, r2 at 36585, r3 at 40366 (`r3as1` 40830, equal to r1).
- **Firefox cleanup: one thing is unexplained.** My profile's processes were all gone after each run, but at the end `pgrep -il firefox` was empty: the user's own Firefox (PID 85301, alive at the start and during the test run) was no longer running. The scripts only signalled their own PID and processes whose command line contains `web/ff-profile`; what ended the user's Firefox is not established (open question).

## Screenshots (windowed, Dummy audio, 1280x720)

`AW2/shots/` (index with one caption per file: `AW2/results/shots.txt`; open/close log: `AW2/results/windows.txt`). 48 files: `<variant>_<scenario>_t<tick>[_marked].png` for variants `r0` (mode `""`), `r1`, `r2`, `r3` (all four from branch HEAD `8c2aa35` by mode switch; the `r2` frames therefore come from that HEAD in mode `r2`, not from the measured R2 tree, and that the two give identical behaviour was not checked) and scenarios `gap2`, `real_pass` (focus 92,107), `crush_mix`; focus 32,32 and zoom 1.5 otherwise; two frames per run, at the tick of most blocked units (r0: most units sharing a cell) and 300 ticks later. Each has a plain and a `_marked` version: discs by moving group (first group orange, second cyan; `crush_mix`: tanks orange, enemy red, ally green, own white) and rings (yellow blocked, magenta ghost, red stopped short of its goal).

| Variant | `gap2` ticks | `real_pass` ticks | `crush_mix` ticks |
|---|---|---|---|
| r0 | 379, 679 | 424, 724 | 292, 592 |
| r1 | 1104, 1404 | 1257, 1557 | 299, 599 |
| r2 | 1780, 2080 | 1682, 1982 | 291, 591 |
| r3 | 1104, 1404 | 539, 839 | 299, 599 |

The captions in `shots.txt` are the T6 run's description of what each frame is set up to show (two 25-unit groups swapping through a 2-cell gap at x=32; the ashfall 5-cell passage at the frame centre; tanks driving into standing blobs of allies, enemies and own infantry); the frames were not re-viewed when writing this note. Every window closed by itself (`windows.txt`: exit 0, no leftover Godot process). The trial run opened one window, produced one PNG and exited. Godot printed no sound-device line; the Dummy driver was passed and no audio error appeared. The gap and crush scenarios use `Simulation.new` without a map; `world_view` drew them (ground and solid cells), no fallback was needed.

## Comparison against the cap and round 1

p95 delta against main, native, ms. Round 2 columns are the interleaved quiet runs (R1 from `cost-quiet.txt`, R2 and R3 from their own interleaves with R1 beside them, so R1 appears with three values); the round 1 columns are from the round 1 part above (old base `07c3ab6`, load 1.05 to 2.8, A and B measured on three of these rows plus COMBAT open/dense). Cap = +0.5.

| Row | Round 1 A | Round 1 B | R1 (quiet / in R2 run / in R3 run) | R2 | R3 |
|---|---|---|---|---|---|
| HEADLESS open | +0.870 | +0.303 (give-ups) | **+0.513** / +0.521 / +0.524 | **+0.564** | **+0.529** |
| HEADLESS dense | +1.195 | -0.108 (give-ups) | **+0.623** / +0.633 / +0.625 | **+0.655** | **+0.631** |
| COMBAT open | +0.623 | +0.595 | **+0.515** / +0.520 / +0.503 | **+0.567** | **+0.507** |
| COMBAT dense | +0.776 | +0.719 | +0.498 / +0.513 / +0.520 | **+0.567** | **+0.526** |
| COMBAT docks | +0.050 | +0.070 | +0.066 / +0.065 / +0.067 | +0.073 | +0.065 |
| COMBAT `hordes300` | +0.386 | +0.639 | **+0.575** / +0.572 / +0.595 | **+0.645** | **+0.591** |

Bold = over the cap. (Round 1 judged A and B on three rows; the combat rows are shown for comparison.) Other facts:

| | Round 1 A | Round 1 B | R1 | R2 | R3 |
|---|---|---|---|---|---|
| Rows over the cap (of the 6 rows above) | 4 (open, dense, COMBAT open, COMBAT dense) | 3 (`hordes300`, COMBAT open, COMBAT dense; the movement passes come from give-ups) | 4 or 5 (COMBAT dense on the line) | 5 | 5 |
| Browser delta open / dense / `hordes300` | +1.18 / +1.66 / +0.60 | +0.42 / -0.14 / +0.94 | +0.70 / +0.86 / +0.82 | +0.78 / +0.90 / +0.92 | +0.70 / +0.86 / +0.82 |
| `run_benchmark.sh` | fails (leg > 3000 ticks) | fails | fails (leg > 3000 ticks) | fails | fails |
| `run_combat.gd` | exit 1 | exit 1 | exit 1 (`open`, `hordes300`) | exit 1 | exit 1 |
| Packed 300-unit moves | cap | cap / gave up | cap | cap | cap (138 and 113 stop short) |
| Orders abandoned | 0 | up to 245 | 0 | 0 | 0 plus near stops (138 / 113 in the packed rows) |
| Gap, passage swaps (`gap2`, `gap3`, `real_pass`) | not measured | not measured | cap in all three | cap in all three | cap, cap, 4903 |
| Crush | counter only | counter only | works (42 enemy, 0 friendly) | 51 / 0 | 42 / 0 |
| Docks credits / waiting | identical to main | identical | identical | identical | identical |
| Suite with the mode active | 17 (16 real) | 17 | 17 | 17 | **199** |
| State in snapshot and hash | no | no | yes (+6 % entity keys; BM5 ceilings +9 %) | yes (+1 key) | yes |
| Determinism (two runs identical; mode `""` neutral) | yes | yes | yes | yes | yes |

What the numbers say (observations):

- **No variant passes the cap.** The shortfall is small on R1 (+0.00 to +0.13 ms over the cap) but present on four rows in every quiet run and on `COMBAT dense` in two of three. R2 and R3 are not better. In the browser every variant is +0.7 to +0.9 on the cap rows (the cap itself is native).
- **Fixed per-tick cost explains `hordes300`; the movement rows have two parts.** `hordes300` has no blocking at all and costs +0.575 (R1); the profile (profiler on, see above) puts `begin_tick` at 0.16 to 0.17 ms and the cheap path at 0.25 to 0.52 ms there, though part of the cheap-path figure is profiler overhead. On the movement rows blocked-unit work (`guarded` + `rules`, 0.13 to 0.23 ms) exceeds the 0.01 to 0.13 ms overage by itself, as does the fixed part. Round 1's A had +0.386 on `hordes300`, so R1 costs more than round 1's A in the wrapper on that row. Possible contributors are the per-unit record in the snapshot, the crush lists built in `begin_tick` and the speed-matching hook in `_advance`; none was isolated. Not the same base, not the same features; a direct comparison needs the same tree.
- Cutting the blocked-retry work (R1's rule 3) did not make the movement rows cheap enough by itself, and R2's claim grid added cost without reducing blocking.
- Against round 1's A on the packed moves (different base) R1 has more blocked>150 units and deadlocks in `move_open` (143 / 121 against 131 / 60); in `move_dense` it has fewer blocked units (244 against 252) but more than twice the deadlocks (116 against 50). Neither finishes them. What R1 adds over A is that no order is dropped, state is in the snapshot, and crush and speed matching exist.

## Recommendation (a proposal; the user decides)

**None of R1, R2, R3 is ready to be the milestone as built, and none passes the cap; R2 should be dropped.**

- **R2 is strictly worse than R1** (on cost: +0.02 to +0.07 ms on every row; the jam data is mixed: deadlocks fall in `gap2`, `gap3` and `real_pass`, `real_pass` overlap falls from 15880 to 6496, but `gap2` overlap rises and three scenarios slow down). The user's "claim the next cell" hypothesis is not supported on this evidence: the claim only targets the blocked-retry cost, which is the smaller part of the total.
- **R1 is the base** if one continues. It matches the user's answers (right of way, squeeze-in, last resort on no progress, never give up, crush, speed matching, state in snapshot and hash) and lands 0.00 to 0.13 ms over the cap. The overage is small against both the fixed per-tick work and the blocked-unit work, so the next experiment is a cost experiment, not a rules experiment (inference, untested): trim the cheap path (the zone calls save less than the profile suggests, see above), merge the per-class grid fills in `begin_tick`, skip the grid for an all-infantry pass-through, re-measure against r0 in the same interleave. Whether that closes 0.1 ms is a hypothesis; nothing here tests it. Trimming blocked-unit work instead is the other candidate.
- **R3's near-enough stop** completes two jams R1 leaves open (`dw_group50`, `real_pass`) and lowers deadlocks, at the price of units that stop off their goal, worse packed-move overlap, one unique-cell test that needs a rewrite (183 checks) and a skirmish match that no longer ends (`Fm1`). It changes no cost. Whether the stop is wanted is rule conflict (b), not a cost question.
- **The packed 300-unit move still does not finish under any variant**, so `run_benchmark.sh` cannot pass as is. That is the arrival packing question (round 1 open question 1) again, not a mechanics bug: the near-enough stop and the unfinished move are the two ends of it. It needs a decision before the real gate can be met.
- **The cap row set** should be confirmed (open question 1); it changes no verdict here.
- A **Steam Deck run** was planned only if a variant passed the cap on the Mac; none did, so it was not done.

## What was NOT prototyped (round 2)

- Column group moves, factory exit, building-placement move-away, aircraft, fog, "keep formation", multi-cell footprints (out of scope per the plan).
- Heroes (no hero kind exists; "never heroes" is not exercisable), crush by infantry walking into a crusher, a crushed unit stops acting at once (shortcut).
- Salvage on crushed units (infantry only, not needed).
- OpenRA's "temporary blocker" exemption in R3; B's give-up (removed); the planned own FNV state hash (the digest is `Dictionary.hash` plus `core_check`).
- No optimisation pass beyond R1's cheap path and one-read wait (Profiler zone calls left in, grid fills not merged).
- Not measured: Steam Deck, Chrome, Safari, Linux or Windows determinism, a rendered benchmark, cost of `r2off` (traces and suite identical to r0, not timed), supply-truck pass-through against the real economy beyond the docks scenarios.
- Combat guard interaction for stepped-aside units in an armed fight: not exercised.

## Open questions (round 2)

1. **Which rows does the cap cover?** The answer text on main says "all five rows" and lists six (HEADLESS open and dense, docks, COMBAT open and dense, `hordes300`). This part reports six; `docks` passes in every variant, so no verdict changes.
2. **`COMBAT dense` is on the line** for R1 (+0.498, +0.513, +0.520 in three quiet interleaves). Is a miss inside the +-0.03 noise a miss?
3. **"Quiet" machine.** Load below 1.0 was unreachable; the user already accepted load about 1.4 without other heavy load as the quiet baseline (recorded for completeness, not a question). R0 and the first R1 pass were measured with other heavy load running and are marked "loaded".
4. **Rule conflict (a):** stepped-aside stays against keeps its reserved cell. The data does not decide it (`spreads` 0).
5. **Rule conflict (b):** near-enough stop against never give up; is OpenRA's radius of 8 cells acceptable, and does an Fm1-style match that never ends mean the stop needs a different form?
6. **Crusher list:** Medium Tank added (`china_light_vehicle`), light vehicles and the helicopter excluded; heroes cannot be tested. The list is a proposal.
7. **The margin** (+0.40 ms) for skipping R2 is the plan's number, not the user's.
8. **Packed 300-unit moves.** All variants hit the cap or stop short; `run_benchmark.sh` fails on `run_movement.gd:82`. Change the benchmark destinations, relax packing, or accept near stops?
9. **Per-unit state in the snapshot** adds about 33 nodes per unit (+9 % snapshot nodes, BM5 ceilings): raise the ceilings with a ledger row, or trim the record (the `order` and `resume` copies)?
10. **Pins and behaviour tests.** 17 lines fail under R1 and R2 (S8, G3 x2, P3 x2, BM5 x4, BM6, C11, six pins), 199 under R3 (the 183 are one unique-cells test). Which are rewritten, which reflect behaviour the user does not want (G3 and P3 especially)?
11. **Fixed cost.** Is it acceptable to trim profiling hooks and merge grid fills as the next step, or does the design need a different structure (for example skipping the grids when no vehicle is near)?
12. **Hash.** The state hash is still `Dictionary.hash` plus `core_check`; the per-unit record's snapshot cost was measured only through that hash (`hash_ms` is noisy across runs).
13. **Firefox.** The user's own Firefox (PID 85301) was gone at the end of the browser run; the scripts did not target it, but the cause is unknown. Tabs from round 1 may also be open.
14. **Steam Deck** run only if a variant first passes the cap on the Mac.

## Reproduce (round 2)

All commands from the spike worktree. One Godot process at a time (lock directory `AW2/godot.lock`, `mkdir` / `rmdir`). Every suite or benchmark call: output to a file, tool timeout 600000 ms. Helper scripts are in `AW2/scripts/` (outside the repo).

```sh
# measured trees: git archive plus asserted mode edit (mktree.sh LABEL SHA MODE)
sh $AW2/scripts/mktree.sh r0 ea1fe2b ""                 # then copy the harness files from 4223b55 (identical to the files measured)
git show 4223b55:game/benchmarks/run_avoidance.gd > $AW2/trees/r0/game/benchmarks/run_avoidance.gd
git show 4223b55:game/scripts/debug/avoidance_scenarios.gd > $AW2/trees/r0/game/scripts/debug/avoidance_scenarios.gd
sh $AW2/scripts/mktree.sh r1 93866c6 r1
sh $AW2/scripts/mktree.sh r2 bca8316 r2
sh $AW2/scripts/mktree.sh r3 8c2aa35 r3
# the tree copies of the night were built from the same trees as these commits (tree hashes equal, see Commits)

# one interleaved cost slot (bench_runner + run_combat), then the table
sh $AW2/scripts/cost1.sh r0 1 $AW2/logs/mine; sh $AW2/scripts/cost1.sh r1 1 $AW2/logs/mine   # r0 2, r1 2, r0 3, r1 3 as separate calls
python3 -I $AW2/scripts/table.py $AW2/logs/mine r0 r1

# real gate, harness, determinism
sh $AW2/trees/r1/tools/run_benchmark.sh > $AW2/logs/mine/bench.log 2>&1; echo "exit=$?" >> $AW2/logs/mine/bench.log
godot --headless --path $AW2/trees/r1/game --script res://benchmarks/run_avoidance.gd -- --mode r1 --trace $AW2/traces/mine-1 > $AW2/logs/mine/jam-1.log 2>&1
godot --headless --path $AW2/trees/r1/game --script res://benchmarks/run_avoidance.gd -- --mode r1 --trace $AW2/traces/mine-2 > $AW2/logs/mine/jam-2.log 2>&1
diff -r $AW2/traces/mine-1 $AW2/traces/mine-2                     # empty
godot --headless --path $AW2/trees/r1/game --script res://benchmarks/run_avoidance.gd -- --mode r1 --profile > $AW2/logs/mine/profile.log 2>&1
(cd $AW2/trees/r1 && sh tools/run_tests.sh > $AW2/logs/mine/suite.log 2>&1)

# other modes: --mode r2, --mode r3; neutrality: tree with mode "" and --mode off, diff -r against $AW2/traces/r0-1
```

Browser (`AW2/scripts/web1.sh LABEL N` runs one result in a dedicated Firefox profile, `AW2/scripts/web_table.py` builds the table) and screenshots (`AW2/scripts/shots.sh`, with the scratch scripts `AW2/checks/avoid_shot.gd` and `avoid_shot_overlay.gd` copied into `game/` while running and deleted with their `.uid` files afterwards; the run writes to the absolute `AW2/shots/` path in the script) follow round 1's method above. Lint: `sh tools/run_lint.sh` and `sh tools/run_warnings.sh` passed after each build (the R1 build needed the commit first: `run_warnings.sh` iterates `git ls-files` and failed on the deleted-but-uncommitted `avoid_reserve.gd`).

# Round 3 (2026-11-10)

Status: **MEASURED, EVIDENCE ONLY. No design decision, nothing merged, nothing pushed, nothing on main.** Branch `spike-avoidance`, rebased onto main `d90128b`. The spec is the round 3 handoff `avoidance-round3-prompt.txt` (private); the user's answers are in [design answers](design-answers-2026-11-08.md#unit-avoidance-behaviour) (sub-list "After round 2") and [scope](design-answers-2026-11-08.md#unit-avoidance-scope).

Result against the cap (+0.5 ms p95 on every 300-unit row, strict median rule, no noise allowance), measured quiet (no other heavy load, 1-minute load 1.05 to 1.41): **R1t, R1 with cost changes only and identical traces, passes five of six rows and misses `HEADLESS dense` by 0.043 ms (+0.543).** Cost work alone did not bring R1 under the cap. R1 on the same base and legs misses five rows (docks passes). The browser run is skipped: native cap missed.

## Where everything lives (round 3)

Numbers in this part come only from the raw results and logs, which are **outside the repo**. `AW3` is round 3's working directory.

| What | Path |
|---|---|
| Execution plan (planner) | `AW3/plan.md` |
| Results | `AW3/results/commits.txt`, `rebase-map.txt`, `L-acceptance.txt`, `R1t-alias.txt`, `R1t-gate.txt`, `R1t-jamtable.txt`, `cost.txt`, `cost-table.txt`, `r0-legs.txt`, `legs-table.txt`, `profile-r1t.txt`, `bench.txt`, `web.txt` |
| Raw logs | `AW3/logs/<L,R1t,R1tgate,cost,legs,profile,bench,jam,suite>/`, `AW3/logs/R1t-alias.log` |
| Determinism traces | `AW3/traces/<r0-1,r1-1,r1-2,r1t-1,r1t-2,r1toff-1>/` |
| Measured trees | `AW3/trees/<r0,r0old,r1,r1t,r1toff>` (`TREE` file holds the SHAs) |
| Check scripts (scratch, not in the repo) | `AW3/checks/avoid_r1t_check.gd`; `avoid_r1_check.gd` (round 2's, unchanged) |
| Helper scripts | `AW3/scripts/` (`mktree.sh`, `mktree0.sh`, `cost1.sh`, `cost3.sh`, `table.py`, `jam.sh`, `bench.sh`, `r1tcheck.sh`, `Lacc.sh`) |

## Commits

On `spike-avoidance` (all local, none pushed), `AW3/results/commits.txt`:

| Commit | Content | Mode edit of the measured copy |
|---|---|---|
| `47f4a9e` (`LEGS`) | benchmark legs in four groups; scenarios `packed_open`, `packed_dense` (4 files, +33/-6) | none |
| `dbe3580` (`R1T`) | R1t: `avoidance.gd` only (+112/-60) | `static var mode = "r1t"` (a label: any non-empty mode other than `r2`/`r3` runs the R1 rules) |

**Rebase onto `d90128b`** (old base `ea1fe2b`, `AW3/results/rebase-map.txt`; no conflicts). Old to new SHA, same subjects:

| Old | New | Content |
|---|---|---|
| `3014dcf` | `2aa32a2` | jam harness (round 1) |
| `041408b` | `bde9a40` | approach A |
| `d34512e` | `52e1233` | approach B |
| `9f7659e` | `d238a8a` | round 1 note |
| `4223b55` | `aafd0cf` | round 2 harness |
| `93866c6` | `099a5b5` | R1 |
| `bca8316` | `423c004` | R2 |
| `8c2aa35` | `885f8f7` | R3 |
| `540ac6a` / `e9950c8` / `ecbb2dc` | `a7be3e5` / `c5d7ee2` / `7c6a85c` | round 2 evidence note, its fixes, the quiet `run_benchmark.sh` record (old head) |

The SHAs written in the round 1 and round 2 parts above are the old column. Game code of R1 is identical before and after the rebase (`game/scripts` same).

**Measured trees** (all built from branch commits or main plus branch files, each has a `TREE` file):

| Label | Built from | Mode |
|---|---|---|
| `r0` | main `d90128b` game code plus the five harness files (`movement_workload.gd`, `run_movement.gd`, `bench_runner.gd`, `avoidance_scenarios.gd`, `run_avoidance.gd`, with `.uid`) from `47f4a9e` | harness `--mode off` |
| `r0old` | same, harness files from `7c6a85c` (old one-anchor legs) | `--mode off` |
| `r1` | `47f4a9e` | `r1` |
| `r1t` | `dbe3580` | `r1t` |
| `r1toff` | `dbe3580` | `""` |

## Units and method

- As round 2: cells, 30 ticks per second, `tick_ms` p95/p99 over 1800 ticks after a 300-tick warm-up, median of 3 interleaved `r0, r1, r1t` per round, delta = tree median minus r0 median on unrounded values, Godot 4.7.2 headless on the same Mac. Cross-platform determinism not verified.
- **Verdict rule** (user, "After round 2"): a row passes only if the median delta p95 against r0 is at most +0.500 ms. No noise allowance, no margin.
- **Six cap rows:** HEADLESS movement open and dense (new legs), COMBAT docks, COMBAT open, COMBAT dense, COMBAT `hordes300`.
- **Load.** `uptime` and a check for other heavy processes around each run. No run saw other heavy load (the `pgrep` lines in `logs/cost/load.txt` match only the agent's own monitor shell). 1-minute load 1.05 to 1.41 in the cost runs, up to 2.4 in the gate runs (suite). No run is labelled loaded.
- `cost-table.txt` also holds a `BENCH-COMBAT` row set from the same runs (the `bench_runner` pass of the same rows); `cost.txt` and the tables here use the `COMBAT` rows (for example COMBAT open r0 p95 1.860 against `BENCH-COMBAT` 1.862); no verdict differs.

## Step L: benchmark legs

Today a leg is one move of all 300 units to one anchor. **New legs** (`LEGS`, `movement_workload.gd` `issue_groups`): the same 300 units and layouts, every leg still crosses the map with all 300; each leg issues **4 move commands on the same tick**, one per group of 75 units (ids sorted, group k = ids[75k .. 75k+74], start ids are row-major so a group starts as a band of rows). Anchors, alternating as before:

| Leg | Anchors (group 0 to 3) |
|---|---|
| even (A side, around old anchor 52.5, 48.5) | (46.5, 42.5), (58.5, 42.5), (46.5, 54.5), (58.5, 54.5) |
| odd (B side, around old anchor 11.5, 9.5) | (5.5, 3.5), (17.5, 3.5), (5.5, 15.5), (17.5, 15.5) |

Same anchors for open and dense (all A anchors lie east of the dense walls at x 26, 34, 42, so every leg still crosses all three).

**Why this split** (`plan.md`, decided from geometry before any run, not from variant results): destination allocation fills a disc around the anchor, so 300 units make a disc of radius about 9.8 cells and the innermost destination is about 10 cells deep. 4 groups of 75 is the smallest even split that halves that depth (radius about 4.9); anchors 12 cells apart leave a lane of about 2 cells between neighbouring discs; 4 control groups for 300 units is a plausible player action. `issue_leg` is unchanged (tests BM2, BM3, BM5, BM6, the rendered `movement_benchmark.gd` and `run_profile.gd` use it). `settled()`, `_valid` (3000 ticks per leg) and the `unique_destinations == 300` check are unchanged. The old one-anchor move stays as the jam scenarios `packed_open` and `packed_dense`.

**Acceptance on r0, before any variant was timed** (`L-acceptance.txt`, no other heavy load, load 1.4 to 2.1): `run_benchmark.sh` in `r0`: exit 0, `BENCHMARK PASSED 2`, `COMBAT BENCHMARK PASSED 10`, `LOCKSTEP BENCHMARK PASSED 1`, both HEADLESS lines `legs=2 unique_destinations=300`, no `leg exceeded`. Jam run on r0 (`--mode off`, limit 3000 per leg): `move_open` 2459 ticks, `move_dense` 2519 (old packed: `packed_open` 2331, `packed_dense` 2369), blocked, deadlock and `status_blocked` 0, final overlap 0. The legs are frozen from there and apply identically to every tree.

## R1t: R1 with cost changes only (`dbe3580`)

No rule change. Spec: trim the cheap path, merge the per-class grid fills in `begin_tick`, skip the grid when no vehicle takes part. As planned in `plan.md` (built from the plan, change stat above; the code is in the commit):

- **(a) Cheap path.** Profiler zone calls `avoid.cheap` and `avoid.guarded` removed from the per-unit path (`avoid.begin_tick`, `avoid.rules`, `avoid.crush` kept); a per-id class-bits cache replaces `info(unit.kind)` (reset when the `Simulation` instance changes); `index_of` arithmetic inlined; one shared empty `kind_def` instead of `{}` per call.
- **(b) Grid fills.** The five per-class arrays (`vehicle_at`, `infantry_at`, two heads, `reserved`) become one `PackedInt32Array` with five planes: one `resize` and one `fill(0)` per tick. Claim grids (R2) stay separate.
- **(c) Skip when no vehicle.** `begin_tick` scans the ids through the class cache; with no vehicle the per-unit loop is skipped and the grid built lazily on the first reader (`_arrived`, `_wake`, `_guarded`), replaying the tick's upkeeps in order (zone `avoid.lazy_build`). It can apply only to `hordes300`: the movement workload is Scout Cars, COMBAT open and dense have tanks, docks has trucks (plan question 1 below).

**Alias question answered** (`R1t-alias.txt`, Godot 4.7.2 scratch script): `var g: PackedInt32Array = <static array>` (also via a ternary) is a reference, `g[i] = v` writes the static array. R1's grid upkeep in `_entered` **is effective**; there is no latent quirk (plan question 4 is moot), and R1t replays the upkeep for real.

### Invariant gate (`R1t-gate.txt`, all PASS)

| Check | Result |
|---|---|
| Traces `--mode r1` on `r1` against `--mode r1t` on `r1t`, 15 scenarios (full state digest every tick, plus the stats sum) | `diff -r` empty, including `hordes300`, `packed_open`, `packed_dense` |
| Two runs each | `r1-1` == `r1-2`, `r1t-1` == `r1t-2` |
| Mode `""` neutral: `r1toff` (`--mode off`) against `r0` (`--mode off`) | traces `diff -r` empty |
| `avoid_r1t_check.gd` on `r1` and `r1t` (5 cases: all-infantry spread, infantry then a tank joins (lazy to eager), two sims with ids reused by other kinds (cache reset), crowd, converge) | outputs identical, 3852 per-tick CHECK lines plus 3 summary lines, `R1T CHECK DONE 3852`, no FAIL; `spreads` 1 in "spread", 6 in "crowd" (0 in every jam scenario) |
| `avoid_r1_check.gd` (round 2's, unchanged) on `r1t` | `R1 CHECK PASSED 26` |
| Suite, `r1` compiled in | CASES 610, CHECKS 669809, FAILURES 17, exit 1 |
| Suite, `r1t` compiled in | CASES 610, CHECKS 669809, FAILURES 17, sorted FAIL lines identical to `r1` |
| Suite, `r1toff` and `r0` | CASES 610, CHECKS 137309, FAILURES 0 on both |

The 17 lines (same in `r1` and `r1t`): BM5 x4 (node ceilings), BM6, C11, Cs1, Fm1, G3 x2, P3 x2, S1 x2, S8, TB3, TB4. Same tests as round 2's list, so its causes and rewrites apply; main has 610 cases now (609 in round 2). Lint and warnings passed on both code commits (`AW3/logs/L/lint.log`, `AW3/logs/R1t/lint.log`: "Success: no problems found"; the warnings logs: `WARNINGS CHECKED 124 FILES`).

**Untested: the replay in (c).** On a vehicle-free tick the replay of the tick's moves changes only the infantry plane, which is read there only by sidestep and side-cell checks after a spread; spreads are 0 in all 15 jam scenarios, and deliberately breaking the replay or the start-cell use changed no check output (implementer's report, confirmed by the reviewer's code reading). So no check covers the replay; its equivalence to R1 rests on reading the code. A covering check needs a spread whose side-cell candidates include a cell an earlier-id infantry entered the same tick.

## Cost (`cost.txt`, `cost-table.txt`)

Quiet, median of 3, interleaved `r0, r1, r1t` per round (9 runs). ms. Verdict r1t: PASS iff delta p95 at most +0.500.

| Row | r0 p95 / p99 (spread p95) | r1 p95 / p99 | delta p95 r1 | r1t p95 / p99 | delta p95 / p99 r1t | r1t minus r1 (p95) | p99 r1t minus r1 | Verdict r1 | Verdict r1t |
|---|---|---|---|---|---|---|---|---|---|
| HEADLESS open | 0.688 / 0.848 (0.005) | 1.200 / 1.253 | +0.512 | 1.112 / 1.171 | +0.424 / +0.323 | -0.088 | -0.082 | FAIL | PASS |
| HEADLESS dense | 0.681 / 0.873 (0.004) | 1.309 / 1.389 | +0.628 | 1.224 / 1.292 | **+0.543** / +0.419 | -0.085 | -0.097 | FAIL | **FAIL** |
| COMBAT open | 1.860 / 2.205 (0.012) | 2.375 / 2.633 | +0.515 | 2.296 / 2.563 | +0.436 / +0.358 | -0.079 | -0.070 | FAIL | PASS |
| COMBAT dense | 1.805 / 2.098 (0.020) | 2.319 / 2.625 | +0.514 | 2.240 / 2.549 | +0.435 / +0.451 | -0.079 | -0.076 | FAIL | PASS |
| COMBAT docks | 0.558 / 0.576 (0.002) | 0.618 / 0.634 | +0.060 | 0.612 / 0.627 | +0.054 / +0.051 | -0.006 | -0.007 | PASS | PASS |
| COMBAT `hordes300` | 2.824 / 3.333 (0.015) | 3.395 / 3.905 | +0.571 | 3.163 / 3.707 | +0.339 / +0.374 | -0.232 | -0.198 | FAIL | PASS |

- **R1t is cheaper than R1 on every row**: p95 -0.079 to -0.088 on the four movement and COMBAT open/dense rows, -0.232 on `hordes300` (where (c) applies), -0.006 on docks. That is not enough on `HEADLESS dense`, which misses by 0.043 ms. No row is inconclusive; the largest r0 spread is 0.020 and the miss is over twice that.
- **R1 on the rebased base and new legs reproduces round 2**: deltas +0.512 / +0.628 / +0.515 / +0.514 / +0.571 against round 2's +0.513 / +0.623 / +0.515 / +0.498 / +0.575 (quiet run), within 0.016.
- **Legs issued in the window (HEADLESS open / dense, same in every run): r0 2 / 2, r1 1 / 1, r1t 1 / 1.** `bench_runner.gd:49` prints `legs = leg + 1`, i.e. legs issued, not finished: r0 finishes its first leg and is part way through the second; r1 and r1t never finish the first leg in the 2100 ticks and stay jammed for the whole window. **Caveat: the HEADLESS deltas compare different work** (r0's window includes a re-command and its path requests, the variant's a standing jam); the direction of the bias is unknown. The strict verdict stands as measured.
- **The COMBAT open and dense rows also compare different work**: avoidance changes the fight (`cost-r0-1.log` against `cost-r1t-1.log`: COMBAT dense shots 5585 / 4207, deaths 203 / 101; COMBAT open shots 5035 / 6893). Only `hordes300` and docks have identical counters on r0, r1 and r1t, so `hordes300` is the cleanest like-for-like row.
- **`run_combat.gd` exit codes** (3 runs each): r0 0, 0, 0; r1 1, 1, 1; r1t 1, 1, 1. Exit 1 is `Combat stress ceiling exceeded` for `open` and `hordes300` in every r1 and r1t run (ceilings p95 / p99: `open` 2.1 / 2.59, `hordes300` 3.07 / 4.05; r1t p95 `open` 2.296 and `hordes300` 3.163 exceed). Exceeded, recorded, nothing loosened. `bench_runner` exit 0 in all 9 runs.
- Other rows, p95 r0 / r1 / r1t: contact 1.154 / 1.315 / 1.294, skirmish3v3 1.300 / 1.584 / 1.547, transports 1.071 / 1.225 / 1.196, defences 0.793 / 0.916 / 0.857, ramp 0.647 / 0.789 / 0.782, frc 0.825 / 1.225 / 1.204, TEAM 2.152 / 2.766 / 2.630 (`cost-table.txt`).

## r0 on old and new legs (`r0-legs.txt`, `legs-table.txt`)

Median of 3, same session (6 runs, no other heavy load, load 1.1 to 1.4), p95 / p99 ms:

| Row | r0old (`7c6a85c`, one anchor) | r0 (`47f4a9e`, four groups) | delta p95 | legs old / new |
|---|---|---|---|---|
| HEADLESS open | 0.688 / 0.850 | 0.695 / 0.849 | +0.007 | 2 / 2 |
| HEADLESS dense | 0.681 / 0.880 | 0.690 / 0.875 | +0.009 | 2 / 2 |
| COMBAT open (control) | 1.865 / 2.204 | 1.865 / 2.202 | +0.000 | - |
| COMBAT dense (control) | 1.799 / 2.123 | 1.789 / 2.107 | -0.010 | - |

The movement baseline shifts by +0.007 and +0.009 ms, inside the r0 spread (0.009 to 0.013); the control rows do not move beyond 0.010. The new legs do not change r0's cost. Against the [performance ledger](performance.md) row G1 (movement open / dense, `run_movement.gd:74`, n 13 on `46020ab`): median p95 / p99 0.708 / 0.856 and 0.686 / 0.890; the new-leg r0 values (0.695 / 0.849, 0.690 / 0.875) sit inside that history, far under the enforced budget 1.82 / 3.64 (T8). R1t's 1.112 and 1.224 p95 are also under that budget; the cap here is the +0.5 delta, not the budget.

## What costs most (`profile-r1t.txt`, one run, mode `r1t`, `--profile`)

Mean ms per tick; share of `step`; calls per tick. R1t has no `avoid.cheap` or `avoid.guarded` zones.

| Scenario | `step` | `step.advance` | `avoid.begin_tick` | `avoid.rules` | `avoid.lazy_build` |
|---|---|---|---|---|---|
| `move_open` | 0.882 | 0.807 (91.5 %) | 0.135 (15.3 %) | 0.036 (4.1 %), 3.42 calls | none |
| `move_dense` | 1.000 | 0.925 (92.5 %) | 0.136 (13.5 %) | 0.082 (8.2 %), 5.23 calls | none |
| `hordes300` | 2.257 | 1.228 (54.4 %) | 0.015 (0.7 %) | none | 0.020 (0.9 %), 0.15 calls |

- **Profiler overhead caveat.** The shares come from a run with the Profiler enabled; each zone call adds clock reads, so small zones with many calls are inflated. Step p50 profiled against the unprofiled cost run (r1t run 1): `move_open` 0.872 against 0.875, `move_dense` 0.988 against 0.994, `hordes300` 2.269 against 2.271 ms, i.e. no overhead visible in the median, but the windows differ (6000 / 2100 ticks against 1800 sampled), so the shares are indicative only. (The file compares to the cost run, not to the jam run as the plan said.)
- On the movement rows `step.advance` (the movement itself, with the avoidance wrapper inside it) is over 90 % of the step; the fixed grid build is 0.135 ms; blocked-unit rules 0.04 to 0.08 ms. R1's round 2 profile (older base, old legs, each zone call costed) had `begin_tick` at 0.156 to 0.158 ms on the movement rows and 0.172 on `hordes300`; R1t has 0.135 and 0.015, partly because (c) skips the loop on `hordes300` (the lazy build runs on 0.15 calls per tick). Different base, legs and run: indicative only.
- This does not say where the remaining 0.043 ms on `HEADLESS dense` sits; no further zone split was run.

## `run_benchmark.sh` and `run_combat.gd` (`bench.txt`)

Same session, no other heavy load, load 1.3 to 1.4:

| Tree | `sh tools/run_benchmark.sh` |
|---|---|
| r0 | exit 0 (`BENCHMARK PASSED 2`, `COMBAT BENCHMARK PASSED 10`, `LOCKSTEP BENCHMARK PASSED 1`) |
| r1 | exit 1, first failing line (log line 23): `ERROR: Benchmark leg exceeded 3000 ticks` (`run_movement.gd:82`, `_valid`) |
| r1t | exit 1, same first failing line |

Splitting the destinations into four groups does not make the move finish under R1 or R1t (the first leg never finishes; `legs` counts legs issued). `run_combat.gd` exit codes: see the cost part.

## Jams (`R1t-gate.txt`, `R1t-jamtable.txt`; cap 6000 ticks, one deterministic run each, r0 / r1 / r1t)

Same scenarios as round 2 plus `packed_open` and `packed_dense` (the old one-anchor move) while `move_open` and `move_dense` now use the split legs. `last_resorts` is absent in the r0 harness output. `r1` and `r1t` columns are identical (trace equality).

| Scenario | completion | blocked>150 units | deadlocks | last resorts r1 / r1t | orders dropped | final overlap pairs |
|---|---|---|---|---|---|---|
| `move_open` (split legs) | 2459 / cap / cap | 0 / 160 / 160 | 0 / 113 / 113 | 40 / 40 | 0 / 0 / 0 | 0 / 17 / 17 |
| `move_dense` (split legs) | 2519 / cap / cap | 0 / 243 / 243 | 0 / 83 / 83 | 54 / 54 | 0 / 0 / 0 | 0 / 0 / 0 |
| `packed_open` (old one-anchor move) | 2331 / cap / cap | 0 / 143 / 143 | 0 / 121 / 121 | 66 / 66 | 0 / 0 / 0 | 0 / 3 / 3 |
| `packed_dense` (old one-anchor move) | 2369 / cap / cap | 0 / 244 / 244 | 0 / 116 / 116 | 60 / 60 | 0 / 0 / 0 | 0 / 1 / 1 |
| `docks` | fixed | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| `docks_traffic` | fixed | 0 / 1 / 1 | 0 / 0 / 0 | 2 / 2 | 0 / 0 / 0 | 9 / 1 / 1 |
| `hordes300` | fixed | 0 / 0 / 0 | 0 / 0 / 0 | 11 / 11 | 79 / 79 / 79 | 0 / 0 / 0 |
| `dw_exits` | 1038 / 2287 / 2287 | 0 / 10 / 10 | 0 / 1 / 1 | 21 / 21 | 0 / 0 / 0 | 0 / 0 / 0 |
| `dw_docks` | fixed | 0 / 0 / 0 | 0 / 0 / 0 | 3 / 3 | 0 / 0 / 0 | 10 / 1 / 1 |
| `dw_choke` | 1220 / 1706 / 1706 | 0 / 2 / 2 | 0 / 0 / 0 | 78 / 78 | 0 / 0 / 0 | 0 / 0 / 0 |
| `dw_group50` | 2736 / cap / cap | 0 / 5 / 5 | 0 / 2 / 2 | 138 / 138 | 0 / 0 / 0 | 0 / 0 / 0 |
| `gap2` | 1231 / cap / cap | 0 / 46 / 46 | 0 / 50 / 50 | 38 / 38 | 0 / 0 / 0 | 0 / 5 / 5 |
| `gap3` | 1231 / cap / cap | 0 / 39 / 39 | 0 / 41 / 41 | 69 / 69 | 0 / 0 / 0 | 0 / 14 / 14 |
| `real_pass` | 1557 / cap / cap | 0 / 40 / 40 | 0 / 39 / 39 | 63 / 63 | 0 / 0 / 0 | 0 / 5 / 5 |
| `crush_mix` | 1366 / 2017 / 2017 | 0 / 1 / 1 | 0 / 0 / 0 | 5 / 5 | 0 / 0 / 0 | 0 / 0 / 0 |

- **The split legs still hit the cap under R1 and R1t**: `move_open` and `move_dense` (four groups) do not finish in 6000 ticks, same as the old packed move. Splitting the destinations did not remove the jam; it is not only the single-anchor depth.
- **Given-up orders stay 0** everywhere except `hordes300`, where 79 equals r0 (combat chase, the round 2 baseline). `gave_up` is 0 in every scenario and tree.
- Docks, `docks_traffic` and `dw_docks`: credits and waiting ticks were not tabulated in the result files this round (the round 2 identity is not re-established here).
- Overlap is lower under R1 and R1t than on r0 in the docks scenarios (`docks_traffic` 9 to 1, `dw_docks` 10 to 1) and higher in the capped movement ones (`move_open` 0 to 17, `gap3` 0 to 14).
- Only the columns above are in the round 3 result files; stall150, peak overlap, off-goal, `follows` and similar columns from round 2 were not tabulated this round.

## Browser

`web.txt`: **skipped: native cap missed.** (Rule: only if R1t passes all six native rows; it misses `HEADLESS dense`.)

## Recommendation (a proposal; the user decides)

- **Cost work alone does not close the cap**: R1t trims 0.08 to 0.09 ms from the movement and COMBAT open/dense rows and 0.23 ms from `hordes300`, without any trace difference, and still sits 0.043 ms over on `HEADLESS dense` (on a row where the variant stays jammed while r0 finishes a leg). Another cost round (more trimming of `begin_tick`, `step.advance` internals) is not what this evidence points to; it would be another variant.
- **Per the design answers ("After round 2"), the next step is the user's design brainstorm, not another variant.** Inputs for it: (1) R1t is a cheaper form of R1 with identical behaviour, so any R1-based design should start from the R1t code, not R1; (2) the move still does not finish with four groups, so the jam is a rule behaviour (packing and last resort, rule conflicts of round 2) rather than the benchmark's shape; `run_benchmark.sh` cannot pass as is; (3) (c) helps only the vehicle-free row, so a per-region skip ("grid only near vehicles") is a structure question; (4) the 17 suite lines, BM5 ceilings (+9 % nodes) and the cap row set are decisions from round 2 that still stand.
- Nothing here argues for merging; the prototypes stay on the branch.

## What was NOT done (round 3)

- Steam Deck (the user, only after a native pass; none).
- Browser (skipped: native cap missed).
- Screenshots (no behaviour change).
- Any rule experiment; R2 and R3 were not re-measured (their code paths stay compiled and untouched).
- Linux or Windows determinism; a rendered benchmark; a new performance ledger row (spike evidence, not a gate); hash cost (`hash_ms`) and snapshot cost of R1t; a zone split for the remaining `HEADLESS dense` overage.

## Open questions (round 3)

1. **(c) moves only `hordes300`.** Was a per-region skip ("grids only near vehicles") meant? That is a structure question for the brainstorm (planner's question 1, open).
2. **"Merge the per-class grid fills."** The fills are native and cheap; the plan merged five arrays into one plane array and the loop's class branch into one path. If something else was meant (for example folding the grid pass into `step()`'s id loop), say so (planner's question 2, open).
3. **Like-for-like cost rows.** +0.543 on `HEADLESS dense` is a miss under the user's strict rule. But the HEADLESS rows (variant jammed, r0 re-commanding) and COMBAT open and dense (a different fight) compare different work; only `hordes300` and docks do the same work on every tree. Should the cap be judged on fixed-work rows in the next design?
4. **The `run_combat.gd` ceilings** (`open` 2.1, `hordes300` 3.07) are exceeded by r1 and r1t (and are separate from the +0.5 cap). Keep, or re-derive for avoidance?
5. **Performance ledger.** Looked up (row G1, see "r0 on old and new legs"): the new legs keep r0 inside the ledger history; no new ledger row was written (spike evidence).
6. **Settled by the coordinator (readings, flag if wrong):**
   - Two packed rows: `packed_open` and `packed_dense`, as round 2 reported both (planner's question 3; the spec says "row").
   - `r0` is main's archive plus the five harness files from `LEGS` (and `r0old` from `7c6a85c`), not one branch commit, as in round 2; every file comes from a branch or main commit (question 5).
   - "Given-up orders must stay 0": equal to r0 on `hordes300` (79, combat chase), 0 elsewhere (question 6).
   - Suite count on this base: whatever `r1` gives (17 lines, 610 cases); the gate is `r1t == r1` (question 8).
   - The rendered `movement_benchmark.gd` and `run_profile.gd` keep the packed legs; neither is measured this round. Switch them if the legs ever leave the spike (question 7).
   - **Question 4, the alias, was answered: no quirk** (`R1t-alias.txt`); R1's grid upkeep writes the static array.

# Round 4 (2026-11-10)

Status: **MEASURED, EVIDENCE ONLY. No design decision, nothing merged, nothing pushed, nothing on main.** Branch `spike-avoidance`, rebased onto main `e62a7b0` (old base `d90128b`). Spec: the [round 4 plan](../superpowers/plans/2026-11-10-avoidance-round4-spike.md) and the user's answers in [design answers](design-answers-2026-11-08.md#unit-avoidance-behaviour) (sub-list "After round 3"). **Narrowed (user, 2026-11-10): only `s1` and `s3` were built.** Tasks 3 and 4 (`s1x`, `s2`) were skipped because units will path on a finer grid and drive at any angle ([Movement and pathing](design-answers-2026-11-08.md#movement-and-pathing-user-2026-11-10)), which makes the one-cell blocking rules moot. The feel session (Task 7) ran with the user on 2026-11-10 (see "Feel session").

Result in one line: **neither variant makes a packed 300-unit move finish; both cost the same as R1t (within 0.02 ms) and miss the cap on the same single row (`HEADLESS dense`, +0.540 / +0.537 against R1t's +0.538).** `s1` finishes `dw_group50`, which R1t does not. Browser skipped (no variant passes all six rows).

## Where everything lives (round 4)

`AW4` is round 4's working directory, outside the repo.

| What | Path |
|---|---|
| Results | `AW4/results/STATE.md`, `rebase-map.txt`, `commits.txt`, `s1-jam.txt`, `s3-jam.txt`, `cost.txt`, `bench.txt`, `suite.txt`, `summary.txt` |
| Raw logs | `AW4/logs/<t1,t2,t5,t6>/` (`t6/cost`, `t6/bench`, `t6/suite`) |
| Determinism traces | `AW4/traces/<t1-off,t1-r1t,t2-off,t2-r1t,t2-s1-1,t2-s1-2,t5-off,t5-r1t,t5-s1,t5-s3-1,t5-s3-2>/` |
| Check scripts (scratch, not in the repo) | `AW4/checks/s1_check.gd`, `s3_check.gd`, `s3_dbg.gd` |
| Helper scripts | `AW4/scripts/` (copied from `AW3/scripts/`; `mkmode.sh` sets the compiled mode) |

## Commits

On `spike-avoidance` (local, none pushed), `AW4/results/commits.txt`:

| Commit | Content |
|---|---|
| `a018821` | mode flags `goal_order`, `cross_pass`, `swapping`, `columns`; five new counters; harness prints them (2 files, +8/-2). `s1` and `s3` set `goal_order`, `s3` sets `columns`; `cross_pass` and `swapping` stay false (`s1x`, `s2` not built) |
| `f0a8c4f` | `s1`: `Allocation.reorder`, `Allocation.nearest_first`, `_assign_move` hook, `Avoidance.ensure_stats` (3 files, +79/-5) |
| `2053367` | `s3`: `avoid_column.gd`, `_build_columns`, `_column_route` (2 files, +87/-1). Its message names the failing scratch check |

**Rebase onto `e62a7b0`** (`AW4/results/rebase-map.txt` lists only the new SHAs; the old column is from the `spike-avoidance` reflog and the SHAs written in round 3's part above; no conflicts):

| Old | New | Content |
|---|---|---|
| `2aa32a2` | `e080e3b` | jam harness (round 1) |
| `bde9a40` | `d5f50f7` | approach A |
| `52e1233` | `29b1fdb` | approach B |
| `d238a8a` | `ca6e900` | round 1 note |
| `aafd0cf` | `0fa4a45` | round 2 harness |
| `099a5b5` | `a84c3f5` | R1 |
| `423c004` | `0f502db` | R2 |
| `885f8f7` | `a699913` | R3 |
| `a7be3e5` / `c5d7ee2` / `7c6a85c` | `e8c6ef0` / `11addbf` / `0a4f175` | round 2 note, its fixes, the quiet `run_benchmark.sh` record |
| `47f4a9e` | `d29c7fb` | benchmark legs in four groups (round 3 `LEGS`) |
| `dbe3580` | `268ecba` | R1t (round 3 `R1T`) |
| `b3bf208` | `532c0e2` | round 3 evidence note |

SHAs in the round 1, 2 and 3 parts above are the old column. Game code is unchanged by the rebase (main's delta is docs only).

**Measured trees** (`cost.txt`): `r0` = main `e62a7b0` plus the harness files of `2053367`, mode off; `r1t`, `s1`, `s3` = `2053367` with `Avoidance.mode` compiled to the label.

## What `s1` and `s3` build

Both are modes of `Avoidance`; `s3` includes `s1`. Reading from the plan, code in the commits.

- **`s1`, Zero Hour goal layout.** Zero Hour keeps each unit's offset from the group centre at the goal and gives the nearest units their paths first (`AIGroup.cpp:480-514`, `:1696-1700`, revision `0a05454`). Wargrid today hands cells out by unit id (`destination_allocation.gd:5-49`). `reorder` keeps the cell set `assign` returned and changes only who gets which cell: the travel axis is the target minus the mean unit cell (integers), units and cells are cut into `ceil(sqrt(n))` strips across it, and inside a strip the unit furthest forward gets the deepest cell. `nearest_first` queues route requests by squared cell distance to the target, ties by id. Counter `reordered` counts one per order.
- **`s3`, column slice.** Zero Hour moves a group of at least 3 infantry or 3 vehicles further than 100 world units as a column on one shared route, infantry 3 wide, vehicles 2 wide (`AIGroup.cpp:601`, `:638`, `:688`, `:797`, `:1157`, `:1266`; retail `data\ini\default\aidata.ini:47-49`: `MinInfantryForGroup 3`, `MinVehiclesForGroup 3`, `MinDistanceForGroup 100.0`). 100 world units are 4 Wargrid cells. Per class with at least 3 members whose centre is at least 4 cells from the target, `Column.lanes` builds the trunk route from the member nearest the centre plus lanes one cell off it across the dominant axis (vehicles: the trunk and one lane at +1 only; infantry: the trunk and lanes at +1 and -1; a lane is dropped when start or end is in another component); unit `j` in nearest-first order takes lane `j % lanes`; `Column.join` routes to the nearest lane waypoint, follows the lane, then routes to the goal, and falls back to the unit's own route when a part is empty. Counters `columns` (per group) and `column_units` (per unit). The lanes are not in the snapshot between the order and the route build (`# shortcut:` comment in the code).
- Not changed: one-unit orders, units without a reachable goal, air units; R1t's rules.

## Checks and inert when off

- **Inert when off.** `diff -r` of the trace directories (11 directories of 15 scenario files each): `--mode off` on `t1`, `t2`, `t5` against `AW3/traces/r0-1`, and `--mode r1t` on `t1`, `t2`, `t5` against `AW3/traces/r1t-1`: empty in all six (run when writing this note; the logs `logs/t1`, `t2`, `t5` hold the harness runs). `s1` twice (`t2-s1-1`, `t2-s1-2`) identical and equal to `t5-s1`; `s3` twice (`t5-s3-1`, `t5-s3-2`) identical.
- **Lint and warnings** passed on the working tree before commit `2053367` (`logs/t1`, `t2`, `t5`: "Success: no problems found", `WARNINGS CHECKED 124 FILES`). `2053367` tracks 125 `game/*.gd`; the untracked `avoid_column.gd` was not checked as its own file in `logs/t5/warnings.log`. Rerun at `2053367`: `WARNINGS CHECKED 125 FILES`, lint "no problems found", both exit 0 (`AW4/logs/t8/`).
- **`s1_check.gd`: `S1 CHECK PASSED 11`** (`logs/t2/check.log`): same goal multiset as `assign` for a 20 x 15 block sent along +x and along -y, shuffle-invariant, strip order kept, one unit and `null` goals unchanged, `nearest_first` ordered. Against stubs it fails (c) strip order (1133 and 1169 inversions) and (e) (`check-stub.log`).
- **`s3_check.gd` FAILS one assertion** (`logs/t5/check-s3.log`, exit 1): "long: at most 2 rows beyond 6 cells (4)". The block of 12 vehicles in 4 x 3 is ordered 30 cells along +x. Every other assertion passes (`columns == 1`, `column_units == 12`, unique destinations, all arrive, the 2-unit and the near-target cases give `columns == 0`). Cause **not established; one hypothesis**: the 4 x 3 block jams at the start and R1t's reroutes (9 in that run, `last_resorts` 2) replace the lane routes. Against it: under `s1` (no lanes) the same check also gives 4 rows (`logs/t5/check-s1.log`, 441 ticks), so the rows are not only a lane effect, and a variant with only 3 reroutes still gave 3 rows (`check-s3-rear.log`). `logs/t5/dbg.log` (`s3_dbg.gd`, 150 ticks): the units that start in row 20 drift to y 19.5 while their route lengths shrink steadily (unit 1: 34 to 30 waypoints), i.e. they keep following a route, not a reroute; and the 12 goal cells themselves (`dbg.log`, destinations y 19.5 to 22.5) already span 4 rows, so "at most 2 rows" may not be reachable for this block by any route rule. This is open question 6. **The check was not altered.** Two further variants, `check-s3-neg.log` and `check-s3-rear.log`, were run by the implementer, who reported: lane offsets 0, -1, +1 gave 4 rows, 537 ticks; lanes started from the rear-most unit gave 3 rows, 714 ticks; both reverted. **They are not reproducible** (no script or diff was kept; only the logs). Under `s1` (flag off) the check fails on `columns`, `column_units` and the rows, as expected.

## Cost (`AW4/results/cost.txt`)

Quiet, median of 3, interleaved `r0, r1t, s1, s3` (12 runs), no other heavy process in any run, 1-minute load 1.1 to 1.9 (2.95 once, at the first r0 run's start). ms. PASS iff median delta p95 against r0 is at most +0.500, no noise allowance.

| Row | r0 p95 / p99 (spread p95) | r1t p95 / delta | s1 p95 / delta | s3 p95 / delta | Verdict r1t / s1 / s3 |
|---|---|---|---|---|---|
| HEADLESS open | 0.692 / 0.846 (0.236) | 1.112 / +0.420 | 1.116 / +0.424 | 1.110 / +0.418 | PASS / PASS / PASS |
| HEADLESS dense | 0.690 / 0.882 (0.055) | 1.228 / +0.538 | 1.230 / +0.540 | 1.227 / +0.537 | **FAIL / FAIL / FAIL** |
| COMBAT docks | 0.558 / 0.576 (0.004) | 0.614 / +0.056 | 0.617 / +0.059 | 0.615 / +0.057 | PASS / PASS / PASS |
| COMBAT open | 1.864 / 2.212 (0.019) | 2.311 / +0.447 | 2.311 / +0.447 | 2.301 / +0.437 | PASS / PASS / PASS |
| COMBAT dense | 1.806 / 2.123 (0.008) | 2.245 / +0.439 | 2.259 / +0.453 | 2.243 / +0.437 | PASS / PASS / PASS |
| COMBAT `hordes300` | 2.845 / 3.305 (0.020) | 3.168 / +0.323 | 3.183 / +0.338 | 3.161 / +0.316 | PASS / PASS / PASS |

- **Like for like.** HEADLESS `legs` counts legs issued over the whole run, warm-up (300 ticks) included (`bench_runner.gd:39-49`), not only the window: r0 2 in every run, `r1t`, `s1`, `s3` 1. The variants' only leg is issued at tick 0, before the window. The HEADLESS deltas compare different work, as in round 3. COMBAT open and dense shots / deaths: `r1t`, `s1`, `s3` identical (6893 / 179 and 4207 / 101), r0 5035 / 176 and 5585 / 203, so those two rows also compare different work. COMBAT docks shots / deaths 0 / 0 and `hordes300` 1683 / 108 (`logs/t6/cost/cost-*-*.log`), identical in all 12 runs including r0: **these two are the only rows where the variants do the same work as r0.** `s1` and `s3` do the same work as `r1t` on every row.
- **Cost of `s1` and `s3` equals `r1t`** within 0.02 ms on every row. The cost logs print no `reordered` or `columns` counters; the counter evidence below comes from the jam harness (`s1-jam.txt`, `s3-jam.txt`), not from the cost runs. The new counters are 0 inside the timed window on the movement rows (the orders are issued before it), so the move rows measure `s1` and `s3` with their mechanic already applied but not running; it runs inside the window only where orders are issued in it: `hordes300` `reordered` 132 in the window, 133 whole run (`s1-jam.txt`); `s3` `columns` 1 whole run, 0 in the window.
- Outliers (medians unaffected): r0 `HEADLESS open` run 2 p95 0.917, r0 `HEADLESS dense` run 2 0.742, `s3` `hordes300` run 1 3.643.

## `run_benchmark.sh` and `run_combat.gd` (`bench.txt`, `cost.txt`)

| Tree | `sh tools/run_benchmark.sh` | `run_combat.gd` (3 runs) |
|---|---|---|
| r0 | exit 0 (round 3, not rerun) | 0, 0, 0 |
| r1t | exit 1 (round 3, not rerun) | 1, 1, 1 |
| s1 | exit 1, `ERROR: Benchmark leg exceeded 3000 ticks` (log line 23) | 1, 1, 1 |
| s3 | exit 1, same line | 1, 1, 1 |

Quiet, load 1.1. Exit 1 in `run_combat.gd` is the stress ceiling for `open` and `hordes300`. Exceeded, recorded, nothing loosened.

## Jams (`s1-jam.txt`, `s3-jam.txt`, `summary.txt`; cap 6000 ticks, one deterministic run each)

The `s1` and `s3` jam logs (`logs/t5/jam-t5-*.log`) say `sha=HEAD+worktree` and were written at 07:57 to 07:59, before commit `2053367` (08:03). Rerun at the commit (`AW4/logs/t8/jam-t8-s3.log`, tree `AW4/trees/t8-s3` from `2053367`): traces `diff -r` empty against `t5-s3-1`, 15 files.

Completion tick (`cap` = not finished) / deadlocks. r0 from round 3's `R1t-gate.txt` (same harness); `r1t` from `AW3/logs/jam/r1t-1.log`.

| Scenario | r0 | r1t | s1 | s3 |
|---|---|---|---|---|
| `move_open` (4 groups) | 2459 / 0 | cap / 113 | cap / 58 | cap / 49 |
| `move_dense` (4 groups) | 2519 / 0 | cap / 83 | cap / 113 | cap / 126 |
| `packed_open` (300, one anchor) | 2331 / 0 | cap / 121 | cap / 93 | cap / 80 |
| `packed_dense` (300, one anchor) | 2369 / 0 | cap / 116 | cap / 113 | cap / 116 |
| `dw_exits` | 1038 / 0 | 2287 / 1 | 1753 / 0 | 1976 / 0 |
| `dw_choke` | 1220 / 0 | 1706 / 0 | 1624 / 0 | 2028 / 1 |
| `dw_group50` | 2736 / 0 | cap / 2 | **3118 / 0** | 3282 / 0 |
| `crush_mix` | 1366 / 0 | 2017 / 0 | 3213 / 0 | 3220 / 1 |
| `gap2` | 1231 / 0 | cap / 50 | cap / 50 | cap / 47 |
| `gap3` | 1231 / 0 | cap / 41 | cap / 25 | cap / 46 |
| `real_pass` | 1557 / 0 | cap / 39 | cap / 33 | cap / 35 |

- **No avoidance variant finishes a packed or split 300-unit move**; only r0 does. Deadlock counts move (`s3` lowest on `move_open` and `packed_open`, highest on `move_dense`) without any completion gain. The passes (`gap2`, `gap3`, `real_pass`) cap for every variant.
- **`s1` finishes `dw_group50`** (3118 ticks, 0 deadlocks) and is faster than `r1t` on `dw_exits` and `dw_choke`; it is slower on `crush_mix` (3213 against 2017). `s3` also finishes `dw_group50` (3282) but is slower than `s1` on `dw_exits`, `dw_choke` and `crush_mix`.
- Given-up orders (`orders_dropped`): 0 everywhere except `hordes300` (`s1` 70, `s3` 72, `r1t` 79; r0 79 in round 3). Docks scenarios fixed in every variant.
- Final overlap pairs, `s1` / `s3` / `r1t`: `move_open` 0 / 1 / 17, `packed_open` 16 / 5 / 3, `gap2` 14 / 12 / 5. Other columns (blocked over 150, last resorts, overlap pair-ticks, `s3` counters) are in the two jam files.

## Suite (`suite.txt`)

`s1` and `s3`: `CASES 610 CHECKS 669809 FAILURES 17`, exit 1. The sorted failing lines are identical to each other and to `r1t`'s 17 (BM5 x4, BM6, C11, Cs1, Fm1, G3 x2, P3 x2, S1 x2, S8, TB3, TB4). **No new line against `r1t`.** The causes and rewrites of round 2 apply; no test file was changed. Quiet, load 1.2 to 2.5.

## Feel session (user, 2026-11-10)

One sitting, windowed, no sound, one window at a time, Esc closes (`AW4/checks/feel_view.gd`, runner `AW4/scripts/feel.sh`, open and close times in `AW4/results/windows.txt`; every window closed with no Godot left over). Scenarios played live at 30 ticks per second with units coloured by moving group: `dw_group50` (50 units on Dry Wells), then `move_open` (300 units in four groups; restarted once at the user's request, with an "arrived n/300" counter and a Space pause added so the two phases can be told apart). Variants: r0, r1t, s1, s3 and `r0-diag` (r0 with eight-direction routes, `grid_navigation.gd` `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES` and octile heuristic; a scratch tree, feel only, not measured). For r0 and r0-diag the empty mode argument shifted the arguments; harmless, as those trees have no avoidance script and the label read correctly. The user's words in substance (`AW4/results/feel.txt`):

| | `dw_group50` | `move_open`: splitting into columns, travelling | `move_open`: arriving, regrouping |
|---|---|---|---|
| r1t | blocked units in the column stream repeatedly bump into each other briefly, then back off; otherwise not too bad; in some cases ghosting was visibly the only option | a bit chaotic, no clear column; almost every unit already yellow (blocked) between group and column | worked for the top two groups, many blocked units at the bottom; took forever |
| s1 | better while travelling in a column, weirder when grouping up at the end (r1t better there) | most flowed along the bottom of the map; slightly better | worked very well, "no comparison to r1t" |
| s3 | did both the column and the gathering at the end very well | split into column travel much earlier than the other two | looked the worst of the three, reason unclear |
| r0-diag | "looks like Generals, yes. No more 90 degree turns only" | "looks great, I feel like the diagonal movement helps a lot" | (same) |

Reading (coordinator's inference, not measured): front-first goals (s1) help regrouping in both scenarios; columns (s3) help travel, while the end of a long column (300 units) into a settling crowd looked worse, possibly because the tail leaves its lane into packed goals; hard one-cell blocking (r1t) blocks most units as soon as they leave the group. All of this ran on the coarse four-direction grid with R1t's blocking rules, so it informs the ingredients of the movement and avoidance design (front-first goals, shared group routes, a careful hand-over at the end, any-angle movement), not these implementations.

## What was NOT done (round 4)

- `s1x` (crossing movers pass after 1 s) and `s2` (goal swap with a standing friend): skipped, see Status. The counters `cross_passes` and `swaps` exist and stay 0.
- Profile of the cheapest variant that finishes the packed moves (none does): skipped by the coordinator's instruction in the Task 6 prompt (to keep the machine free for the pathing spike), not by the plan.
- `Simulation._columns` is never cleared (it grows by one entry per column order) and has no `# shortcut:` comment; fine for a spike, wrong for reuse.
- Lint and warnings at `2053367` (rerun: `WARNINGS CHECKED 125 FILES`, both exit 0, `AW4/logs/t8/`) and the jam rerun at `2053367` (traces identical): done.
- Browser: skipped (no variant passes all six native rows). Steam Deck: the user, after a native pass; none.
- Screenshots, a rendered benchmark, a performance ledger row, Linux or Windows determinism: not done.
- `r0` and `r1t` `run_benchmark.sh` were not rerun; the rows come from round 3.

## Recommendation (a proposal; the user decides)

- **Do not adopt `s1` or `s3` as the answer to the packed jam.** Goal order and the column slice change none of the packed or split 300-unit moves, and cost what R1t costs, including the same one missed cap row. The measured gains are `s1` (finishes `dw_group50`, beats `r1t` on `dw_exits` and `dw_choke`) and `s3` (also finishes `dw_group50`, beats `r1t` on `dw_exits`), both against a slower `crush_mix`; cheap enough to carry forward as ideas, not as results.
- **The next step is the movement and pathing work** (design answers, "Movement and pathing"): the timing spike for the three methods (finer grid with smoothing, hand-written navmesh, flow fields) on Ashfall, then the movement milestone, then avoidance designed on the finished movement model. The one-cell blocking rules, R1t's reroutes (which also replaced the `s3` lanes) and the packed-move jam all depend on that grid, so re-measuring `s1` and `s3` before it would measure the wrong model.
- The feel session still decides whether column moves are worth carrying into that design.
- Nothing here argues for merging; the prototypes stay on the branch.

## Open questions (round 4)

1. **Crossing movers: 5 s or 1 s?** Moot for the code (`s1x` not built); the user's "about 5 s" answer and Zero Hour's 1 s (`AIUpdate.cpp:1355-1362`) stay undecided and come back with the avoidance design.
2. **Shared group routes or flow fields for big orders** (left open on purpose in "Movement and pathing"): `s3`'s lanes were overwritten by R1t reroutes here; does the answer wait for the feel session and the timing spike, as planned?
3. **Like-for-like cost rows** (round 3 question 3, still open): HEADLESS and COMBAT open and dense compare different work on every variant; only COMBAT docks and `hordes300` do the same work as r0 (and docks does no shooting). Judge the cap on fixed-work rows in the next design?
4. **`run_combat.gd` ceilings** (`open`, `hordes300`) are exceeded by `r1t`, `s1`, `s3`; keep or re-derive for avoidance?
5. **`crush_mix` regression under `s1` and `s3`** (3213 and 3220 ticks against 2017): wanted side effect of front-first goals, or a defect to look at before reuse? Not investigated.
6. **The failing `s3` lane assertion:** should lanes survive reroutes (a rule change, not made here), or is the assertion the wrong test for a group that jams at the start, or for a block whose 12 goal cells already span 4 rows? The reroute hypothesis is not established (see Checks).
