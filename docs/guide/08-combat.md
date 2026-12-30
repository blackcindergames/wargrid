# 8. Combat

A battle is hundreds of units that each have to decide, every tick, whom to shoot, whether to chase and when the weapon is ready, and every machine in an online match must reach the same answer. Wargrid keeps that affordable and deterministic with three habits: units look for targets on a staggered timer, not every tick; every shot of a tick is computed before any damage is applied; and a unit that moved this tick does not fire. Combat is two static functions on either side of movement, plus three small rules systems (rate bonuses, containers, defences) that hang off the same tick.

## Combat sits on both sides of movement

[Chapter 4](04-the-tick.md) shows where combat sits in the tick. This is the part that matters here:

```mermaid
flowchart TD
    A["Orders (phase 1)<br/>set mode and target"] --> B
    B["Combat.plan (phase 2)<br/>target, chase or hold"] --> C
    C["Movement (phase 7)"] --> D
    D["Containers.step,<br/>Horde.step"] --> E
    E["Combat.fire (phase 8)<br/>collect, then apply"] --> F
    F["Combat.fire_defences"]
    classDef sim fill:#2f5d8a,stroke:#7fb3e6,color:#ffffff
    class A,B,C,D,E,F sim
    linkStyle default stroke:#9aa4b2,stroke-width:2px
```

`plan` decides, before anything moves, who is chasing what. After movement, passengers follow their container and horde levels are updated. `fire` then shoots, so range is tested on final positions, and `fire_defences` lets buildings with a weapon do the same. The state is one `combat` dictionary per armed unit, built by `initial_combat`, which holds:

- the **mode** (chapter 4 calls it the intent): guard, move, attack-move, attack or retaliate;
- the current target id, the tick the weapon is next ready and the rounds left in the clip;
- timers for the next scan and for retaliation and, for kinds that need them, a weapon tier, ramp counters or a horde level.

An unarmed kind has no `combat` dictionary. `step` builds the sorted list of armed ids once per tick and hands it to the three combat-related calls.

## One tank shoots another, tick by tick

Take two Battle Tanks. Player 1's tank A stands idle in `guard` mode and belongs to a human seat. Player 2's tank B is driving to a spot well inside A's reach, so its mode is `move` until it arrives: while it drives it ignores A, and `fire` skips it because it has no target. Let T be the first tick on which A's scan runs after B's edge is within weapon reach; B is still driving on tick T.

**Before T.** B's movement brings it within reach. A has not noticed, because A scans on a timer.

1. Each time A's scan finds nothing, it schedules the next scan for the next tick where tick plus unit id divides by 8. So B can be inside reach for up to seven ticks before A looks. The period is `REPATH_TICKS`; the ledger notes it matches the retail idle-scan check.  
   `Combat.plan → _nearest; combat.repath_tick`

**Tick T, phase 2: acquire.**

2. A's scan runs. A's owner is human and A is not re-targeting, so the search radius is the weapon reach, tested edge to edge. For the tank's cannon that is a centre distance of about 7.3 cells: range 6.0 minus a 0.1 slack, plus the two radii of about 0.72 (arithmetic from the definitions). The search reads only the buckets of an 8-cell grid that cover the window, and picks the nearest hostile, the lowest id on a tie.  
   `Combat.plan → _grid → _nearest`
3. B is in reach, so there is nothing to do: no chase, no path request. A's `target_id` is now B.  
   `Combat.plan → _reaches, _engage`

**Tick T, phase 7.** A is idle, so nothing moves it and it does not appear in the `moved` list.

**Tick T, phase 8: fire.**

4. `fire` visits A. A did not move, it has a target, its weapon is ready, and the target is a valid one (hostile, ground, not inside a container) and in reach. So A shoots on the same tick it saw B: there is no aim or wind-up time (see "Turrets" below).  
   `Combat.fire → valid_target, _in_range`
5. The cannon has a `speed`, so it does not hit at once: `fire` launches a shell, a projectile row in the simulation state (id, owner, weapon, launcher, target, position, end point and ticks left) aimed at B's centre. A `shot` event records the launch; its `damage` is what the shell will do on arrival, the weapon's damage times the target's armour percent for that damage type: 60,000 milli-HP of armour-piercing damage, which a tank takes at 100 percent, so 60 of its 480 HP.  
   `Combat.fire → _launch → Projectiles.flight, Projectiles.add; CombatDefinitions.armor_percent`
6. The shell flies `ceil(length / (16 / 30)) + 1` ticks, a count fixed at launch: 9 ticks across 4 cells, about 15 at the full 7.3-cell reach (arithmetic from `Projectiles.flight`). While it flies, its end point bends toward B's centre by at most 4 cells a second, so a moving B is still hit. Projectiles move at the start of `fire`, before the shooters, so a shell never moves on its launch tick.  
   `Projectiles.advance → _fly_shell, _bend`
7. The reload sets the next fire tick to T + 60: the cannon has no clip, only a 60-tick delay.  
   `Combat._reload → bonus_delay`
8. After all units have been visited, the pending damage is applied. Nothing has landed on tick T, so B is still at 480 HP. The `shot` event stays readable through `combat_events` until the next `step` clears it.  
   `Combat.fire: hit.hp = maxi(0, hit.hp - damage[id])`

**After the tick.** The match screen hands the events and the new state to presentation. This is the only place a turret turns, and nothing in the simulation waits for it.

9. The visual director adds a muzzle flash at A for the `shot` event. The hit flash and the hit sound wait for the `impact` event. It also steps A's drawn turret toward B by at most 0.15 rad per refresh that brings a new tick, so a half turn takes at least 21 ticks, about a third of the reload (arithmetic from `TURRET_RATE`). The shell has already been launched by then.  
   `match_screen._drain_notes → _collect_note → VisualDirector.collect_step → _add_shot, _add_impact; WorldView → VisualDirector.update → _aim`

**Ticks T+1 to T+59.** `plan` keeps A's target: it is still valid and still in reach, so there is no rescan. `fire` skips A because the tick is before the weapon is ready again. The first shell lands inside this window (at T + 9 across 4 cells).

**The landing.** At the start of `fire` on the landing tick, `Projectiles.advance` hands back every shell whose ticks ran out, and `_burst` finds the victims within the shell's blast radius of its end point: the cannon's 0.2 cells, so normally only B, but a friendly unit standing there would be hit too. Each victim's damage goes into the same pending table that the tick's instant shots use, and an `impact` event records the point, the victims and whether the target was among them. The hit flash, the hit sound, the base alert, the retaliation and the kill credit follow that `impact` event, not the launch.  
`Combat._land_projectiles → Projectiles.advance; Combat._burst → splash_victims`

**Ticks T+60, T+120, ... T+420.** A fires again every 60 ticks, and each shell lands its flight later. Had B only driven past, it would be through A's reach in at most 367 ticks, with at most seven hits and 60 HP or more left (arithmetic: a 14.7-cell chord at 0.04 cells a tick). Here B's move ends inside the reach. On arrival `plan` flips B to guard, B scans, finds A and fires back on its own 60-tick cycle. B's first shot comes after T, because B was still moving on tick T. So A's eighth shell, fired at T + 420, lands at T + 429 across 4 cells (`test_mutual_lethal_fire` pins tick 429 for two Battle Tanks that far apart); B has fired at most seven by then, and its eighth is fired at T + 421 at the earliest. At T + 429 B drops to 0 and A keeps at least 60 HP.

10. On that landing tick `fire` sees that B's pending damage reaches its HP, finds the killing shot (the shell's launcher is the shooter) and passes it to the salvage rule. It then counts B as lost for its owner, records a death event and removes B. The count comes first because the object is still in its table; `remove_object` itself never counts, since cancels and hole cleanup use it too.  
    `Combat.fire → _killers; Salvage.on_death; Simulation._count_death; Simulation.remove_object`
11. Removal clears the target of every unit that aimed at B and makes it scan again on its next `plan`, so A looks for a new target on tick T + 430.  
    `Simulation.remove_object → Combat.object_removed`

If B and A had spotted each other on the same tick, both would have lost 60 HP per landed shell and both died on the eighth landing, in the same `fire` call (`test_mutual_lethal_fire`: two `impact` events, then two `death` events in id order). Damage is applied after every shot and landing is collected, so id order gives no first-shot advantage.

If B had been out of reach at step 3, A would not have chased: a human-owned guard only ever sees what is already in reach. A chase starts in other cases: an explicit attack order, a retaliating unit, a bot-owned unit (its scan is wider, below), and a human unit that lost its target while attack-moving. The chaser picks a free cell inside its weapon's reach of the target and queues a path request, and phases 6 and 7 move it there. The path-queue cap from chapter 4 applies. Once the target is in reach, `plan` halts the chase.  
`Combat._engage → _approach → _firing_cell`

## Who decides what, per mode

`plan` visits every armed unit in id order. The branch it takes depends on the unit:

```mermaid
flowchart TD
    U["Combat.plan<br/>one armed unit"] --> P{"inside a container?"}
    P -- "yes" --> PP["passenger: shoot only<br/>what is in reach"]
    P -- "no" --> A{"mode attack?"}
    A -- "yes" --> AT["chase the<br/>ordered target"]
    A -- "no" --> R{"mode retaliate?"}
    R -- "yes" --> RT["fight back,<br/>then go home"]
    R -- "no" --> GD["guard, attack_move:<br/>keep or find a target,<br/>chase if out of reach"]
    classDef sim fill:#2f5d8a,stroke:#7fb3e6,color:#ffffff
    class U,P,PP,A,AT,R,RT,GD sim
    linkStyle default stroke:#9aa4b2,stroke-width:2px
```

`Combat.plan → _plan_passenger, _pursue, _plan_retaliate, _engage`

A unit on a plain move order takes no part: it neither looks for targets nor shoots until it stops, and then `plan` flips it back to guard (unless it is walking to a container). `attack` is the only fighting mode that never scans. It follows the ordered target until the target is gone, then drops back to guard. The rest of this section covers the other three.

**Guard and attack-move** run the same loop: keep the target or rescan, then stand or chase. Planning checks range once for each retained or newly acquired target. `_engage` uses that result. A moving attack-mover with no target or chase can skip planning until its next scan unless a retarget is due. Firing checks range again after movement.

- *Keep or drop.* A target is kept while it is hostile. A human-owned unit that stands also drops a target that left its weapon reach.
- *Rescan*, at most once per cadence tick. A human-owned unit scans its weapon reach only, so an idle human guard never chases. A bot-owned unit scans its vision times a guard modifier, which is wider. A human unit that lost its target while attack-moving gets one wide scan too. "Bot-owned" means the player's `controller` is `ai` (README appendix); since P7 part 1 bot seats are created `"human"` and play by these human rules, so `ai` survives only in replays of older records (chapter 9). Both modifiers are constants named after the retail guard settings.
- *Chase.* With a target out of reach, the unit drives to a firing cell. An attack-moving unit first stores its original destination. When the chase's own route comes back `blocked` (the target sits behind a wall the unit cannot cross), the unit drops the target and scans again only after `UNREACHABLE_BACKOFF_TICKS` (60). That drop needs a chase of the unit's own (P29): a unit whose last plain move ended `blocked`, say a tank boxed in by buildings, keeps that status, and before P29 the drop fired for it too, so it ignored an enemy standing 1.5 cells away. Now it shoots what walks into reach, while a bot unit or an attack-moving unit behind a wall still lets go of a target it cannot reach. The same stale-status pattern is still in `_plan_retaliate` ([F86](../STATUS.md#findings-list)).
- *Resume.* When the target dies or comes into reach, the unit halts and gets that destination back. It is routed again without a new destination allocation (the second fix under "Trade-offs and limits").

`Combat.plan → _engage, _halt, _end_chase; Simulation._chases`

**Retaliate.** After a volley, each shot is checked: if the victim's owner is not `ai`-controlled and the attacker is within 8 cells of the victim, that owner's idle guards near the victim switch to `retaliate`; a salvager on a fetch trip counts as idle, moving or not, so one that is shot from beyond its own reach drops the trip and answers. They remember where they stood as `goal` and take the attacker as target for up to 300 ticks. Leashes on the distance from home and from home to the attacker send them back. `ai`-controlled units skip this rule; their reach comes from the larger scan above.  
`Combat.fire → _retaliate_trigger → _join_retaliation; _plan_retaliate → _go_home`  
When a unit is removed, `object_removed` sends every retaliator that was chasing it home in one batch: it opens one reservation map of ground positions and destinations (`Simulation._begin_reservations`), each `_go_home` reads it instead of rescanning all entities, and it closes after the loop.  
`Combat.object_removed → _begin_reservations → _go_home → _assign_move → Allocation.assign_excluding`

**Passengers.** A unit inside a container never chases. It loses its target if the container forbids shooting, and otherwise keeps a hostile target in reach or rescans on the same cadence with the weapon reach as radius.  
`Combat._plan_passenger`

## Reach, reload and the damage rules

**Range is edge to edge.** The gap is the distance between the two centres minus both radii; a building uses its footprint centre and half the footprint diagonal as radius. A shot is possible when the gap is at most the weapon range minus `RANGE_SLACK`, so units fire a little inside their stated range. The measured values are in the [M6 verification](../reference/m6-verification.md).  
`Combat.edge_gap, _reach, _in_range`

**Reload is a cooldown in ticks.** With no clip, the next shot comes one delay after the last. With a clip, each shot uses a round and the next comes after the short delay; when the clip empties it refills and the long reload runs from the last shot. The rifle's clip of three with delays 4, 4 and 22 gives a 30-tick cycle (`test_rifle_cycle_30`, [M6 verification](../reference/m6-verification.md)).  
`Combat._reload`

**Weapon data is shared.** One table holds every weapon and one the armour matrix, both in `definitions/shared.gd`; a unit definition only names them (chapter 3). A kind with `weapon_tiers` fires the weapon of its current tier, which the salvage rule raises (chapter 7). Health and damage are integers in thousandths of an HP, so a rifle shot at a tank is 1.25 HP, not 1 ([M4 combat reference](../reference/m4-combat.md)).  
`Combat.weapon_of; CombatDefinitions.armor_percent`

**Shells and missiles fly; the damage lands when they arrive.** A weapon with a `speed` (cannon shells, the rocket rows, the Missile Battery) launches a projectile that is simulation state: an id, owner, weapon, launcher, target, position, end point and ticks left, all in the snapshot and the state hash. The launch is a `shot` event; the arrival is a separate `impact` event with the burst point, the victims and whether the target was among them. A shell flies a straight line for a fixed tick count and its end point bends after a moving target; a missile accelerates, homes on the target's centre each tick and bursts where it is when its fuel runs out. A target that died or boarded a transport leaves the end point where it was. Projectiles move in id order inside `Combat.fire`, and the impacts join the tick's collect-then-apply damage; retaliation, base alerts, kill credit and the salvage drop wait for the impact. The weapons without a `speed` (the rifle of the Rifleman and the Insurgent, the Militia gun, the two rotary guns, the Scout Car and Armed Pickup guns, the Tunnel Hub gun and the Sapper's charge) stay instant: the damage lands the same tick, and there is no line-of-sight test in `combat.gd`. Splash adds to the same pending table: a burst's victims are found at the impact, an instant splash (the Sapper's) around the shooter. It reaches every ground object near the impact whose side the weapon affects, and for cannons that includes the shooter's own side. The victims come from a cell index of live positions, built once per fire pass at the first impact or Sapper shot (`fire_defences` builds its own for its target scan, because deaths in `fire` can release passengers and open rebuild holes before it runs); the victim test itself is the plain distance check, and victims are sorted by id. Against infantry the impact point is moved by a random scatter drawn from the simulation's own generator, and a wider blast applies.  
`Combat.fire → _launch, _land_projectiles → Projectiles.advance; _burst, _detonate → _splash_index, splash_victims`

**Point defence shoots a missile down in flight.** A kind with a `point_defence` row (today the USA Heavy Tank) keeps three values in its `combat` dictionary: `laser_ready_tick`, `laser_scan_tick` and `laser_target` (a projectile id). Every tick, before any projectile moves or lands, `PointDefence.step` walks the lasers in id order (the simulation keeps their ids in `_laser_ids`, appended on spawn in rising id order and erased on removal, so the per-tick cost is one walk over the lasers alone, F92); a laser inside a container does nothing. A laser scans when `laser_scan_tick` has come (every 15 ticks, and 2 ticks after it lost its target, Zero Hour's random 0-3 frames made fixed so it draws no random number): it picks the nearest hostile missile within 4.8 cells, the lowest projectile id on a tie, with no velocity prediction. It keeps that one until the next scan and fires when it is within 2.5 cells, centre to centre, and the 30-tick reload is over. A missile that is gone or has flown out of scan range is a lost target. Zero Hour drops a target only when it leaves the fire range after being inside it, and otherwise waits for the periodic scan; Wargrid rescans 2 ticks after the drop (15 squad scenarios showed no user-visible difference). Only projectiles with a `speed` (the missile rows, `missile: true`) are ever picked, so shells are never shot, nor are allied missiles. A shot-down missile is removed from the flying list: no impact, no damage, no retaliation, no kill credit, no salvage. The `intercept` event names the laser (`defender_id`), the launcher (`attacker_id`), the missile's target (`target_id`), the missile (`projectile_id`) and the point it was shot at (`at`). Several lasers each shoot one missile a tick, the lowest laser id first. The pass runs at the start of `Combat.fire`, so a laser sees the missiles where the last tick left them: a missile that would burst this tick is shot instead, a missile launched this tick is first seen next tick, and a laser that dies in this tick's damage has already fired. Zero Hour's secondary infantry zap is left out. A viewer who sees the missile but not the laser sees it vanish, as Zero Hour shows a missile shot down; the beam and its sound need the laser in view.  
`PointDefence.step → _work, _nearest, _shoot; Combat.fire; VisualDirector._add_beam; SoundDirector._intercept`

**A one-shot weapon kills its carrier.** The FRC Sapper's `sapper_charge` has `suicide: true`. When it fires, `fire` hits the target as usual, then every victim within 0.72 of the Sapper's own position (not the target's, and with no infantry scatter), then the Sapper itself, all as shots of the Sapper in the same volley, so the Sapper dies with its victims and is credited with their kills. A Sapper whose target already takes lethal damage earlier in the same volley holds its charge, as Zero Hour deals instant damage at once. Its `affects` carry `not_similar`: `splash_victims` then skips victims of the attacker's own kind that are not hostile, so an allied Sapper in the ring survives and a pack does not set itself off, while an enemy Sapper still dies (Zero Hour's `NOT_SIMILAR`). Zero Hour's Terrorist kills itself with a 1-unit weapon and blasts with a death weapon; Wargrid folds both into one shot. Its range is 0.5 instead of Zero Hour's 0.04, because attackers approach to cell centres and a Ranger's edge sits 0.32 from the next one. Only its own attack sets it off: dying to fire does not, unlike Zero Hour's death weapon on explosion deaths. The faction guide leaves it out of counter verdicts, which compare sustained fire.  
`Combat.fire → _detonate, splash_victims; FactionGuideModel.one_shot`

**One volley, then removal.** `fire` first goes over all units in id order and appends their shots. Only then does it find the dead (pending damage at least equal to HP), credit each kill to the first shot that reaches the HP, apply the damage, trigger retaliation and remove the dead in id order. That order is why trades are fair and why a removal cannot disturb the loop.

**Defences use the same weapons.** `fire_defences` runs after `fire`, over completed buildings that have a weapon, in id order. A defence without a valid target scans the fire pass's live object index around itself (`_splash_index`) with the exact gap test, so the pick equals a scan of every object, at most once per `DEFENCE_SCAN_TICKS` (8) ticks. It keeps its target while that stays valid and in reach, and accepts a `defence_attack` command from its owner. A powered defence does not fire while its owner's power balance is negative. A defence destroyed by units this tick never fires, because `fire` removed it first.  
`Combat.fire_defences → _defence_pick, _is_dark`

## Rate bonuses: the rotary-gun ramp and the horde

Two mechanisms change a unit's fire rate. Both work by scaling the delay between shots in one function, `bonus_delay`.

**Ramp.** A rotary weapon (the Rotary Gun Tank and the Rotary Gun Tower) counts consecutive shots at one target and speeds up in two steps. The counters live in the unit's `combat` dictionary.  
`Combat._ramp_after_shot`

**The horde.** China's Militia and Anti-Tank Trooper (matching on class) and its Medium Tank (matching on exact kind) carry a `horde` rule: a count, a radius and the match.

- `Horde.step` runs in phase 7, after movement, and re-checks each member on its own timer: every 30 ticks for infantry, 31 for the rest. The first check is a random 1 to 30 or 31 ticks after spawn, drawn from the simulation's generator, so the checks do not all land on one tick.
- A check counts allied units of the right match within the rule radius, edge to edge, using a coarse grid built once on a tick where some member is due. Count minus one of them gives level 2.
- A unit with fewer neighbours, but touching a level-2 neighbour, gets level 1.
- Both levels give the same bonus: the delay is multiplied by 100/150 (`HORDE_RATE_PERCENT`) and floored, so a 30-tick delay becomes 20.
- When a unit enters or leaves the horde, a pending delay restarts from the current tick at the new rate. That mirrors Zero Hour ([M7 factions](../reference/m7-factions.md), horde and rate-of-fire entries, with source citations).

The presentation draws a ring under horde members from a flag in the view rows (chapter 5).  
`Horde.step → _level → _set_level → Combat.restart_wait`

Were a kind to have both a ramp and a horde, only the horde would count; a `shortcut:` comment on `bonus_delay` says so. No kind in the definitions has both.

## Containers: units inside units

A **container** is a unit or building with a `contains` rule in its definition (the code calls the host the carrier). Three kinds have one: the USA Scout Car and the FRC Armed Pickup (5 infantry slots each), and the FRC Tunnel Hub, a building whose 10 slots are shared across all of that player's hubs. The rule says who may enter, how many, whether passengers shoot and what a destroyed carrier does to them.

1. An `enter` command is validated against owner, class and free slots (minus promises from other walkers). Each walker then gets a destination at the host (a vehicle) or on a cell beside it (a hub), an `enter` order and a path request.  
   `Simulation._validate → Containers.enter_error; _apply_orders → Containers.head_for`
2. Each tick, right after the advance loop, every carrier's position is copied to its passengers, and each walker checks its gap to the host. Within half a cell the unit boards.  
   `Containers.step → _walk → _board`
3. Boarding sets `container_id` on the unit, status `contained` and speed 0, and inserts its id into the sorted passenger list (the player's shared tunnel list for hubs).  
   `Containers._board`
4. From then on the unit is out of play. A command that names only passengers is rejected ("Unit is inside a transport"), a passenger builder cannot place or resume a building, also when the order was queued before boarding, and in a group command the passengers are skipped. Nothing can target them, the scan grid and splash skip them, and the horde ignores them. The view draws no body, shadow, health bar or selection for them, and the selection drops them (a builder that boards with a placement open closes it without the "Builder lost" line); only their shots and their death fade still show.  
   `Simulation._commandable; Combat.valid_target`
5. A passenger may fire if the rule allows it. Its position is the carrier's, the moved list leaves out contained units, and so `fire` treats a passenger as a unit that stood still. Scout Car passengers therefore fire while the car drives. When one shoots, retaliation targets its carrier.  
   `Combat._plan_passenger; Combat.fire`
6. `unload` puts each passenger, in id order, on the nearest free walkable cell within four cells of the host and sets it to guard.  
   `Containers.unload → _exit_all → _free_cell`

When a carrier dies, each passenger first takes the rule's share of its max HP as damage (all of it for the Scout Car, which kills them; 10 percent for the pickup), and the survivors are placed around the wreck. When a player's last Tunnel Hub dies, every occupant dies with it; when another hub survives, the occupants move into it. Every one of these deaths, the carrier and the passengers the release damage kills or the bury removes, counts once in the owner's units lost (`match_stats()`, the result panel's table; a completed building counts in buildings lost, an unfinished site and a rebuild hole do not). Inside the network, occupants heal every tick.  
`Containers.object_removed → _release; building_removed → _relocate, _bury; Containers._heal`

## Turrets: drawn, not simulated

The simulation has no turret. Combat never reads a unit's facing (`combat.gd` has no use of `heading`), and hull turning runs only for moving units. A tank that stops fires on the same tick if its weapon is ready. The turret you see turning belongs to `VisualDirector._aim`, which follows the target in the view rows at a fixed `TURRET_RATE`.

That is a stand-in. The [design answers](../reference/design-answers-2026-11-08.md#turret-aiming-user-2026-11-10-impact-note) decide that a tank's turret must point at its target before it fires, at a rate per kind, as part of a planned ground-combat milestone (ground batch A). It is **decided, not built**. The [impact note](../reference/turret-aiming.md) lists what it would change:

- one more condition in `Combat.fire` and `fire_defences`;
- a turret vector in the `combat` dictionary, which the snapshot and the state hash would pick up;
- a re-pin of every trace that depends on first-shot timing;
- turreted units firing while they drive once the turret is aligned, decided with the same answers; units without a turret still stop to fire.

## Trade-offs and limits

**Why plan before and fire after.** Checking range after movement keeps an engaged unit from shooting a target that already left, and "moved units do not fire" keeps the rules simple. The price is no firing on the move today. That changes with the turret rule: turreted units will fire while driving (decided, not built; same design answers, from a reading of the Zero Hour source).

**Target search moved to a staggered grid.** The first combat spike rescanned every enemy per unit per tick and measured 12.5 to 15.3 ms p95 for 150 against 150 ([performance ledger](../reference/performance.md), "Known M4 combat cost risks"). Two fixes followed: rescans every few ticks, staggered by id, and halted attack-move units resuming without a new allocation. A grid of 8-cell buckets came next. Allies share a set of buckets, so a scan can skip its own team and search each opposing team once. Each owner without a team has separate buckets. A candidate farther than the best visible target still counts as work but needs no visibility check.

A profile of 2026-11-11 on the Mac mini ([data layout decision](../reference/data-layout-decision.md), section 2; measured with the profile tool) gives `step.combat_plan` as 0.370 ms mean on the 210-unit 3v3, 0.403 on the team match and 0.796 on hordes300, which is 53, 38 and 40 percent of `step`. Building the grid is about 9 percent of `step`; the nearest-target search is 1 to 7 percent. `step.combat_fire` is 0.173, 0.130 and 0.136 ms. Whether that fits the target device is the question of chapter 12. The M4.1 stress layouts `open` and `dense` report the [current simulation budget](../reference/performance.md#budgets) separately from their pinned drift alarms.

**Big splash fights used to hitch; they no longer do.** Fights are bursty. The ledger records a peak of 11.2 to 11.4 ms at tick 420 in the `contact` layout, 10.2 ms of it in `step.combat_fire`, because that layout fires synchronised volleys every 60 ticks (report-only). Most of that was splash victims: with the cell index the headless benchmark's contact worst tick is 3.6 ms and `combat_fire` is 2.7 ms at its worst in the profile ([performance ledger](../reference/performance-archive.md#history)). The verification file puts the time in damage and death handling over all armed units, and the 2026-11-05 spike found allocation calls from retaliation inside the same zone ([perf spike verification](../reference/perf-spike-verification.md), [performance spike](../reference/performance-spike.md)). The hordes300 spike was measured: at tick 776 one death sent 20 retaliators home, and each of the 20 `_assign_move` calls scanned every entity for taken cells. They now share one reservation map, so the worst `combat_fire` is about 1.5 ms instead of 5.6 ([hordes300 note](../reference/hordes300-combat-fire.md), [verification](../reference/flatter-worst-ticks-verification.md)).

**Documented shortcuts.** Two `shortcut:` comments in `combat.gd` mark known limits: retaliation joiners are found by scanning idle guards per shot; and horde beats ramp. The first names the ledger result that would trigger a fix. The [M4 scenario envelope](../reference/m4-scenario-envelope.md) measured 6.0 to 6.3 ms per allocation call on a 64x64 map before the allocation was rewritten to expand rings; that cost is why a resuming unit skips allocation.

**The `ai` controller scans differently.** Its idle units wake up and chase from further away than a human's react; today only replays of older records use it, since bot seats play by human rules (chapter 9). The constants cite the retail guard settings, but the rule is not symmetric, so keep it in mind when reading bot results (chapter 9).

**The horde check has no profile zone of its own.** It runs inside `step.advance`, next to movement and containers, which is 48 percent of `step` on hordes300 (0.951 ms; same table). Its grid is built only on ticks where a member is due.

**Zero Hour comparison.** The retail game also rescans on a cadence and gives the horde a fire-rate bonus; Wargrid takes those shapes and writes its own code. The M4 reference lists the departures it chose at the time (no projectiles, no line of sight, simultaneous damage; shells and missiles fly since P27); it is dated 2026-11-03 and predates splash and friendly fire, so read the code for those ([M4 combat reference](../reference/m4-combat.md)).

## Where in the code

- `game/scripts/simulation/combat.gd` — `plan` (per-unit decision), `_engage`, `_approach`, `_firing_cell`, `_nearest` with `_build_grid`, `fire`, `fire_defences`, `_launch`, `_overridden`, `_land_projectiles`, `_burst`, `_hit`, `_detonate`, `weapon_of`, `weapon_name_of`, `_splash_index`, `splash_victims`, `_reload`, `_ramp_after_shot`, `bonus_delay`, `restart_wait`, `object_removed`, `_retaliate_trigger`; constants `REPATH_TICKS`, `RANGE_SLACK`, `DEFENCE_SCAN_TICKS`, `RETALIATION_TICKS`, `GRID_CELL`.
- `game/scripts/simulation/projectiles.gd` — `add`, `advance`, `flight`, `_fly_shell`, `_fly_missile`, `_bend`, `_home`, `snapshot`, `view_rows`.
- `game/scripts/simulation/point_defence.gd` — `step`, `_work`, `_nearest`, `_index_of`, `_shoot`.
- `game/scripts/simulation/combat_definitions.gd` — `profile`, `weapon`, `radius`, `vision`, `armor_percent`, `initial_combat`.
- `game/scripts/simulation/definitions/shared.gd` — `WEAPONS`, `ARMOR`, `HORDE_RATE_PERCENT`.
- `game/scripts/simulation/horde.gd` — `step`, `rate`, `first_check`, `_level`, `_set_level`.
- `game/scripts/simulation/containers.gd` — `enter_error`, `head_for`, `step`, `_board`, `unload`, `object_removed`, `building_removed`.
- `game/scripts/simulation/simulation.gd` — `step` (phases 2, 7 and 8), `_set_intent`, `_stop_unit`, `remove_object`, `combat_events`, `_laser_ids` (kept by `spawn` and `remove_object`).
- `game/scripts/presentation/visual_director.gd` — `collect_step`, `update`, `_aim` and `TURRET_RATE`: turret and flash effects, drawn from the shot events.
- Tests: `game/tests/test_combat.gd`, `test_combat_navigation.gd` (the P29 cases: a boxed-in tank shoots, the same-tick orders, removals, a walled-in bot and attack-move that let go), `test_defences.gd`, `test_ramp.gd`, `test_point_defence.gd`, `test_projectiles.gd`, `test_horde.gd`, `test_containers.gd`, `test_tunnels.gd`.

## Further reading

- [M4 combat reference](../reference/m4-combat.md) — provenance of the first weapon and armour numbers. It predates splash and friendly fire; the code is newer.
- [Turret aiming](../reference/turret-aiming.md) — what the decided-but-unbuilt turret rule would change, with questions still open.
- [M7 factions](../reference/m7-factions.md) — horde, ramp-up and container rules and their source citations.
- [M4 scenario envelope](../reference/m4-scenario-envelope.md) — army sizes and path costs measured before combat existed.
- [Performance ledger](../reference/performance.md) and [data layout decision](../reference/data-layout-decision.md) — combat cost rows.
- Next: [9. AI](09-ai.md) issues the commands that drive the bot armies; [5. Presentation](05-presentation.md) draws the shots and the turret.

---
Checked against the P5 + P6 working tree over `8231cd78` (2026-12-30) for team buckets in `combat.gd`. Checked against the P5 + P6 working tree over `63bb4a8f` (2026-12-30) for range checks in `plan`. Checked against F81 over `af6df993` (2026-12-20) for combat stress reporting. Checked against branch `f92-laser-lookup` at `ebfe1c01` (2026-12-08) for the kept laser ids; the integration branch `day-2026-12-05` at `c36dd184` (2026-12-05) for P29's chase condition in `Combat.plan`, `UNREACHABLE_BACKOFF_TICKS` and the P29 tests; the P27 hardening working tree over `1f8fc993` (branch `p27-flying-shots`, 2026-12-03) for the walk-through's flight and impact steps, the instant-weapon list and the code list, and over `c89c0564` (same day) for the laser id list; the P27 T4 working tree over `b432503d` (2026-12-03) for flying shells and missiles and the laser's drop rule; the P27 T3 working tree over `60d19710` (2026-12-03) for point defence in flight; the `wg-d16-defence-index` working tree over `15dd24dd` (2026-12-02) for the defence scan; the P15 gate fix round working tree over `753a0dba` (2026-12-01) for point defence keyed on the missile flag; the P15 slice 4 working tree over `6ad1e38c` (2026-12-01) for the one-shot weapon; the P15 fix round working tree over `3298372c` (2026-12-01) for the retaliation joiners passage; the P15 laser-look working tree over `51a119bc` (2026-11-30) for point defence; `dccd7b44` (branch `p22-fog-of-war`, 2026-11-30) for the shot event's `impact` field; `b88dc0f`, the `ai`-controller passages against `5d7a394f`, the visual-director hand-off chain against `f46993b`, the death-counting passages against `6c83492`; passenger builds against `949706f`; the contained-view sentence against the F51 working tree over `057678a6`. Files: `game/scripts/simulation/combat.gd`, `game/scripts/simulation/combat_definitions.gd`, `game/scripts/simulation/containers.gd`, `game/scripts/simulation/horde.gd`, `game/scripts/simulation/projectiles.gd`, `game/scripts/simulation/point_defence.gd`, `game/scripts/simulation/simulation.gd`, `game/scripts/simulation/definitions/shared.gd`, `game/scripts/simulation/definitions/usa.gd`, `game/scripts/simulation/definitions/china.gd`, `game/scripts/simulation/definitions/frc.gd`, `game/scripts/presentation/visual_director.gd`, `game/scripts/match/match_screen.gd`
