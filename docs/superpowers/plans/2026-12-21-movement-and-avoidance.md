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
