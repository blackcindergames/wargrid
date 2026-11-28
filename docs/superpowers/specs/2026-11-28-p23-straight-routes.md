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

- `_assign_route` (`game/scripts/simulation/simulation.gd`) straightens the grid route with the unit kind's `radius` (definitions).
- Greedy from the unit's position: keep extending the current straight segment to the next waypoint while the body-safe test passes; at the first failure, the last passing waypoint becomes the next anchor. The destination point stays the last waypoint.
- Body-safe test: the segment swept by the radius (a capsule) overlaps no blocked cell and stays inside the map. Decided at build: strict or non-strict at exactly `r`, recorded in the verification note.
- Unreachable, same-cell and blocked results stay as today. `Locomotion.step` is unchanged.
- Determinism rules apply ([determinism rules](../../reference/determinism-rules.md)): float64 scalars in the line test, no new `Vector2` maths, `sqrt` only.

## First playable slice

The rule above, on every ground unit that gets a route today, with one trace re-pin of the values that move only because routes changed. The owner then plays ten minutes offline against a bot (Ashfall and Dry Wells): diagonal orders across open ground, orders around base corners and through cliff gaps, a group order of mixed infantry and tanks.

## Out

Navmesh, path budget changes, parked-unit detours, the movement lab and toggle keys (P5); avoidance (P6); diagonal A* neighbours; any change to `Locomotion.step`, turning or arrival.
