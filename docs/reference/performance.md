# Performance ledger

Current numbers and rules on one page. Old measurements and the dated History rows live in the [archive](performance-archive.md#history), where a new History row is also added.

<!-- perf-charts:begin -->
**4 of 22 areas over budget**

| Area | Status | Budget used | vs last run | As of |
| --- | --- | --- | --- | --- |
| **Background upkeep, huge crowds** | 🔴 Over | ██████████▶ 210% | 🔻 2% better | 2026-12-13 |
| **3v3 match, bots and simulation (real 3v3)** | 🔴 Over | ██████████▶ 145% | ➖ same | 2026-12-13 |
| **Background upkeep, armies on the move** | 🔴 Over | ██████████▶ 144% | 🔻 3% better | 2026-12-13 |
| **Combat, huge battles** | 🔴 Over | ██████████▶ 103% | ➖ same | 2026-12-13 |
| Steam Deck Firefox, worker job p99 | 🟡 Close | █████████░ 94% | 🆕 first run | 2026-12-20 |
| 3v3 match, background upkeep (real 3v3) | 🟡 Close | █████████░ 92% | ➖ same | 2026-12-13 |
| Drawing the screen, big map (Ashfall): main-thread CPU per frame, slowest moments | 🟢 OK | ████████░░ 82% | 🔻 7% better | 2026-12-12 |
| Drawing the screen, big map (Ashfall): main-thread work per simulation tick | 🟢 OK | ████████░░ 80% | 🔻 16% better | 2026-12-12 |
| Drawing the screen, big map (Ashfall): simulation job on the worker | 🟢 OK | ███████░░░ 77% | 🔻 15% better | 2026-12-12 |
| Drawing the screen | 🟢 OK | ███████░░░ 77% | ➖ same | 2026-12-09 |
| 3v3 match, simulation (real 3v3) | 🟢 OK | ███████░░░ 73% | ➖ same | 2026-12-13 |
| Steam Deck native, 3v3 match: CPU time per frame | 🟢 OK | ██████░░░░ 65% | 🆕 first run | 2026-12-20 |
| Steam Deck native, worker job p99 | 🟢 OK | █████░░░░░ 56% | 🆕 first run | 2026-12-20 |
| Steam Deck Firefox, frame CPU p95 | 🟢 OK | ████░░░░░░ 49% | 🆕 first run | 2026-12-20 |
| Combat, normal fights | 🟢 OK | ████░░░░░░ 45% | ➖ same | 2026-12-13 |
| Steam Deck native, 3v3 match: CPU time per frame, slowest moments | 🟢 OK | ███░░░░░░░ 34% | 🆕 first run | 2026-12-20 |
| Unit movement, slowest moments | 🟢 OK | ███░░░░░░░ 33% | ➖ same | 2026-12-13 |
| Combat, normal fights, slowest moments | 🟢 OK | ███░░░░░░░ 30% | 🔺 1% worse | 2026-12-13 |
| Unit movement | 🟢 OK | ██░░░░░░░░ 28% | 🔻 5% better | 2026-12-13 |
| Steam Deck Firefox, frame CPU p99 | 🟢 OK | ██░░░░░░░░ 28% | 🆕 first run | 2026-12-20 |
| Steam Deck Firefox, frame start interval p99 | 🟢 OK | ██░░░░░░░░ 28% | 🆕 first run | 2026-12-20 |
| Online play overhead | 🟢 OK | █░░░░░░░░░ 14% | 🔻 2% better | 2026-12-13 |

Percent of the limit for a low-end device, estimated from this Mac, except the Steam Deck rows, which are measured on the Deck (see the ledger for how). 🔺 = used more of the limit than last run. Small changes can be run-to-run noise. As of = when that area was last measured; areas drawn from rendered runs update only at milestone gates.

Details:

- movement p95: 28% of budget (auto 8db448fa, 2026-12-13), 5% faster than auto e20bea04 (worst vs worst); run-to-run spread up to 50%
- movement p99: 33% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread up to 50%
- combat gated p95: 45% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread up to 58%
- combat gated p99: 30% of budget (auto 8db448fa, 2026-12-13), 1% slower than auto e20bea04 (worst vs worst); run-to-run spread up to 58%
- combat stress p95: 103% of budget, exceeded (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); run-to-run spread up to 41%
- plumbing, movement layouts: 144% of budget, exceeded (auto 8db448fa, 2026-12-13), 3% faster than auto e20bea04 (worst vs worst); no historical spread estimate
- plumbing, horde: 210% of budget, exceeded (auto 8db448fa, 2026-12-13), 2% faster than auto e20bea04 (worst vs worst); no historical spread estimate
- rendered tick-frame p95: 77% of budget (Worker flip work guards, inline arm, 2026-12-09), unchanged vs Worker flip rendered after review fixes, inline arm (worst vs worst); no historical spread estimate
- Ashfall tick work p95: 80% of budget (Godot 4.8 stable, covers 1e4b73e2, 2026-12-12), 16% faster than P39 merge, covers P2.3a2 (worst vs worst); no historical spread estimate
- Ashfall worker job p95: 77% of budget (Godot 4.8 stable, covers 1e4b73e2, 2026-12-12), 15% faster than P39 merge, covers P2.3a2 (worst vs worst); no historical spread estimate
- Ashfall frame CPU p99: 82% of budget (Godot 4.8 stable, covers 1e4b73e2, 2026-12-12), 7% faster than P39 merge, covers P2.3a2 (worst vs worst); no historical spread estimate
- lockstep p99: 14% of budget (auto 8db448fa, 2026-12-13), 2% faster than auto e20bea04 (worst vs worst); no historical spread estimate
- deck frame p95: 65% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- deck frame p99: 34% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- Firefox CPU p95: 49% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- Firefox CPU p99: 28% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- Firefox interval p99: 28% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- native worker p99: 56% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- Firefox worker p99: 94% of budget (Deck frame goal F81, 2026-12-20), no previous run; no historical spread estimate
- 3v3 upkeep: 92% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); no historical spread estimate
- 3v3 sim p95: 73% of budget (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); no historical spread estimate
- 3v3 bots + sim p95: 145% of budget, exceeded (auto 8db448fa, 2026-12-13), unchanged vs auto e20bea04 (worst vs worst); no historical spread estimate
<!-- perf-charts:end -->

## Target device (measured 2026-12-20)

- **Sim-only F = 3.5** (user, 2026-12-20). Divide the target sim budgets by this factor for the Apple M6 editor. [F81](#f81-native-deck-calibration) replaces the [historical Firefox factor](#target-factor-measurement-2026-11-06) of 5.5 for simulation. Presentation, plumbing, lockstep, regression ceilings and the separate P6 +0.500 ms cap are unchanged.
- Simulation runs at 30 Hz. Native threaded Deck targets 60 fps. Threaded Firefox has a 30 fps floor.

## Budgets

Movement and normal combat check both sim-only percentiles in `timing_stats.gd`. The timer includes movement orders and excludes snapshots. Combat stress budgets are reported separately from the fixed drift alarms. The Ashfall work guards remain in force.

| Metric | Share chosen on target | Target budget | Mac budget or direct check | Measurement | Status |
|---|---|---:|---:|---:|---|
| Sim-only tick p95 (300 units moving) | 30% of a tick | 10 ms | 2.86 ms | F81 Mac median, open 0.811 / dense 0.821 ms | passes |
| Profiled team tick with bots, p95 | previous combined allocation | 10 ms | 1.82 ms | `team.tick` includes opponent decisions | unchanged, see status above |
| Sim-only tick p99 | 60% of a tick | 20 ms | 5.71 ms | F81 Mac median, open 0.979 / dense 1.971 ms | passes |
| Presentation plumbing per tick (`snapshot` + view deep copy + sort; since 2026-11-15 recorded on every `run_benchmark.sh` as the hand-off sum `view_state` + `view.sort` + `view.batch` from headless `run_profile.gd`, scenarios `<label>:profile`, profiler on) | 15% of a tick | 5 ms | 0.91 ms | about 1.9 ms (0.69 + 0.67 + 0.57, scratch probe 2026-11-03, not a repo tool yet; spike R2, Ashfall rendered, profile on: `snapshot` 1.47 + `view.copy` 0.08 + `view.points` 0.08 + `view.sort` 0.05 = 1.68, **but `snapshot` is called twice per tick there: the second call is the harness's `MovementWorkload.settled()`, not the game; one snapshot costs 0.73-0.75 ms, so the plumbing is 0.87 ms on Ashfall (passes by 0.04), 1.21 on the horde layout and 1.30 on large_196 (exceeded)**; confirmed post-P1 (one snapshot call per tick) on 46020ab, `--profile`, n 2: Ashfall 0.86-0.87, open / dense 0.88-0.90, horde 1.21-1.23, large_196 1.29-1.31; see [snapshot copy design](../superpowers/specs/2026-11-08-snapshot-copy-design.md); snapshot size is gated by node count below | **Ashfall passes, horde and large_196 exceeded** until the art lab; **since the art lab (2026-11-10, gate 2) exceeded on every layout, Ashfall included**: snapshot 0.75 + `WorldBatch.objects()` + `build()` 1.17 (Low) / 1.42 ms (High), headless scratch timing after the look fix, so about 1.9 (Low) to 2.2 ms (High) against 0.91 (before the look fix: 1.12 / 1.37). after the speed-ups 0.75 + 0.87 (Low) / 1.01 (High) = about 1.6-1.8 ms ([art lab exit rerun](performance-archive.md#art-lab-exit-rerun-2026-11-10-tree-96f89e8)), still over; what stays over goes to a performance spike ([art lab verification](art-lab-verification.md)) |
| Rendered frame interval p95 (300 units, vsync off, includes tick frames) | full frame | 16.7 ms | 3.04 ms | post-P1 on 46020ab (2026-11-08, n 2 per mode, load 1.69-2.64): unprofiled open 1.84-2.00 / dense 0.89-1.94, `--profile` open 1.83-1.98 / dense 1.86-2.01 (R2, pre-P1, `--profile`: open 1.40-2.16 / dense 2.10-2.16; M6 Task 13: 5.4 / 6.7). Horde layout (400 units fighting): unprofiled 3.40-3.86, `--profile` 3.72-4.02, not part of this row | open and dense pass in both modes (worst 2.01); the horde layout is above 3.04, reported, not loosened |
| Rendered frame interval p95, Ashfall layout (194x187, 300 move-only units, 6 buildings, 12 supply sources; `movement_benchmark.tscn`, R2) | full frame | 16.7 ms | 3.04 ms | post-P1 on 46020ab (2026-11-08, n 2 per mode, load 1.69-2.64): unprofiled 2.250 / 2.833, `--profile` 2.338 / 2.663 (R2, pre-P1, `--profile`: 2.89-3.02; the one unprofiled 0.506 of 2026-11-08 is not reproduced, its cause not established) | passes in both modes by 0.21-0.79 ms. The 3.3 ms regression guard that stood beside it (`ASHFALL_FRAME_P95_MS`, tightened from 4.5 on 2026-11-08 by the user's decision) is dropped, see the Ashfall work guards below |
| Steam Deck frame goal, threaded Linux, High, both 3v3 loads | 60 fps | CPU p95 ≤ 16.7 ms, CPU p99 ≤ 33.3 ms, ≥ 57 frames per second, ≤ 1 long frame per second (start gap >33.3 ms) | on device | [F81](#f81-native-deck-calibration) | passes |
| Steam Deck browser floor, threaded Firefox, High, both loads | 30 fps | CPU p95 ≤ 33.3 ms, CPU p99 ≤ 66.7 ms, ≥ 30 fps, start interval p99 ≤ 66.7 ms (at most 1% longer) | on device | [F81](#f81-native-deck-calibration) | passes |
| Lockstep overhead per tick p99 (`finish_tick` + `receive`: encode, decode, digest on hash ticks; excludes sim step and snapshot) | 10% of a tick | 3.3 ms | 0.6 ms | 0.067 (contact) | passes |

Watch items, no gate (Flatter worst ticks, branch `flatter-worst-ticks`, 2026-11-14: team match `opponent.decide` max 8.0 -> 2.1 ms, `service_paths` max 9.5 -> 3.4 ms, `step` max 10.6 -> 5.2 ms; hordes300 `combat_fire` max 5.6 -> 1.5 ms and `WORST TICK` 7.6 -> 4.0 ms; medians of five runs, [verification](flatter-worst-ticks-verification.md)): worst sim tick 7.8 ms on the dev machine (2026-11-03: command ticks, path queue burst), which would be about 47 ms on the target, longer than a tick. Updated 2026-11-08: team match 10.1-10.2 ms at tick 5730 (most likely an A* burst in `step.service_paths` on an AI decision tick, [T1b](perf-spike-verification.md#t1b-team-match-zones)); combat `contact` 11.2-11.4 ms at tick 420 (a synchronised volley); on the Deck the team-match worst tick is 34 ms native and 40.6 ms in Firefox, longer than one 33.3 ms tick. Dense-map worst rendered frame 19.5 ms.

Changing a budget or factor requires owner approval. Report a miss against the approved target.

## Movement and avoidance

**P5 + P6 acceptance (user, 2026-12-21).** This package replaces the uniform +0.500 ms avoidance limit with battle budgets and crowd completion checks. These are targets for the combined build. The existing charts and F81 measurements describe prior builds. Retain the general project checks and [F81 frame and worker checks](#f81-native-deck-calibration) alongside the stricter package limits below.

**Before the offline match.** Pass `sh tools/run_checks.sh`, the full default-off suite and stock traces. Verify deterministic, crash-free operation and static safety in the new mode, including the isolated F94 cliff move. Offer the F8 build then. Run native and threaded Firefox Deck diagnostics on `team` and `skirmish3v3` alongside the owner's ten-minute match. Report misses. Hardware optimization and the full shipping checks follow the match.

**Before changing the default.** Require owner sign-off, the first two tiers and completion and regression checks in the last two. Record work inside every timing window. Report the build, workload, samples, spread, worst tick and whether the scripted actions ran. Keep the current trace pins until the single default change.

1. **Correctness and determinism.** Headless checks cover isolated F94 Bulldozer route and driven cliff clearance, building corners, one-cell gaps that infantry traverse and vehicles neither plan nor drive through, two-cell vehicle passages, repeated clicks, immediate Stop and split, Ctrl speed, head-on pairs and columns, crossing streams, narrow exits, friendly jam recovery, idle order preservation, busy shooters and builders, a defended two-cell choke, opposing infantry, supply detours and automatic recovery after a blockade, and explicit contact targets. Check a China truck and a gathering FRC Laborer against both friendly and hostile traffic. Groups settle within two seconds of tail contact. Require identical results with reversed storage and matching traces on macOS, Linux, Windows and WebAssembly. Retire the historical 261-command F94 match as an acceptance test. Retain the cliff regression.
2. **Demanding 3v3 battles.** Use the hard limits below. Time `skirmish3v3` and `heavy_3v3_clash` on the Mac. The clash puts 210–240 mixed units across six seats on Ashfall, with a simultaneous 35-unit order from each seat and a building placement inside the measured window. Include placement in timing and report its tick separately. Run rendered High `team` and `skirmish3v3` on both Deck targets.
3. **Routine matches.** Check completion and regressions in 1v1, ordinary team play and `recorded_match`. Record a new match when the default changes.
4. **Scaling.** Require completion without permanent stalls. Run one round trip on `movement_open` and `movement_dense` from legal, separated starts. Keep the live `hordes300` battle with 300 attackers and 100 defenders, including its combat checks. Repeat the attack without defenders to isolate movement from casualties (user, 2026-12-21). Require 300/300 settled before tick 3,000 in each round trip and the undefended attack. Report p95 drift and signs of quadratic scaling for these workloads. Timing here does not block release.

| Tier 2 target | Sim or worker time | Rendered play |
|---|---|---|
| Mac editor, simulation only | p95 ≤ 2.40 ms and p99 ≤ 4.50 ms | Measured separately on Deck |
| Native Steam Deck | Worker p99 < 26 ms and maximum < 40 ms | Target 60 fps, at least 57 fps |
| Steam Deck, threaded Firefox | Worker p99 < 33.3 ms and zero room refusals | At least 30 fps |

## P5 forward budget

Historical planning shares (D10, user, 2026-12-18). The [combined checks](#movement-and-avoidance) supersede the P6 cost cap. These shares counted bots inside the 1.82 ms Mac target for a simulation tick at p95 ([D5](design-answers-2026-11-08.md#low-end-report-loose-ends-user-2026-11-20)). The breakdown uses the example allocation from the private low-end performance budget report, section 10.6. Rounded shares of a target cannot be added up as measured percentiles.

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

**README performance overview.** The newest native Deck team measurement supplies the median frame rate, long frames per second, visible unit count and frame CPU p95 for the light and dark SVGs. `tools/perf_chart.py` reads milliseconds from the CSV and the other fields from `DECK_RATES`. The ledger table uses the worst repeat across both 3v3 loads. Historical unthreaded Firefox rows stay in the CSV.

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

**Performance direction (user, 2026-12-02 and 2026-12-20).** [F81](#f81-native-deck-calibration) applies the native frame target and the browser floor. Earlier budget decisions and proposals on this page describe their original measurements.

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

F81 covers sim-only work on the OLED Deck in Desktop Mode. Other devices, Game Mode and browser rendering require separate measurements.
Per-zone profiling (`sh tools/run_profile.sh`, report-only) and the ranked hotspot tasks live in the [performance spike](performance-spike.md); none is approved.

## F81 native Deck calibration

Approved 2026-12-20 on clean `af6df993`, Godot 4.8 stable `6b1d9928d`. The [History row](performance-archive.md#history) records both machines. Three unpaced runs per machine used the same `bench_runner.gd` movement and combat loops with activity and digest checks outside timing. Each workload used 300 warm-up and 1,800 measured ticks. All 18 pairs matched on tick, digest and activity.

| Workload | Deck release p95 ÷ Mac editor p95, ratio of medians | Three individual ratios |
|---|---:|---|
| Movement open | 2.727 | 3.472, 2.727, 2.624 |
| Movement dense | 2.674 | 2.801, 2.674, 2.231 |
| Combat open | 2.756 | 2.756, 2.742, 2.731 |
| Combat dense | 2.604 | 2.604, 2.421, 2.764 |
| Contact | 2.685 | 2.702, 2.685, 2.646 |
| Skirmish 3v3 | 2.711 | 2.719, 2.730, 2.520 |

**Projection.** Round the largest observed pair (open movement, 3.472) up to 3.5. The p99 projection uses the same p95 factor. This gives 10 / 3.5 ≈ 2.86 ms and 20 / 3.5 ≈ 5.71 ms on the Mac. At 30 Hz the target allocations leave 23⅓ and 13⅓ ms for other work including bots, views, events and occasional digests. Check the complete worker job separately on each device. Its p99 must stay strictly below 33.3 ms.

**Measured matches.** Six valid runs per cell, High, smooth, stock worker with synthetic audio. Medians in ms except fps. The last column gives worst observed worker p99 and maximum job time. All seven digests per run matched the Mac reference. Team measured ticks 10,500–12,300 with 944 shots and 28 deaths. Skirmish measured ticks 300–2,100 with 3,984 shots and 136 deaths. No queue refusals or catch-up waits. No obscured or timed screenshot runs counted.

| Build and load | CPU p95 / p99 | Start interval p95 / p99 | fps | Job p95 / p99 | Worst p99 / max |
|---|---:|---:|---:|---:|---:|
| Linux team | 10.89 / 11.46 | 17.17 / 19.84 | 85.05 | 15.07 / 18.45 | 18.80 / 26.89 |
| Linux skirmish3v3 | 9.21 / 9.90 | 13.16 / 14.18 | 90.01 | 8.09 / 9.65 | 10.82 / 12.69 |
| Firefox team | 16.41 / 18.54 | 15.48 / 18.61 | 89.13 | 24.62 / 30.27 | 31.38 / 45.02 |
| Firefox skirmish3v3 | 13.19 / 14.51 | 11.98 / 12.55 | 89.99 | 13.72 / 16.76 | 17.52 / 23.38 |

The harness samples frame starts and CPU in the same window. In `match_bench_screen.gd`, `_process` measures the time between starts. `_sample_frame` adds carried script work, drawing, render CPU and setup estimates. That sum can exceed the start interval, as it does in Firefox. Keep the CPU and delivery checks separate.

Every repeat passed. Native had zero starts over 33.3 ms. Firefox start p99 stayed below 66.7 ms, the two-frame threshold at 30 fps. Every Firefox team repeat included a job longer than a tick. The team runs spent most samples at boost clocks. Clock gaps stayed within the comparison limits for each load. These desktop measurements do not establish handheld battery performance.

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

**Steam Deck frame-goal rerun (F81, 2026-12-20).** Compare a package with its base on the same Deck. Use the private F81 research folder’s README and clean runner for the commands. The runner is outside this repository. If absent, report “not verified from a clone”. The original no-threads procedure and its sources are preserved in this ledger at `af6df993`.

1. Archive both revisions outside the repository. Set the build ID before every export and reference run. Import with the pinned editor. Use `WARGRID_SYNTH_AUDIO=1 sh tools/export_build.sh` with `Linux Match Bench` and `Web Match Bench T` for each revision. Check the Web thread setting and equal engine hashes. The stock match scene includes the combat window.
2. On the Mac, run each tree headless with `res://scenes/match_bench.tscn -- --driver=worker --load=team --quality=high` and again with `--load=skirmish3v3`. Check completion, per-load digests, units, shots and deaths. Keep the Mac free of concurrent suite, timing and capture jobs until exports and references finish.
3. Check Desktop Mode, AC, idle load below 1.0, no Firefox and no competing runs over SSH. Skip and record why if unavailable. Stage in a new directory with unique unit and profile names. Use `systemd-run --user` under a sleep inhibitor. Before each page check AC and load ≤1.2.
4. Alternate control and branch for six repeats per tree, load and platform. Force the worker and High on both. Serve Web locally via `tools/serve_web_bench.py` with a fresh Firefox profile and 60 s startup delay. Verify isolation, foreground and unobscured content. Exclude covered runs. Keep captures outside the timed interval. Settle 20 s between pages.
5. Require `WORKER BENCH DONE`, actual `sim_mode=worker`, thread support, job samples and a complete 300 + 1,800 tick window. Compare all seven 300-tick digests and activity to that tree’s reference. Report any change of match between trees. Require one CLOCK line per page. Reject comparisons above a 10% fastest-core gap or 0.25 boosted-share gap per load, including individual pages against the opposite mean.
6. Check each repeat against [Budgets](#budgets) and the [worker deadline](#f81-native-deck-calibration). Report median and range, slowest two-second pace, waits and refusals. Keep native long starts/s and Firefox start p99 separate. For paired package reports retain the exact two-sided permutation test and flag differences inside the spread.
7. Record a [History](performance-archive.md#history) row, per-run `frame_cpu`, `frame_start` and `worker_job` rows on `deck-native` and `deck-firefox-threaded` in the CSV (method `match-bench-worker`), and native team medians in `DECK_RATES`. Run `python3 tools/perf_chart.py`, `sh tools/run_python_checks.sh` and `sh tools/check_public.sh`.
8. Retrieve logs even on failure. Verify the copy before removing only this run’s units, profiles and remote files.
