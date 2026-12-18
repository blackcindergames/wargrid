# Performance ledger

Current numbers and rules on one page. Old measurements and the dated History rows live in the [archive](performance-archive.md#history), where a new History row is also added.

<!-- perf-charts:begin -->
**7 of 17 areas over budget**

| Area | Status | Budget used | vs last run | As of |
| --- | --- | --- | --- | --- |
| **Background upkeep, huge crowds** | 🔴 Over | ██████████▶ 210% | 🔻 2% better | 2026-12-13 |
| **Steam Deck in Firefox, 3v3 match: CPU time per frame** | 🔴 Over | ██████████▶ 190% | 🔺 9% worse | 2026-12-12 |
| **Combat, huge battles** | 🔴 Over | ██████████▶ 161% | ➖ same | 2026-12-13 |
| **3v3 match, bots and simulation (real 3v3)** | 🔴 Over | ██████████▶ 145% | ➖ same | 2026-12-13 |
| **Background upkeep, armies on the move** | 🔴 Over | ██████████▶ 144% | 🔻 3% better | 2026-12-13 |
| **3v3 match, simulation (real 3v3)** | 🔴 Over | ██████████▶ 116% | ➖ same | 2026-12-13 |
| **Steam Deck in Firefox, 3v3 match: CPU time per frame, slowest moments** | 🔴 Over | ██████████▶ 105% | 🔺 6% worse | 2026-12-12 |
| 3v3 match, background upkeep (real 3v3) | 🟡 Close | █████████░ 92% | ➖ same | 2026-12-13 |
| Drawing the screen, big map (Ashfall): main-thread CPU per frame, slowest moments | 🟢 OK | ████████░░ 82% | 🔻 7% better | 2026-12-12 |
| Drawing the screen, big map (Ashfall): main-thread work per simulation tick | 🟢 OK | ████████░░ 80% | 🔻 16% better | 2026-12-12 |
| Drawing the screen, big map (Ashfall): simulation job on the worker | 🟢 OK | ███████░░░ 77% | 🔻 15% better | 2026-12-12 |
| Drawing the screen | 🟢 OK | ███████░░░ 77% | ➖ same | 2026-12-09 |
| Combat, normal fights | 🟢 OK | ███████░░░ 71% | ➖ same | 2026-12-13 |
| Unit movement, slowest moments | 🟢 OK | █████░░░░░ 53% | ➖ same | 2026-12-13 |
| Combat, normal fights, slowest moments | 🟢 OK | ████░░░░░░ 48% | 🔺 1% worse | 2026-12-13 |
| Unit movement | 🟢 OK | ████░░░░░░ 44% | 🔻 5% better | 2026-12-13 |
| Online play overhead | 🟢 OK | █░░░░░░░░░ 14% | 🔻 2% better | 2026-12-13 |

Percent of the limit for a low-end device, estimated from this Mac, except the Steam Deck rows, which are measured on the Deck (see the ledger for how). 🔺 = used more of the limit than last run. Small changes can be run-to-run noise. As of = when that area was last measured; areas drawn from rendered runs update only at milestone gates.

Details:

- movement p95: 44% of budget (auto 8db448fa, 2026-12-13), 5% faster than auto e20bea04 (worst vs worst); run-to-run spread up to 50%
- movement p99: 53% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread up to 50%
- combat gated p95: 71% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread up to 58%
- combat gated p99: 48% of budget (auto 8db448fa, 2026-12-13), 1% slower than auto e20bea04 (worst vs worst); run-to-run spread up to 58%
- combat stress p95: 161% of budget, exceeded (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread up to 41%
- plumbing, movement layouts: 144% of budget, exceeded (auto 8db448fa, 2026-12-13), 3% faster than auto e20bea04 (worst vs worst); run-to-run spread not measured
- plumbing, horde: 210% of budget, exceeded (auto 8db448fa, 2026-12-13), 2% faster than auto e20bea04 (worst vs worst); run-to-run spread not measured
- rendered tick-frame p95: 77% of budget (Worker flip work guards, inline arm, 2026-12-09), unchanged vs Worker flip rendered after review fixes, inline arm (worst vs worst); run-to-run spread not measured
- Ashfall tick work p95: 80% of budget (Godot 4.8 stable, covers 1e4b73e2, 2026-12-12), 16% faster than P39 merge, covers P2.3a2 (worst vs worst); run-to-run spread not measured
- Ashfall worker job p95: 77% of budget (Godot 4.8 stable, covers 1e4b73e2, 2026-12-12), 15% faster than P39 merge, covers P2.3a2 (worst vs worst); run-to-run spread not measured
- Ashfall frame CPU p99: 82% of budget (Godot 4.8 stable, covers 1e4b73e2, 2026-12-12), 7% faster than P39 merge, covers P2.3a2 (worst vs worst); run-to-run spread not measured
- lockstep p99: 14% of budget (auto 8db448fa, 2026-12-13), 2% faster than auto e20bea04 (worst vs worst); run-to-run spread not measured
- deck frame p95: 190% of budget, exceeded (Deck frame goal P39, 2026-12-12), 9% slower than Deck frame goal P2.3a2 (worst vs worst); run-to-run spread not measured
- deck frame p99: 105% of budget, exceeded (Deck frame goal P39, 2026-12-12), 6% slower than Deck frame goal P2.3a2 (worst vs worst); run-to-run spread not measured
- 3v3 upkeep: 92% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread not measured
- 3v3 sim p95: 116% of budget, exceeded (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread not measured
- 3v3 bots + sim p95: 145% of budget, exceeded (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread not measured
<!-- perf-charts:end -->

## Target device (measured 2026-11-06)

- **Slowdown factor F = 5.5** relative to the development machine (Apple M6, 12 cores, editor build as run by `run_benchmark.sh`). User decision 2026-11-06: the browser is a target next to desktop, so F comes from the browser run on a Steam Deck (Firefox, WebAssembly: 4.9–5.45 across rows); the Deck runs natively at 3.4–4.2. Re-measured 2026-11-08 on the post-spike tree: browser 5.02–5.21 on the sim rows, 6.20–6.55 on the pre-P1 movement rows, native 3.50–4.37; 5.5 retained ([F re-check](performance-archive.md#f-re-check-2026-11-08)). Replaces the chosen F = 6 (and the M6 Steam-survey/PassMark proxy of about 4.2). Every derived budget below is `target budget ÷ F`. Measurements and caveats (Chrome and rendering not measured): [target factor measurement](#target-factor-measurement-2026-11-06).
- Simulation 30 Hz: a tick is 33.3 ms. Render goal 60 fps: 16.7 ms.

## Budgets

Movement gate: until Task 15 (2026-11-08) the sim-only tick p95 ≤ 8 ms and p99 ≤ 16 ms on the development machine was printed, not enforced (`run_movement.gd` printed `BUDGET PASS` / `FAIL` but always returned true and `tools/run_benchmark.sh` never counted it); since Task 15 it is 1.82 / 3.64 and enforced (see the History row). No rendered frame p95 ≤ 16.7 ms gate exists in code (`rg` over `game/`, T0b 2026-11-08): 16.7 ms is the render goal, and the only rendered frame assertion is the Ashfall guard `ASHFALL_FRAME_P95_MS` 3.3 (`movement_benchmark.gd`); rendered open / dense / horde frame p95 is reported, not gated. Before Task 15 the sim gate was about 5× looser than the current cost, so it did not protect a low-end target; the 1.82 / 3.64 gate is target ÷ F and sits about 2.6× above the T3 open / dense median p95 (0.69-0.71) and about 4× above the median p99 (0.86-0.89; G1 row below) (corrected 2026-11-12).

| Metric | Share chosen on target | Target budget | Dev-machine budget (÷F) | Current (dev machine) | Status |
|---|---|---:|---:|---:|---|
| Sim-only tick p95 (300 units moving, includes command allocation) | 30% of a tick | 10 ms | 1.82 ms | 0.708 open / 0.686 dense, worst of 13 0.932 / 1.021 (46020ab, 2026-11-08 T2; **sim-only since P1**, the harness no longer snapshots in the timed window; earlier rows, e.g. 1.50 / 1.49 at Workstream 4, are not comparable) | passes, worst run 44 % under |
| Sim-only tick p99 | 60% of a tick | 20 ms | 3.64 ms | 0.856 / 0.890, worst of 13 1.858 / 1.209 (46020ab, sim-only since P1) | passes |
| Presentation plumbing per tick (`snapshot` + view deep copy + sort; since 2026-11-15 recorded on every `run_benchmark.sh` as the hand-off sum `view_state` + `view.sort` + `view.batch` from headless `run_profile.gd`, scenarios `<label>:profile`, profiler on) | 15% of a tick | 5 ms | 0.91 ms | about 1.9 ms (0.69 + 0.67 + 0.57, scratch probe 2026-11-03, not a repo tool yet; spike R2, Ashfall rendered, profile on: `snapshot` 1.47 + `view.copy` 0.08 + `view.points` 0.08 + `view.sort` 0.05 = 1.68, **but `snapshot` is called twice per tick there: the second call is the harness's `MovementWorkload.settled()`, not the game; one snapshot costs 0.73-0.75 ms, so the plumbing is 0.87 ms on Ashfall (passes by 0.04), 1.21 on the horde layout and 1.30 on large_196 (exceeded)**; confirmed post-P1 (one snapshot call per tick) on 46020ab, `--profile`, n 2: Ashfall 0.86-0.87, open / dense 0.88-0.90, horde 1.21-1.23, large_196 1.29-1.31; see [snapshot copy design](../superpowers/specs/2026-11-08-snapshot-copy-design.md); snapshot size is gated by node count below | **Ashfall passes, horde and large_196 exceeded** until the art lab; **since the art lab (2026-11-10, gate 2) exceeded on every layout, Ashfall included**: snapshot 0.75 + `WorldBatch.objects()` + `build()` 1.17 (Low) / 1.42 ms (High), headless scratch timing after the look fix, so about 1.9 (Low) to 2.2 ms (High) against 0.91 (before the look fix: 1.12 / 1.37). after the speed-ups 0.75 + 0.87 (Low) / 1.01 (High) = about 1.6-1.8 ms ([art lab exit rerun](performance-archive.md#art-lab-exit-rerun-2026-11-10-tree-96f89e8)), still over; what stays over goes to a performance spike ([art lab verification](art-lab-verification.md)) |
| Rendered frame interval p95 (300 units, vsync off, includes tick frames) | full frame | 16.7 ms | 3.04 ms | post-P1 on 46020ab (2026-11-08, n 2 per mode, load 1.69-2.64): unprofiled open 1.84-2.00 / dense 0.89-1.94, `--profile` open 1.83-1.98 / dense 1.86-2.01 (R2, pre-P1, `--profile`: open 1.40-2.16 / dense 2.10-2.16; M6 Task 13: 5.4 / 6.7). Horde layout (400 units fighting): unprofiled 3.40-3.86, `--profile` 3.72-4.02, not part of this row | open and dense pass in both modes (worst 2.01); the horde layout is above 3.04, reported, not loosened |
| Rendered frame interval p95, Ashfall layout (194x187, 300 move-only units, 6 buildings, 12 supply sources; `movement_benchmark.tscn`, R2) | full frame | 16.7 ms | 3.04 ms | post-P1 on 46020ab (2026-11-08, n 2 per mode, load 1.69-2.64): unprofiled 2.250 / 2.833, `--profile` 2.338 / 2.663 (R2, pre-P1, `--profile`: 2.89-3.02; the one unprofiled 0.506 of 2026-11-08 is not reproduced, its cause not established) | passes in both modes by 0.21-0.79 ms. The 3.3 ms regression guard that stood beside it (`ASHFALL_FRAME_P95_MS`, tightened from 4.5 on 2026-11-08 by the user's decision) is dropped, see the Ashfall work guards below |
| Steam Deck frame goal, 3v3 match in Firefox (user, 2026-11-22; D4 (b) of the low-end report, private): per-frame CPU p95, p99, frames per second, long frames per second (a long frame is a start interval over 33.3 ms); fixed numbers whatever the panel rate. Measured on the Deck itself, team load (the 3v3 match bench page) | full frame | CPU p95 ≤ 16.7 ms, CPU p99 ≤ 33.3 ms, ≥ 57 frames per second, ≤ 1 long frame per second | same (measured on the Deck, no ÷F) | `main` `b6950a59` (after P15), 2026-12-01, median of 3 on its combat window: CPU p95 29.90 ms, p99 34.74 ms, 61.72 frames per second, 0.40 long frames per second ([History](#history)) | **CPU p95 and p99 exceeded** (179 % and 104 % of the limit on the worst page), frames per second and long frames pass; charted lines are the two CPU limits only |
| Lockstep overhead per tick p99 (`finish_tick` + `receive`: encode, decode, digest on hash ticks; excludes sim step and snapshot) | 10% of a tick | 3.3 ms | 0.6 ms | 0.067 (contact) | passes |

Watch items, no gate (Flatter worst ticks, branch `flatter-worst-ticks`, 2026-11-14: team match `opponent.decide` max 8.0 -> 2.1 ms, `service_paths` max 9.5 -> 3.4 ms, `step` max 10.6 -> 5.2 ms; hordes300 `combat_fire` max 5.6 -> 1.5 ms and `WORST TICK` 7.6 -> 4.0 ms; medians of five runs, [verification](flatter-worst-ticks-verification.md)): worst sim tick 7.8 ms on the dev machine (2026-11-03: command ticks, path queue burst), which would be about 47 ms on the target, longer than a tick. Updated 2026-11-08: team match 10.1-10.2 ms at tick 5730 (most likely an A* burst in `step.service_paths` on an AI decision tick, [T1b](perf-spike-verification.md#t1b-team-match-zones)); combat `contact` 11.2-11.4 ms at tick 420 (a synchronised volley); on the Deck the team-match worst tick is 34 ms native and 40.6 ms in Firefox, longer than one 33.3 ms tick. Dense-map worst rendered frame 19.5 ms.

Derived budgets are proposals. Do not loosen a budget or the factor to make a row pass; either optimize, or ask the user to change the target. M4 snapshots add combat fields, so plumbing will grow; the cheapest fix is probably to stop copying the whole state twice per tick (not designed).

## P5 forward budget

Use the shares below for planning and diagnosis only (D10, user, 2026-12-18). The existing gates stay in force, including the P6 cost cap. Bots count inside the 1.82 ms Mac target for a simulation tick at p95 ([D5](design-answers-2026-11-08.md#low-end-report-loose-ends-user-2026-11-20)). The breakdown uses the example allocation from the private low-end performance budget report, section 10.6. Rounded shares of a target cannot be added up as measured percentiles.

| Work | Share | Mac equivalent (ms) |
| --- | ---: | ---: |
| Movement, pathfinding and avoidance | 30% | 0.55 |
| Combat planning and firing | 25% | 0.46 |
| Projectiles and hazards | 10% | 0.18 |
| Visibility | 10% | 0.18 |
| Bots, all seats | 10% | 0.18 |
| Economy, production and construction | 5% | 0.09 |
| Reserve including orders, IDs and hashing | 10% | 0.18 |

**Room for new work.** In [the history](perf-history.csv), the profiled 3v3 bots and simulation row (`auto 8db448fa`, 2026-12-13) took 2.642 ms at p95, already 0.822 ms over target. The separate rendered Ashfall worker job took 1.44 ms against 1.85 ms (Godot 4.8 stable covering `1e4b73e2`, 2026-12-12). Its 0.41 ms margin applies only to that workload. Compare the same scenario with old and new movement before attributing a change to P5.

## Decisions and proposals

**Budget misses decisions (user, 2026-11-14).** From the budget misses note of the Sim quick wins night: F stays 5.5 (the combat rows' browser F 5.2 would loosen every budget by 6 %, and the movement rows measure 6.2-6.55); hordes300 stays accepted as exceeded and guarded by its regression ceiling (since the benchmark pair gate a report-only drift alarm; regressions: [pair gate](#pair-gate-benchmark-pair-gate-2026-11-19)) (it fails on the Deck itself, row above); the plumbing budget 0.91 ms stays, now with the Deck plumbing row above (movement and team rows at 91-94 % of the 5 ms target natively, horde and large rows over it); the hand-off plumbing rows go into `perf-history.csv` at the next quiet gate, so the status table shows today's definition; one Mac Firefox `Web Render Bench` row joins the next window batch (the web rendered rows are from 2026-11-10); the stress rows were judged on the Deck in Firefox once (row above), as evidence; the budget rule stays Mac ÷ F.

**Plumbing row definition (proposal, user answered yes 2026-11-11, applied as a measuring definition only).** The plumbing per tick is measured as the hand-off sum: `view_state` (or `snapshot` on trees that still use it) + `view.copy` + `view.sort` + `view.batch`, in `sh tools/run_profile.sh` zones. The budget stays 0.91 ms (15 % of a tick on the target, 5 ms ÷ F = 5.5); it is not loosened. Result at the stop gate: skirmish3v3 0.537 passes; team_match 0.951, hordes300 1.927, movement_open 1.303, movement_dense 1.302 and large_196 1.701 are **EXCEEDED**. The Budgets table row keeps its old wording until the user approves editing it. Since Pump hardening (branch `pump-hardening`, not merged), `run_profile.gd` plays the team match a second time through `SimPump` `post` and `drain`. `perf_record.py` records it from the `PROFILE team_match_pump` lines as `team_match_pump:profile`, a report-only plumbing row with no budget. It is the same hand-off sum as `team_match:profile` and equals it within noise by construction, so it does not measure the pump. The pump's own cost is the `PROFILE_PUMP team_match` line (direct `step` + bots + `view_state` against `post` + `drain`, `extra_pct`), which `perf_record.py` does not record; it comes from one back-to-back run, so it is report-only and not a trend ([evidence](sim-boundary-verification.md#pump-hardening)). Since P22 a third team match row, `team_match_fog:profile`, hands the draw layer team 1's fogged view (`view_state(1)`: shown rows, the fogged map, pile rows, ghosts and the mask, plus the `view.fog` zone for the mask hand-off); it is report-only plumbing with no budget, and the pair gate does not run it.

**`TEAM TIMING` is profiled.** Both team-match harnesses time each tick with the profiler on (`game/benchmarks/run_team_match.gd` and `bench_runner.gd` `_team` set `Profiler.enabled = true` before the loop), so every `TEAM TIMING` row includes profiler overhead; gap 12 of the low-end report (night 14 Honest speed report) measures it for the Wasm team row and the Mac hand-off rows, while the native `run_team_match.gd` row stays unmeasured.

**README performance overview (user, 2026-12-01).** The README shows one picture, generated by `tools/perf_chart.py` as a light and a dark SVG (`docs/images/perf-overview-light.svg`, `-dark.svg`, swapped by `<picture>`): the latest Steam Deck frame-goal label in `perf-history.csv` as three bars against goal markers, frames per second against 57, long frames per second ("stutters") against 1, and per-frame CPU p95 (median of the label's runs, "slowest 1 in 20 frames") against 16.7 ms, with device, workload, date, build and run count. The CSV holds milliseconds only, so `DECK_RATES` in the generator holds frames per second, long frames per second and the unit count per Deck label; a test keeps them equal to that label's History row, and a new Deck label without an entry fails the generation. Every other line, limit and verdict, the Mac rows included, stays in this ledger's table; the README's former checked and tracked tables are gone ([archive](performance-archive.md)), and trends wait for the engineering dashboard ([packages](../packages.md), Later).

**Unmeasured devices (D19, user, 2026-11-19).** No laptop and no LCD Deck are available: the L1 (Ryzen 5 5600H, GTX 1650 laptop) and L2 (Iris Xe thin-and-light) factors and the LCD Deck (APU 0405, inferred; 60 Hz) stay unmeasured; the L1 and L2 factors in the low-end report (private) are estimates from CPU benchmarks, and the LCD Deck has none.

**Proposals (not applied).** W1 is report-only in the spike plan (user, 2026-11-15); W2 and M1 were never applied; the Deck rows decide at SB6 ([critique review(design-answers-2026-11-08.md#sim-boundary-critique-review-user-2026-11-18)). [Worker-thread design](../superpowers/specs/2026-11-12-worker-thread-design.md) proposes three rows for worker builds only; nothing here changes a budget, ceiling or guard, and each needs the user's yes plus a step-8 measurement row first. W1 worker tick p95 (`run_job`: step + bots + `view_state` + event copies) 3.40 ms dev machine (20 ms on target, 60 % of a tick), replacing sim-only p95 1.82 (looser). W2 worker tick p99 5.66 ms (33.3 ms on target, 100 % of a tick), replacing p99 3.64 (looser). M1 main presentation per published tick (`view.sort` + `view.batch` + HUD + sound update) 0.85 ms (5 ms on target, 30 % of a frame), replacing the plumbing 0.91 (slightly tighter, new definition). Design estimates (inferred, not measured): skirmish3v3 M1 0.38 pass, team_match 0.67-0.76 pass, hordes300 1.48 exceeded, movement_open about 1.0 exceeded. While production is a no-threads build, today's rows bind. (Written before the 2026-12-09 worker flip; production Web is the threaded build since, [STATUS](../STATUS.md).)

**Ashfall work guards (user, 2026-12-09).** The rendered Ashfall gate "frame interval p95 ≤ 3.3 ms over all frames" is dropped and the frame-interval numbers (all, tick, other) stay in the `ASHFALL` line as report-only, like fps. Why: Ashfall frames are bound by the window server's present, and the phase between the 30 Hz tick grid and the display's vblank grid moves those numbers by 2 to 3 ms with no change in Wargrid (private investigation `ashfall-modes-2026-12-09`). The gates, on the default worker arm, Ashfall layout, are work metrics the phase does not touch:

| Guard | Metric | Limit | Lab baseline |
| --- | --- | --- | --- |
| G1 | main-thread work of a tick frame, p95: physics-step begin to the next `_process` on frames that drained a tick (`tick_ms` plus the deferred `_draw` flush) | 2.2 ms | 1.72 to 1.82 ms |
| G2 | worker job, p95: began to ended per job (the pump's job tracing) | 1.85 ms | 1.40 to 1.53 ms |
| G3 | the behind and refusal check (more than 2 ticks short of 30 per second, or a refused post) | unchanged | 0 refusals |
| G4 | main-thread CPU per frame, p99: frame interval minus the present span (`frame_pre_draw` to `frame_post_draw`, which holds the swap and its wait) plus the viewport's render CPU | 2.25 ms | 1.81 to 1.86 ms |

The inline arm prints the same numbers and never fails (G2 is n/a); a run that sets `--layout`, `--zoom`, `--quality`, `--units` or interpolation, and the web run, are report-only too (`guards=` in the line). A worker run with no samples for a guard fails instead of passing empty. The line also logs `drawable=` (window size) and `viewport_texture=`, because a window manager can resize the window after launch while the header's `resolution=` stays the content-scaled viewport. The limits are about 20 % over the lab baselines, measured on a diagnostic copy of this benchmark, so the first recorded rows confirm them. The status table shows one row per guard (G1, G2, G4) from the first recorded worker-arm run; earlier `frame_interval` and `tick_frame` rows stay as history.

**Performance direction (user, 2026-12-02, at SB6's G4).** Adopted: the native Deck build with threads is the frame-goal target, and 30 frames per second is the browser floor (levers 1 to 3 below, with 3 for the browser only). Evidence (SB6 Deck rows, [verification](sim-boundary-verification.md#task-8-verdict-2026-12-02-night)): the native release build on `team` at forced High misses the frame goal with the inline pump (CPU p95 23.41 ms, a reported miss) and meets it with the worker (12.16 ms); Deck Firefox inline at High runs 55.8 to 62.9 frames per second on `team`, above the floor. Not applied yet ([STATUS F81](../STATUS.md#findings-list)): F, the budgets, the ceilings and the Deck frame goal row stay as they are until a rework sets F for the native build and the floor's limits with a measurement row.

**Proposed: 30 frames per second as the Steam Deck target (user, 2026-11-24, "should probably consider"; not decided, not applied).** The Deck frame goal row (60 frames per second: CPU p95 ≤ 16.7 ms, p99 ≤ 33.3 ms) would become a 30 frames per second goal. Today's measured median of 3 (2026-11-22, `main` `d5a60035`) is CPU p95 30.88 ms and p99 35.34 ms, so p95 would sit inside a 33.3 ms frame and p99 just over it; the limits for a 30 frames per second goal (frame time, long-frame threshold, frames per second floor) are not set and need the owner's yes plus a measurement row before any budget changes. Until then the 60 frames per second rows bind and nothing is loosened. Packages that add units or drawing cost (P15, the 3v3 gate P9) read this proposal at planning.

**Rider for the next performance package: salvage scan (user, 2026-12-04; not applied).** The P26 Deck diagnosis found `advance.salvage` (every crate against every salvager, every tick) at 1.08 ms per tick on the Deck in the P26 team window, up 0.26 ms from `main`'s match and the largest growth; the Deck's main thread is saturated, so that time comes out of frames. Cheapest levers: a grid lookup for crates near a salvager, or scanning every few ticks. Evidence: private scratch `~/projects/wargrid-overnight-work/p26-frame-goal/diagnose/` (`report-DX.txt`).

**Three levers against the red rows (agent proposal, 2026-11-24; not decided, nothing applied).** Most red rows are the browser projection, not the game: every simulation budget is the target divided by F = 5.5, the Steam Deck in Firefox against this Mac (Slowdown factor above), while the Deck runs natively at 3.4 to 4.4 and this Mac renders Ashfall at a 2.15 ms frame p95 (P18 rendered row). They combine: (1) **Native first:** the native Deck build becomes the performance target (F about 4) and the browser plays but may be slower; this reverses the 2026-11-06 browser-target decision and, on today's rows, turns 3v3 background upkeep (126 %) green and brings armies on the move (146 %) and 3v3 simulation (151 %) to about 106 % and 110 %, while huge battles (165 %), 3v3 bots (183 %) and huge crowds (214 %) stay red (scaled by 4 / 5.5, not measured). (2) **Threads** (SB5a native, SB5b browser, SB6 decision rows): the simulation leaves the render thread; native needs no headers, the browser pays the threads tax (about 4.7 % to 8.3 % in Firefox, [perf spike verification](perf-spike-verification.md)). (3) **30 frames per second as the browser floor** (the proposal above): Zero Hour itself caps the frame rate at 30 (retail `data\ini\gamedata.ini:11` `FramesPerSecondLimit = 30`, read with `tools/zh_ini.py`) and ticks its logic 30 times a second like Wargrid. Recommended: 1 plus 2, with 3 for the browser only. Native first is a scope decision for the owner.

## History

Moved to the [archive](performance-archive.md#history).

## Rule per milestone

A milestone exit gate is not met until: `sh tools/run_benchmark.sh` passes, the rendered benchmark was rerun if presentation changed (`sh tools/run_game.sh res://scenes/movement_benchmark.tscn`, header must show `vsync=off`), and this ledger has a new History row with measured values against the budget table, with the machine named. Missing or exceeded rows are reported as exceeded, never as passed.

`sh tools/run_benchmark.sh` records itself on a clean `main` and regenerates the status table here and the README overview after every passing run whose record step succeeds; at a milestone gate on another branch run it with `PERF_LABEL="<milestone task>"` (`PERF_RECORD=0` disables). Redirect its log with `mkdir -p build && sh tools/run_benchmark.sh > build/bench.log 2>&1` (`build/` is gitignored), never the repo root. After a harness change, set `--method` by hand on the first new rows (the hook inherits the previous epoch), then regenerate. After a merge (`docs/reference/perf-history.csv` merges as a union of lines), rerun `python3 tools/perf_chart.py` to regenerate the table and the block above. `load` is the 1-minute load average read after the benchmark finished, so it includes the benchmark's own load. Rendered logs are recorded by hand at gates with `python3 tools/perf_record.py <log> --label "…"` then `python3 tools/perf_chart.py`. `perf_record.py` also records `step` and `team_tick` for `team_match:profile` from the profile pass. The History row stays required for prose and caveats; the CSV holds numbers only ([chart spike](perf-chart-spike.md)).

**Pair gate on a branch.** `run_benchmark.sh` also runs `tools/run_bench_pairs.sh`, which skips itself only when `PERF_REF` is unset and `game/` (committed and uncommitted, untracked files included) is unchanged against the merge base; `PERF_REF` always runs it. It it archives the reference (the merge base with `main`; `PERF_REF=<rev>` sets another), imports it, and runs `run_combat.gd` three times on the reference and three times on the working tree, alternating. `tools/perf_pairs.py` takes the median branch/reference ratio per guarded row and metric (open, dense, hordes300; p95 and p99) and fails above `MAX_RATIO`; why pairs and where the threshold comes from: [Pair gate](#pair-gate-benchmark-pair-gate-2026-11-19). The `STRESS_CEILING` values are a report-only drift alarm (`CEILING ALARM` line, exit code unchanged) and the only stress signal wherever the step prints `PAIR GATE SKIPPED` (a clean `main` without `PERF_REF`, a branch without `game/` changes). `PAIR GATE FAILED` or `PAIR GATE INCONCLUSIVE` fails the run, and a failed run records nothing. The step adds about 3 minutes (a full run on a branch that touches `game/` took about 7 minutes) and, like every benchmark here, needs a host without another heavy job.

**While iterating** (spikes and milestone tasks before their exit gate; user, 2026-11-12). Quiet rendered runs agree within about 2 %. A covered window makes every metric about 5× slower (2026-11-12 noise check row), so nothing may overlap the window; focus elsewhere is fine. Blind 3× repeats of all 4 layouts cost 45-60 min per batch.
- Rendered: run only the layout(s) the change touches (`-- --layout=<open|dense|ashfall|horde>`), once. Repeat only when the result is within 3× the quiet spread of the line it is judged against, or when it looks throttled (tick p50 over 1.5× that layout's last quiet row here). A rerun replaces a throttled result; never average it in.
- Headless: run `run_benchmark.sh` while iterating only when simulation code changed; it measures no presentation.
- A/B decisions: interleave A, B. Start with one pair, add pairs only while the gap is under 3× the quiet spread, and stop at 3 pairs.
- Batches: launch the batch script itself with `run_in_background` and wait for its completion notice; no `sleep` poll loops.
- The exit gate above is unchanged.

## When a rendered row is invalid

A rendered row (`sh tools/run_game.sh res://scenes/movement_benchmark.tscn`) is thrown away, not averaged in, when:

- the window was covered by another window: every metric is about 5× slower (the 2026-11-12 noise check row); visible but unfocused is fine;
- the display was asleep or locked: rendered rows were only ever validated on a lit, unlocked screen (display sleep was never measured), so hold the display awake (`caffeinate -dims -w <pid>`, not only the system, which [night run](../night-run.md#start) Start step 5 keeps);
- another Godot process ran during it;
- Godot was started through a symlink outside its `.app` (Homebrew's `/opt/homebrew/bin/godot`): the frame interval is about 3× slower and tick work is unchanged (2026-12-12, interleaved runs of one binary, both engines; [Godot 4.8 stable verification](godot-4.8-stable-verification.md#performance)). `run_game.sh` resolves the link since then; earlier rendered rows do not record how Godot was started;
- the host was busy with browsers, indexing or sync. This alone does not invalidate a row; see the host-load rule under [Pair gate](#pair-gate-benchmark-pair-gate-2026-11-19) ("Host under load breaks A/A").

Start with a sanity run: an Ashfall frame p95 far outside the band of the recent quiet rows in `docs/reference/perf-history.csv` means a dark or covered window, so stop and fix that before taking rows. Record the 1-minute load beside every row.

**Uncapped Mac rows are not player headroom.** Under a 60 fps cap the main thread and the worker ran mostly on efficiency cores (measured 2026-12-09 on `c5d69832`, one machine, Godot 4.8-rc2; the core placement was not captured under vsync, where tick work measured about 4.3 ms median), and the uncapped rendered benchmark keeps the fast cores busy and overstates headroom about three to four times (F100 in [STATUS](../STATUS.md), open; in the 2026-12-10 follow-up seven of eight capped runs overlapped another Godot process, so the ratio is indicative). Compare uncapped rows with each other, never with a player's frame budget.

## How to investigate

- **Profile first.** When performance blocks, name the mechanism with a profiler capture (per-zone profile, `perf`, the browser's profiler, the game's own counters); benchmark rows confirm a fix and do not find one (user, 2026-12-02, after rows were added without progress). The first step after a miss is a profile A/B, not another row batch.
- **Own code first.** Measure and reason about Wargrid's own code and form your own hypothesis before reading other engines; the reference engines answer a specific question, with path and revision, and a survey is never the deliverable (user, 2026-11-11).
- **The Deck is a proxy.** The Steam Deck with Firefox in Desktop Mode is the slowest everyday hardware at hand, used to stand in for a low-end player and never a target platform (user, 2026-12-02). In every finding separate an artefact of that setup (clock-boost policy, Firefox's fresh-profile start-up work) from a problem a real low-end player would have, and do not chase Deck-only quirks that do not generalise.
- **High and Low separately.** A verdict row (for example the worker go-rule rows) is judged at forced High and at forced Low quality separately, never as one blend (worker verdict handoff, private).
- **No loosening.** A budget that a row misses is reported as exceeded, never raised to pass ([AGENTS.md](../../AGENTS.md)).

## Pair gate (benchmark pair gate, 2026-11-19)

**P22 fog exception (user, 2026-11-30).** The owner accepted fog of war's per-tick cost for the P22 merge instead of the 1.020 / 1.025 limit; `MAX_RATIO` stays. The vision-pass spike cut the pass three to five times without moving a digest, and a probe that repeats `run_combat.gd` against `main` `cd1096e5` put the branch at open 1.083 / 1.098, dense 1.085 / 1.092, hordes300 1.056 / 1.050 (p95 / p99, median of 3 alternating runs, **measured**, probe not the gate). The floor rules the limit out: the same tree with every fog cell write removed measured 1.020 / 1.028, 1.032 / 1.037, 1.023 / 1.014, and the writes are pinned behaviour. After the merge `main` carries fog, so later branches compare against fogged references and the limit applies unchanged. The gate's own numbers follow in the P22 benchmark row. Since the merge the hordes300 combat stress row raises `CEILING ALARM` on every `main` run (p95 / p99 3.07 / 4.05 against the 1.82 / 3.64 stress budget): known from fog under this exception, the alarm and budget stay unchanged (user, 2026-11-30); looking only at viewers that moved, the spike's unbuilt step, is the later fog speed-up.

**Status: approved, `MAX_RATIO` p95 1.020, p99 1.025 (user, 2026-11-19).** A/A calibration of the pair gate ([plan](../superpowers/plans/2026-11-18-benchmark-pair-gate.md), Task 6): `PERF_REF=HEAD sh tools/run_bench_pairs.sh` on branch `benchmark-pair-gate`, so reference and branch are the same `game/` tree (`6fa910e`; the night gates ran at that commit, the day gates at `1a3527f`, which changes only `tools/` and docs). Host: the Mac mini (development machine). Two sessions: four gates in a quiet night slot (2026-11-18, 23:56-00:07), four in an ordinary day slot with the desktop in use (2026-11-19, 11:06-11:17). Each gate is 3 alternating pairs; the value is the median of the 3 pair ratios branch/reference.

| Gate | 1-min load at the runs | open p95 / p99 | dense p95 / p99 | hordes300 p95 / p99 |
|---|---|---|---|---|
| aa-s1-1 (night) | 1.13-1.45 | 1.0048 / 1.0081 | 1.0076 / 1.0046 | 1.0072 / 1.0039 |
| aa-s1-2 (night) | 1.17-1.38 | 1.0016 / 1.0027 | 1.0027 / 1.0115 | 1.0020 / 1.0044 |
| aa-s1-3 (night) | 1.14-1.35 | 0.9953 / 1.0040 | 0.9995 / 0.9891 | 0.9962 / 0.9927 |
| aa-s1-4 (night) | 1.11-1.29 | 0.9984 / 1.0018 | 1.0011 / 1.0000 | 0.9997 / 0.9959 |
| aa-s2-1 (day) | 1.41-1.96 | 0.9927 / 0.9956 | 0.9989 / 0.9941 | 0.9983 / 1.0032 |
| aa-s2-2 (day) | 1.11-1.63 | 1.0058 / 0.9969 | 0.9951 / 0.9905 | 1.0041 / 1.0050 |
| aa-s2-3 (day) | 1.29-1.75 | 0.9995 / 1.0009 | 1.0021 / 1.0018 | 1.0007 / 1.0015 |
| aa-s2-4 (day) | 1.42-1.74 | 0.9968 / 1.0009 | 0.9978 / 0.9991 | 1.0000 / 0.9988 |

Spread of the 24 single-pair ratios per row (sd, min-max): open p95 0.0069 (0.982-1.017), p99 0.0057 (0.988-1.010); dense p95 0.0068 (0.984-1.013), p99 0.0100 (0.977-1.015); hordes300 p95 0.0079 (0.978-1.012), p99 0.0059 (0.984-1.012).

**Formula** (fixed in the plan): per metric, worst = the largest median over the 3 rows and 8 gates; proposal = worst + 0.01, rounded up to the next 0.005; for p95 at most 1.02 gives 1.02.
- p95: worst 1.0076 (dense, aa-s1-1) → 1.0176 → **1.020** (the floor).
- p99: worst 1.0115 (dense, aa-s1-2) → 1.0215 → **1.025**.
- One shared value for comparison: 1.025 (the larger of the two).
- Gates that fail at the proposal: 0 of 8 (by construction).

**Sensitivity** (Task 5, 2026-11-18): a 90 µs busy-wait per hordes300 tick (+3.0 %, p95 median 1.0300, p99 1.0302) fails the gate on `hordes300:p95` and `hordes300:p99`; open and dense pass.

**P23 straight routes (user, 2026-11-29):** ships with `hordes300:p99` exceeded (median 1.0664 at the night run, 1.0799 at hardening, limit 1.025 kept); cause and the movement benchmark cost in the [P23 verification](p23-verification.md#benchmark-status).

**Host under load breaks A/A.** Runs with a busy second workload on the host are not in the table: one A/A gate went red at dense p95 median 1.0301 (2026-11-19 09:37), and two day attempts with 1-minute loads up to 8.4 gave single ratios of 0.58-0.82 on the reference side. Pairs cancel steady load but not bursts that land on one side; the gate needs a host without another heavy job, like every benchmark here. Since 2026-12-10 (user) the load average alone never skips or dismisses a run, and the "load gate" of the 2026-11-15 paragraph under Machine-independent counters reads the same way: run it, say the host was busy, settle a row that looks off with a back-to-back `PERF_REF` pair, and rerun an INCONCLUSIVE pair later ([After a merge](../development.md#after-a-merge)).

## Machine-independent counters

Wall-clock numbers vary with hardware; these do not, so they can gate in ordinary headless tests.

Comparable headless rows under host load (user, 2026-11-15): no VM or container (Apple's `container` runs a Linux VM on the same cores, and macOS has no CPU pinning); rows that must compare across days run on the idle Steam Deck over SSH, these counters and the count gates stay the load-proof checks, and Mac rows keep the load gate and reruns.

| Counter | Where | Current | State |
|---|---|---|---|
| Snapshot size in nodes (each dictionary key, value and array element counts 1) for the 300-unit workload at its peak, 38 steps into leg 0 | `test_snapshot_size_ceiling` in `test_benchmark.gd` | ceilings open 84,119; dense 84,983; busiest unit 336 (raised in M6 Tasks 8-9; 79,481 / 80,345 / 322 were the M4 values) | **gated ceiling.** The snapshot is deep-copied twice per tick, so growth is plumbing cost. A change that adds fields fails the test; raise the ceiling deliberately and add a History row. M4's added unit fields will trip it by design (Task1). |
| Path queue peak and drain after a 300-unit group command | printed by both benchmarks | peak 292, drain 38 ticks | reported, not gated beyond the existing 3000-tick leg limit and the 8-queries-per-tick cap |
| Engine draw calls per rendered frame (`RENDER_TOTAL_DRAW_CALLS_IN_FRAME`) | `movement_benchmark.gd` `RENDERED SAMPLE ... draw_calls` | earlier scratch probe: about 601 | added 2026-11-03, **no rendered run yet with the benchmark print**; renderer batching dependent, so only comparable on one renderer |
| Combat target checks per tick (`combat_work()`) | `test_combat_work_ceiling` (BM6) and `test_volley_retaliation_work` (BM6b) in `test_benchmark.gd` | `contact` tick-0 peak 18,168 (base bba985c tree; window (16000, 18500]); joiner work after tick 0 ≤ 1,500 | **gated** (in the suite) |

Not feasible or not done:

- **Canvas commands per frame, in tests.** No headless API reports them (the dummy renderer reports zero draw calls) and `draw_*` methods cannot be overridden to count. The terrain regression is covered by the rendered benchmark instead.
- **A\* node expansions.** Navigation uses Godot's built-in `AStarGrid2D.get_id_path`, which exposes no work counter; counting would mean reimplementing it. The 8-queries-per-tick cap plus the queue figures above are the available proxies. Worst command-tick spike (7.8 ms on the dev machine) is probably this work, unproven.

## Not covered yet

CI does not run any benchmark; trend logging on the Linux/Windows/macOS runners (slower than the dev machine) is a candidate.

CI guard design (proposal, T0d 2026-11-08; text only, no workflow edited, a `.github/workflows` change needs the user's OK):

- **Already gated in CI** (they run in the suite, `sh tools/run_tests.sh`): BM5 snapshot node ceilings (`test_snapshot_size_ceiling`), BM6 `contact` tick-0 `combat_work` peak in (16000, 18500], BM6b joiner work ≤ 1,500 per tick after tick 0. All three are counters, so they do not depend on the runner.
- **Counters worth adding** (also machine-independent): path-queue peak per group command (printed today, `queue_peak`, not asserted) and `_nearest` candidates per call (`combat_work` divided by calls; needs a call counter in `combat.gd`).
- **Wall-clock rows on runners are trend-only and never fail**: runners differ from the dev machine and from each other, and load moved rows by about 60 % in M7. Log p95 / p99 per layout as a CI artifact; compare by eye or against a stored median, never as a gate.
- The wall-clock gates in `run_benchmark.sh` stay a local, quiet-host exit-gate step.

Not measured for F: Chrome (V8), rendering on the Deck, the Deck in Game Mode.
Per-zone profiling (`sh tools/run_profile.sh`, report-only) and the ranked hotspot tasks live in the [performance spike](performance-spike.md); none is approved.

## Target factor measurement (2026-11-06)

Same tree (`63f5a9a`, plus the bench runner on branch `spike-target-factor`), Godot 4.7.2 `ed1daf0bf` on both machines, one run per configuration (expect about ±5%). Development machine: Apple M6, idle (load about 1.7, no heavy app running; an earlier loaded run was 5–8% slower). Target: Steam Deck (AMD Custom APU 0932, SteamOS 3.9.5, Desktop Mode, on mains power). Browser runs used the no-threads release web export, cross-origin isolated (`crossOriginIsolated` true); without isolation Safari and Firefox round timers to 1 ms.

The measuring Deck is the OLED model (APU 0932, 90 Hz panel); the LCD model is unmeasured (D19 above). Same-tree re-measurement (`9f1ae41`, 2026-11-19, low-end report, private; SteamOS 3.9.6, Firefox 160 flatpak, no-threads Wasm): browser F 5.03-5.30 on the combat and team rows, movement dense 6.46 the outlier; a threaded build would need about 5.28-5.70 (estimate: a 5-7.5 % threads tax). F stays 5.5 (D2, user, 2026-11-19).

p95 / p99 sim tick (ms); F = row ÷ Mac editor build.

| Row | Mac editor | Deck editor | Deck release | Deck Firefox (WASM) | F native (editor) | F browser |
|---|---|---|---|---|---|---|
| movement open | 1.588 / 1.779 | 6.594 / 7.063 | 5.396 / 6.814 | 8.54 / 9.30 | 4.15 / 3.97 | 5.38 / 5.23 |
| movement dense | 1.575 / 1.830 | 6.664 / 7.197 | 5.390 / 6.282 | 8.58 / 9.58 | 4.23 / 3.93 | 5.45 / 5.23 |
| combat open | 2.380 / 3.342 | 8.451 / 11.719 | 6.793 / 9.408 | 11.86 / 16.70 | 3.55 / 3.51 | 4.98 / 5.00 |
| combat dense | 2.665 / 4.228 | 9.317 / 14.268 | 7.516 / 11.521 | 13.32 / 21.16 | 3.50 / 3.37 | 5.00 / 5.00 |
| combat contact | 1.006 / 1.401 | 3.530 / 4.836 | 2.800 / 3.802 | 5.04 / 6.88 | 3.51 / 3.45 | 5.01 / 4.91 |
| combat skirmish3v3 | 1.209 / 1.369 | 4.247 / 4.842 | 3.427 / 3.920 | 6.02 / 6.86 | 3.51 / 3.54 | 4.98 / 5.01 |
| team match (Ashfall 3v3, profiler on) | 2.411 / 5.512 | 9.100 / 20.448 | 7.544 / 17.402 | 12.74 / 28.04 | 3.77 / 3.71 | 5.28 / 5.09 |
| lockstep overhead p99 | 0.067 | 0.226 | – | – | 3.37 | – |

Other ratios: release builds run 18–20% faster than the editor build on both machines (measured 2026-11-06, before the spike fixes and before 45df3eb; ws6 Job C re-measures) (Mac release p95 in table order: 1.312 / 1.316 / 1.900 / 2.114 / 0.821 / 0.981 / 1.948). WebAssembly against native release on the same hardware: 1.6–1.8× (Deck Firefox), about 1.6× (Mac Safari p95 in table order: 2.12 / 2.12 / 3.14 / 3.52 / 1.32 / 1.58 / 3.12). The bench runner reproduces the benchmark scripts within about 1% on the Mac editor build (team match ends at the same tick, 20425).

Deck against the target budgets directly (10 / 20 ms): native editor build passes every row except the team match p99 (20.45 ms, 2% over); native release passes all. Firefox fails combat open p95 (11.9), combat dense (13.3 / 21.2) and the team match (12.7 / 28.0, worst tick 65 ms, about two ticks). The team match worst tick is longer than a 33.3 ms tick on every Deck configuration (47.6 editor, 38.6 release).

Rerun (report-only, never gates):

```sh
godot --headless --path game --import
godot --headless --path game --script res://benchmarks/bench_runner.gd        # editor build, any machine with the repo
sh tools/export_build.sh "Linux Bench" build/linux/WargridBench.x86_64       # also "macOS Bench" → build/macos/WargridBench.app
build/linux/WargridBench.x86_64 --headless                                    # release build
sh tools/export_build.sh "Web Bench" build/web-bench/index.html
python3 -I tools/serve_web_bench.py build/web-bench build/web-results         # then open http://127.0.0.1:8060/ in the browser, tab in front
```

The `wargrid_bench` feature tag (presets `Web Bench`, `macOS Bench`, `Linux Bench`) swaps the main loop to `WargridBenchRunner`, which runs the movement, combat and team-match workloads in 30-tick chunks per frame and prints the benchmark summary lines; the web build posts them to the server's `/result`, which writes one log per run. On another device, copy the export and the server there and open the page on its own localhost (cross-origin isolation needs a secure context).

**Steam Deck as a test device (user, 2026-11-06).** The user's Deck is available for Linux x86_64 and browser (WebAssembly) runs: SSH through a host alias in the owner's SSH configuration (user, 2026-11-29; before that the address was asked each time); ask the user to switch to Desktop Mode and to plug it in (check `/sys/class/power_supply/ACAD/online` is `1`). `sshd` is left running but only survives a reboot if the user enabled it. Install the pinned Godot Linux build checked against the CI SHA-256, work in one folder under `~`, and on cleanup remove only what the run created (`~/.local/share/godot` also holds another project's data). Firefox is installed as a flatpak; start it with `systemd-run --user flatpak run org.mozilla.firefox <url>`, and run servers as `systemd-run --user` units, because plain background processes die with the SSH session. Opening a window on the Deck needs the user's OK like any visible check. Replaced since: a window on the Deck needs no question (user, 2026-11-19), the Deck may be used without the owner present (user, 2026-11-20), and neither a Deck run nor its setup is asked for; check Desktop Mode and AC over SSH instead (user, 2026-12-03, confirmed 2026-12-12). Deck rows are not an attended step. The alias and device facts are in `machines-and-accounts.md` (private).

**Steam Deck frame-goal rerun (runbook; checked 2026-12-10 against the 2026-12-09 P35 run and `tools/`).** [AGENTS.md](../../AGENTS.md#how-a-package-runs) step 3 owes this rerun when a package changes simulation or presentation; the limits are the "Steam Deck frame goal" row in [Budgets](#budgets). It compares the branch with its control (the `main` commit the branch started from) in one Deck session, on the no-threads web build, so tick cost and frame cost are read on the low-end proxy and not guessed from the Mac.

1. **Trees and exports (Mac).** `git archive` the control and the branch commit into scratch folders outside the repository (never a worktree, and never under `build/`: inside the repository `tools/export_build.sh` overwrites `game/build_commit.txt` with the checkout's commit). Apply the harness overlay to both: the match-bench files and the draw-culling hunks of the 2026-11-22 harness, inserted by script with asserts, so a tree it no longer fits fails loudly; the team load starts at tick 10200 (`TEAM_START_TICK` in `game/scripts/debug/bench_loads.gd`). Write `<sha>-harness-s10200` into `game/build_commit.txt`, run `godot --headless --path game --import`, then `WARGRID_SYNTH_AUDIO=1 sh tools/export_build.sh 'Web Match Bench NT' <out>/index.html` per tree (the script deletes `game/build_commit.txt` when it exits, so write it again before step 2 if the Mac log should carry the same label); the two `.wasm` files must hash equal.
2. **Digest reference (Mac).** `godot --headless --path <tree>/game res://scenes/match_bench.tscn -- --load=team` prints `DIGEST` lines per tree. A Deck page counts only if its digests equal that tree's. If the arms' digests differ the branch plays a different match: say so and give units, shots and deaths per arm.
3. **Preflight (over SSH, no question; user, 2026-12-03, confirmed 2026-12-12; this step updated 2026-12-12).** The Deck is in Desktop Mode, on AC (`/sys/class/power_supply/ACAD/online` is `1`), load under 1.0, no Firefox of the owner's running; the Firefox window on the Deck (about 25 minutes per 6 pages) needs no yes (see above). Otherwise skip and record why.
4. **Pages (Deck).** Copy the exports, `tools/serve_web_bench.py` and the runner to one Deck folder; one `systemd-run --user` job runs the page list under a sleep inhibitor. Per page: wait for AC and a 1-minute load of at most 1.2, create a fresh Firefox profile, serve the export from the Deck's own localhost with `serve_web_bench.py` (the isolation headers need a secure context), open a same-origin 60 s delay page that then loads the bench with `?load=team` (Firefox's fresh-profile start-up work ends inside the delay), wait for `WORKER BENCH DONE` (cap 15 min per page), take the clock sampler's `CLOCK` line (fastest core GHz, boosted share), stop the units, delete the profile, settle 20 s. Each page is 300 warm-up plus 1800 ticks.
5. **How many.** Six pages per tree since 2026-12-03 (three before), alternating, control first, in two jobs of three pages per tree; about 50 minutes of Deck time plus staging.
6. **What counts.** A page needs one web log with `WORKER BENCH DONE`, `cross_origin_isolated` true, a `WORKER RUN` line, one `CLOCK` line and digests equal to the Mac's. Rows compare only if the arms' fastest-core clock differs by at most 10 % and their boosted share by at most 0.25 (`CLOCK_MAX_GAP`, `CLOCK_MAX_BOOST_GAP` in `tools/worker_ab.py`). Report the median and range of six per figure (CPU p95, p99, frames per second, long frames per second, main-thread ms per tick) and an exact two-sided permutation test, branch minus control; a difference inside the pages' own spread is "no difference separable".
7. **Record.** One History row in [the archive](performance-archive.md#history) (its setup and verdict, like the existing Deck rows); six `perf-history.csv` lines for the branch's pages (label `Deck frame goal <package>`, machine `deck-firefox`, metric `frame_cpu`, scenario `team`, method `match-bench`, source `frame-goal <package> (private)`); a `DECK_RATES` entry in `tools/perf_chart.py`; then `python3 tools/perf_chart.py`, `sh tools/run_python_checks.sh` and `sh tools/check_public.sh`. Limits stay as they are; a miss is reported as exceeded.
8. **Cleanup.** Stop and delete only what this run created: units, profile folders and the Deck folder carry the run's own prefix. Other folders on the Deck (and `~/.local/share/godot`) belong to other work.

Ordering: the local steps 1 and 2 never overlap a test suite, benchmark, rendered run, capture or trace compare on the Mac; the Deck steps may overlap anything. The Mac needs no window, all its Godot calls are headless.

**Used when present (outside the repository).** No runner is tracked, so a clean clone cannot run steps 1 to 8 as written; then report the rerun as "not verified from a clone", not as skipped silently. The working copy is the newest rerun's folder in the night work folder (`~/projects/wargrid-overnight-work/`): the P35 run's `p35-harden-night/deck-p35/` holds a `RUNBOOK.md`, `arms.env` (control and branch commit), scripts for preflight, build, Mac digests, staging, polling, fetching, extraction and cleanup, and the page runner with its manifests. Each rerun copies the newest folder and renames its prefix, and a missed rename is a known error source. The harness overlay is `deck-main-2026-11-22/harness-main.patch` there; the delay page and clock tools come from `worker-go/deck/`. Worked examples are in the private research notes `deck-frame-goal-2026-12-01.md` and `deck-frame-goal-2026-12-03-p27.md` (private), and `p25-frame-goal-procedure.md` in the night work folder is a procedure rebuilt from three runs (private).
