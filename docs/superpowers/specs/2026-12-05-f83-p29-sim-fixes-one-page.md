# F83 and P29 Stuck units still shoot: one page

Day run 2026-12-05, lane 6 of six on one integration branch, the run's only simulation changes; scope approved by the owner (user, 2026-12-05). Rows: F83 in [status](../../STATUS.md), P29 in [packages](../../packages.md). Test first; the [determinism rules](../../reference/determinism-rules.md) apply. Merged into the integration branch last, so parking costs nothing.

## F83: a straight line the route straightener misses

**Player notices:** a unit with a clear straight line to its goal drives it, instead of a detour along a waypoint corner.

**Refuted by:** the failing fixture still taking the detour after the fix; a `dense` benchmark row that fails the pair gate (that parks F83 and with it the lane).

**Slice:** the failing test comes from the owner's P25 match 2 at tick 1622 (private), rebuilt as a small fixture through the simulation interface; the replay never enters the repository. Fix: `_farthest` keeps probing past a waypoint it cannot see, with a bounded number of probes per call (today: goal first, then doubling and bisection, `route_straightener.gd:21-43`). The straightener's cost per tick is measured against `main` before the dense row. SR8 compares against its own reference copy (`test_straight_routes.gd:242-267`), which changes with the algorithm.

F83 green is tagged `f83-done` on the branch.

## P29: Stuck units still shoot

**Player notices:** a boxed-in tank shoots what walks up to it.

**Refuted by:** a walled-in tank that still ignores an enemy in reach; a bot unit behind its own wall that no longer lets go of a target it cannot reach.

**Slice:** a unit whose last move ended blocked keeps the status `blocked`, and the blocked-chase branch (`combat.gd:134-139`) then drops every target in reach at each scan. Repro rebuilt through the simulation interface: a walled-in usa tank ignores a rifleman 1.5 cells away for 120 ticks. Fix as the row says: the branch fires only for a chase that itself came back blocked. It is a command rule for player units, so it gets the same-tick tests, and a test that a bot unit behind its own wall still lets go of a target it cannot reach.

If only P29 is not green after two fix rounds, the branch goes back to `f83-done` and P29 parks alone.

Cost of the F83 lookahead (scratch micro-benchmark, 274 A* routes on 128x128 random grids, 4/12/20% blocked, radii 0.28/0.6/0.835, routes straightened per radius): main 149-220 ms, probing past every failure 313-315 ms, probing only past a waypoint that hugs a building (`_pinned`) 236 ms, with 5% fewer segments than main. In game the straightener took 0.014-0.019 ms per tick before this change.

## Pins

Pins that may move: the terminal ticks, `MS15_DIGESTS`, `LONE_DEPOSITS`, the `DUO_*` values, `TEAM_PIN` in `tools/run_netplay.sh`. Every pin that moves is recorded old and new, per fix, for the owner's sign-off.

## Out

Any other movement or combat rule; route straightening outside `_farthest`.
