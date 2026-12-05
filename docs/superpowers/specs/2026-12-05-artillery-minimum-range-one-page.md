# Artillery: minimum range plus one artillery unit per faction: one page

Prepared by the day run of 2026-12-05 for the next package (user, 2026-12-05: one page, failing tests and a blocking War Room silhouette round, no production code); not approved. No package row yet; minimum range belongs to ground batch A1 ([blueprint](../../blueprint.md) §7, ground batch A).

## What the player will notice

Each faction gets one long-range vehicle: usa a missile launcher that hits from 14 cells, china a shell gun and frc a rocket buggy that fire from 12 cells. Today nothing reaches farther than 9 cells (Missile Battery and Rotary Gun Tower, `game/scripts/simulation/definitions/shared.gd`), so these three outrange every unit and defence. They cannot hit what is close: the usa launcher nothing inside 4 cells, the other two nothing inside 2. Ordered to attack an enemy that close, the unit drives back until the enemy is past its minimum range, then fires; an idle one ignores an enemy that close. The launcher sees only 8 of its 14 cells, so it needs another unit to spot for it.

## Observations that would refute it

- In the owner's match, a unit ordered onto a close enemy stands still, drives towards it, or fires from inside its minimum range.
- A unit backing away gets stuck against a building, cliff or map edge and never fires, or swings back and forth for more than a few seconds against an enemy that stands still.
- The three units take a defended base from outside the defences' reach with no answer the defender can reach in time, or they never fire because nothing sees that far.
- Data that already exists: no Wargrid weapon has a minimum range (no `min_range` or similar key in `game/scripts/simulation/`), so no trace or bot-lab row can show the rule; the first evidence is the failing tests and the owner's match. Zero Hour's back-away path and time can be measured with the [parity harness](../../reference/zero-hour-parity-harness.md) if the match questions it; not run.

## How Zero Hour does it

Source: EA `CnC_Generals_Zero_Hour` 0a05454, paths under `GeneralsMD/Code/GameEngine/`. Data: retail INI through `python3 tools/zh_ini.py dump` (`build/zh_ini/inizh.jsonl`, entry:line). Scale: cells = units / 25, ticks = ms × 30 / 1000.

| | Tomahawk (usa) | Inferno Cannon (china) | Rocket Buggy (frc) |
|---|---|---|---|
| Object | `americavehicle.ini:285` | `chinavehicle.ini:1225` | `glavehicle.ini:267` |
| Cost, build time | 1200, 20 s (600 ticks) `:324-325` | 900, 15 s (450) `:1281-1282` | 900, 10 s (300) `:371-372` |
| Built at, prerequisite | War Factory, Strategy Center `:329-330`; card slot 2, `commandset.ini:760` | War Factory, Propaganda Center `:1286-1287`; slot 9, `commandset.ini:1015` | Arms Dealer, Palace `:376-377`; slot 6, `commandset.ini:1121` |
| Health, armour | 180, TruckArmor `:373`, `:341` | 120, TankArmor `:1319`, `:1278` | 120, TruckArmor `:413`, `:368` |
| Speed | 30 (1.2 cells/s), `locomotor.ini:428` | 30 (1.2), `locomotor.ini:900` | 90 (3.6), `locomotor.ini:1584` |
| Vision, shroud clearing | 180 / 200 (7.2 / 8 cells) `:326-327` | 180 / 300 (7.2 / 12) `:1283-1284` | 180 / 300 (7.2 / 12) `:373-374` |
| Idle auto-acquire | No `:391` | No `:1342` | Yes `:427` |
| Weapon | `TomahawkMissileWeapon`, `weapon.ini:2814-2844` | `InfernoCannonGun`, `weapon.ini:3709-3736` | `BuggyRocketWeapon`, `weapon.ini:2082-2109` |
| Damage | 150 r 10 (0.4), secondary 50 r 25 (1.0), `:2815-2818` | 30 r 15 (0.6), `:3710-3711` | 20 per rocket r 0, secondary 5 r 10 (0.4), `:2083-2087` |
| Range, minimum range | 350 / 100 (14 / 4 cells) `:2820`, `:2823` | 300 / 50 (12 / 2) `:3713-3714` | 300 / 50 (12 / 2) `:2088-2089` |
| Cadence | clip 1, reload 7000 ms (210 ticks), pre-attack 250 ms `:2821`, `:2835-2836` | 4000 ms (120 ticks) `:3728` | 6-rocket clip, 200 ms apart, reload 6000 ms (180 ticks) `:2099-2101` |
| Splash hits | self, allies, enemies, neutrals, not similar `:2832` | enemies, neutrals, allies, not similar `:3727` | allies, enemies, neutrals `:2097` |
| Projectile | guided missile, `BALLISTIC_MISSILE`, 200 HP, `weaponobjects.ini:3150-3152`; 200 top, 100 min (8 / 4 cells/s), `locomotor.ini:3224-3226` | arcing shell, no course correction (`FlightPathAdjustDistPerSecond = 0`, `weaponobjects.ini:5040`); 250, min 75 (10 / 3 cells/s) `weapon.ini:3719-3721`; leaves a small fire field (`:5055`) | guided rocket, `SMALL_MISSILE`, `weaponobjects.ini:2922`; 225 top, 120 min (9 / 4.8 cells/s), `locomotor.ini:3159-3161` |

The Paladin's point-defence laser shoots both missile kinds (`americavehicle.ini:1972`); Wargrid's Heavy Tank carries that laser. The Rocket Buggy is a `SALVAGER` and needs line of sight to auto-target (`glavehicle.ini:410`).

**Minimum range.** A weapon fires only while the edge-to-edge 2D distance lies between minimum range and range (`Source/GameLogic/Object/Weapon.cpp:79-85`, `isWithinAttackRange` `:2176-2232`); the minimum is shrunk by a quarter pathfind cell, 2.5 units or 0.1 cell, so a goal does not teeter on its edge (`:478-489`). A human player's idle scan keeps only targets inside that band (`Source/GameLogic/Object/Update/AIUpdate.cpp:4628-4631`, filter `Source/GameLogic/AI/AI.cpp:536-558`, `:651-652`) and only unfogged ones (`AIUpdate.cpp:4635-4641`); its search radius is vision × `GuardOuterModifierHuman` 2.2 (`AIUpdate.cpp:4581`, `AI.cpp:804-828`, `data\ini\default\aidata.ini:19`), 15.8 cells here, so it covers the full range. Units with `AutoAcquireEnemiesWhenIdle = No` skip the idle scan entirely (`AIUpdate.cpp:4509-4515`).

**Backing away.** An attack's approach ends only when the target is inside the band (`Source/GameLogic/AI/AIStates.cpp:2594`); otherwise it asks for an attack path (`:2487`, `AIUpdate.cpp:526`). `Pathfinder::findAttackPath` (`Source/GameLogic/AI/AIPathfind.cpp:10554`) searches cells outward from the unit for the first free cell whose distance to the target is at least minimum range plus a quarter cell and at most range minus a quarter cell, with a clear view, never the unit's own cell (`:10726-10745`, `Weapon::isGoalPosWithinAttackRange` `Weapon.cpp:2265-2312`). On open ground that cell lies straight away from the target; there is no separate reverse move. The approach re-plans when the target moves (`AIStates.cpp:2450-2455`), and a unit already too close never pursues (`canPursue`, `:2382-2384`). Aircraft instead aim at the point halfway between minimum and full range (`Weapon.cpp:2027-2081`).

**Bots.** The retail `Data/Scripts/SkirmishScripts.scb` (sha256 8f93862b…), read through `strings` only: Normal and Hard bots build artillery teams from the third wave on (`USA N 3RD Wave Artillery` next to `AmericaVehicleTomahawk`, `China N 3RD Wave Artillery` next to `ChinaVehicleInfernoCannon`, `GLA N 3RD Wave Artillery` next to `GLAVehicleRocketBuggy`; earlier decoding: two Tomahawks, two Inferno Cannons, two Rocket Buggies in wave 3, [archive research](../../reference/m7-verification-archive-research.md) lines 100-104). A `CT - WATCH Base Def` script per faction "watches the player's enemy to see if they have enough base defenses to merit making the complimentary team an artillery team"; China's and GLA's `CT - Base Def 1` teams name the Inferno Cannon and Rocket Buggy, USA's the Avenger and Paladin. Thresholds and team sizes are not decoded.

## First playable slice

Blocked on the War Room silhouette round for the three units (look is the question), and on the open questions below.

1. **Minimum range (test-first).** A weapon row gains `min_range` in cells, edge to edge like `range`. A unit never fires at a target nearer than `min_range` less 0.1. Idle, guard and attack-move scans skip such targets. An `attack` order on one moves the unit to the nearest reachable cell from which the target is at least `min_range` plus 0.1 away and inside reach, searched outward from the unit as `findAttackPath`; it fires from there and plans again when the target moves. New tests through the [simulation interface](../../reference/sim-interface.md) only, on a test weapon with `min_range` 4 and range 14: ordered onto a tank 2 cells away, the attacker's distance grows and its first `shot` comes at 4 or more; no shot event ever names a target nearer than the minimum; an idle unit ignores an enemy at 1 cell and fires at one at 6; an order on a target beyond range approaches as today; with a building behind it, the unit backs out sideways and fires.
2. **The three units as data**, values from the table at Wargrid scale: definitions in `game/scripts/simulation/definitions/{usa,china,frc}.gd`, weapons in `shared.gd` (missile flag on the usa and frc weapons so the Heavy Tank laser can take them), the producer and gate from question 2, shapes from the silhouette round, glyphs, counter and ability lines, faction guide, card key from question 5, existing sound cues. Not in `Factions.units_for` unless question 4 says so, so no bot pin moves.

**Owner match (ten minutes, offline, Dry Wells):** usa against a China bot; build two launchers, shell its Rotary Gun Tower from outside the tower's 9 cells with a Scout Car spotting, and let a bot tank reach a launcher once. A focus card asks: did the launcher back off and fire, did you need a spotter, and did artillery feel too strong against defences.

## Out

- The Inferno Cannon's fire field and firestorm (`weaponobjects.ini:5055`, `weapon.ini:3732-3735`): Wargrid has no hazard fields yet.
- Upgrades (Black Napalm, Buggy Ammo +25 % `weapon.ini:2106`), veterancy, Tomahawk waypoint firing (`CapableOfFollowingWaypoints`, `weapon.ini:2838`).
- Line of sight for direct fire (blueprint, user 2026-11-09): the Rocket Buggy's `ATTACK_NEEDS_LINE_OF_SIGHT` waits for it.
- The Nuke Cannon and Scud Launcher, and Zero Hour's tech buildings with their own abilities, unless question 2 picks them.

## Decided

- A unit ordered to attack inside its minimum range backs away until the target is past it, then fires (Zero Hour default; user, 2026-11-09, [design answers](../../reference/design-answers-2026-11-08.md#ground-batch-a-systems-user-2026-11-09) line 182).
- Artillery is not direct fire: it needs no clear line to auto-target (user, 2026-11-09, [blueprint](../../blueprint.md) "Line of sight for direct fire").
- New units get Wargrid's own display names, by weight, role or look; Zero Hour's names stay source references (15-12, user, 2026-11-22, [design answers](../../reference/design-answers-2026-11-08.md#fun-first-prep-user-2026-11-21)).
- Artillery stays in ground batch A, not in P15 (user, 2026-11-20, [packages](../../packages.md) P15 row).
- Later artillery, for scope only: Scud Launcher with one warhead, Nuke Cannon without neutron shells (user, 2026-11-29, [blueprint](../../blueprint.md) roster cuts).
- A blocking War Room silhouette round before the first slice, as P15's heavies had (15-13, user, 2026-11-22; for this package user, 2026-12-05).

## Decided for you

Reversible on the owner's word.

- **Band edges:** firing allowed from `min_range` less 0.1 cell, a backing goal chosen at `min_range` plus 0.1, as Zero Hour's quarter-cell margins, so a unit never stops on the edge and flips.
- **No firing cell within 10 cells:** the unit stops and keeps the order, firing once the target enters the band; the same 10-cell reach as P25's blocked-target snap.
- **Projectiles at Zero Hour's values:** the Inferno shell does not bend towards a moving target (a per-weapon flag), unlike Wargrid's other shells.

## Questions for the owner

1. **Names.** Zero Hour: Tomahawk, Inferno Cannon, Rocket Buggy, which 15-12 rules out. Proposed: usa **Cruise Launcher**, china **Howitzer**, frc **Rocket Truck**. Recommendation: these three; "Missile Launcher" would blur with the Missile Battery, and the fire in "Inferno" is out of this package.
2. **Gate buildings.** Zero Hour: built at the War Factory or Arms Dealer, gated by the Strategy Center (2500, 60 s, `factionbuilding.ini:6959-6960`), Propaganda Center (2000, 45 s, `:30581-30582`) or Palace (2500, 45 s, `:16937-16938`). Wargrid has none of these, and only a building can carry a prerequisite: production checks the producing building's (`game/scripts/simulation/simulation.gd:342`). Options: (A) the heavy building trains it (Armor Works, Tank Arsenal, Scrap Yard), data only; (B) the vehicle factory trains it with a new unit prerequisite naming the heavy building, Zero Hour's flow; (C) the three tech buildings themselves, a package each. Recommendation: A, because the heavy buildings were already sized as Zero Hour's Propaganda Center (design answers, heavy gate, user 2026-11-30) and it adds no rule.
3. **Sight against range (spotting).** Zero Hour: no help; the launcher sees 8 of 14 cells, the other two 12 of 12 (range edge to edge, sight from the centre); any unit of the team can spot, since Wargrid's attack orders and idle scans read team sight (`game/scripts/simulation/simulation.gd:1019-1029`, `combat.gd:331-332`). Recommendation: as Zero Hour; spotting is artillery's counterplay, and the Scout Car (12.8) and allies already spot.
4. **Bot use.** Zero Hour: artillery teams from the third wave, plus an artillery team when the enemy has enough base defences. Recommendation: the first slice keeps all three out of `Factions.units_for` (no bot pin moves, no bot back-away to tune); bot use follows as its own step after the match, triggered by enemy defences the bot has seen, using P25's seen-army memory.
5. **Card key.** Zero Hour: each faction's own slot (2, 9, 6). Wargrid: one key per role in every faction (`game/scripts/match/hud_model.gd:70`, user, 2026-11-15); taken today are Q on the heavy building's card and Q, W on the vehicle factory's. Recommendation: role `artillery` on **W** with option A (beside the heavy tank on Q), on **E** with option B.
6. **Idle fire.** Zero Hour: the launcher and the shell gun never pick a target while idle, only on an order or attack-move; the buggy does. Wargrid has no such flag; every unit fires when idle. Recommendation: as Zero Hour, a capability flag on the two; a launcher then does not spend its 7 s reload on a passing soldier, or splash its own side.
7. **Rocket Buggy crates.** Zero Hour: the Rocket Buggy is a salvager with no crate weapon set, so a crate gives it a level or money (`Source/GameLogic/Object/Collide/CrateCollide/SalvageCrateCollide.cpp:75-115`). Recommendation: no crate pickup in this package, a recorded departure until veterancy arrives in ground batch A1.
