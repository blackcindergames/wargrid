# P5 "Units that find their way": design refresh (2026-12-13)

Status: a check of the approved [core movement design](2026-11-14-movement-core-design.md) (user, 2026-11-14) against `main` at `32107ad5` (2026-12-12), after P23, P26, P28, P29, P15 and P32 changed movement or what it touches. Prepared in an unattended night run; no design decision is taken here (test details are under "Decided for you"). Stale items and contradicted items whose amendment the owner has not confirmed are owner questions below; the approved design is not rewritten. Sources: the design, the P5 rows in [packages](../../packages.md) (line 64, and its riders at lines 165-166) and [STATUS](../../STATUS.md) (line 53), [guide chapter 6](../../guide/06-movement.md), the [experiments ledger](../../reference/experiments.md), the [agent map](../../agent-map.md) "Unit avoidance (P5, P6)" and what it names ([spike evidence](../../reference/unit-avoidance-spike.md), [design answers](../../reference/design-answers-2026-11-08.md), sections "Unit avoidance: scope", "Movement and pathing", "Simulation reference review", "Package review, second pass", "Movement design", "Low-end report loose ends"), and the [simulation interface](../../reference/sim-interface.md).

## Inventory (frozen)

One ID per design sentence that states a rule, in the P5 sections and the shared sections P5 depends on (Goals' P5 bullet, Anti-goals, Constraints, Approaches, Design: shared parts, P5: core movement, Risks). Design line numbers are at `32107ad5`; code evidence is `path:line` at `32107ad5`. Rationale sentences, P6 sentences, the test list (`:107-113`), the gate (`:115-117`) and the focus card line (`:74`, second sentence) are not counted; tests and gate are listed apart below.

Marks: **valid**; **stale** (what it tells the builder to do or assume is wrong at `32107ad5`); **contradicted** (a later owner decision says otherwise). A dated note under "valid" is context that does not change what to build.

| ID | Design | Rule (short) | Mark | Evidence |
|---|---|---|---|---|
| P5-1 | :16 | Big order moves within 1-2 ticks; straight any-angle routes; no corner clipping at vehicle width; parked units detoured; never stuck; every row inside its budget | valid | Note: "today 8 routes per tick, about 1.3 s" is outdated: the cap is 384 route cells per tick (`game/scripts/simulation/simulation.gd:25`), the benchmark queue drains in 60 ticks ([guide 6](../../guide/06-movement.md), Trade-offs) |
| P5-2 | :25 | Never stuck for good; an order fails only when no path exists | valid | Today a plain move ends `blocked` with no retry (`simulation.gd:840`) |
| P5-3 | :26 | No tick-time win by loosening a budget or the slowdown | valid | |
| P5-4 | :27 | No dependence on iteration order, heap tie-breaks or platform maths | valid | |
| P5-5 | :28 | Not snappier; Zero Hour's weight stays | valid | |
| P5-6 | :29 | No online change before the toggle becomes the default | valid | |
| P5-7 | :33 | Typed GDScript, ticks, only `sqrt`; tests through the simulation interface | valid | `tools/test_sim_boundary.py` present |
| P5-8 | :34 | Budgets and browser target from the performance ledger | valid | |
| P5-9 | :34 | Measuring host: the Mac mini | valid | [performance ledger](../../reference/performance.md), pair-gate section names the Mac mini as the development machine |
| P5-10 | :35 | Toggle offline only; online trace and relay untouched | valid | |
| P5-11 | :36 | Old state bit-for-bit as today; no re-pins in P5 and P6 | valid | "Today" now includes P23's straightener, P26's goal-first test and F83's lookahead (`route_straightener.gd`) |
| P5-12 | :48 | Base B (rectangle navmesh); A (finer grid) as reference and stuck-check fallback | valid | |
| P5-13 | :52 | Two layers: mesh knows buildings only; parked units in a reference-counted fine grid; local A* detour | valid | |
| P5-14 | :53 | No per-rectangle cost for parked friends | valid | |
| P5-15 | :54 | No carving of parked units into the mesh | valid | |
| P5-16 | :60 | One key, three states, cycled | valid | |
| P5-17 | :60 | Offline only; state on the F3 overlay | valid | F3 still handled (`game/scripts/match/match_screen.gd:400`) |
| P5-18 | :60 | A switch re-routes every moving unit at the next tick, no state converted | valid | |
| P5-19 | :60 | The switch is a local command in the offline command log, replayed, with same-tick cases | valid | |
| P5-20 | :60 | Key is the builder's call, not one of A, G, S, E, F2, F3, Esc, digits, arrows | **stale** | The exclusion list misses keys bound since: the command card's Q W E R A S D F Z X C V (`game/scripts/match/hud_model.gd:69`), H and Space (`game/scripts/match/orders.gd:232`), F5 to F7 offline (`match_screen.gd:914`). Owner question 5 |
| P5-21 | :60 | State is a simulation setting read through the interface: a movement provider per match | valid | |
| P5-22 | :64 | 2 x 2 pathing cells per building cell | valid | |
| P5-23 | :64 | Ashfall 388 x 374 fine cells; the 256 assert rises to 512 for the fine grid | valid | Ashfall is 194 x 187 (`game/data/maps/ashfall.json:4`); the assert is still 256 (`game/scripts/simulation/grid_navigation.gd:18`) |
| P5-24 | :64 | Fine grid: static blocked plus parked counts by owner and class; parked enemies and friends block; parked infantry never block moving infantry | valid | |
| P5-25 | :66 | One source of truth: every reachability and walkability question (list) from the dilated fine grid; every route request through the provider's queue | valid | The rule covers every caller of those queries, so it also covers callers the list does not name: production's rally and free exits (`game/scripts/simulation/production.gd:45-55`, `:64-68`) and P25's blocked-target snap (`simulation.gd:382-405`, `grid_navigation.gd:177`, 2026-12-04). Route requests are still pushed onto `_path_queue` from containers, combat and supply (`containers.gd:61`, `combat.gd:149`, `:235`, `supply_collection.gd:114`), as the design's parenthesis says. Size note: more callers than at design time, so the P5a / P5b split (P5-57) is likelier |
| P5-26 | :66 | Goal slots one per building cell, snapped to the nearest open dilated fine cell | valid | |
| P5-27 | :66 | Old state keeps today's coarse queries | valid | |
| P5-28 | :72 | One mesh at vehicle width, 2 fine cells (half-width 0.5 building cell) | **contradicted** | F94 rider (user, 2026-12-08, [packages](../../packages.md) line 64): "P5's route keeps the body off cliffs, checked against the F94 replay". Ground vehicle radii are 0.63 to 0.9 building cells (`game/scripts/simulation/definitions/usa.gd:5-6`, `:11`; `china.gd:15`, the Twin-Gun Tank at 0.9 since P15, 2026-12-01; `frc.gd:11`), so a mesh dilated by 0.5 lets a 0.72 body ride about 0.22 cell over a cliff, the F94 overhang. Owner question 1 |
| P5-29 | :73 | Infantry use the same mesh, lose narrower gaps (accepted) | valid | |
| P5-30 | :74 | Full rebuild on every static change (about 17 ms Mac, 90 ms browser; accepted) | valid | |
| P5-31 | :74 | Every change re-queues routes as today (`_replace_union`) | valid | `simulation.gd:1170` |
| P5-32 | :78 | Own typed A* (f, g, node index), measured first against `AStar2D` on the spike's 200 pairs | valid | The pairs live on `archive/spike-pathing`, a local tag that is not pushed ([experiments ledger](../../reference/experiments.md), pathing spike row) |
| P5-33 | :78 | If too slow, `AStar2D` stays and the cross-platform test judges its tie-breaks | valid | |
| P5-34 | :79 | Euclidean cost between portal points | valid | |
| P5-35 | :80 | Deferred delivery at T+1 in (tick, id) order; **a started search finishes**; no new search once the node budget is spent | **contradicted** | Rider (user, 2026-11-27, [packages](../../packages.md) line 64): "a node-budget cut-off returns a partial route toward the deterministic best node (lowest f, then lowest index) and re-plans from its end, never blocked". A cut-off search does not finish. Today a failed search charges the whole budget (`simulation.gd:846`). Owner question 2 |
| P5-36 | :80 | Inputs frozen until delivery; undelivered requests in the snapshot and hash | valid | |
| P5-37 | :81 | One search per (start rectangle, goal rectangle, tick), dropped at tick end | valid | |
| P5-38 | :81 | Each unit straightens from its own position through the shared chain to its own slot | valid | |
| P5-39 | :81 | One size class in P5, so the key has no class | valid | |
| P5-40 | :82 | Budget size is the lab's first question | valid | |
| P5-41 | :82 | The node budget replaces the route-cell cap if Flatter worst ticks has landed | valid | It has landed: `PATH_CELLS_PER_TICK = 384` (`simulation.gd:25`) |
| P5-42 | :86 | Portal path, then a body-safe line test (full width) **on the dilated fine grid** | **contradicted** | Later decision ([packages](../../packages.md) line 64): "Body-safe straightening ships first on today's grid in P23 (user, 2026-11-28); P5 reuses it on its navmesh routes". `route_straightener.gd` tests a capsule of the unit's own radius against undilated blocked cells. Run on a grid already dilated by the half-width it would count the clearance twice. Owner question 3 |
| P5-43 | :87 | Follow waypoints with `Locomotion.step` unchanged | valid | |
| P5-44 | :92 | Moving units never mark cells | valid | |
| P5-45 | :92 | Parked units (arrived, idle, holding, shooting, building, docked) mark their footprint, reference-counted | valid | |
| P5-46 | :93 | Test the next stretch against the parked grid before entering it and when blocked | valid | |
| P5-47 | :93 | Short local A* on the fine grid in a window finds a detour back onto the route | valid | |
| P5-48 | :93 | Window and budget are the builder's, measured; the window grows on repeated failure | valid | |
| P5-49 | :94 | Wait and retry; wake on a freed cell; a new long route after 2 s blocked | valid | |
| P5-50 | :95 | After about 5 s without progress, pass through parked own and allied units; never enemies | valid | |
| P5-51 | :96 | Moving units still overlap in P5 | valid | |
| P5-52 | :97 | Within one cell of the goal, ignore blockers and squeeze in | valid | |
| P5-53 | :101 | Front-first goal layout; the ring allocator keeps distinct goals and its examined-cell bound | valid | Allocator since gained a reservation map (`reserved_allocations`, sim interface diagnostics) and P25's snap; neither changes the rule |
| P5-54 | :101 | Front-first only with the toggle on | valid | |
| P5-55 | :105 | Lab: (1) 8 routes' worth against 32 against unlimited; (2) body-safe against centre-line; (3) navmesh against finer grid | **stale** | (2) was answered on `main`: body-safe straightening shipped in P23 after the owner's match (2026-11-29, released 0.19.0, [STATUS](../../STATUS.md) line 31); (1)'s "8 routes" baseline is gone (`simulation.gd:25`). Owner question 4 |
| P5-56 | :105 | No A/B for determinism or the full rebuild | valid | |
| P5-57 | :162 | Over 3 days in the plan: split P5a / P5b | valid | |
| P5-58 | :163 | Undelivered requests and parked counts enter the snapshot and hash only in the new states | valid | Note: today's `path_queue` is already a snapshot key (`simulation.gd:1137`) and the digest hashes the whole snapshot (`game/scripts/simulation/state_hash.gd:12`); the rule is about the new keys |
| P5-59 | :167 | Check the three maps for routes narrower than a vehicle | **stale** | Six maps ship: Ashfall, Breakwater, Broken Crown, Dry Wells, Flashpoint and the test map (`game/data/maps/*.json`). Owner question 6 |

**Count:** 59 counted items: 53 valid, 3 stale (P5-20, P5-55, P5-59), 3 contradicted (P5-28, P5-35, P5-42). Corrected after review (2026-12-13): P5-25 was first marked stale and P5-42 stale.

**Rewrite rule (a scheduling rule for this night, not an acceptance bar):** 3 x (3 + 3) = 18, not more than 59 (nor more than 61 with the two items found later in review), so the design does **not** need a rewrite; item 1 of its test list is written tonight.

## Known conflicts

- Design `:80` "a started search finishes" against [packages](../../packages.md) line 64's partial route at the node-budget cut-off (user, 2026-11-27). Both cannot hold; the later decision governs (question 2 asks only to amend the design line).
- Design `:72` "vehicle width (2 fine cells)" against the F94 rider (user, 2026-12-08) and today's vehicle radii of 0.63 to 0.9 cells (question 1).
- Design `:86` "on the dilated fine grid" against the 2026-11-28 reuse of P23's straightener, which clears the radius against undilated cells; the later decision governs (question 3 asks only to amend the design line).
- Design `:16` and `:105` "8 routes per tick" against `PATH_CELLS_PER_TICK = 384` (`simulation.gd:25`), superseded in the design answers' own note (2026-11-14); `:82`'s condition is met.

## Items found later (review, not counted)

Rule sentences of the design that the frozen inventory missed; both still valid.

- F1 Design `:21` (Non-goals): local mesh updates, size classes, shared searches or flow fields, formations, arrival spreading, crusher rules, infantry spreading and the toggles becoming defaults stay out of P5 and P6. Valid.
- F2 Design `:158`: the plan names guide chapters 4, 6, 10, 12 and 13 in its docs step. Valid: `docs/guide/04-the-tick.md`, `06-movement.md`, `10-determinism-and-replays.md`, `12-performance-and-platforms.md` and `13-testing-and-tooling.md` exist.

## Later owner decisions on the P5 row (not counted)

Owner decisions on the P5 row after the design; none is re-asked here.

- L1 Partial route at the cut-off toward the best node, re-plan from its end; exhausted and partial searches counted in `Profiler` (user, 2026-11-27, B9). Basis of question 2.
- L2 A unit on forbidden ground may path out, never in (user, 2026-11-27, D4).
- L3 Goal reachability marked before the search, so a sealed target is rejected at once; possibly the existing component labels (user, 2026-11-27, D5).
- L4 The straightening check matches the motion it permits, with a test (user, 2026-11-27, D6).
- L5 Body-safe straightening ships first on today's grid (P23); P5 reuses it on navmesh routes (user, 2026-11-28). Basis of question 3.
- L6 F94: the route keeps the body off cliffs, checked against the F94 replay (user, 2026-12-08). Basis of question 1.
- L7 While placing a building, a unit's destination never blocks the spot, and own units standing on it walk off (user, 2026-12-09, from P32).
- L8 Lab: simulation debug overlays for routes, blocked cells and navmesh rectangles (user, 2026-11-16).
- L9 Weighted A* as one A/B parameter with the explicit tie-break kept; a search recorder for the stuck scenarios (user, 2026-11-16).
- L10 Candidate, not decided: re-plan only when the goal cell changes, measured in the stuck scenarios (user, 2026-11-16).
- L11 From the P23 player-experience review (2026-11-29): Ctrl-move splits mixed groups at corners; tread hulls slide up to 45 degrees along shallow bends.
- L12 Before the plan: low-end D10 and the forward budget table with D5's bot line (user, 2026-11-20).
- L13 Avoid list, candidate (user, 2026-11-14, [packages](../../packages.md) line 165): only if the stuck scenarios show units waiting for the 5 s pass-through where a second corridor exists, the re-route after 2 s blocked skips, for a few seconds, the portal the unit was stuck on (a per-unit avoid list in the snapshot).
- L14 Cache check (user, 2026-11-14, [packages](../../packages.md) line 166): the seeded fuzz test also rebuilds the parked-cell reference counts from entity states every tick and compares them with the live grid; P6 adds its spatial index. Extends test item 1 once parked counts exist (below).

## Tests and gate (listed apart, not counted)

The design's test list (`:107-113`):

1. Seeded fuzz and invariant test on today's movement. **Written tonight**, through the simulation interface only: `game/tests/test_movement_fuzz.gd`, six seeds on a 24 x 16 map with ten units of four kinds, three order rounds and one terrain edit. Both cases pass on today's movement and stay as pins: `test_fuzz_invariants` (MF0 coverage, MF1 no unit centre in a blocked cell on any tick, MF2 every unit ends `arrived` within two cells (Chebyshev) of its target cell, or `blocked` with no four-way path to it, MF3 no travelling unit still for more than 150 ticks; 52 units arrived, all within one cell, 8 blocked with no path) and `test_fuzz_same_seed_same_snapshots` (MF4, equal snapshots and digests every 30 ticks across two runs). Production mutants in scratch copies (review runs, 2026-12-13) turn each check red: units stopping at their first waypoint (MF2), unseeded jitter in the position update (MF4), reachable orders refused (MF2), Bulldozers that never finish (MF2, MF3), straight lines through blocked cells (MF1). The cache check (L14) is owed once parked counts exist: today has no parked grid, and the simulation interface exposes none.
2. Cross-platform path determinism test: route lists of fixed scenarios compared across macOS, Linux and Windows CI. Needs the new search's route output, which the simulation interface does not expose yet.
3. Behaviour tests per piece: mesh covers every open dilated cell once, B's path length against A, body-safe straightening never crosses a dilated blocked cell, local detour, wake on a freed cell, squeeze-in, front-first goals. Need the navmesh and the toggle.
4. Same-tick cases for the toggle switch against move, attack-move, stop, build, dock, removal and placement. Need the toggle command.
5. Old-state neutrality: with the toggle on old, every trace and pinned value unchanged. Needs the toggle; today it is the existing suite and traces.

Gate (`:115-117`): today's budgets with the toggle on, one new 300-unit row, rows already over budget no worse than old (median of 3), a rendered row, the jam-scenario stuck check with fallback to A, the focus card. The jam scenarios (`dw_group50`, the packed and split 300-unit moves, the narrow passage) are not on `main`: they live on the spike tags (`archive/spike-avoidance-a9a0e3cd` on the remote, `archive/spike-avoidance` local only); the plan has to bring them onto the simulation interface.

Decided for you (reversible on the owner's word), for test 1: blocked rectangles stand in for "random buildings" (the interface has no direct building placement; a build command needs a builder and credits), plus one terrain edit mid-run through `replace_blocked_cells` that keeps clear of every unit; the stuck limit is 150 ticks (5 s, the design's last-resort time) without a position change while a unit is in any status but `arrived`, `blocked` or `idle` (so P5's waiting states count); "arrived" counts only within two cells of the target cell (groups of at most four, one cell of margin for front-first slots); "no path" is judged by the test's own four-way flood fill over the blocked cells, the same connectivity today's grid uses; MF1 checks the unit's centre, not its body, because today's routes let a body overhang blocked cells (F94: 0.22 cell), so a body check is P5's red test for the F94 rider, not a pin.

## Owner questions

Each with the approved design's version first.

1. **Mesh width (P5-28, against F94).** (a) Design: one mesh at 2 fine cells (clearance 0.5 building cell); tanks and dozers (0.72) can still ride about 0.22 cell over a cliff, the Twin-Gun Tank (0.9) about 0.4. (b) A mesh at 4 fine cells (clearance 1.0 building cell): no body overhangs, but every unit, infantry too in P5, loses corridors narrower than two building cells. (c) New proposal: the mesh as in (a), and each unit's portal points inset by its own radius before straightening where the portal is wide enough (its centre otherwise): every corridor of (a) stays, routes leave cliff faces such as F94's, and a corridor narrower than the body still overlaps, as today. An in-between dilation such as 1.5 fine cells cannot be built: fine cells are 0.5 building cells and portal points lie on fine-cell edges, so clearance comes only in steps of 0.5, and 1.5 gives the same 0.5 as (a). **Recommendation: (c)**, confirmed only after the map check of question 6 shows which corridors (b) would close; the refuting observation is the F94 replay still riding over the cliff with the inset.
2. **Search cut-off (P5-35): amend the design to the later decision?** The rider (user, 2026-11-27, [packages](../../packages.md) line 64): "a node-budget cut-off returns a partial route toward the deterministic best node (lowest f, then lowest index) and re-plans from its end, never 'blocked'". (a) Keep design `:80`, "a started search finishes" (this would reverse the 2026-11-27 decision). (b) Amend `:80` to the rider. **Recommendation: (b)**; the plan follows the rider either way unless the owner reverses it.
3. **Body-safe test (P5-42): amend the design to the later decision?** The decision (user, 2026-11-28, [packages](../../packages.md) line 64): "Body-safe straightening ships first on today's grid in P23; P5 reuses it on its navmesh routes". (a) Keep design `:86`, full width on the dilated fine grid (with a dilated grid this counts the clearance twice and refuses straight lines a body fits). (b) Amend `:86` to P23's test: the unit's own radius against undilated blocked cells, on fine cells. **Recommendation: (b)**. Coupled with question 1.
4. **Movement lab questions (P5-55).** (a) Design: three questions, budget 8 against 32 routes against unlimited, body-safe against centre-line, navmesh against finer grid. (b) Drop body-safe against centre-line (answered by P23 on `main`), and state the budget question as a node budget that costs about today's 384-cell tick against four times that against unlimited; the P5 row in [packages](../../packages.md) (line 64), which repeats the design's lab text, is amended with it. **Recommendation: (b)**; the debug overlays (L8) stay.
5. **Toggle key (P5-20).** (a) Design: the builder picks, avoiding A, G, S, E, F2, F3, Esc, digits and arrows. (b) The builder picks, avoiding every key bound at the plan's base (the command card's twelve letters, H, Space, F5 to F7, and the rest). **Recommendation: (b)**; F8 is unbound at `32107ad5`.
6. **Maps to check (P5-59).** (a) Design: three maps. (b) Every shipped map, the five play maps and the test map, at the widths of question 1. **Recommendation: (b)**, run before question 1 is answered.

---
Checked against `main` at `32107ad5` (2026-12-12), tree `p5-find-their-way`; files: `game/scripts/simulation/simulation.gd`, `grid_navigation.gd`, `route_straightener.gd`, `production.gd`, `containers.gd`, `combat.gd`, `supply_collection.gd`, `state_hash.gd`, `definitions/usa.gd`, `definitions/china.gd`, `definitions/frc.gd`, `game/scripts/match/hud_model.gd`, `orders.gd`, `match_screen.gd`, `game/data/maps/*.json`.
