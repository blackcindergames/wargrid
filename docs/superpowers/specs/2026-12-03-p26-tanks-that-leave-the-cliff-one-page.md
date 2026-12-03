# P26 Tanks that leave the cliff: one page

Package row: [packages](../../packages.md#day-lane) P26. Placed right after P15 by the owner's P15 match 3 (user, 2026-12-01): tanks ordered between the cliffs above the bottom start on Dry Wells "often are obsessed with hugging the right hand cliff". A follow-up to [P23 Straight routes](2026-11-28-p23-straight-routes.md).

## What the player will notice

A tank group ordered from the bottom base on Dry Wells to the gap between the cliffs drives a straight line into the gap. Today about half of those routes run into the right-hand cliff and then follow it cell by cell, in 90° steps, so the treads stop dead at each step and the tanks stack against the wall. Routes that really need the wall, such as a one-cell corridor or a bend around a cliff corner, still keep it.

## Observations that would refute it

- In the owner's match, tanks still run along a cliff when the way to the order point is open.
- A tank's body visibly passes over a cliff or building corner it used to drive around.
- Units stop or stick where they drove before.
- The straightening cost moves the dense benchmark row's p99 beyond its pair-gate spread.

Data that already exists: the problem was reproduced headlessly on 2026-12-01 (private findings and probe scripts, `cliff-hug-2026-12-01/`). Groups of three to five `usa_tank` from 642 open start cells: 302 to 349 routes per click point run along a wall, and 235 to 258 of those have a clear direct line. The cause is in the code. `GridNavigation.route` returns 4-neighbour routes with one long leg first (`grid_navigation.gd:24-26`), so a route runs into the cliff and along it. `RouteStraightener._farthest` (`route_straightener.gd:21-40`) probes doubling distances and stops at the first failure. Tank radius 0.7211 is above √0.5, so every waypoint next to a wall is `_pinned` (`:43-46`). The search fails on the first wall waypoint, takes it as the next anchor, and from a pinned anchor keeps every waypoint. Slots, avoidance and terrain cost are not involved. A scratch variant that takes the farthest clear waypoint, scanning from the route's end, cut wall-hugging routes at click (41, 62) from 302 to 38. Mean length fell from 24.98 to 19.41 cells, against 19.08 for the straight line.

## Rule (test-first)

- `_farthest` returns the farthest waypoint whose segment from the anchor is clear. It tests the last waypoint first, then earlier ones down to `next`. A failing waypoint no longer ends the search. With no clear waypoint it returns `next`, as today.
- A pinned anchor still returns `next`, so a tank keeps every grid waypoint in a one-cell corridor (SR3 unchanged).
- `_clear`, `_pinned`, the capsule test, the path-budget charge (the A* point count), `GridNavigation.route` and `Locomotion.step` are unchanged.
- SR8's reference scan (`_plain_straighten` in `test_straight_routes.gd`) follows the new rule, so the fast path is still checked against a plain one.
- A new test pins the case: a wall-adjacent leg in an open field with a clear direct line straightens to the goal for a tank.
- Determinism rules apply ([determinism rules](../../reference/determinism-rules.md)): the same float64 scalars, no new draws.

## First playable slice

1. The rule above, test-first.
2. A headless check, the first evidence: the private probe `zz_cliff_alt.gd`, copied into scratch (not committed), on `main` and on the branch. Its `hugging_now` counts wall-hugging routes at the three click points of the findings. On the branch it should come close to `main`'s `hugging_with_farthest_scan` (38, 76, 108).
3. Re-pins of every trace and golden series that moved only because routes changed, with values read from the runs.
4. A cost guard before the match: `sh tools/run_bench_pairs.sh`. A pair-gate failure goes to the fallback under Decided for you.
5. Focus card `p26-cliff`.

**Owner match (ten minutes, offline, Dry Wells):** USA against a China bot, from the bottom start. Order tank groups into the gap between the cliffs from several spots in and beside the base. Order tanks around base corners, and give one mixed group of infantry and tanks a long order. The `p26-cliff` card asks whether tanks drove into the gap without running along a cliff, whether a tank ever clipped a cliff or building corner, and whether anything stuck that did not before.

## Out

- Clearance in the search itself (P5).
- Avoidance and crowds (P6).
- Diagonal A* neighbours.
- Any change to turning, arrival or slots.
- Air units.

## Decided for you

Reversible on the owner's word.

- **Farthest scan from the end**, the variant that was measured, rather than goal-first plus doubling. The goal-first variant needs one extra test per anchor, but it leaves the routes whose direct line is blocked (302 − 258 = 44 at the first click). The farthest scan leaves 38.
- **Fallback on cost:** if the pair gate fails after two fix rounds, use goal-first plus the existing doubling search. Run the same probe to count the hugging routes it leaves, and record both counts in the morning summary.
- **No new tuning value.** The rule only changes which waypoint is kept.
