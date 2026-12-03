# P28 Units leave through the door: one page

Package row: [packages](../../packages.md#day-lane) P28. Placed right after P27 by the owner's P27 match (user, 2026-12-03).

## What the player will notice

A trained soldier or a built tank appears at the building's drawn door and then moves to the rally point. Today it appears on the building's back-left corner. When the door cell is taken, the unit appears on the free cell nearest the door, so a crowded door spills to the cells beside it, along the front or around the corner, whichever is nearer. Builders and supply trucks leave from the front of their building.

## Observations that would refute it

- In normal play, units still seem to appear somewhere other than the door.
- The door jams. A stream of units piles up in front of it, or the walk to the rally point visibly snags there, and production waits longer than it does today. (The set of exit cells is the same as today; only the order changes. So waiting longer would mean the change is wrong.)

Data that already exists: the owner saw the problem in the P27 match. The code confirms it. `Production.spawn_unit` (`game/scripts/simulation/production.gd:74`) tries the outline cells in the order `Construction.perimeter` (`construction.gd:22-28`) walks them: rows from the corner at origin − (1, 1), which is the corner opposite the drawn door. No new run is needed to establish the problem.

## How Zero Hour does it

Source: EA `CnC_Generals_Zero_Hour` 0a05454, `GeneralsMD/Code/GameEngine/Source/GameLogic/Object/Update/ProductionExitUpdate/`. Data: retail INI, `factionbuilding.ini`.

- **Where a unit starts:** inside the footprint, at `UnitCreatePoint`. Examples: AmericaBarracks 0,0 (21952); AmericaWarFactory −10,−30 (24967).
- **Exit path:** the unit follows a two-point path, first to `NaturalRallyPoint` just past the footprint edge (AmericaWarFactory 53,−30, 24968), then to the player's rally point (`DefaultProductionExitUpdate.cpp:104-121`).
- **Crowding:** the unit paths through other units. On arrival, allies are moved away (`AIUpdate.cpp:1698-1706`).
- **Blocking:** the Default exit never blocks production (`DefaultProductionExitUpdate.h:87`). Only the China Barracks (`QueueProductionExitUpdate`) spaces exits, 300 ms apart (`factionbuilding.ini:23992`). Red Guard pairs leave one ExitDelay apart.
- **Fork:** `GeneralsGameCode` 0f43d371d has no logic fix in this code path.

## How the other engines do it

Checked 2026-12-03. Nothing on this was found in the 2026-11-25 sweep.

- **Warzone 2100** (eb99ed08d, `src/structure.cpp:2625-2700`) does what this slice proposes. It sorts the one-tile ring by Manhattan distance to a fixed exit point. Ties break deterministically. When the ring is full, nothing spawns.
- **OpenRA** (b70cab2b43) creates the unit inside the door at `SpawnOffset` and records `ExitCell` (`Production.cs:61-75`). The unit waits `ExitDelay` ticks, then walks the rally path (`Mobile.cs:304`); this produces the walk-out look. A blocked exit makes production wait and nudges idle friendly units off it (`Production.cs:134-142`, `Mobile.cs:880-887`).
- **Recoil** (09b138b13b) also nudges: every 7 frames during a build it pushes friendly units away from the exit (`Factory.cpp:126-137`).
- **0 A.D.** (3fe95730f8) starts its search at the outline point nearest the rally point (`CCmpFootprint.cpp:219-248`).
- **Stratagus** and **godot-open-rts** spawn at the nearest free spot without a door.

Wargrid keeps its own model for this slice. Units start on the outline (the footprint is not walkable) and are ordered by the door. The out list covers the parts of Zero Hour's model that are left out.

## First playable slice

1. **Door cell per building (test-first).** Each producing building gets a door cell on its +y face, the face where the doors are drawn (`shapes.gd:120,125,151`):
   - Barracks: column 0.
   - Vehicle factory: column 0.
   - Heavy factory: column 1.
   - Headquarters and supply centre: the front centre.
   - Tunnel Hub: its single front cell.

   The cell is looked up by the row's `slot`, in one table in `production.gd`.
2. **Door-first order (test-first).** `spawn_unit` tries the outline cells nearest the door cell first (squared distance). Ties keep today's outline order. Orders for several units take the door, then its nearest free neighbours. The full-outline wait and `free_exits` stay as they are. `spawns_on_complete` (the first supply truck, Tunnel Hub troopers) goes through the same path.
3. **Drawn and simulated doors stay in step:** a test checks that each drawn door's centre lies over the simulation's door column.
4. **Re-pins** of every trace and golden series whose production spawn moves, with values read from the runs.

**Owner match (ten minutes, offline, Dry Wells):** USA against a China bot. Build a Barracks and a Vehicle Factory and set rally points to the side and behind. A `p28-door` focus card asks two things: whether units came out of the door, and whether the door ever jammed.

## Out

- Starting inside the footprint and driving out (Zero Hour's create point; needs a walkable footprint).
- Never stalling on a full outline (Zero Hour's Default exit).
- Pushing allies away from the door. This is a rider if the match shows jams: OpenRA's nudge of idle friendly units standing on the door cell.
- Picking the exit by the rally point (0 A.D.). It matters only once a building has several doors.
- The China Barracks' 300 ms exit spacing.
- Rotated buildings.
- Aircraft.

## Decided for you

Reversible on the owner's word.

- **Door columns** are read off the drawn shapes. This is not a new look.
- **Headquarters and supply centres have no drawn door;** they use the front centre, so builders and trucks also leave from the front.
- **Supply trucks** still head straight for supply from the cell they appear on.
- **Tie order:** among cells equally far from the door, today's outline order decides, so the result stays deterministic without a new random draw.

## Settled

The unit appears on the doorstep with no slide-out (user, 2026-12-03). A slide-out becomes a rider only if the match says units still pop out of nowhere.
