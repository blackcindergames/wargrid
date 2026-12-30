# Movement & Avoidance Implementation Plan

Use test-driven development for each task. Check off work only against the named evidence.

**Goal** — One playable offline comparison on Ashfall, including supply traffic and combat.

**Architecture** — The existing simulation chooses movement at the tick boundary. An immutable start-of-tick traffic pass and a static tiled planner serve all ground orders. The offline driver sends the selection with the worker job.

**Tech stack** — Godot 4.8 stable, typed GDScript, 30 Hz.

**Spec** — [Approved one page](../specs/2026-12-21-movement-and-avoidance-one-page.md), [decisions](../../reference/design-answers-2026-11-08.md#movement-and-avoidance-user-2026-12-21), [checks](../../reference/performance.md#movement-and-avoidance).

## Global constraints

Current stays on for existing tests, online and default play. No trace changes before the match. Keep combat radii unchanged. Use the approved movement radii and clearance margins. No static simulation caches. Only serializable state affects future ticks.

## Review focus

- An unreachable preferred dock must not starve a truck.
- A wall change at a tile edge must invalidate crossings on both sides.
- A Laborer must fit a one-cell opening even when ordered with a tank.
- A supply runner waiting behind an enemy must resume without another command.
- An F8 press during a move must preserve selection, orders and current positions.

## 1. Ground destinations and routes

- [x] Record the four default replay traces. Reproduce F28 in `test_supply.gd` with a sealed preferred source and a reachable alternative. Check that the selected target changes and cargo arrives. Correct ground eligibility in `supply_collection.gd`.
- [x] In `test_movement_trial.gd` check same-tick route delivery, replacement, mixed gaps and local changes against a fresh build. Watch the original delayed planner fail.
- [x] Replace paused searches in `trial_planner.gd` with synchronous corridor sharing. Apply dirty tiles and border links via `update_map(nav, previous)`. Use movement radii from `combat_definitions.gd` for ground slots and clearance. Keep the P5 isolated F94 checks.
- [x] Run filtered supply, movement and cliff tests. Commit once all pass.

## 2. Steering and recovery

- [x] Demonstrate friendly head-on overlap, a stationary defender being bypassed and a stuck supply run in controlled tests. Include Stop, split, a repeated order and a second run with reversed storage. Check stationary shooters and active builders again at the shipping gate.
- [x] Add the new mode to `simulation.gd` via `set_movement_mode(mode: String)`. Plan before ground motion. Exercise right-hand steering, settling and escape in `ground_traffic.gd`. Check the final swept terrain segment and enemy block on each step.
- [x] Run the focused cases, record longest waits and fallback use. Commit the verified slice.

## 3. Offline comparison

- [x] Check the Current default and the F8 switch in offline play. Test both driver and lab, including a flip during an order. Leave fog and online controls alone.
- [x] Send `movement_mode` on `SimPump.Job` from `offline_driver.gd`. Show the active choice. Add the six drills to `scripts/lab/movement_lab.gd` using `debug/movement_army.gd`.
- [x] Check the six drills, run `sh tools/run_checks.sh` and `sh tools/run_tests.sh` with all four trace outputs. Require zero failures and byte-identical stock traces. Update the movement and testing guides.
- [ ] Offer the ten-minute skirmish and run Deck team and skirmish3v3 diagnostics. Stop for match feedback. The default change and shipping checks follow sign-off.

## Offline trial evidence · 2026-12-21

On `f228bb35` the default suite passed 2,461 cases. The sealed-source case failed to switch targets or deliver. The atomic order test failed delivery and sharing. The opposing vehicles in the friendly passing test closed to 0.036 cells.

On `e7ffe170`, all five project checks and 2,498 cases (175,956 checks) passed. The three 1,200-row stock traces and the 100-row team prefix matched byte for byte. The focused cases include F94, a one-cell opening, supply traffic, both directions of the F8 switch and a Stop with another vehicle immediately behind.

A separate headless run reversed unit storage before each drill. Tick hashes matched on every step and snapshots matched at 60-tick intervals. The defended gap ran 3,600 steps and the others 2,000. The wait is the longest time a single unit stayed still with movement pending.

| Drill | Longest wait in ticks | Fallbacks |
|---|---:|---:|
| Head-on | 22 | 0 |
| Crossing | 7 | 0 |
| Bend | 13 | 3 |
| Split and Stop | 0 | 0 |
| Defended gap | 9 | 0 |
| Packed arrival | 13 | 0 |

The gap drill recorded six deliveries. The second click in the arrival drill reduced mean distance from 2.65 to 2.40 cells. These observations describe the trial. The [shipping checks](../../reference/performance.md#movement-and-avoidance) still require the owner’s match and subsequent verification.

## Hardening checks 2026-12-30

The owner reported positive movement feedback at `42765311` and asked to keep the [limits](../../reference/performance.md#movement-and-avoidance) while optimizing New (user, 2026-12-30). The first wave launched at tick 5,402 and received a building target at 7,532. The game did not log F8. With a switch inferred at tick 3,892, the original build first differed from the recording at tick 4,050. The attack arrival time remains unverified.

On the working tree over `42765311` with the dock fix, all five project checks and 2,513 cases (176,510 checks) passed. The four default traces matched the local original across 3,700 rows. The six reversed-storage drills matched. The dock cases cover departure along a wall after changing movement. A truck had rejected a step away from a wall because it approached the corner of the next tile behind the same face.

The [crowd check](../../guide/13-testing-and-tooling.md) exited 1. Open completed both legs in 2,179 ticks. The undefended attack finished in 1,599. Dense reached only 135 of 300 on the first leg by tick 3,000. The separate live horde had 1,620 shots and 106 deaths. Its p95/p99 of 5.302/5.952 ms triggered the reporting alarm.

First Mac diagnostics, one run of 1,800 measured simulation steps per row with New selected. Skirmish uses 300 warmup steps. The Ashfall clash uses the late-game fixture from tick zero so the sample includes the six simultaneous 35-unit orders. Placement used a USA power plant.

| Workload | p95 ms | p99 ms | Worst ms (tick) | Work observed |
|---|---:|---:|---|---|
| skirmish3v3 | 2.407 | 2.609 | 2.877 (471) | 4,249 shots, 135 deaths including warmup |
| heavy_3v3_clash | 3.983 | 4.521 | 50.316 (0) | 216 units, six orders, placement at tick 90 took 40.547 ms, 3,564 shots and 137 deaths |

Both exceeded the package p95 limit. Heavy also exceeded 4.50 ms p99 at 4.521 ms. The Deck was unreachable. The default and trace pins stay unchanged.

### Optimization pass

On the same branch over `42765311`, the planner skips the lattice scan for a unique open nearest point. Traffic filters allies before sorting, reuses terrain radii and skips steering calculations for distant units outside the path. In consecutive headless runs of the heavy clash, p95 went from 3.956 to 3.599 ms and p99 from 4.567 to 4.143 ms. All 1,800 tick hashes matched the dock-fix run.

### Task review follow-up

Four trucks at exact cell edges stalled leaving continuous walls. Another yielded into a wall. Tests reproduced all five failures. The escape check now distinguishes adjacent faces by cell and rejects entry at zero distance. Removing the adjacent-wall check in a scratch build failed the exposed-corner test. Two synthetic runs that previously passed now fail when the group stops between barriers or the live horde has no combat events.

The [automated battle and crowd checks](../../guide/13-testing-and-tooling.md) each exited 1 on the follow-up tree over `42765311`. Each row is one Mac run with New, in milliseconds. The heavy clash missed **2.40 ms p95**. Both 3v3 workloads passed **4.50 ms p99**. Skirmish passed p95 this time after a 2.415 ms miss before review. Horde timing triggered the advisory alarm.

| Workload | Samples | p50 | p95 | p99 | Worst (tick) | Work observed |
|---|---:|---:|---:|---:|---|---|
| skirmish3v3 | 1,800 | 1.071 | 2.323 | 2.504 | 3.380 (955) | 302 chases, 24 retaliations in the window |
| heavy_3v3_clash | 1,800 | 1.945 | 3.572 | 4.038 | 43.579 (0) | 216 units, six orders, placement at tick 90 took 37.007 ms, 3,564 shots and 137 deaths |
| hordes300 | 1,800 | 4.029 | 5.128 | 5.642 | 14.531 (839) | 1,620 shots, 106 deaths, 17,750 horde checks, peak 295 at level two, 55 reservations, peak two full scans |
| movement_open | 2,179 | 3.441 | 3.745 | 4.157 | 11.562 (1,102) | 300 returned |
| movement_dense | 3,000 | 6.554 | 7.974 | 8.097 | 43.966 (0) | 135 arrived outbound |
| Undefended attack | 1,599 | 3.544 | 3.840 | 4.193 | 16.032 (0) | 300 arrived |

Two discarded dense trials spread routes across portals, then also adjusted following and jam recovery. The first reached 210 outbound. The second needed 2,461 ticks outbound and missed the round trip. Neither change is in this build. The package stays in hardening.

### Dense round trip and battle profile

At `63bb4a8f`, 106 of the 165 stragglers had yet to clear the first wall and 55 more the second. All eight rows of the opening saw traffic. Two vehicles held the same positions from ticks 1,500 to 2,500 after their squeeze expired. The timer never restarted. A five-vehicle bend reproduced the stall.

Group routes now spread vehicles near the goal side of an opening. A crowded column can follow a moving leader through a bend and retry a squeeze outside single lanes. Rearming and skipping close bends alone reached only 241 outbound. Bypassing braking finished in 1,765 ticks but left a mixed group just 0.097 cells apart. Hard stops at compressed gaps stalled the outbound leg. Unrestricted lane spread sent a pair to y = 27.5 around a wall ending at 15. Applying bend shortcuts to solo drives also broke F94 cliff clearance (0.70558 cells). The retained version limits the spread, keeps solo routes and chases out of lane selection and brakes behind a guarded queue. The shared bend, wide detour, defended queue and F94 cases all failed on the corresponding earlier builds.

Mac headless runs with New on the working tree over `63bb4a8f`, 2026-12-30. Times in ms. The crowd check exited 0 with `MOVEMENT TRIAL PASSED 3`. Dense finished outbound at tick 1,312. The battle check exited 1 with `MOVEMENT BATTLES FAILED skirmish=true clash=false horde=true`. Heavy p95 exceeded the [2.40 ms limit](../../reference/performance.md#movement-and-avoidance) by 0.555 ms. Both 3v3 p99s passed. Horde timing remains advisory.

| Workload | Samples | p50 | p95 | p99 | Worst (tick) | Work observed |
|---|---:|---:|---:|---:|---|---|
| skirmish3v3 | 1,800 | 0.861 | 1.861 | 2.067 | 2.311 (471) | 295 chases and 30 retaliations in the window |
| heavy_3v3_clash | 1,800 | 1.693 | 2.955 | 3.484 | 42.552 (0) | 216 units, six 35-unit orders, placement at tick 90 took 36.539 ms, 3,589 shots and 132 deaths |
| hordes300 | 1,800 | 2.755 | 3.835 | 4.296 | 4.713 (715) | 1,620 shots, 106 deaths, 17,750 checks, peak 295 at level two, 55 reservations, peak two full scans |
| movement_open | 2,179 | 2.943 | 3.294 | 3.692 | 11.790 (0) | 300 returned |
| movement_dense | 2,700 | 5.956 | 9.435 | 10.515 | 44.363 (0) | 300 returned |
| Undefended attack | 1,599 | 2.492 | 2.730 | 3.076 | 15.728 (0) | 300 arrived |

Against the previous table, p95 fell 1.293 ms for the horde, 0.451 for open and 1.110 for undefended. Dense rose 1.461 ms while completing both legs. A separate sample at tick 750 found 28 vehicles in one cell. The squeeze allows temporary overlap. Nearby pair checks can grow quadratically inside a clump. One group size cannot establish a scaling curve.

Battle outcomes changed with movement. To isolate the speedups, a separate pair kept the new routes and traffic rules fixed. Restoring the previous combat planning, hash ordering implementation, locomotion distance calculation and traffic queries gave heavy p95/p99 of 3.775/4.148 ms against 2.986/3.522 with the speedups. Both runs exited 0 with identical hashes on all 1,800 steps. A separate instrumented comparison matched all 6,000 tick hashes and combat-work counts including warmups. Both instrumented runs exited 1 on timing and are excluded from the timing table.

In a profiled heavy run, movement took a median 1.730 ms of 2.906 ms per step on ticks 100–199. Combat planning took 0.469 ms. Next, measure neighbor selection and steering separately on the slow steps in the opening 200 ticks. Keep the order and placement spikes inside the run.

On this tree, all five project checks and 2,517 cases (176,936 checks) passed, exit 0. All four default traces matched the local baseline from `42765311` across 3,700 rows. The six reversed-storage drills passed. A separate rotation probe checked arrival and spacing at the shared bend with 5, 10, 11 and 25 vehicles in all four directions, plus yielding beside each map edge. It exited 0. Current remains the default. The branch stays in hardening.

### Compression at bends and heavy 3v3

At `8231cd78` the densest cell held 30 scouts at tick 776. Of those, 22 stood still. Mean reported speed was 1.04 cells/s and measured travel averaged 0.26 cells/s. The squeeze bypassed braking. In a smaller test through two staggered openings, two of 25 scouts came within 0.054 cells. Braking throughout the squeeze restored spacing but left pairs waiting for each other. Steering around every leader took 1,993 ticks outbound and missed the return. The retained version steers around close contact and tries a safe step toward the waypoint when a turn is blocked. Restricting that retry to vehicles still in a crowd stranded 85 outbound.

Review found two vehicles could both take a tangential step on the assumption the other stood still. The trial shortcut was removed. The shared turn threshold uses equal radii because an unlike vehicle in the path rules out convoy behavior. A separate vehicle index made the heavy diagnostic slower and was discarded. Target searches now share buckets across allies. Rejoining a route measures the spare clearance in one pass. The previous two-pass check could tell whether the segment fit but missed intermediate margins in the wall and map-edge regression.

Mac headless with New on the working tree over `8231cd78`, 2026-12-30. Each row is a single unprofiled run in ms on a host under load. The crowd check exited 0 with `MOVEMENT TRIAL PASSED 3`. Dense took 1,429 ticks out and 1,305 back. The battle check exited 1 with `MOVEMENT BATTLES FAILED skirmish=true clash=false horde=true`. Heavy p95 exceeded the [limit](../../reference/performance.md#movement-and-avoidance) by 0.803 ms. Both 3v3 p99s passed. Horde timing triggered the advisory alarm.

| Workload | Samples | p50 | p95 | p99 | Worst (tick) | Work observed |
|---|---:|---:|---:|---:|---|---|
| skirmish3v3 | 1,800 | 0.928 | 2.055 | 2.644 | 3.115 (321) | 295 chases and 30 retaliations in the window |
| heavy_3v3_clash | 1,800 | 1.806 | 3.203 | 3.842 | 42.043 (0) | 216 units, six 35-unit orders, placement at tick 90 took 39.505 ms, 3,625 shots and 133 deaths |
| hordes300 | 1,800 | 3.237 | 4.515 | 5.190 | 6.346 (1,220) | 1,620 shots, 106 deaths, 17,750 checks, peak 295 at level two, 55 reservations, peak two full scans |
| movement_open | 2,179 | 3.099 | 4.297 | 4.615 | 13.095 (0) | 300 returned |
| movement_dense | 2,734 | 6.340 | 10.689 | 11.843 | 49.869 (0) | 300 returned |
| Undefended attack | 1,599 | 2.709 | 3.925 | 4.243 | 17.674 (0) | 300 arrived |

Against the previous table p95 rose 0.248 ms for heavy, 0.680 for the horde, 1.003 for open, 1.254 for dense and 1.195 for undefended. Movement changed the fight and host load varied. A consecutive pair holding movement fixed measured heavy p95/p99 of 3.715/4.477 ms with the old searches, clearance and wheel turns, then 3.605/4.404 ms with the speedups. Both exited 0 and matched all 1,800 tick hashes. One pair cannot establish a lasting speedup.

In a separate probe checking every tick, peak single-cell occupancy fell from 30 to 13 (tick 819). The p95 of the busiest cell per tick fell from 22 to 11 and the median from 7 to 5. Overlap remains possible and dense neighbor checks can still grow quadratically. Reversing entity storage matched all 6,512 crowd hashes. Open and undefended also matched the previous checkpoint throughout. The six reversed-storage drills and four-direction bend and map-edge probes exited 0.

A comparison with the same movement before the speedups matched all 6,000 battle tick hashes and combat-work counts including warmups. Both instrumented runs exited 1 on timing and are excluded from the timing table. All five project checks and 2,519 cases (176,943 checks) passed, exit 0. All four default traces matched `42765311` across 3,700 rows.

A separate profile matched the heavy run's 1,800 hashes. In the first 200 ticks, excluding the two reported spikes from this breakdown only, median rejoin time rose from 0.101 ms across all 198 ticks to 0.422 ms on the slowest 20. Target searches rose from 0.080 to 0.227 ms and nearby-unit lookup from 0.374 to 0.396 ms. Next, isolate repeated clearance checks on long steering segments near terrain. Keep Current, online movement and the pins unchanged.

### Clearance after unit removal

In the first 200 heavy ticks at `911b7284`, excluding the order and placement ticks from the diagnostic only, all 20 ticks with the most rejoin checks followed a death. Packing the surviving units shifted cache entries. On the working tree over `911b7284`, using unit IDs instead cut the count from 2,454 to 1,508 overall and from 1,311 to 193 on ticks following deaths. The maximum in a tick fell from 79 to 15. Without cleanup a scratch probe found 93 stale entries on removal. With cleanup it found none across 133 deaths. The before and after runs matched all 1,800 tick hashes.

A consecutive heavy pair measured p95/p99 of 3.216/3.874 ms before and 3.264/3.964 after. Both exited 0. The drop in repeated work did not yield a clear timing gain. The Mac headless checks below ran separately with New on 2026-12-30, in ms. Both spikes count. The crowd check exited 0 with `MOVEMENT TRIAL PASSED 3`. The battle check exited 1 with `MOVEMENT BATTLES FAILED skirmish=true clash=false horde=true`. Heavy p95 was 0.732 ms over the [2.40 ms limit](../../reference/performance.md#movement-and-avoidance). The horde alarm remains advisory.

| Workload | Samples | p50 | p95 | p99 | Worst (tick) | Work observed |
|---|---:|---:|---:|---:|---|---|
| skirmish3v3 | 1,800 | 0.942 | 2.068 | 2.529 | 2.951 (443) | 295 chases and 30 retaliations in the window |
| heavy_3v3_clash | 1,800 | 1.792 | 3.132 | 3.630 | 44.754 (0) | 216 units, six 35-unit orders, tick 90 placement took 37.869 ms, 3,625 shots and 133 deaths |
| hordes300 | 1,800 | 2.978 | 4.188 | 4.763 | 5.249 (951) | 1,620 shots, 106 deaths, 17,750 checks, peak 295 at level two, 55 reservations, peak two full scans |
| movement_open | 2,179 | 3.057 | 3.688 | 4.181 | 12.591 (0) | 300 returned |
| movement_dense | 2,734 | 6.101 | 9.828 | 11.213 | 46.012 (0) | 300 returned |
| Undefended attack | 1,599 | 2.611 | 3.243 | 3.535 | 16.348 (0) | 300 arrived |

Against the previous table p95 fell 0.327 ms for the horde, 0.609 for open, 0.861 for dense and 0.682 for undefended. The crowd runs have no deaths and still varied in timing. Both storage orders matched all 6,512 crowd hashes from `911b7284`, including peak occupancy of 13 in dense. The six reversal drills passed. All 6,000 battle hashes and work counts also matched. The instrumented battle comparison exited 1 on timing and is excluded from the table. All five project checks and 2,519 cases (176,943 checks) passed, exit 0. The four default traces matched `42765311` across 3,700 rows.

A separate heavy profile matched all 1,800 hashes. Of the 90 slowest steps apart from the two scripted spikes, 73 fell in the first 300 ticks. Median movement time on those 90 was 2.467 ms, including 1.619 ms driving, 0.411 ms finding neighbors and 0.135 ms checking rejoins within driving. Next, measure how much of the driving loop is spent on friends outside the steering path before changing the lookup again. Heavy p95 still blocks the default change.

### Neighbor lookup in mixed traffic

On `31665d05` the loop over friends in `_drive` took a median 0.218 ms on the 90 slowest ordinary heavy steps. Neighbor lookup took 0.355 ms. The two scripted spikes are excluded only from that profile. Deferring the square root outside parking range matched 1,800 hashes but did not reliably help. Heavy p95 went from 2.865 to 2.882 ms and from 2.880 to 2.878 ms. Filtering individual allies before measuring distance and replacing packed neighbor arrays with typed lists also failed to improve the first comparison.

The retained version calculates each unit's bin once. Instead of indexing vehicles twice it partitions each bin into two lists sharing one link per unit. Movers can skip a whole list of friendly infantry and active haulers even when a vehicle occupies the bin. In a separate heavy probe, distance checks fell from 1,451,361 to 845,869 with the same 419,770 friendly candidates. The three alternating heavy pairs below include all 1,800 ticks per run, with six orders at tick 0 and placement at tick 90. All six exited 0 on the work check with 3,625 shots and 133 deaths. Two pairs improved. Median p95 fell 0.071 ms.

| Run order | Before p95 / p99 (ms) | After p95 / p99 (ms) |
|---|---:|---:|
| Before, after | 2.877 / 3.303 | 2.939 / 3.706 |
| After, before | 2.850 / 3.214 | 2.789 / 3.225 |
| Before, after | 2.860 / 3.241 | 2.781 / 3.126 |

Mac headless with New on the working tree over `31665d05`, 2026-12-30. These separate uninstrumented runs include both spikes. The battle check exited 1 with `MOVEMENT BATTLES FAILED skirmish=true clash=false horde=true`. Heavy p95 remains 0.390 ms above the [limit](../../reference/performance.md#movement-and-avoidance). Both p99s passed. Horde timing triggered the advisory alarm. The crowd check exited 0 with `MOVEMENT TRIAL PASSED 3`.

| Workload | Samples | p50 | p95 | p99 | Worst (tick) | Work observed |
|---|---:|---:|---:|---:|---:|---|
| skirmish3v3 | 1,800 | 0.855 | 1.834 | 2.041 | 2.280 (471) | 295 chases and 30 retaliations in the window |
| heavy_3v3_clash | 1,800 | 1.630 | 2.790 | 3.146 | 41.612 (0) | 216 units, six 35-unit orders, tick 90 placement took 36.210 ms, 3,625 shots and 133 deaths |
| hordes300 | 1,800 | 2.723 | 3.780 | 4.204 | 4.700 (715) | 1,620 shots, 106 deaths, 17,750 checks, peak 295 at level two, 55 reservations, peak two full scans |
| movement_open | 2,179 | 2.934 | 3.240 | 3.587 | 11.644 (0) | 300 returned |
| movement_dense | 2,734 | 5.585 | 9.231 | 10.106 | 43.988 (0) | 300 returned |
| Undefended attack | 1,599 | 2.450 | 2.682 | 2.990 | 15.494 (0) | 300 arrived |

Against the previous table p95 fell 0.408 ms for the horde, 0.448 for open, 0.597 for dense and 0.561 for undefended. The unchanged heavy baseline also ran faster this time. The paired measurements isolate the lookup change. Dense still peaked at 13 vehicles in one cell and nearby pairs can still grow quadratically.

Separate diagnostic runs against `31665d05` matched all 6,000 battle hashes and combat-work counts including warmups. Both exited 1 on timing. Both storage orders matched all 6,512 crowd hashes and the six reversal drills passed, exit 0. The mixed-traffic test failed when the last infantry unit hid a hostile team and when skipping infantry also skipped a vehicle. Both cases passed with the split lists. All five project checks and 2,520 cases (176,945 checks) passed, exit 0. All four default traces matched the earlier checkpoint across 3,700 rows.

In the first 300 heavy ticks, 34,695 of 45,086 locomotion steps had zero steering. Next, measure the cost of recomputing the waypoint direction on those steps. Preserve the existing heading precision, braking and tick hashes. Current, online and the pins stay unchanged.
