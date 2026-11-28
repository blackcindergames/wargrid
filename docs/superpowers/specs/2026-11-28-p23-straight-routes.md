# P23 Straight routes: one page

Package row: [packages](../../packages.md#day-lane) P23 (user, 2026-11-28, kickoff). Source of the method: [movement core design](2026-11-14-movement-core-design.md) "Straightening and following" (option A's straightening step on the grid P5 keeps as reference and fallback).

## What the player will notice

A move order across open ground drives one straight line at any angle instead of a staircase of 90° turns. Near buildings, cliffs and the map edge a unit keeps the grid route wherever a straight line would bring its body closer to a blocked cell than its radius, so tanks do not cut corners. Wide units (tanks, radius about 0.72) straighten less than infantry (0.28) beside walls.

## Observation that would refute it

- Units still zig-zag in 90° steps across open ground, or
- a unit's body visibly passes over a building or cliff corner it used to drive around, or
- units stop or stick where they drove before.

Existing data first: today's routes are cell centres from `GridNavigation.route` (`game/scripts/simulation/grid_navigation.gd`, 4-neighbour A*, `DIAGONAL_MODE_NEVER`), so every off-axis move has at least one 90° corner by construction; the staircase is in the code, no new run is needed to confirm it.

## Rule (test-first)

Units are cells throughout.

- `GridNavigation.route(from, to)` stays unchanged (test doubles override it). A separate straightening step in `_assign_route` (`game/scripts/simulation/simulation.gd`) runs after the existing `_behind` pop, from the unit's float64 `unit.position`, with the unit kind's body radius `CombatDefinitions.radius(kind)` (not `horde.radius`).
- The path-budget charge stays the A* point count (`points.size()` before straightening), so the queue order per tick does not change.
- Greedy from the unit's position: the next grid waypoint is always accepted; straightening only skips waypoints. From the anchor, later waypoints are probed at doubling distances, then bisected to a passing waypoint whose successor fails the body-safe test; that waypoint becomes the next anchor. This never stops earlier than testing every waypoint in turn, and costs a few tests per long stretch instead of one per waypoint. It can cut past a waypoint that hugs a wall when a tank's radius fails it as an endpoint but a later one passes; watch that corner shape in the owner's match. The destination point stays the last waypoint.
- Body-safe test: the segment swept by the radius (a capsule) overlaps no blocked cell and stays inside the map, checked against the cells near the segment only (never a scan of all blocked cells). Decided at build: strict or non-strict at exactly `r`, and a segment-length cap if the cost needs one; both recorded in the verification note.
- Unreachable, same-cell and blocked results stay as today. `Locomotion.step` is unchanged. Re-routes after terrain changes go through the same step. Air units never reach `_assign_route` (`simulation.gd` group move) and are out of scope.
- Determinism rules apply ([determinism rules](../../reference/determinism-rules.md)): float64 scalars in the line test, no new `Vector2` maths, `sqrt` only.

## First playable slice

The rule above, on every ground unit that gets a route today, with one trace re-pin of the values that move only because routes changed. The owner then plays ten minutes offline against a bot (Ashfall and Dry Wells): diagonal orders across open ground, orders around base corners and through cliff gaps, a group order of mixed infantry and tanks.

## Out

Navmesh, path budget changes, parked-unit detours, the movement lab and toggle keys (P5); avoidance (P6); diagonal A* neighbours; any change to `Locomotion.step`, turning or arrival.
