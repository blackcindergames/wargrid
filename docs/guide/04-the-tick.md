# 4. The tick

Once a match runs, everything that changes the game happens inside one function, `Simulation.step()`, in a fixed order, and the only way to ask for a change is a **command**: a small dictionary naming a player, a tick and an action. That single entry point is what makes lockstep multiplayer, replays and desync checks possible. It also keeps the file readable: `step` is about seventy lines of calls to systems that each own one area.

## The pipeline in one picture

A tick is one fixed step of game time; the simulation has no other clock. `step` does the following, top to bottom, every tick:

```mermaid
flowchart TD
    A["step() starts<br/>return if the match is over<br/>clear last tick's events and counters"] --> B
    B["1: _apply_orders<br/>sort pending commands by tick, player, sequence<br/>apply the ones due now<br/>set orders, intents, queue path requests"] --> C
    C["2: Combat.plan<br/>armed units pick targets and decide chase or hold"] --> D
    D["3: Construction.step and RebuildHoles.step<br/>building work, hole regeneration and worker respawn"] --> E
    E["4: Production.step<br/>advance unit queues, spawn finished units"] --> F
    F["5: Supply.step<br/>collectors seek, load, haul and pay"] --> G
    G["6: _service_paths<br/>answer requests until PATH_CELLS_PER_TICK route cells"] --> H
    H["7: Movement<br/>_advance each unit whose status is moving<br/>then Containers.step, Horde.step, Salvage.step"] --> I
    I["8: Combat.fire and Combat.fire_defences<br/>units that did not move fire, damage is applied"] --> J
    J["9: _evaluate_match<br/>is at most one team left?"] --> K
    K["_tick += 1"] --> L
    L["10: hash ring<br/>one hash of the live state<br/>into a 64-slot ring<br/>(skipped offline)"]
    classDef sim fill:#2f5d8a,stroke:#7fb3e6,color:#ffffff
    class A,B,C,D,E,F,G,H,I,J,K,L sim
    linkStyle default stroke:#9aa4b2,stroke-width:2px
```

Orders go in first, so everything after them sees this tick's decisions. Combat is split around movement: `Combat.plan` decides who chases what before units move, and `Combat.fire` shoots after they moved, so range is checked on final positions. The systems (combat, production, construction and the rest) are not objects with their own state. They are static functions that take the simulation and read and write its entity and building tables; `simulation.gd` owns the data and decides the order. There is no event bus and no scheduler.

Who calls `step` is outside the simulation:

```mermaid
flowchart TD
    P["Godot _physics_process<br/>fixed rate, project.godot"] --> S["_step_frame in match_screen.gd<br/>calls driver.step"]
    S --> O["Offline: one pump job:<br/>commands, bot, step"]
    S --> N["Online: poll relay,<br/>Lockstep.take"]
    N --> N2{"every seat's packet<br/>for this tick?"}
    N2 -- "yes" --> N3["post one pump job:<br/>its commands, then step"]
    N2 -- "no" --> N4["wait,<br/>no tick runs"]
    O --> R["_process: draw newest state<br/>clock decides when"]
    classDef ext fill:#4a4f57,stroke:#a0a7b1,color:#ffffff
    classDef driver fill:#5b3f86,stroke:#b79ae6,color:#ffffff
    classDef net fill:#8a5a1f,stroke:#e6b06f,color:#ffffff
    classDef pres fill:#2f6b45,stroke:#7fd09a,color:#ffffff
    class P ext
    class S,O driver
    class N,N2,N3,N4 net
    class R pres
    N3 --> R
    linkStyle default stroke:#9aa4b2,stroke-width:2px
```

Offline, every physics callback posts one job to the pump (`SimPump.run_job`): the queued commands, then the bot's, then one `step`. Online, a tick is the same kind of job, posted only when every seat still in the match has sent its packet for it (every seat sends exactly one per tick, empty or not; a seat that left after losing no longer counts; chapter 11), so the slowest peer paces everybody. With the simulation on a worker thread (SB5a, off by default, [chapter 1](01-big-picture.md#the-pump-the-one-holder-of-the-simulation)) the callback only queues the job and the same `run_job` runs on the worker; both drivers first ask `pump.has_room()` (fewer than three unpublished jobs), and online the check comes before `take`, so a full queue leaves the queued commands, or the tick's packets in lockstep, for the next callback. A slow worker slows game time; it never drops a tick or a command. Drawing happens separately, in the process callback: the same job leaves a fresh `view_state` in a slot, which the screen drains and shows (chapter 5). A placement preview request is standing: every job a callback posts carries it, offline and online, until `request_preview({})` clears it, so the answer the screen reads always belongs to the newest tick (the ghost's red, and the refusal of a click on a blocked footprint, never lag a two-step frame by a tick). A preview is an unlogged query after the step and changes no simulation state. [Chapter 1](01-big-picture.md#the-pump-the-one-holder-of-the-simulation) covers the pump.

## One move order, followed through the code

A player selects a tank and right-clicks. Say `tick()` is N at that moment, and the tank stands still.

**Before the tick (offline).**

1. The click builds a move command for the selected units and hands it to the submit function.  
   `orders._right_click → resolve → match_screen._submit`
2. The submit function adds the local seat as player and parks the command in the driver's queue. The screen shows the hint marker and plays the order voice at once, before the result is known.  
   `match_screen._submit → driver.submit → _queue`
3. On the next physics callback the driver posts a job with that queue. `run_job` stamps each command with `tick()` and, because the offline driver asks for it (`stamp_sequence`), the player's `last_sequence + 1` (the simulation is the only counter) and offers it to the simulation, before the bot's commands and before `step`. The simulation validates it: required fields, a tick not in the past, a sequence higher than the player's last, at least one named unit that exists and none owned by another player, and a target inside the map that is walkable or, for a move or attack-move, has a free cell within 10 cells that the ordered ground units can reach, meaning a cell in the navigation component most of them stand in (the order then goes to the nearest such cell, equal cells to the one nearest the units, snapped when the order runs, after the tick's builds). A rejection returns an error text, but it travels in the job's note: the screen takes it when it drains the notes (offline), and only then shows the error and plays the refusal beep. Online the answer comes once the scheduled command tick has run, from the lockstep rejection list. An accepted command is copied into a normalised form and queued. If the pump refuses the post (it was stopped, or an earlier job failed), the driver keeps the queue and the preview request unchanged and issues nothing; a stopped or failed pump stays that way, so the match simply stops advancing.  
   `driver.step → SimPump.post → run_job → issue_command → _validate → _payload_fields → _pending`

Online, step 2 differs: the online driver hands the payload to lockstep, which stamps the tick of the next packet to be sent (one more than the **input delay** ahead of the current tick) and queues the command; chapter 11.  
`online_driver.submit → Lockstep.submit`

Online in a 2v2 the host's bots work differently from the offline bot of step 3: their orders are not issued inside `run_job` but checked there (`PlanRecorder`, `Simulation.check_command`), sent in the host's next packet stamped with the bot's player, and issued on both machines at the packet's tick like any other command (chapter 11). The sorted order of one tick's commands (`_command_before`: tick, player, sequence) puts a bot's and a human's order in one frame in the same order everywhere.

**Tick N, phase 1: apply orders.**

4. The pending commands are sorted by tick, player and sequence; commands for other ticks are kept for later.  
   `_apply_orders → _command_before`
5. The due command is validated again, because the world may have changed since step 3.  
   `_apply_orders → _validate(command, true)`
6. The command is recorded for each unit it names. If two due commands name the same unit, the later one in sort order wins.  
   `_apply_orders: final[id] = command`
7. For those units, any build or other task is dropped, the old destination is cleared and the unit leaves the path queue.  
   `_apply_orders → _detach_task, _path_queue.erase`
8. Destination allocation gives each ground unit its own cell around the target. Each unit gets the status `path_pending` and joins the path queue. If no cell is reachable, the status becomes `blocked` instead. Armed units also get the intent `move`.  
   `_assign_move → Allocation.assign → _path_queue.append; _set_intent`

**Tick N, phases 2 to 5.** Nothing here changes the order. Combat planning leaves a move intent alone while the unit is moving or waiting for a path.  
`Combat.plan`

**Tick N, phase 6: service paths.**

9. Ids are popped from the front of the queue until the tick has spent `PATH_CELLS_PER_TICK` route cells (384, see below); a search that has started always finishes. For our tank, the route search asks the grid navigation, a wrapper around Godot's `AStarGrid2D`, for a path from its position to its destination and stores the waypoints. The status becomes moving, or blocked if there is no route.  
   `_service_paths → _assign_route → grid_navigation.route`
10. Because the tank was standing (speed 0), the route assignment sets a start delay: movement may begin `START_DELAY_TICKS` ticks later.  
    `_assign_route: move_after = _tick + START_DELAY_TICKS`

**Tick N, phase 7: the advance loop.**

11. The advance loop reaches the tank because its status is moving. Locomotion turns the heading toward the first waypoint, but returns distance 0 while the tick is before the start delay. So on ticks N and N+1 the tank only turns.  
    `step → _advance → Locomotion.step`
12. On tick N plus the start delay at the earliest, locomotion accelerates the unit and returns a distance. The advance function walks it along the route, consumes waypoints it reaches and writes the new position. This is the first tick where the tank's position changes. A unit that was already rolling when the order arrived skips the delay.  
    `_advance → Locomotion.step; unit.position`

**Tick N, phases 8 and 9.** A tank whose position changed is recorded as moved, so combat fire skips it. The tick counter becomes N+1, and presentation's next read of the state shows the new position.  
`step: moved → Combat.fire; _tick += 1`, then in the same job `run_job → view_state()`

Order a group of 150 and steps 9 to 12 stagger: unit number p in the queue (counting from 1, queue otherwise empty) gets its route about one tick per 384 cells of route queued ahead of it later: the tick starts searches from the front until 384 route cells are spent, and a search that has started finishes. So a group whose routes are about 20 cells long gets 19 to 20 routes per tick (the search that crosses 384 still completes), and longer routes mean fewer per tick. The others show `path_pending` and stand still.

**The same click on an enemy.** An attack order uses the phases the move skipped.

- Phase 1 stops the unit and sets the intent `attack`.  
  `_apply_orders → _stop_unit, _set_intent`
- Phase 2: while the target is out of range, the combat planner picks a firing cell, marks the unit path-pending and queues it.  
  `Combat.plan → _pursue → _approach → _firing_cell`
- Phases 6 and 7 route and move it like any move order.
- Once it is in range, the planner stops it in phase 2, it does not move in phase 7, and phase 8 fires when the weapon is ready. On every tick its position changed, phase 8 skipped it.  
  `_pursue → _stop_unit; Combat.fire → _in_range, next_fire_tick`

## Rules the order enforces

**Commands are checked twice.** The first check, when the command is issued, gives offline players feedback one tick later (the answer travels in the job's note). The second, the due check when the tick arrives, protects against what changed in between: a command sorted earlier in the same tick spent the credits or took the build site, or the command was issued for a later tick. Online, both run at the stamped tick, inside the tick's pump job (`run_job` issues the commands `Lockstep.take` released, then steps); the job's note carries each command's result back to `Lockstep.record`. A rejection therefore reaches the player an input delay late, through `Lockstep.rejections`. Consequence read from the code: when two players' due commands conflict (the same build site, say), commands are applied in (tick, player, sequence) order and lockstep feeds them in seat order, so the lower seat number wins every time. Every due command except `move` appends a row to `command_results()` (accepted or rejected) that the HUD and sound read.

**Immediate and unit-directed commands.** Produce, cancel, set rally, unload, choose faction and defence attack take effect inside the order-applying loop. Move, attack-move, attack, gather, stop, enter and the builder part of build and resume-build are collected per unit and applied after the loop, so the "last command wins" rule can run first (build places its foundation inside the loop).

**Sorted ids everywhere.** `step` builds a sorted unit id list once and the unit systems loop over it; the building systems sort their own ids. Results never depend on dictionary iteration order. This is one of the [determinism rules](../reference/determinism-rules.md); chapter 10 shows how they are checked.

**Removals inside a tick.** Phase 3 can remove a unit (a rebuild-hole worker) before the unit loops run, so `step` refilters its id lists right after it. Later phases that can meet a removed id check for it themselves.

**Moving and shooting exclude each other.** Phase 8 skips every armed unit recorded as moved in phase 7 (passengers excepted). It is a rule of the pipeline, not of one weapon.

**The tick hashes itself last, so a desync report can name the exact tick two machines split.** After the tick counter moves, `step` stores one hash of the live state in a 64-slot ring (zone `step.hash_ring`, about 0.05 to 0.07 ms on the team match and hordes300). It reads only; it draws no random number and is not in the snapshot. Offline matches switch it off at creation (`set_hash_ring(false)`: the ring costs a full entity walk per tick); instead the offline driver asks for `tick_hash()` at every tick that is a multiple of 30 and the session record keeps those rows as `tick_hashes`. Online matches, headless replays and direct-simulation tests keep the ring on, and `hash_ring()` returns no rows while it is off. The offline trial sorts entity IDs before hashing in New mode. Current keeps dictionary insertion order. Chapter 10 explains what the ring is for.

**Match end.** The match-end check runs only while the match is ongoing. When at most one team still owns a building that counts for victory, the status becomes won or draw and every later `step` returns at once.

## Where the tick is capped, and where it is not

Current uses the global cap `PATH_CELLS_PER_TICK` (384 route cells), a constant in `simulation.gd`. A big move order queues one request per unit; each tick answers requests from the front of a first-in-first-out queue until the cells of the routes it found add up to the budget. A search that has started finishes, so a tick can overshoot by one route; a search that finds no route may have searched its whole region, so it spends the whole tick. The rest keep `path_pending` and stand still (the movement demo's status line counts them as pending; the match HUD does not show them). The old cap counted whole requests (8 per tick), which bounds how many searches run, not how long they take: on a large map eight long routes were expensive, and the team match's worst `step.service_paths` was 9.5 ms. Counting route cells bounds the work instead; the same profile now peaks at about 3.4 ms (measured before and after, [verification](../reference/flatter-worst-ticks-verification.md), `service_paths` max and `queue_drain_ticks`). The cost is a slower drain of a queue built by one event: a movement-benchmark leg takes 60 ticks to drain instead of 38. Route cells stand in for searched cells because `AStarGrid2D` does not report them. The [offline trial](06-movement.md#offline-p5-trial) serves the whole queue on the order tick and shares searches for the same corridor. The other cost is that a group starts in waves, and a queue built by one event drains over many ticks: [the M4 scenario envelope](../reference/m4-scenario-envelope.md) measured 19 ticks with a peak of 150 pending units when 150 moving units were re-routed after an obstacle was removed.

Zero Hour also queues path requests and works them off under a per-frame budget, counted in searched cells. Wargrid now also budgets per tick, but in route cells rather than searched cells, and neither the value nor the timing is derived from Zero Hour ([M2 plan](../superpowers/plans/2026-11-01-m2-groups.md), "Reference findings and follow-up"). The current movement design is slated for change (chapter 6).

Other work is spread by timers in each system rather than by a global cap. Bots decide only every `DECISION_TICKS` ticks, each seat on its own tick (seat k on ticks k, k + 30, ...; `Skirmish.decides`), and horde levels are recomputed on a per-unit timer. Idle defences scan every `DEFENCE_SCAN_TICKS` ticks, and units without a target rescan on a timer (`Combat.REPATH_TICKS`), staggered by id. Expensive thinking is rare, but only the unit rescan is staggered on purpose. Horde timers start at a random offset (`Horde.first_check`), and the bot seats used to decide on the same tick: `opponent.decide` peaked at 7.7 to 8.0 ms with six seats (measured, [team-match profile](../reference/perf-spike-verification.md#t1b-team-match-zones)). Each seat now reads a small `bot_state` view instead of a full snapshot and decides on its own tick; the peak is about 2.1 ms. The other tail was the hordes300 `combat_fire` spike (5.6 ms): `Combat.object_removed` sent each retaliator home with a full destination scan, and now they share one reservation map (chapter 8); the peak is about 1.5 ms.

The path cap covers only the route search. The destination allocation in step 8 runs synchronously inside order application on the tick the command is applied, so the tick that applies a big order pays for the whole allocation, uncapped. Its cost for a large group is not measured on the current code: the older 2.2 to 6.3 ms rows ([M4 envelope](../reference/m4-scenario-envelope.md)) predate the ring rewrite, and in the latest team-match profile `allocation.assign` peaks at 0.15 ms while `step.apply_orders` peaks at 5.7 ms ([team-match profile](../reference/perf-spike-verification.md#t1b-team-match-zones)). So command ticks carry an uncapped cost that is not yet attributed. The ledger's budgets and the per-phase profile zones (`step.apply_orders`, `step.service_paths`, ...) live in the [performance ledger](../reference/performance.md).

## Trade-offs and limits

**Why one ordered function.** `step` is hand-written order rather than a scheduler or independent systems. That is easy to read and gives a stable order, which determinism needs. The cost is shared mutable state: a new system must be placed in the right slot, and the removal refilter above is the kind of patch that grows. `Combat.fire` collects all shots of a tick, then applies damage, then removes the dead, so two units can kill each other in one tick and id order gives no first-shot advantage. `Combat.fire_defences` runs after it, so a defence destroyed by units this tick never fires (detail in chapter 8). One consequence of the order: a chase that `Combat.plan` decides is appended to the path queue and, if the queue is short, routed in phase 6 of the same tick.

**The tick rate is a literal.** `Locomotion.step` divides speeds and accelerations by `30.0`. The blueprint ([section 11](../blueprint.md#11-performance-multiplayer-and-future-architecture)) keeps movement and firing at 30 per second and lists split rates, with unit decisions running less often, as "not built". Adding them means changing the pipeline, not a setting.

**The slowest peer sets the pace, and catch-up is rationed.** `Lockstep.take` returns nothing while any counting seat's packet for the tick is missing, so no peer runs ahead of the slowest machine or connection. A counting seat is one still in the match: every seat, until it leaves. A seat that leaves ends the match (`ended_left`) unless it had already lost (no victory building left); then the others play on and it stops counting from the first tick after its last packet, so its packets are no longer waited for, its hashes are not compared and it adds no commands (`_counts`, `_defeated`; [chapter 11, "A leave: end or play on"](11-multiplayer.md)). `take` also insists on being asked for the next tick in order, and `finish_tick` on sending the next own packet in order: a caller that skips or repeats a tick ends the lockstep as a protocol error (`ended_protocol`), and neither does anything once the lockstep has ended. When late packets arrive in a burst, the online driver may run up to `CATCH_UP_STEPS` ticks per physics callback. Each is paid from a credit that grows by one per callback and is capped at `MAX_CATCH_UP_CREDIT`. One rendered frame also takes at most input delay + 1 = 5 ticks, because the seat's own packets leave only in the drain; a hitch longer than about 170 ms catches up the rest over the following frames. The credit exists because the first online match ran at about 57 ticks per second, nearly double speed, before it bounded the catch-up ([m5-online](../reference/m5-online.md)). `MAX_QUEUED_TICKS` guards the other side: a peer with 300 packets queued ends the match as a protocol error ("peer too far ahead"); a legitimate peer queues about twice the input delay.

**Linear work every tick, measured small.** `step` rebuilds and sorts the id list of all units each tick: zone `step.ids`, about 2 % of `step` (0.013 to 0.039 ms mean on three scenarios; measured, [data layout decision](../reference/data-layout-decision.md), section 2). The path queue is a plain `Array` used as a first-in-first-out queue, and both ends are linear: taking from the front and erasing a unit by id shift the rest of the array. The path service takes up to eight from the front each tick, and order application, stopping a unit and removing an object erase by id. Godot's [Array reference](https://docs.godotengine.org/en/stable/classes/class_array.html) says both "may have a noticeable performance cost, especially on larger arrays". Re-ordering k units while q wait costs about k times q element moves. No profile zone isolates the queue, so its share is not measured (speculation: irrelevant below a few hundred pending units). The copy that does show in profiles is the full `snapshot()`. Bots take one per decision tick (`Skirmish.issue_opponents`), and online play takes one per hash tick (`Lockstep.wants_snapshot`).

**Documented shortcuts.** The systems carry `shortcut:` comments with their own limits. One in `destination_allocation.gd` re-sorts its pool per ring. They belong to chapters 6 and 8. Nothing inside `step` caps a system's time; the ledger's budgets are checked by benchmarks from outside.

## Where in the code

- `game/scripts/simulation/simulation.gd` — `step` (the pipeline), `issue_command`, `_validate`, `_payload_fields`, `_apply_orders`, `_command_before`, `_assign_move`, `_service_paths`, `_assign_route`, `_advance`, `_evaluate_match`, `_tick_hash`, `hash_ring`, `set_hash_ring`, `last_sequence`; `match_stats`, `_count_built`, `_count_death` (display-only counters called from phases 4 and 8 and from container release and bury; they add no phase and are outside the snapshot, [chapter 10](10-determinism-and-replays.md)); constants `HASH_RING_SIZE`, `PATH_CELLS_PER_TICK`, `START_DELAY_TICKS`; queues `_pending`, `_path_queue` and counter `_path_cells` (`pop_front` in `_service_paths`; `erase(id)` in `_apply_orders`, `_stop_unit`, `remove_object`); flag `_units_removed`.
- `game/scripts/simulation/destination_allocation.gd` — `assign`: one destination cell per unit.
- `game/scripts/simulation/grid_navigation.gd` — `route`: the A* behind `_assign_route`.
- `game/scripts/simulation/locomotion.gd` — `step`: heading, speed and distance per tick; honours `move_after`.
- `game/scripts/match/match_screen.gd` — `_submit`, `_physics_process`, `_step_frame`, `_drain_notes`, `_take_answers`, `_process`.
- `game/scripts/match/orders.gd` — input to payload (`resolve`, `_right_click`, `_context_order`, ...).
- `game/scripts/match/sim_pump.gd` — `run_job`: stamp and issue commands, bots, `step`, notes and the view slot.
- `game/scripts/match/offline_driver.gd` — `submit` (queues), `step` (posts the job; bots `[2]`).
- `game/scripts/match/online_driver.gd` — `submit` (to lockstep), `step` (catch-up loop), `CATCH_UP_STEPS`, `MAX_CATCH_UP_CREDIT`.
- `game/scripts/net/lockstep.gd` — `submit`, `take` (release a tick's commands once every counting seat's packet is in; decide a leave: end or play on), `record` (log and answer the job's results), `advance` (`take`, issue, `record`, `step`; the headless client and the lockstep benchmark), `finish_tick`, `MAX_QUEUED_TICKS`.
- `game/scripts/net/seat_sim.gd` — wrapper whose `issue_command` goes through lockstep, so bot and script code can drive a networked seat.
- `game/scripts/simulation/combat.gd`, `construction.gd`, `production.gd`, `supply_collection.gd`, `containers.gd`, `horde.gd`, `salvage.gd`, `rebuild_holes.gd` — the per-phase `static func step`, `plan` and `fire`.
- `game/scripts/debug/profiler.gd` — the zone timers used in `step`.

## Further reading

- [Simulation interface](../reference/sim-interface.md) — the command fields, what `step`, `snapshot` and `view_state` promise, what is not interface.
- [Determinism rules](../reference/determinism-rules.md) — what code inside the tick may and may not do.
- [Movement](../reference/movement.md) — grid navigation and route rules behind phases 1, 6 and 7.
- [M4 scenario envelope](../reference/m4-scenario-envelope.md) — measured path-queue wait; its allocation rows predate the ring rewrite.
- [Performance ledger](../reference/performance.md) — per-tick budget and measurements.
- [M5 online](../reference/m5-online.md) — the pacing fix for lockstep catch-up.
- Next: [5. Presentation](05-presentation.md) reads the state this chapter produces; [6. Movement](06-movement.md) opens phases 1, 6 and 7.

---
Checked against the P5 + P6 working tree over `63bb4a8f` (2026-12-30) for tick hash order. Checked against the combined P5 + P6 trial at `e7ffe170` (2026-12-21) for offline movement. Checked against the P39 working tree over `aa575e30` (2026-12-12) for the right click through `resolve`; the `wg-d16-defence-index` working tree over `15dd24dd` (2026-12-02) for the defence-scan shortcut example; `0404c2fe` (Play on after a leave, on branch `play-on-after-a-leave`; the docs commit follows) for the counting-seat and leave sentences and the `take` entry of the code list; the offline hash-ring passage against `3d915a80` (tooling night, merged to `main` 2026-11-21); the counter hooks against `6c83492` (no pipeline change); the online-tick passages against `dfea626` (SB4, now merged to `main`); the refused-post, stamp, preview and `take`/`finish_tick` passages against `4bcdf99` (Pump hardening, on branch `pump-hardening`); the rest against `f46993b`. Also checked against `f33c8714` (branch `p2-3b-build-from-the-dock`; the docs commit follows) for the standing preview request on every job, offline and online. Also checked against `9ff59265` (branch `p7-2-team-online`) for the online bot paragraph after the click walk-through (`_command_before` read at `simulation.gd`). Also checked: the worker-mode paragraph (`has_room` before a job or a `take`) against `86d4eb36` (branch `sim-boundary-sb5a`, SB5a; the docs commit follows). Also checked against the P25 blocked-target and reachable-snap changes (branch `p25-bots-fight-back`; the commit follows) for the target sentence in the click walk-through. Files: `game/scripts/simulation/simulation.gd`, `game/scripts/match/match_screen.gd`, `game/scripts/match/orders.gd`, `game/scripts/match/sim_pump.gd`, `game/scripts/match/offline_driver.gd`, `game/scripts/match/online_driver.gd`, `game/scripts/net/lockstep.gd`, `game/scripts/net/seat_sim.gd`, `game/scripts/simulation/combat.gd`, `game/scripts/simulation/locomotion.gd`, `game/scripts/simulation/destination_allocation.gd`, `game/scripts/simulation/grid_navigation.gd`, `game/scripts/simulation/construction.gd`, `game/scripts/simulation/production.gd`, `game/scripts/simulation/containers.gd`, `game/scripts/simulation/horde.gd`, `game/scripts/simulation/salvage.gd`, `game/scripts/simulation/rebuild_holes.gd`, `game/scripts/simulation/skirmish.gd`, `game/scripts/simulation/supply_collection.gd`, `game/scripts/debug/profiler.gd`
