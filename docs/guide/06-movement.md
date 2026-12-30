# 6. Movement

Four small scripts turn "send these tanks over there" into positions that change every tick: a grid pathfinder, a straightener that turns its staircase routes into straight lines where the unit's body fits, a locomotion step that models heading and speed, and a destination allocator that gives each unit of a group its own end cell. The design is simple on purpose: the search routes points on a four-way grid, only the straightener knows a unit's radius, nothing collides. **The movement and pathing milestone, planned and not started, rewrites this** (rectangle navmesh, size classes, any-angle paths; proposed, not built, see the end), so this chapter spends its words on the ideas and their known limits, not on every branch.

The first sections describe Current, the default. The [offline comparison](#offline-p5-trial) adds friendly avoidance and enemy blocking on the same maps.

## Four steps from a click to motion

A move order passes through four steps. The first and last run inside the order's own tick; the middle two are spread over ticks by the path queue ([chapter 4](04-the-tick.md) has the pipeline).

```mermaid
flowchart TD
    A["Allocation.assign<br/>one goal cell per unit<br/>(order application)"] --> B
    B["path queue<br/>384 route cells per tick"] --> C
    C["GridNavigation.route<br/>four-way A* on cells,<br/>then straightened"] --> D
    D["Locomotion.step<br/>heading, speed, distance"] --> E
    E["_advance<br/>walk the waypoints"]
    classDef sim fill:#2f5d8a,stroke:#7fb3e6,color:#ffffff
    class A,B,C,D,E sim
    linkStyle default stroke:#9aa4b2,stroke-width:2px
```

- **Grid navigation** (`grid_navigation.gd`) wraps Godot's `AStarGrid2D` over the map's cells ([chapter 2](02-world.md)). It also labels connected regions of open cells (**components**), so "can this unit reach that cell at all" is an array lookup.
- **Straightening** (`route_straightener.gd`) drops grid waypoints a body of the unit's radius can drive past without touching a blocked cell or the map edge.
- **Locomotion** (`locomotion.gd`) is a static function that, per tick, turns the unit's heading, updates its speed and returns the distance it may travel. It knows nothing about the grid.
- **Destination allocation** (`destination_allocation.gd`) picks, for every ground unit of an order, a distinct goal cell near the clicked point. It needs only navigation's components and a list of cells to avoid.
- `simulation.gd` glues them: one function allocates and queues, one routes, one walks (names in "Where in the code").

## Six tanks, one click

A one-off headless script at the commit named at the end of this chapter: an open 40 by 20 map, six `usa_tank` standing in a column at x = 3.5 (y = 4.5, 6.5, ..., 14.5), one move command for all six to (30.5, 8.5), issued for tick 0.

1. The command is validated, due, and applied in phase 1. All six ids are collected into one group; air units would be split off here and given a straight one-waypoint route, ground units go on.  
   `_apply_orders → _assign_move`
2. The simulation lists the cells the group may not use: every cell holding a non-group unit, and every cell any unit already heads for.  
   `_assign_move → _unavailable_cells`
3. The allocator walks the units in id order. Each takes the nearest still-free cell to the target, nearest first, ties broken by row then column. The target cell itself is first in line, then its four neighbours, then the diagonals.  
   `Allocation.assign → _add_ring, _before`
4. So tank 1 gets the clicked point exactly, tank 2 the cell above it, tank 3 the left, tank 4 the right, tank 5 below, tank 6 the upper left diagonal. Ids decide, not where the tank stands: tank 6 starts lowest on the map and gets an upper-left slot.
5. Each tank gets status `path_pending` and joins the queue. Six routes of a few dozen cells fit under the budget of 384 route cells, so all six are routed in phase 6 of the same tick.  
   `_assign_move → _path_queue; _service_paths → _assign_route`
6. The grid search returns a list of cell centres from the tank's cell to the goal, ending on the exact goal point: 31, 28, 26, 30, 30 and 33 waypoints, Manhattan distance, since diagonal moves are off. Each is an L or a staircase.  
   `_assign_route → GridNavigation.route → AStarGrid2D.get_id_path`
7. The straightener then drops every waypoint the tank's body can drive past. On open ground nothing is in the way, so each route shrinks to one waypoint: the goal itself, a straight line at whatever angle.  
   `_assign_route → RouteStraightener.straighten`
8. All six face east and their goals lie at most about 15 degrees off, under the 45 degrees at which a tank stops to turn, so all six start rolling on tick 2, the two-tick start delay after standing still, and turn while they roll.  
   `Locomotion.step → heading_factor, turn`
9. A tank rolls at 1.2 cells per second, 0.04 cells per tick. With no corner to stop at, the six arrive on ticks 651, 675, 677, 681, 684 and 703.  
   `_advance → Locomotion.step; unit.status = "arrived"`

| tank | goal cell | grid waypoints | after straightening | arrives |
|---|---|---|---|---|
| 1 | (30.5, 8.5), the exact click | 31 | 1 | 684 |
| 2 | (30.5, 7.5) | 28 | 1 | 677 |
| 3 | (29.5, 8.5) | 26 | 1 | 651 |
| 4 | (31.5, 8.5) | 30 | 1 | 703 |
| 5 | (30.5, 9.5) | 30 | 1 | 681 |
| 6 | (29.5, 7.5) | 33 | 1 | 675 |

The group arrives spread over 52 ticks (1.7 s); before straightening the same order spread over about 200 ticks (651 to 848), because every L-shaped route had a corner that stopped its tank for 8 ticks. What remains is the allocation: slots assigned by id, not by distance, so tank 4, which starts below the middle, drives to the farthest slot and arrives last. Its straight line passes about 0.14 cells beside tank 3's goal (arithmetic), where tank 3 has been parked since tick 651: the two bodies overlap. Nothing checks for collisions.

## How each piece works

**Grid navigation.** `AStarGrid2D` is configured with square cells, the Manhattan heuristic, no diagonals and no jumping. Blocked cells are solid points. `route` returns cell centres, drops the start point if the unit already stands on it, and appends the exact target. The grid has no unit size: a route is valid for a point. It is built at match start and updated when the blocked cells change. Godot's search prefers, among equal estimates, the cell farther from the start (`SortPoints` in Godot 4.7.2's `core/math/a_star_grid_2d.h`), so a grid route tends to run one leg out before it turns; which of two equally good cells comes first is heap order, which Godot does not document.

**Straightening.** `RouteStraightener.straighten` turns the grid route into long straight segments for one body radius (`CombatDefinitions.radius(kind)`: about 0.72 cells for a tank, 0.28 for infantry). From the unit's position, and again from every kept waypoint whose body does not already touch a blocked cell, it first tests a straight segment to the goal and, when that passes, makes the goal its next and last waypoint (P26): the grid route into a cliff gap runs along the cliff wall, and before this a tank followed it even with the goal in plain view, because the doubling search stopped at a waypoint beside the wall. Otherwise it keeps the next waypoint unconditionally, then probes later waypoints at doubling distances (2, 4, 8 waypoints ahead) and bisects between the last pass and the first failure; the passing waypoint becomes the next anchor. One more step (F83): when the first waypoint that fails hugs a building, so close that a body centred on it already touches a blocked cell (`RouteStraightener.pinned`), the search also probes the next six waypoints past it (`LOOKAHEAD`), farthest first, and takes the first that passes. Without it a heavy tank in the owner's P25 match 2 (tick 15498, SR10) drove along buildings one cell at a time; the bulldozer at tick 1622 that prompted F83 does not reproduce on `main`; the lookahead runs only after the doubling and bisection, so a route with nothing in sight past the first miss straightens exactly as before. It made the straightener about 39 % dearer on the dense movement row (0.026 to 0.036 ms per tick, headless), and the dense benchmark pair gate passed. A segment passes when the capsule around it, the segment widened by the radius, overlaps no blocked cell and no cell outside the map; it checks only the cells near the segment. Touching a blocked cell at exactly the radius still passes. Because the search jumps, it can skip a waypoint that hugs a wall when the waypoint itself fails as an endpoint but a later one passes: a tank then cuts past that waypoint on a line that keeps its radius. The goal point always stays last. The path budget is still charged the grid search's waypoint count, so straightening changes no queue order. Most probes cross open ground, so `_clear` first asks the navigation whether the probe's padded bounding box, then each eight-column block of it, holds no blocked cell (`rect_open`, one bit per cell, 64 cells to a word) and runs the per-cell test only where one does. A waypoint whose cell centre is closer to a blocked cell than the radius (`clearance_squared`, cached per cell and dropped within two cells of a change) fails at once, since the capsule holds the disc around each end. Both shortcuts give the same answer as the full test, so the kept waypoints do not change; they bring the movement benchmark's open p95 back to the pre-straightening value, while dense p99 stays about 0.6 ms above it ([P23 verification](../reference/p23-verification.md#benchmark-status)). The tests (`SR1` to `SR10` in `test_straight_routes.gd`) pin a straight diagonal in the open, the radius kept at a building corner, a tank kept on the grid in a one-cell corridor where infantry straightens, the unchanged blocked and same-cell results, the budget charge, straightening after a terrain re-route, a tank whose grid route runs along a wall driving one segment to a goal in clear view, a heavy tank whose grid route runs along buildings driving past them in at most three segments (SR10, a fixture from the owner's match), and equal output to a plain capsule scan of every nearby cell on random maps. A change takes the cheap path only when it is a rectangle that cannot split the open area, or a rectangle removed beside a single component; otherwise every component is relabelled. The map size is capped at 256 cells per side by an assert in the constructor.

**Locomotion.** Every ground kind carries a speed, an acceleration, a braking rate and a locomotor type (legs, treads or wheels) in its definition row ([chapter 3](03-entities.md)). Per tick:

- The unit turns toward its first waypoint by at most a fixed angle (the definition stores the cosine and sine of that step; for a tank they work out to 6 degrees per tick). Wheels turn in proportion to their speed, so a standing wheeled vehicle cannot pivot.
- The allowed speed is scaled down by the angle left to turn (`heading_factor`): treads and legs lose all speed at 45 degrees off; wheels keep a minimum turn speed.
- Speed rises by `accel / 30` per tick and may not exceed what brakes can stop within the remaining route (`sqrt(2 * brake * remaining)`). So braking is planned only for the end of the route. A corner is handled by the heading factor instead: the speed is cut in one tick, with no brake ramp, and treads and legs stop dead at a 90 degree corner.
- The returned distance goes to the advance step, which consumes it along the waypoints and ends the order when the route is empty.

Every per-second rate is divided by a literal 30, the tick rate ([chapter 4](04-the-tick.md)). The simulation uses no trigonometry (libm differs per platform): turn steps are precomputed literals and `angle_between` is a polynomial arctangent ([determinism rules](../reference/determinism-rules.md), Maths; [M6 verification](../reference/m6-verification.md): worst error 0.000095 degrees against `atan2`).

**Allocation.** A ring search around the target cell: ring r holds the cells at Chebyshev distance r; a cell is released from the pool only once no cell in an unexamined ring can be nearer, so the cost follows the group size, not the map size. Only cells in the target's component are candidates, so an unreachable target yields no goal and the unit becomes `blocked` instead of a failed search. A blocked target cell is replaced before it reaches the allocator: when a move or attack-move runs, `_snap_target` first replaces it with the centre of the nearest free cell within `BLOCKED_TARGET_RADIUS` (10 cells) that the ordered ground units can reach (`grid_navigation.gd`, `nearest_open_cell`; the rule and its tie-breaks are in chapter 4, step 3 of the click walk-through). With no such cell the order was refused when issued, or, if the cell became blocked in between, the units end `blocked`. A cell holding another group member is skipped, so a new slot never sits under a unit that has not yet left. A test pins the number of cells examined (`AL2` in `test_allocation.gd`).

## Headless P5 comparison

The game still uses the route above. In a headless simulation, passing `"mesh"` or `"grid"` as the third constructor argument tries a direct body-safe segment first. For a bend, the mesh joins open rectangles on a half-cell lattice. It places a waypoint on each side of an opening and checks the shortened route against the original obstacles, including every retained segment. A failed mesh attempt tries the finer grid. The grid and destination slots use a conservative one-cell margin, which can close narrow gaps. The two cliff tests check that the mesh itself succeeds.

Run `WARGRID_TEST_ONLY=test_p5_ sh tools/run_tests.sh` for the [first comparison](../superpowers/specs/2026-12-18-p5-one-page.md#headless-comparison). Route delivery still charges returned points. The lab returns shortened paths, so delivery ticks cannot establish equal search cost.

## Offline P5 trial

P5 and P6 now run together. In an offline skirmish, press **F8** while a column is already moving. The HUD names the requested mode. The driver sends it on the next simulation job, keeping the selection, positions and active orders. The simulation recalculates ground routes. Current remains the default. Online play has no switch.

For a repeatable comparison, run `sh tools/run_game.sh res://scenes/movement_lab.tscn`. Press **1–2** for marches on Ashfall, **3–4** for cliff passes, **5–8** for a head-on pass, crossing, bend and split with Stop, **9** for the defended supply route and **0** for packed arrival. **Space** pauses. **R** replays in the selected mode. **F8** switches in place. The lab records each unit’s longest wait and shows the worst wait and number of squeeze and passage attempts.

**Routes.** In New Movement + Avoidance, `trial_planner.gd` represents static terrain with two clearance layers on a half-cell lattice. An open, uniquely nearest lattice point needs no scan. Ties and blocked points still use the ordered search. Infantry can use one-cell openings. Vehicles need more room. A building or supply pile changes local tiles and their links. Movers with a common start and end rectangle in the same layer share a corridor search for the tick. Each checks its own straightened segments. No unfinished search carries over. Combat still uses the original radii.

**Traffic.** `ground_traffic.gd` reads positions and intentions from the start of the movement step. Each step looks up terrain clearance once per unit kind. Moving units filter out friendly infantry and active haulers before sorting nearby IDs. Idle units keep those neighbors for unstacking and yielding. Units steer around allies and slow behind a leader. Tanks and wheeled vehicles turn to steer around friends. They brake as the gap closes and can wait for a crossing vehicle, including on the approach to a parking spot. An offset follower can start steering before it touches a slower tank. Friendly contact can compress a column. Near its destination a vehicle can squeeze into an interior spot when at least four nearby members of its own group have parked and no other vehicle group is nearby. Turning in place does not count toward the jam timer. A prolonged jam allows squeezing and then passage in a single lane. Enemies still block, including against infantry and supply runners. A runner can take a short flank around a guard. A truck switching modes at a dock can already be too close to a wall. It can drive away from that face even if the next tile along the same wall gets closer. A truck touching the wall can leave it on a diagonal. A yielding vehicle cannot step into the wall. Exposed corners still block a step toward them. Idle infantry sidestep. Idle vehicles turn, accelerate and brake as they drive one cell aside at their own pace, keeping their orders. Group parking spots start at the click’s offset within each cell. If terrain pushes two spots too close together, the planner tries another cell. A vehicle can stop short if a stationary ally occupies its spot. Vehicles follow a moving leader even in the final cell, then finish at separate spots on open ground. In a single lane they can stop against parked teammates. Infantry can do this in the open too. The [movement decisions](../reference/design-answers-2026-11-08.md#movement-and-avoidance-user-2026-12-21) give the distances and timings.

## Trade-offs and limits

**Points on a four-way grid, straightened afterwards.** The first movement milestone chose a four-way grid for a single vehicle, and the [movement](../reference/movement.md) note still labels it provisional. Its list of gaps was "no unit collision, dynamic blockers or group destination allocation"; allocation has since been added. The search itself still routes a point: a tank will route through a one-cell gap because the point fits. Only the straightening step knows the radius, and it only removes waypoints: where a straight line would bring the body closer than its radius to a blocked cell, the unit keeps the grid route, so in that one-cell gap a tank follows the cell centres and its body overlaps the walls.

**Units overlap in transit by design.** Temporary overlap during travel with distinct reserved goals was chosen ([group movement](../reference/group-movement.md)), so units never deadlock at a choke; the cost is that a group looks like a stream of overlapping sprites, and at the end it relies on goals being distinct. Units going around each other is a stated requirement; the avoidance branch explores it ([design answers](../reference/design-answers-2026-11-08.md#unit-avoidance-behaviour)).

**Blocked is final until the next command.** A unit with no route, no reachable goal or a goal cut off by a new obstacle becomes `blocked`, loses its order and stays put. A plain move order has no retry timer; collectors and combat chases bring their own (chapters 7 and 8). Whenever the blocked cells change (a building placed or destroyed, a source removed, terrain replaced), the simulation empties the path queue and re-queues every moving unit; the M4 scenario envelope measured 19 ticks to drain it with 150 units pending at the peak ([M4 envelope](../reference/m4-scenario-envelope.md)).

**Two costs are bursty; only the destination allocation is not bounded by work done.**

- *Route search* is capped by route cells per tick (`PATH_CELLS_PER_TICK`), a stand-in for searched cells that the navigation does not report. Before, it was capped by request count and the team match's worst `service_paths` tick was 9.5 ms; now about 3.4 ms ([verification](../reference/flatter-worst-ticks-verification.md)). A queue built by one event drains slower than before (60 ticks against 38 in the movement benchmark).
- *Allocation* is uncapped and runs inside order application. Since the ring rewrite it peaks at 0.15 ms in that match (measured, same profile); the 2 to 6 ms per call in the [M4 envelope](../reference/m4-scenario-envelope.md) predate the rewrite. Besides orders, a new unit leaving its factory for the rally point ([chapter 7](07-economy.md)) and a retaliating unit walking home ([chapter 8](08-combat.md)) call it once each. A halted attack-move unit resumes without it.

Two smaller limits are written in the code. A `shortcut:` comment in `destination_allocation.gd` says the pool is re-sorted per ring, "fine while pools stay small", with a merge as the upgrade. Locomotion measures the remaining route every tick, but stops walking the waypoints once the braking cap can no longer bind.

**Compared with Zero Hour.** Zero Hour also gives each unit of a group its own adjusted goal and queues path requests, but under a per-frame budget of searched cells, with eight-neighbour search and path optimisation; Wargrid budgets in route cells, allocates canonical cells, routes four-way and then straightens for the body radius. The group note holds the source links; no formation or spacing parity is claimed ([group movement](../reference/group-movement.md), [movement gaps](../reference/zero-hour-movement-gaps.md)). M6 aligned the wheeled turning of the builder (`usa_builder`) with a retail parity trace ([M6 verification](../reference/m6-verification.md)); the blueprint asks for the same check on each new unit.

The [combined package](../superpowers/specs/2026-12-21-movement-and-avoidance-one-page.md) keeps these trade-offs in Current until the match and shipping checks pass.

## Where in the code

- `game/scripts/simulation/grid_navigation.gd` — `route`, `is_walkable`, `is_cell_open`, `rect_open`, `clearance_squared`, `component_at`, `replace_blocked_cells`, `blocks_locally`, `_single_neighbor_label`; wraps `AStarGrid2D`.
- `game/scripts/simulation/route_straightener.gd` — `straighten`, `_farthest` (goal first, then doubling and bisect), `_beyond` (the lookahead past a waypoint that hugs a building, `LOOKAHEAD`), `pinned`, `_clear` (capsule test).
- `game/scripts/simulation/locomotion.gd` — `step`, `turn`, `heading_factor`, `angle_between`, `_wheel_turn`, `_route_length_until`.
- `game/scripts/simulation/destination_allocation.gd` — `assign`, `_add_ring`, `_settled`, `_before`; `last_cells_examined`.
- `game/scripts/simulation/simulation.gd` — `_assign_move`, `_unavailable_cells`, `_service_paths`, `_assign_route`, `_advance`, `_replace_union`; constants `PATH_CELLS_PER_TICK`, `START_DELAY_TICKS`.
- `game/tests/test_allocation.gd`, `test_groups.gd`, `test_locomotion.gd`, `test_movement.gd`, `test_navigation.gd`, `test_navigation_incremental.gd`, `test_straight_routes.gd` — behaviour tests per piece.

## Further reading

- [Movement](../reference/movement.md) and [group movement](../reference/group-movement.md) — M1 and M2 rules; status labels there are `UNVERIFIED_REFERENCE`.
- [Zero Hour movement gaps](../reference/zero-hour-movement-gaps.md) — source-supported differences and what a parity measurement would need.
- [M2 groups plan](../superpowers/plans/2026-11-01-m2-groups.md) — the allocation and queue contract.
- [Performance ledger](../reference/performance.md) and [M4 scenario envelope](../reference/m4-scenario-envelope.md) — path queue and allocation costs.
- Previous: [5. Presentation](05-presentation.md). Next: [7. Economy](07-economy.md).

---
Checked against the P5 + P6 working tree over `42765311` (2026-12-30) for dock departures, traffic filtering and lattice searches. Checked against the P5 + P6 working tree over `743ff12c` (2026-12-23) for braking in `ground_traffic.gd`. Checked against the P5 + P6 working tree over `698fc72a` (2026-12-23) for tank steering in `ground_traffic.gd` and `locomotion.gd`. Checked against the P5 + P6 working tree over `61788a06` (2026-12-23) for group parking in `destination_allocation.gd` and `ground_traffic.gd`. Checked against the P5 + P6 working tree over `20d6cf13` (2026-12-23) for yielding vehicles in `ground_traffic.gd`. Checked against the combined P5 + P6 trial at `e7ffe170` (2026-12-21) for offline movement. Checked against the P5 working tree over `0801f694` (2026-12-18) for repeated orders and splits. Checked against the P5 working tree over `24942c12` (2026-12-18) for the offline scene and planner. Checked against the P5 working tree over `c1fb302b` (2026-12-18) for the headless comparison in `movement_lab.gd`, `destination_allocation.gd` and `simulation.gd`. Checked against the integration branch `day-2026-12-05` at `c36dd184` (2026-12-05) for the F83 lookahead (`_beyond`, `LOOKAHEAD`, `pinned`), SR10 and the SR8 reference copy; the cost figures come from the `sim-fixes` lane's profile runs against `main` (2026-12-05, a temporary profiler zone, not committed); the merge of `origin/main` into `p25-bots-fight-back` (2026-12-05, merged tree) for the blocked-target snap and P26's goal-first straightening running together (`test_straight_routes.gd` and the suite pass); the P26 hardening working tree over `2693f0f4` (branch `p26-leave-the-cliff`, 2026-12-04) for the goal-first test and `SR9`; the P25 branch `p25-bots-fight-back` at `0e1b92d5` (2026-12-04) for the blocked-target snap in the allocation passage; the P23 hardening working tree over `fe79110a` (branch `p23-straight-routes`, 2026-11-29) for the six-tank example (rerun), straightening and the four-way grid limit; the rest against `d78b564`; the avoidance sentence against the tag `archive/spike-avoidance` (2026-11-20). Files: `game/scripts/simulation/grid_navigation.gd`, `game/scripts/simulation/locomotion.gd`, `game/scripts/simulation/destination_allocation.gd`, `game/scripts/simulation/route_straightener.gd`, `game/scripts/simulation/simulation.gd`, `game/scripts/simulation/definitions/usa.gd`, `game/tests/test_straight_routes.gd`, `game/tests/test_allocation.gd`
