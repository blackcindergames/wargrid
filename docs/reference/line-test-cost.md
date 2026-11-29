# Line-test cost: what the P23 straightener taught for P5 and P6 (2026-11-29)

Research finding, not a decision. Measured on a scratch copy of `p23-straight-routes` at `f450f8df` (macOS only); the full report with tables, patches and logs is `p23-movement-cost-report.md` (private). Whether any of it landed in P23 is recorded in [P23 verification](p23-verification.md) and [STATUS](../STATUS.md). The designs it informs: [movement core design](../superpowers/specs/2026-11-14-movement-core-design.md) (P5, P6).

## What P5 and P6 should take from it

- **A body-safe line test in GDScript costs by cells visited, and most of them are empty.** On open ground P23's capsule test scanned about 1,290 cells per 80-point route, and almost all of them were empty; straightening cost about ten times the A* search plus conversion (203 µs against about 20 µs per route).
- **An "is this box empty" query removes that cost without changing a single route.** Asking it for the probe's bounding box, then per block of 8 columns, brought open p95 back to the level of no straightening (0.81 ms against 1.50). It needs no hierarchy on a 64 by 64 map; on one route across an open 256 by 256 map, one flat level was 7 to 14 times faster than scanning.
- **Near walls the cost is failing probes, not empty space.** A body wider than half a cell that hugs a wall keeps the grid route: about 22 anchors per route each paid one short failing probe. Checking the two end points first (is a blocked cell already within the radius of this point?), together with the box query, removed 63 % of failing probes and 96 % of scanned cells on 60 dense routes at tank radius 0.72; for infantry (0.28) it never fires.
- **That end-point check asks what a dilated grid answers.** "Squared distance from a cell centre to the nearest blocked cell is below r²" is the question the vehicle-dilated fine grid P5 plans answers for vehicles, so P5's grid can answer it with one lookup.
- **Once nothing is scanned, the call itself is the cost.** The best version still spends roughly 4 µs per probe (derived from the tick gap, not profiled). P5 runs the test per straight stretch, not once per route, so the number of tests matters more than the cost of each: cache a stretch's result and re-test only when something changed (see the engines below).
- **Pick structures by update cost.** A parked-unit layer changes whenever a unit parks. Measured for one 3 by 3 change on a 256 by 256 map, on top of today's 310 µs: 64-bit row masks and 8 by 8 tile counts add nothing measurable; per-row prefix counts add about 20 µs and grow with map width; a summed-area table adds about 2,100 µs (full rebuild), which rules it out for a layer that changes often.

## Measured

Movement benchmark (`game/benchmarks/run_movement.gd`: 64 by 64, 300 units of radius 0.626) and the same loop on Ashfall; four interleaved rounds per tree, p99 in ms.

| Version | Open | Dense | Ashfall |
|---|---|---|---|
| No straightening (`419b6ec4`) | 0.89–0.90 | 0.92–0.96 | 0.97–0.98 |
| P23 straightener (`f450f8df`) | 1.90–1.91 | 2.04–2.06 | 1.74–1.80 |
| Plus box-empty query on row masks | 1.09–1.11 | 1.94–1.97 | 1.42–1.44 |
| Plus end-point check | 1.11–1.12 | 1.55–1.58 | 1.33–1.34 |

All rows give identical routes: an equivalence harness compared about 296,700 probes and about 9,000 routes per version against the unchanged straightener, 0 mismatches. The suite passed unchanged on the end-point row; the row-mask-only row has the harness only. The end-point row also unrolls the exact distance function, which measured as neutral. Straight routes also make the typical Ashfall tick cheaper: p50 0.67 ms without straightening, 0.39 with.

Search orders that change routes were tried and are not worth their re-pins for cost: a waypoint cap turns an open diagonal into an L with cut corners; a greedy single pass costs about seven times the cells on open ground (under three times on dense) and fails the open budget; probing the route's last waypoint first finds more straight segments near walls (22 to 15.5 kept waypoints on dense) but makes dense slightly more expensive. Each moved three to seven pinned cases: end-to-end match traces, plus the view digest for the caps.

## What carries into P5

| Piece | In P5 |
|---|---|
| Box-empty query on 64-bit row masks | Carries: one bit flip per cell change; a 512-wide row is eight words. The same rows are the input for a word-shift dilation (OpenVDB, below). |
| Box-empty query on 8 by 8 tile counts | Carries: one counter per cell change. A second level stepped along the line (hierarchical DDA, below) is the extension if 512-wide maps need it; not built. |
| End-point check | Carries as an idea: the dilated grid answers it. The per-radius cache built for P23 is replaced. |
| Capsule scan and exact distance maths | Gone: on a dilated grid the body test is a thin line. |
| Doubling-then-bisect search over waypoints | Probably gone: P5 drops waypoints along a portal path through rectangles. Its probe results were not monotone along a route, which is why probing the end first changes routes. |

## What other engines do

Read at each clone's HEAD on 2026-11-29; none was measured. No engine in the sweep speeds a line or body test with coarse occupancy, bitmasks or a distance field; Mindustry's skip below is the nearest thing. OpenRA, Klotho, openage, Zero-K, Beyond All Reason and Godot's own grid classes were searched too and had nothing on this topic.

- **0 A.D.** (`3fe95730f8`) dilates obstructions per passability class, so the line test is a thin line with an early out, and re-stamps only dirty shapes (`source/simulation2/helpers/Pathfinding.h:128-140`, `source/simulation2/components/CCmpObstructionManager.cpp:1120-1197`). Its smoothing is one greedy pass with an optional maximum waypoint spacing (`source/simulation2/helpers/LongPathfinder.cpp:1013-1063`). This is P5's plan; the dirty-shape update is the part to copy.
- **Mindustry** (`19a0f40d44`) caches a unit's line result and re-runs it only when the unit enters a new tile or the world's change counter moves (`core/src/mindustry/ai/ControlPathfinder.java:1160-1190`), and skips the ray entirely while no solid tile has been seen nearby (`:1264-1269`). A fit for P5's per-stretch re-test.
- **Permafrost** (`84e01b2e`) keeps a freed counter per 8 by 8 tile region, bumped when a tile loses its last blocker (`src/nav/nav_data.h:150-166`), a finer key for the same cache on the parked-unit grid.
- **Recoil QTPFS** (`09b138b13b`) runs no line test inside its free rectangles: almost all leaves are all open or all closed (`rts/Sim/Path/QTPFS/Node.cpp:282-305`, `:578`) with the footprint baked in per move class (`rts/Sim/Path/QTPFS/NodeLayer.cpp:137-188`), and smoothing is one local pass (`rts/Sim/Path/QTPFS/PathSearch.cpp:2214-2300`). Map changes are queued per 16 by 16 sector, at most 16 per layer per frame (`rts/Sim/Path/QTPFS/PathManager.cpp:828-870`), and a per-sector cache of square states lets an update skip re-tessellation when nothing in the sector changed (`rts/Sim/Path/QTPFS/NodeLayer.cpp:225-238`). Its 2026 history has several desync fixes around threaded searches and path sharing.
- **Warzone 2100** (`eb99ed08d`) smooths while following, not at route time: a ray cast from the unit to waypoints within 5 tiles, backtracking to waypoints up to 7 tiles away (`src/move.cpp:662-698`). It removes the route-time spike and changes which waypoints are kept; its ray has no body width.
- **Zero Hour** (GeneralsGameCode `0f43d371d`) scans forward to the path end and tests backwards node by node, with no cap except at bridge layer changes (`Core/GameEngine/Source/GameLogic/AI/Pathfinder/Path.cpp:389-495`): the same cost class as P23 or worse.
- **OpenVDB** (`f28614d90`, Apache-2.0): 64 cells per test by comparing a 64-bit word with zero, and the first set cell through the lowest set bit (`openvdb/openvdb/util/NodeMasks.h:503-540`); a ray stepped at the size of the empty tile it is in (`nanovdb/nanovdb/math/HDDA.h:33-131`); dilation by shifting and OR-ing row words (`openvdb/openvdb/tools/Morphology.h:788-812`, full passes only).
- **Box2D** (`a394b5b`, MIT), for P6's neighbour index: one tree per body type (static, kinematic, dynamic; `src/broad_phase.h:27`), and a proxy touches its tree only when it leaves its padded box (`src/solver.c:787-801`, `src/dynamic_tree.c:633-668`). It builds with floating-point contraction off (`CMakeLists.txt:48-61`); whether Godot can fuse a float64 `a*b+c` differently per platform was not checked.

## Not checked

- Linux and Windows; a trace comparison across platforms.
- The 4 µs per-probe figure (derived).
- Any of this on a 512-wide fine grid or against a changing parked-unit layer: the numbers are for static blocked cells on 64 to 256 cells per side.
- Engine timings, Warzone's `raycast.cpp`, the original Zero Hour repository, Box2D's box-cast traversal.
