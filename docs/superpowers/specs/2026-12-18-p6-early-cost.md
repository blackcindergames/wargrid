# P6 early cost check

**Player problem.** In the [P5 lab](2026-12-18-p5-one-page.md#offline-trial-results) moving vehicles drive through one another. Keep the mesh. In a head-on encounter the two vehicles should visibly pass each other and keep their orders. Check the same behaviour when two groups cross and a column narrows at a gap.

**What would refute it.** A cheaper tick with stationary units, a blocked order or a skipped collision pass proves nothing. Count active units, contacts and progress inside each measurement window. Report penetrations, stalled units and arrivals separately from cost. Earlier [experiments](../../reference/unit-avoidance-spike.md#cost-aw4resultscosttxt) missed the cap in dense movement and jammed packed groups.

**First evidence.** The [early measurement](../../reference/design-answers-2026-11-08.md#p6-early-measurement-user-2026-12-18) compares against the P5 trial at `0801f694`. Time the additional work on the two movement and four combat workloads, plus the team match and skirmish3v3. Keep the [approved gate](2026-11-14-movement-core-design.md#p6-tests-and-gate). Check the movement fallback alongside a miss. The current mesh lacks parked-unit detours and the skirmish toggle, so this check cannot certify the eventual combined build.

**First playable slice.** If the cost check passes, compare the same orders in the offline lab with and without moving-unit avoidance. Watch head-on traffic, the first bend and whether the tail settles.

**Outside this check.** No new default, online change, parked-unit step aside, crushing or formation controls. Keep the agreed infantry exception.

## First measurement, 2026-12-18

**Stopped at the cost gate.** The extra cost was +1.891 ms in open movement and +5.177 ms in dense movement. In the dense case only two vehicles arrived. No playable toggle.

A disposable headless build used the offline mesh in each workload. The probe paired moving bodies from tick-start positions in two-cell bins. It summed pressure-damped pushes between friends, redirected backward force sideways, tried steering around opponents and checked displaced segments against terrain. It excluded aircraft, active supply runs and infantry pairs. It allowed overlap and did not implement full enemy blocking or recovery. The fallback stopped a pressured mover near its final destination on a plain move order. These were experimental settings.

Godot 4.8 stable, native macOS. Median of three tick p95s in ms with range, rotating order, 300 warmup and 1,800 measured ticks per run. Team adds 10,200 ticks before warmup and includes bots. Dense movement issued three legs on the baseline and only one with either push mode. Timings include the probe and counters, exclude the separate snapshots and compare whole simulations. Combat outcomes can diverge. These are exploratory costs.

| Workload | Mesh | With pushes | Delta | With pushes and near stop |
|---|---:|---:|---:|---:|
| Movement open | 0.812 (0.807–0.923) | 2.703 (2.670–3.699) | +1.891 | 2.662 (2.573–2.822) |
| Movement dense | 0.812 (0.812–0.875) | 5.989 (5.981–7.462) | +5.177 | 5.980 (5.974–6.007) |
| Combat open | 1.799 (1.795–1.805) | 2.177 (2.166–2.182) | +0.378 | — |
| Combat dense | 1.635 (1.635–1.641) | 2.163 (2.160–2.168) | +0.528 | — |
| Docks, invalid | 0.475 (0.474–0.475) | 0.488 (0.488–0.495) | +0.013 | — |
| Hordes, no pushes | 2.853 (2.840–2.863) | 3.132 (3.111–3.140) | +0.279 | — |
| Skirmish 3v3 | 1.296 (1.296–1.298) | 1.528 (1.524–1.528) | +0.232 | — |
| Team, no contacts | 0.898 (0.891–0.900) | 0.914 (0.911–0.918) | +0.016 | — |

**Combat fallback repeat.** The combat orders also use movement internally. In a separate three-run comparison, dense combat cost 1.625 (1.624–1.629) on mesh, 2.154 (2.136–2.180) with pushes and 2.101 (2.073–2.137) with near stop (+0.476 ms, 52 early stops). Open combat measured 1.803 (1.797–1.818), 2.174 (2.169–2.291) and 2.197 (2.191–2.328) respectively (+0.394 ms, 173 early stops). The first dense movement fallback recorded zero early stops.

**What went wrong.** In a separate single order, open movement settled in 775 ticks with pushes versus 788 without. Dense movement settled in 928 without pushes. With pushes, 298 of 300 were still moving at tick 6,000. Sampling moving pairs every 30 ticks through tick 600 at squared distance below 0.392 cells² gave 154 → 0 observations in open movement and 16,178 → 207,401 in dense movement. This counts repeated overlaps. The two-tank head-on minimum separation rose from 0.029 to 1.068 cells. Both arrived but their combined radius was 1.442.

At tick 900, 166 vehicles targeted the same intermediate point. Of those, 148 had a terrain-clear sweep to the following point. Across all 298 movers, 280 had that option. Clearance against moving vehicles remains untested. Stopping near the final destination missed the jam at the bend. The timed dense run recorded 37.3 million overlapping pair visits versus 1.03 million in open movement. Building the index alone took 0.070 ms p95 packed, 0.085 incremental and 0.094 with dictionary buckets over 601 dense frames. This isolated comparison excludes queries.

**Invalid baselines.** All 12 dock goals failed the truck clearance check on the mesh before avoidance. In 2,100 ticks the original simulation picked up 82 boxes and the mesh picked up none. The team run ended with 22 blocked units even on the baseline. Restore representative traffic before relying on either timing. The stuck-only, chokepoint yield and staggered variants remain open. Private reproduction files are in `research/p6-cost/`.

## Second measurement, 2026-12-18

**The group arrived, but vehicles still overlapped and dense movement missed the cap.** This headless movement-only experiment spread intermediate points across the opening when both connecting segments cleared terrain. It tried advancing to the next point early, with a veto for a nearby mover ahead. It staggered corrections by ID over seven ticks and inspected at most 18 neighbours per update. These experimental choices trade missed contacts and abrupt pushes for cost. They do not guarantee separation.

| Single dense order | All 300 arrived at tick | Deep moving-pair observations through tick 600 |
|---|---:|---:|
| P5 mesh | 928 | 16,178 |
| First push experiment | 298 still moving at 6,000 | 207,401 |
| Staggered pushes and earlier turns | 905 | 3,082 |
| Temporary steering points | 2,212 | 1,913 |
| Final bounded variant | 1,151 | 1,571 |

The final variant's closest sampled centres were only 0.021 cells apart in dense movement. In the two-tank test the minimum was 1.195 against 1.442 combined radius. Neither result supports a clean pass. Open movement settled in 818 ticks with two deep observations. Sampled positions passed the terrain check.

Same timing method, fresh baseline. The dense variant issued two legs versus three on mesh. Its neighbour check reached the limit 11,220 times in the timed window. Stopping near the destination (232 early stops in dense movement) still missed the cap.

| Movement | Mesh | Final variant | Delta | With near stop | Delta |
|---|---:|---:|---:|---:|---:|
| Open | 0.800 (0.795–0.856) | 1.096 (1.090–1.204) | +0.296 | 1.094 (1.092–1.104) | +0.294 |
| Dense | 0.799 (0.798–0.808) | 1.428 (1.421–1.432) | +0.629 | 1.423 (1.418–1.430) | +0.624 |

Stopped before combat, browser, skirmish or playable integration. No change to the cap or merge gates.

## Routing and traffic together, 2026-12-18

**Keep the second opening. Lane following alone still lets vehicles overlap.** The dense movement workload sends 300 Scout Cars through three walls with aligned pairs of eight-cell openings. On the P5 mesh all 300 entered the first wall through its upper opening. A headless probe on `1414788b` split them 150 each way, assigned slots front first and tried slowing down near the preceding vehicle until leaving the gap. This probe hard-coded the middle segments through the openings and checked the approach and exit segments. Four Scouts kept the fallback route in the two-opening run.

Each deep observation counts one pair closer than **one radius**, sampled every 30 ticks and at settlement, including parked vehicles. The same pair can count repeatedly. The three columns group observations by one vehicle's x coordinate (below 26, 26 to below 43, 43 and above). These are whole trips of different lengths. The first-600 column instead counts only moving pairs through tick 600 as above.

| Scout routes | Arrival tick | Before | Inside | After | Whole trip | First 600 |
|---|---:|---:|---:|---:|---:|---:|
| P5 mesh | 928 | 2,958 | 12,971 | 2,253 | 18,182 | 16,178 |
| Two openings, free speed | 939 | 1,317 | 1,625 | 2,142 | 5,084 | 3,111 |
| Two openings, paced | 1,354 | 368 | 12 | 557 | 937 | 301 |
| One opening, paced | 1,806 | 148 | 38 | 988 | 1,174 | 174 |

The two-opening paced run still had centres just 0.040 cells apart. In the tank movement variant (same spawn centres, tank kind substituted), using both openings cut the paced trip from 3,929 to 2,861 ticks with 1,844 deep observations remaining. A separate local reservation probe got only 99 Scouts home by tick 2,400. A grid occupancy experiment finished with zero sampled deep pairs in 4,223 ticks. Combining occupancy with lanes took 4,582 ticks with 30 deep observations, or left 151 units short at the last sample (tick 4,980) under tighter admission and failed to finish by tick 5,000. A movement benchmark leg must finish within 3,000 ticks (`game/benchmarks/run_movement.gd`).

Do not replace body checks with raw rectangle membership. Of 14,530 interior fine-grid points on this mesh, 600 in rectangles failed the stationary Scout clearance test. No prototype qualifies for a cost gate rerun. These are behavioural probes, with no combat, input or cross-platform claim. Scripts and logs are in `p6-corridors` (private).

Next test the approaches and exits with ordinary units moving at native speed until another body obstructs them. Include repeated clicks, immediate splits, pulling back through allies, stationary shooters and enemy blocking. Avoid making a short order wait for a group to assemble.
