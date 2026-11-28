# Zero Hour unit mechanics: preparation

Groundwork for the packages that add Zero Hour's unit abilities, upgrades, add-ons and battlefield effects. Examples are drones, Overlord add-ons, salvage on every FRC vehicle, point-defence lasers, fire walls and toxin fields. Like the [generals preparation](zh-generals-prep.md), it makes no design decision. It maps what exists today, what Zero Hour does and which shared systems the mechanics need. It also proposes an order and lists the documents and tools to prepare first. Proposals are marked *proposed*; nothing here is approved.

Inputs:
- the owner's mechanics catalogue `zero-hour-unit-mechanics.md` (private);
- the [blueprint](../blueprint.md) sections Ground batch A and Ground batch B;
- the [batch classification](m7-factions.md#batch-classification-config-2026-11-07);
- the [batch A system answers](design-answers-2026-11-08.md#ground-batch-a-systems-user-2026-11-09);
- the local INI dump (`build/zh_ini/inizh.jsonl`, from `python3 tools/zh_ini.py dump`);
- the Zero Hour source in the fork `~/projects/GeneralsGameCode`, read at `afc2a103f` and re-checked at `967a361d7` on 2026-11-28 (the original is `~/projects/CnC_Generals_Zero_Hour` at `0a05454`). Paths are under `GeneralsMD/Code/GameEngine/` unless they start with `Core/`.

## Summary

- **Most of the scope is already placed.** Ground batch A holds upgrades, add-ons, drones, point defence, hazard fields, veterancy, travelling shots, second life and the three salvage tiers. It runs as A1 systems, then one gate per faction: A2 USA, A3 China, A4 FRC. Ground batch B holds stealth, capture, hijack and the Scout Drone. Aircraft and superweapons come later. A light general's powers package follows batch A ([promotion answers](design-answers-2026-11-08.md), user, 2026-11-15). This note does not re-decide any of that; its order is an order *inside* those batches.
- **Zero Hour uses one mechanism for all of it.** A unit is a list of generic modules configured by INI. Four things glue the modules together:
  - upgrade names (`TriggeredBy`, `ConflictsWith`);
  - status and weapon-set flags;
  - weapons and object-creation lists, referenced by name;
  - command sets (the buttons).
  
  The Overlord's three add-ons and the USA vehicle drones both use one `ObjectCreationUpgrade` per option, each listing the other options in `ConflictsWith`. They then differ in ways that matter for the design; see [The glue](#the-glue).
- **Wargrid already has the right shape.** Faction differences are optional row keys that shared systems read (`contains`, `horde`, `salvage`, `weapon_tiers`, `spawns_on_complete`); there is no per-faction branch. The missing pieces are five shared systems, not per-unit code:
  - **upgrades**, per player and per object, with conflicts and removal;
  - **timed status effects**;
  - **projectiles**;
  - **ground fields**;
  - **follower units**.
  
  On top of those come a data-driven **command card** and two new commands.
- **Most mechanics also need a picture.** Add-on parts, drones, tier marks, travelling projectiles, beams, ground fields, status icons and new card cells have no look yet. Each visual family gets one War Room round, run one package ahead of its build ([Presentation](#presentation)).
- **The biggest risk is performance.** Combat stress p95 is already over budget ([performance ledger](performance.md)), and projectiles and fields add per-tick objects on exactly those rows.
- **What to prepare first:**
  - a per-unit *port sheet* report from the INI dump, extending `tools/zh_generals.py`;
  - a design-input note per shared system, built from the Zero Hour source;
  - a question file for the open design points;
  - a War Room seed list.
  
  Lint keys, test helpers and benchmark layouts wait for the package that adds the first real key, command or system ([Preparation work](#preparation-work)).

## How Zero Hour builds a unit's mechanics

### Objects are module lists

An INI `Object` is a list of `Behavior = <Module> <tag>` blocks, plus `Body`, `WeaponSet`, `ArmorSet` and `CommandSet`.
- `ModuleFactory` (`Source/Common/Thing/ModuleFactory.cpp:322-559`) registers about 175 module classes.
- Each class's `buildFieldParse` table is exactly its INI keys.
- The dump has about 160 module classes in use on objects; the count depends on whether reskins are included.

Categories:
- **Body:** health and armor.
- **Update:** ticked logic.
- **Behavior.**
- **Die:** on-death effects, filtered by death type and status.
- **Upgrade:** fires on `TriggeredBy`.
- **Contain:** transports, garrisons, add-on slots.
- **Collide:** crates, hijack.
- **Create.**
- **SpecialPower.**

### The glue

| Glue | What it does | Example |
|---|---|---|
| Upgrade names | An `Upgrade` block (`Type = PLAYER` or `OBJECT`, cost, build time). Every upgrade module lists the names it fires on (`TriggeredBy`) and the ones that block it (`ConflictsWith`). A module does not fire while any of its conflicting upgrades is already on the object (`UpgradeModule.cpp:123-155`, `Object::affectedByUpgrade` in `Object.cpp:4603-4628`). | Overlord Gattling add-on fires on `Upgrade_ChinaOverlordGattlingCannon` and is blocked by the Propaganda and Bunker upgrades (`chinavehicle.ini:347-349`). |
| Flags | Upgrades set weapon-set, armor-set and status flags. `WeaponSet` / `ArmorSet` blocks with `Conditions =` pick the active data. | Dragon Tank's Black Napalm is a `WeaponSetUpgrade` (`chinavehicle.ini:928`). The Overlord's `PLAYER_UPGRADE` set adds only `GattlingBuildingGunAirDummy`, a dummy that lets the hull acquire air targets; the add-on passenger does the real firing (`chinavehicle.ini:258-260`, `:341`). Salvage sets `CRATEUPGRADE_ONE` / `TWO`. |
| Templates by name | Weapons, object creation lists (OCL), FX lists. | Paladin laser: `WeaponTemplate PaladinPointDefenseLaser` (`americavehicle.ini:1971`). |
| Command sets | Numbered slots of `CommandButton`s. A button has a `Command` type (about 30 generic types: `OBJECT_UPGRADE`, `PLAYER_UPGRADE`, `SPECIAL_POWER`, `FIRE_WEAPON`, `SWITCH_WEAPON`, `EVACUATE`, `TOGGLE_OVERCHARGE`, …) and names the upgrade, object or power it acts on. Classes: `Core/GameEngine/Include/GameClient/ControlBar.h`. | Crusader slots 1-3 are the three drone buttons (`commandset.ini:485-492`). |

**Add-ons and drones differ after the shared conflict pattern:**
- **Overlord add-ons are permanent.** A `CommandSetUpgrade` swaps the card per add-on (`chinavehicle.ini:369-381`). The add-on is a passenger in a one-slot `OverlordContain` (`:338-343`). A Battle Bunker add-on takes infantry: `OverlordContain` redirects garrisoning into the mounted bunker, which is nested containment (`Source/GameLogic/Object/Contain/OverlordContain.cpp`).
- **Drones can be bought again.** The Crusader has no `CommandSetUpgrade`; its three drone buttons stay fixed. A drone carries `UpgradeDie`, which removes the host's upgrade when the drone dies, so the host can buy a drone again (`americavehicle.ini:938-939`, `UpgradeDie.cpp:67-75`).

### Module census for the catalogue

Objects per mechanic from `python3 tools/zh_generals.py census`, run on the local INI dump with the tool of the `spike-missing-mechanics` working tree over `c82e5f64`. Each cell is two counts: all 2115 objects / `--base-only`. The filter `--base-only` drops general-prefixed copies (`AirF_`, `Lazr_`, `SupW_`, `Infa_`, `Nuke_`, `Tank_`, `Demo_`, `Slth_`, `Chem_`, `AFG_`), `Boss_` and campaign copies (`GC_`, `CINE_`, `Cin_`, `MISSION_`) and leaves 1408 objects. A count is objects, not module uses: `FireWeaponUpdate` serves ECM, Microwave and every field object, so the rows below name the object kind, not the module total. Reskins count with their source object's modules. The point of the table is generic versus bespoke. The census, the `port` sheets and their limits (an empty module leaves no record in the dump; `SupW_Upgrade_AmericaPointDefenseDrone` is defined twice, `upgrade.ini:724` and `:796`) are described in the [testing and tooling guide](../guide/13-testing-and-tooling.md).

| Mechanic in the catalogue | Zero Hour module(s) | Objects, all / base only | Kind |
|---|---|---:|---|
| Drones on vehicles | `ObjectCreationUpgrade` on the host (an OCL that creates a `SlavedUpdate` object), `SlavedUpdate` and `UpgradeDie` on the drone | hosts 36 / 7, drones 13 / 3, `UpgradeDie` 13 / 3 | generic |
| Overlord add-ons | `OverlordContain` + `ObjectCreationUpgrade` + `CommandSetUpgrade` | 10 / 2 (contain); 96 / 15 (any `CommandSetUpgrade`) | bespoke contain, generic glue |
| Propaganda aura | `PropagandaTowerBehavior` (radius, heal % per second, weapon bonus) | 14 / 3 | generic |
| Point-defence laser | `PointDefenseLaserUpdate` (weapon, primary and secondary target types, scan rate and range, lead factor) | 17 / 2 | generic |
| Missile deflection (ECM tank) | `FireWeaponUpdate` firing `ECMTankMissileJammer` (`chinavehicle.ini:2441`; `weapon.ini:5850`, `SUBDUAL_MISSILE`) | 4 / 1 | generic |
| Flares (aircraft) | `CountermeasuresBehavior` | 40 / 10 | generic |
| Salvage tiers | `SalvageCrateCollide` (weapon, level or money chance) + `CreateCrateDie` | crates 1 / 1; `CreateCrateDie` 184 / 43 | generic |
| Fire wall, fire fields | The weapon creates `FireWallSegment` / `FireFieldSmall` objects that carry `FireWeaponUpdate` and a timed `DeletionUpdate` (`system.ini:1636-1637`, `:1719-1720`) | 4 / 4 (damage type `FLAME`) | generic |
| Toxin and radiation fields | `Chem_PoisonField*` objects with `FireWeaponUpdate` + `LifetimeUpdate` (`system.ini:1911-1912`). A unit that is hit gets `PoisonedBehavior` | fields 14 / 8 (`POISON`), 5 / 4 (`RADIATION`); victims 168 / 49 | generic |
| Burning | `FlammableUpdate`, `FireSpreadUpdate` | 845 / 441; 10 / 10 | generic |
| Weapon upgrades (Black Napalm, Anthrax, TOW, Uranium) | `WeaponSetUpgrade` | 127 / 26 | generic |
| Armor, health, speed upgrades | `ArmorUpgrade`, `MaxHealthUpgrade`, `LocomotorSetUpgrade` | 154 / 32; 49 / 12; 18 / 4 | generic |
| Weapon bonus upgrades (Nationalism, etc.) | `WeaponBonusUpgrade` | 76 / 21 | generic |
| Death effects (nuclear tanks, Demolition) | `FireWeaponWhenDeadBehavior`, optionally `TriggeredBy` an upgrade | 127 / 49 | generic |
| Battle Bus second life | `BattleBusSlowDeathBehavior` | 6 / 2 | bespoke |
| Combat Cycle riders | `RiderChangeContain` | 11 / 3 | bespoke |
| Self-heal (Junk Repair, heroic) | `AutoHealBehavior` | 97 / 25 | generic |
| Horde | `HordeUpdate` | 13 / 3 | generic |
| Stealth / detection | `StealthUpdate`, `StealthDetectorUpdate` | 132 / 26; 103 / 23 | generic |
| Transports / garrison | `TransportContain`, `GarrisonContain` | 85 / 21; 200 / 184 | generic |
| Deploy to fire (Nuke Cannon) | `DeployStyleAIUpdate` | 10 / 2 | generic |
| Gattling ramp | Weapon fields `ContinuousFireOne/Two/Coast` + weapon bonus | objects with such a weapon 31 / 7 | weapon data |
| Kill pilot, hijack | `DamageType = KILL_PILOT` (`weapon.ini:6289`); `ConvertToHijackedVehicleCrateCollide` | 18 / 4; 6 / 1 | generic |
| Veterancy | `ExperienceTracker` (built in, not a module); the `ExperienceRequired` key | 312 / 67 | generic |
| Power dependency | `Energy` (built in); `DISABLED_UNDERPOWERED`; the `EnergyProduction` key | 268 / 62 | generic |

## What Wargrid has today

Checked at `706eccba`.

| System | State | Where |
|---|---|---|
| Unit and building rows | GDScript `const KINDS` per faction. Units have `class`, buildings do not. Capability keys are optional. | `game/scripts/simulation/definitions/{usa,china,frc}.gd`, `definitions.gd` |
| Weapons, armor | `WEAPONS` (damage, type, range, delay, clip, splash, `affects`, optional `ramp`, scatter) and `ARMOR` percent tables | `definitions/shared.gd` |
| Definitions lint | `KNOWN_KEYS` whitelist for row keys, plus reference and enum checks. Weapon keys are not linted. `contains.accepts` must be a unit class. | `game/tests/test_definitions_lint.gd` |
| Commands | 15 types (move … choose_faction), validated twice, applied in `_apply_orders` | `simulation.gd` (`_payload_fields`, `_validate`, `_apply_orders`), [sim interface](sim-interface.md) |
| Command card | Built in code: production lists, build sub-grid, attack-move, stop, unload. Hotkeys are keyed by role. | `game/scripts/match/hud_model.gd` (`card`, `ORDER_KEYS`, `GRID_KEYS`, `CELL_KEYS`) |
| Transports | Generic `contains` key, one level deep. Passengers fire. Tunnel Hub heals. Passengers are handled when the container dies. | `containers.gd` |
| Horde | Generic `horde` key, timer-staggered rechecks | `horde.gd` |
| Paired production, spawn on complete | China infantry produced in pairs; `spawns_on_complete` on buildings | `china.gd`, `production.gd`, `frc.gd` |
| Salvage | FRC crates, `salvage` and `weapon_tiers` keys. A money branch stands in for the level-up branch, because there is no veterancy yet. | `salvage.gd` |
| Splash, damage types | Exist | `combat.gd` (`_splash`, `_hit`) |
| Gattling ramp | Exists as the weapon key `ramp` | `combat.gd`, `shared.gd` |
| Power | Player-wide supply and demand; slows production and darkens `powered` defences | `simulation.gd`, `combat.gd` |
| Rebuild holes | Exist, with an on-death hook and hole regeneration | `rebuild_holes.gd` |
| Upgrades | **Absent** | – |
| Abilities / special powers | **Absent** (no command) | – |
| Projectiles | **Absent.** Shots are instant hits; presentation draws a travelling dash. | `combat.gd` (`fire`), `world_batch.gd` |
| Timed status effects | **Absent** (only weapon ramp and horde level) | – |
| Ground fields | **Absent** (only crates have an expiry tick) | – |
| Follower units | **Absent** | – |
| Veterancy | **Absent** in the simulation. Chevron drawing exists, dormant, and reads `veterancy` from the snapshot. | `world_view.gd` |
| Death weapons | **Absent.** On-death hooks exist for salvage crates, rebuild holes and passengers. | `salvage.gd`, `rebuild_holes.gd`, `containers.gd` |
| Repair / heal auras | Partial (Tunnel Hub only) | `containers.gd` |
| Stealth, detection, capture | **Absent** (batch B, after fog of war) | – |

Constraints a fresh session must keep ([determinism rules](determinism-rules.md), [the tick](../guide/04-the-tick.md)):
- State lives in dictionaries keyed by ids that are never reused, and in `snapshot()`.
- Iterate in sorted id order.
- Randomness only through `next_random()`; each extra draw shifts every later one.
- `sqrt` is the only allowed float function beyond arithmetic.
- New systems are static `step(sim, …)` functions placed by hand in `simulation.gd` `step()`.
- Tests go only through the [simulation interface](sim-interface.md).

## Shared systems the catalogue needs

Each catalogue line reduces to a few shared systems. The *proposed* shapes follow the existing capability-key style; the design session decides.

### S1 Upgrades (per player and per object)

Upgrades are capability data, per player and per object (user, 2026-11-09). Decided constraints from the [batch A answers](design-answers-2026-11-08.md#ground-batch-a-systems-user-2026-11-09):
- researched upgrades stay when the building that researched them is destroyed;
- add-ons die with their vehicle;
- prerequisites are checked only at queueing.

*Proposed* data:
- An `UPGRADES` table: `scope: player | object`, cost, ticks, prerequisite, `conflicts`.
- On rows, an `upgrades` list of `{on: <upgrade>, effect: <kind>, …}` entries.
- Effect kinds are a closed enum mirroring Zero Hour's generic modules: `weapon` (swap the weapon or add a secondary), `armor`, `max_hp`, `speed`, `weapon_bonus`, `spawn_follower`, `attach_addon`, `death_weapon`, `self_heal`, `passengers_fire`, `card` (swap the card).
- A player upgrade is researched at a building. An object upgrade is bought on the unit and queued like production.
- Conflicts give the one-of-three choice.
- An upgrade can be *removed* when its follower dies, so a drone can be bought again (Zero Hour's `UpgradeDie`).

Serves: TOW Humvee, drones, Overlord modules, Black Napalm, Anthrax, Uranium shells, Nuclear tanks, Junk Repair, Battlemaster propulsion, Rocket Buggy ammo, Bomb Truck payloads, Scorpion rocket, Demolitions.

### S2 Timed status effects

A per-entity list of `{kind, until_tick, source}`, expired by one `Effects.step`.
- *Proposed* kinds: `poisoned`, `burning`, `disabled` (EMP, ECM, microwave, hack, power), `weapon_bonus` (propaganda, designator), `revealed`.
- Readers (combat, movement, production) check a flag; no system reads another system's internals.
- Refresh versus stacking is a per-effect rule and is not decided. Zero Hour's poisoned unit refreshes its duration on each new dose and keeps its running damage interval (`PoisonedBehavior.cpp:167`, `:169-173`). The owner's "no stacking" answer is about poison *fields* (S4), not about unit effects.

Serves: poison and radiation ticks, Microwave and ECM disable, Laser Lock, Avenger designator, propaganda bonus, power-dependent units (Laser General), hacker disable later.

### S3 Projectiles (travelling shots)

Already decided: all rockets and shells travel, and every combat trace is re-pinned once (blueprint, Ground batch A). That single re-pin also covers turret aiming (blueprint, turret aiming answers, user, 2026-11-10). Decided constraints:
- a shell flies to where its target stood when it was fired;
- tank shells hit structures and walls on the way;
- a unit inside its minimum range backs away first.

*Proposed:*
- A projectile list (`id, owner, weapon, pos, target or point, speed, kind_tags, until`) stepped after movement. Impact runs the existing `_hit` / `_splash`.
- **Point defence** is a scan over projectiles in range.
  - Zero Hour's Paladin laser hits small and ballistic missiles but not shells (`weapon.ini:388-389`: `AntiSmallMissile Yes`, `AntiProjectile No`), so the tags must separate missiles from shells.
  - It falls back to infantry when no missile is in range (`SecondaryTargetTypes INFANTRY`, `americavehicle.ini:1973`).
  - It searches every `ScanRate 500` ms and tracks its target between scans, firing at the laser weapon's shot delay until the target dies or leaves range, then re-scans 0 to 3 frames later (`PointDefenseLaserUpdate.cpp:140-153`, `:182`, `:199-222`, `:227`).
- **ECM** jams missiles only (`MissileAIUpdate`). A jammed missile drops its target and flies to a randomly offset ground point (`ActiveBody.cpp:1317-1324`, `MissileAIUpdate.cpp:811-843`). While the ECM tank fires its vehicle-disable weapon, deflection pauses (`ExclusiveWeaponDelay`, `FireWeaponUpdate.cpp:123-125`).

Without S3 the Paladin laser and ECM have nothing to hit. That is why P15 ships the Paladin without its laser, with +10 % HP until the laser lands (packages P15; user, 2026-11-20 and 2026-11-21).

Serves: minimum range, artillery, point-defence laser (Paladin, Avenger), ECM deflection, Patriot assist.

### S4 Ground fields

*Proposed:* a field list (`id, owner, center, radius, weapon, period, until`) on a spatial bucket.
- A weapon or a death effect may create a field.
- Each field fires its weapon every `period` ticks, reusing splash and S2.
- This is Zero Hour's field object with `FireWeaponUpdate` and a lifetime, in one row.
- A fire wall is a line of small fields laid along the attack direction.

Decided (user, 2026-11-09):
- fields hurt everything on the ground, own units included;
- a small poison field lives a fixed 10 s;
- a new field cleans its spot first, so fields never stack;
- hazard damage follows Zero Hour's armour table (tanks 25 % poison, 50 % radiation).

Serves: Dragon Tank wall of fire, Inferno firestorm, Toxin Tractor contamination, Scorpion toxic shells, Nuke Cannon radiation, nuclear death, Anthrax upgrades. Cleanup by Ambulance and Hazmat comes later.

### S5 Follower units

A unit with `follows: <host id>` keeps station near its host, has its own weapon and health, and dies or is orphaned with the host.
- An S1 `spawn_follower` effect spawns it.
- Its death removes the host's upgrade.
- *Proposed:* reuse unit movement with a station target recomputed every N ticks, and no free will in this tier.

Serves: Battle and Hellfire drones. The Scout Drone and Sentry Drone come with batch B, the Spy Drone with aircraft. Angry Mob members may reuse it.

### Smaller additions

| Addition | Serves | Builds on |
|---|---|---|
| Add-on slot (`attach_addon`) | Overlord, Emperor | S1, plus a one-slot add-on mount that is *not* today's `contains`. `contains` is one level deep and accepts unit classes only, while the Battle Bunker needs infantry inside the add-on (nested containment, as `OverlordContain` does). |
| Auras (`aura: {radius, period, heal, bonus}`) | Propaganda module and tower, Ambulance heal and repair, Battle Drone repair | S2, timer-staggered like horde |
| Death effects (`on_death: {weapon, field, become}`) | Nuclear tanks, Demolitions, Battle Bus second life, Combat Cycle drop | S4, spawn, the existing on-death hooks |
| Veterancy | Everything (already placed in A1; chevrons decided, user, 2026-11-08) | S2 bonus multipliers, the dormant chevron drawing |
| Deploy mode | Nuke Cannon, Listening Outpost | Unit state flag and a card toggle |
| Rider change | Combat Cycle | `contains`, with the weapon taken from the passenger |

A1 also holds systems this note does not cover: repair, building prerequisites, turret aiming, line of sight for direct fire, and USA building self-heal (blueprint, Ground batch A). The first step of ground batch A is the overkill-guard spike, which may change the combat random stream (packages, item 5).

### Commands and buttons

Two new commands cover the whole catalogue except general's powers:
- `upgrade` (`{entity or building, upgrade}`), queued and cancelable like `produce`;
- `ability` (`{entities, ability, target entity | point | none}`), for toggles, fire wall, deploy and Laser Lock.

*Proposed:* the command card becomes data, the way Zero Hour's command sets are.
- A row lists `card: [cell, …]` entries (`produce`, `upgrade:<id>`, `ability:<id>`, `order:<id>`).
- `HudModel.card()` reads the list instead of growing a branch per unit.
- Upgrades that swap cells use the S1 `card` effect.
- Hotkeys stay keyed by role on the Q W E R grid.

### Online play: lockstep, wire and relay

Checked against `game/scripts/net/` and `relay/` at `706eccba`; re-checked at `main` `2cd94feb` on 2026-11-28 (details in the [systems note](zh-mechanics-systems.md#online-path)).

**The relay needs no change for new commands.**
- It reads only the tick envelope: integer `seat` and `tick`, `commands` an array, a frame of at most 64 KiB (`relay/envelope.go:12`, `:110-116`). It never reads what is inside a command.
- New command types need no relay code, no protocol vector and no conformance change.
- `Wire.PROTOCOL` (`wire.gd:3`, now 3) stays as it is, because the envelope shape does not change.

**Version compatibility.** The relay refuses clients whose `build` strings differ (`relay/room.go:241-242`). At `706eccba` the client sent only `application/config/version`. Since then test builds (`-dev`) add their commit (`playtest_settings.gd:21-27`, `launcher.gd:1369-1370`, `headless_client.gd:100`), and the release workflow refuses a tag that does not match the version (`tools/release_version.py`). So mixed revisions can no longer share a room, except a local non-`-dev` export from an unreleased tree.

**The Godot wire layer has one trap.**
- JSON numbers arrive as floats.
- `Wire._tick_extras` converts back to integers only the fields named in `_COMMAND_INTS` (`wire.gd:18`: tick, player, sequence, builder_id, building_id, production_id, source_id, target_id) and the int arrays `entity_ids` and `origin`.
- `_validate` rejects any id field that is not an integer (`simulation.gd:258`).
- A new integer field, such as a host id, an upgrade slot or an ability target entity, must be added in **both** places. Otherwise the command passes every offline test and is rejected in every online match.
- The rejection is deterministic, because a seat's own frame also goes through encode and decode (`lockstep.gd:196-198`). Both seats agree, nothing desyncs, and the button simply does nothing online.
- String fields (upgrade or ability ids) and float point targets (like `move.target`) pass through unchanged.
- `test_wire.gd` already checks payload round trips and integer types, but its command list omits `enter` and `unload` (`test_wire.gd:6`, `:30-48`).

**Lockstep does not care what a command is.**
- `Lockstep.submit` stamps tick, player and sequence, and refuses a command when the queued frame would exceed 64 KiB minus a 256-byte reserve (`lockstep.gd:9`, `:79-92`).
- `_apply_orders` sorts by tick, player and sequence (`simulation.gd:415`).
- Each seat records only its own rejections (`lockstep.gd:152-164`).
- An `upgrade` or `ability` command is a few dozen bytes.
- Headless clients and replays feed the command log back through `issue_command` (`headless_client.gd:436`).

**Desync detection has two separate paths:**
- **Every 30 ticks, lockstep compares a digest of `snapshot()`** (`simulation.gd:809`, `lockstep.gd:43`, `:185-186`); `tools/desync_diff.py` reads the same snapshot. All new state must be in the snapshot: bought upgrades, conflict state, status effects with their end ticks, projectiles, fields, follower links and veterancy XP. State left out drifts apart without any alarm.
- **The per-tick hash ring** (`_tick_hash`, `simulation.gd:699-729`) hashes only selected live fields: tick, RNG, entity id, owner, HP and position, building work, source boxes and credits. It does not read the snapshot. A new system shows up in the ring only once it changes one of those fields, for example when a projectile hits. Each system's design states whether its own state needs to enter `_tick_hash` for per-tick bisection. Projectiles and fields add ring cost only if they live in `_entities`.

**Checks per new command:**
- a `test_wire.gd` round trip, including the float-to-int conversion of every integer field;
- a `test_lockstep.gd` case where two seats issue it in the same tick and stay hash-equal;
- `sh tools/run_netplay.sh match` green.

A netplay scenario that issues `upgrade` and `ability` belongs with the first package that adds them. *Proposed:* in that package, replace the two hand-kept integer lists with one shared list.

## Presentation

Most mechanics add state the player has no picture for yet, so each one is a look question on top of the simulation work. The simulation stays authoritative; presentation draws state and visual events ([art direction](../art-direction/ART_DIRECTION.md)).

What already exists:
- **The shared shape renderer** (one short shape list per kind, one triangle array per tick) takes new kinds as data.
- **The match batch** (`world_batch.gd`) already draws the horde ring, muzzle flashes, hits, death fades and travelling dashes.
- **Long wrecks** (600 ticks for tanks) exist only in the art lab (`lab/ab_variants.gd:29`). Match deaths use a 60-tick fade (`visual_director.gd`).

### New visual vocabulary

| Visual need | Mechanics | Today | Look question for War Room |
|---|---|---|---|
| Add-on parts on a host shape | Overlord gattling, propaganda and bunker; Humvee TOW; Scorpion rocket | Needed: one fixed shape per kind | Part placement and size; does it read at max zoom-out |
| Small follower shapes | Battle and Hellfire drones | Needed | Drone shape, hover height, station offset, link to its host |
| Upgrade tier marks | FRC salvage tiers I and II, Uranium, Black Napalm, Anthrax | Needed: salvage weapon tiers have no mark | Mark per tier: extra parts, colour band, barrel change |
| Veterancy rank marks | Every unit | Chevrons decided (user, 2026-11-08) and drawn dormant in `world_view.gd` | Advisory only: placement and heroic glow |
| Travelling projectiles | All rockets and shells (S3) | In matches: a short dash, travel faked | Rocket versus shell versus artillery arc; trail length at scale |
| Interception beam and burst | Paladin and Avenger point defence | Needed | Beam colour and duration; a "shot down" burst that differs from a hit |
| Deflected missile path | ECM tank | Needed | How a jammed missile shows it was jammed |
| Ground fields with lifetime | Fire wall, firestorm, toxin, radiation, Anthrax Gamma | Needed | Fire, toxin and radiation colours on the sand and dark biomes; fade with remaining lifetime; overlap readability; cost at 30+ fields |
| Status on a unit | Poisoned, burning, disabled, propaganda bonus, laser lock, designated target | Needed | One icon row or a tint per status; which ones show on enemies |
| Aura radius | Propaganda, Ambulance heal, Battle Drone repair | In matches: horde ring | Reuse the horde ring style or a pulse |
| Second-life and changed shapes | Battle Bus hulk, Nuke Cannon deployed, Listening Outpost hidden, Combat Cycle rider | Lab: long wrecks; in matches: 60-tick fade | Deployed and hulk shapes; rider visible or not |
| Command card cells | Upgrade, ability, toggle and conflicting choices | In matches: production and order cells only | Icon style for upgrades versus abilities; "chosen, others blocked"; research progress on a cell |
| Ability targeting | Fire wall direction, Laser Lock, point targets | Needed: cursor modes are move, attack and build only | Cursor and preview for direction and area |
| Sound | New weapons, intercepts, fields, upgrade completion | Weapon set from the sound spike | New effect sounds and announcer lines (`tools/audio/` pipeline) |

### Look rounds

- **One round per visual family**, serving every mechanic that uses it. One field round covers fire, toxin and radiation.
- **Blocking or advisory** follows the War Room rule in AGENTS.md. Add-on parts, drones, tier marks, field look, status display and card cells are blocking.
- **Static questions** (shape, colour, icons) go to War Room pages.
- **Motion and cost questions** (field fade and overlap, projectile trails, drone orbit, intercept burst) go to the in-game A/B lab, with a rendered benchmark row per candidate. Fields and projectiles are the expensive draw paths.
- **Timing:** a family's round runs one package ahead of the build that needs it.

| Tier | Look rounds |
|---|---|
| T1 | Projectiles, fields, status display, upgrade and ability card cells |
| T2 | Tier marks |
| T3 | USA drones and beams; China add-on parts, fire and radiation; FRC toxin, salvage tiers, Battle Bus hulk, Combat Cycle riders |
| T4 | Stealth look (shimmer or outline, own or enemy), disguise, detection radius; these depend on fog of war |

### Look rounds seed list

The planned War Room rounds, one per visual family of [New visual vocabulary](#new-visual-vocabulary); it refines the tier table above (one field round before T1 settles fire, toxin and radiation together). Every round, id and timing is *proposed*; nothing is drawn and no round exists yet. Rules are cited from the [art direction](../art-direction/ART_DIRECTION.md) by section, not restated; round format in [War Room](../../warroom/README.md).
- **Blocking** rounds ask a look with no default and run before the package; **advisory** rounds confirm the default a package built and run at its end, never blocking (AGENTS.md, War Room rule).
- **Page:** War Room step pictures (shape, colour, icon, layout). **Lab:** the in-game A/B lab (`game/scenes/art_lab.tscn`) for motion and draw cost, one rendered benchmark row per candidate ([performance ledger](performance.md)); it opens a window, so it waits for an attended session, batched with other visible checks.
- **Every round** keeps the five [screenshot marks](../art-direction/ART_DIRECTION.md#11-acceptance-gates); shows each candidate on sand and dark ground, at zooms 0.5, 1 and 2 (§9), with two owner colours, and on an enemy as well as an own unit; from the second round on adds one dense-combat frame with every earlier pick drawn (§11, dense combat); gets a player-experience pass before the owner's look.
- If the owner picks per-faction rounds ([open point 3](#open-points-for-the-owner)), each T3 row splits by gate.

| Id | Mechanics served | Kind | Where | Runs |
|---|---|---|---|---|
| `mech-card` | Upgrade, ability and toggle cells; conflicting choices; research progress; "not ready" | Blocking | Page | Before T1, or before the card's own HUD package ([open point 1](#open-points-for-the-owner)) |
| `mech-status` | Poisoned, burning, disabled, propaganda bonus, laser lock, designated target | Blocking | Page | Before T1 |
| `mech-fields` | Fire wall, firestorm, toxin, radiation, Anthrax Gamma | Blocking | Page, then lab | Before T1 |
| `mech-target` | Fire wall direction, Laser Lock, point and area abilities | Blocking | Page | Before the first package with a targeted ability (T1 if A1's `ability` slice has one, else the first T3 gate) |
| `mech-shots` | Rockets, shells, artillery arcs (S3) | Advisory | Lab | End of T1 |
| `mech-rank` | Veterancy on every unit | Advisory | Lab | End of T1 |
| `mech-tiers` | FRC salvage tiers I and II, Uranium, Black Napalm, Anthrax | Blocking | Page | Before T2 |
| `mech-addons` | Overlord gattling, propaganda and bunker; Humvee TOW; Scorpion rocket | Blocking | Page | Before the first T3 gate |
| `mech-drones` | Battle and Hellfire drones | Blocking | Page, then lab | Before T3 USA |
| `mech-intercept` | Paladin and Avenger point defence | Blocking | Lab | Before T3 USA |
| `mech-jam` | ECM deflection | Blocking | Lab | Before T3 China |
| `mech-changed` | Battle Bus hulk, Nuke Cannon deployed, Combat Cycle rider | Blocking | Page | Before the first of T3 China and FRC |
| `mech-aura` | Propaganda, Ambulance heal, Battle Drone repair | Advisory | Lab | End of the first of T3 USA and China |
| `mech-sound` | New weapons, intercepts, fields, upgrade completion | Advisory | Page (listening) | End of each T1 to T3 package |
| `mech-stealth` | Stealth, disguise, detection radius, Listening Outpost hidden | Blocking | Lab | Before T4, after fog of war |

Fifteen rounds: eleven blocking, four advisory. What each asks and the rules it keeps:
- **`mech-card`.** A step per cell state: well, blocked, ready, armed (`game/scripts/match/hud.gd:769-776` at `main` `38dde7f8`), plus researching with progress, owned, "chosen, others blocked" and "not ready" if [Q9](../questions/next-zh-mechanics.md) keeps one. Largest card per faction: Crusader with three drone cells, Overlord before and after an add-on. Rules: [§12](../art-direction/ART_DIRECTION.md#12-interface-mock-ups) in full (Public Sans at game sizes, 2x, source beside, every state); live render from the HUD v5 source (`render` in `round.yaml`); glyph plus word, keys in the player's layout on every state (HUD v4, blueprint); amber only where the player must act, one amber button at most (§11).
- **`mech-status`.** Icon row or mark per status; which show on enemies; two or three at once; which still show at zoom 0.5; the selection panel line that names a status and its time left, since the map has no text (§5). Every picture draws the health bar and the dormant chevrons. Rules: marks on a unit white with a dark under-stroke, told apart by shape, above the pieces, never red (§7); no hit flash on the hull (§8) and owner colour means ownership only (§6, §7), so no tint over the owner top; amber only for "act here" (§7); never reveals a unit under fog (§8).
- **`mech-fields`.** Page: colour and edge of fire, toxin and radiation on both biomes; own against enemy field only if the A1 design treats owners differently. Lab: fade with remaining lifetime, two kinds overlapping, 30+ fields on screen. Rules: muted biomes, bright effects, brightness only for an event or state (§1 Q6, Q10); flat fills, no gradients or bloom (§3), so the fade is a step or alpha change; fire and toxin differ by more than hue, since orange against green is the pair the palette bar's deuteranopia and protanopia simulation confuses (§7); a flicker is ongoing work and reduce-motion stills it (§8).
- **`mech-target`.** Cursor and ground preview for a direction (fire wall), a unit (Laser Lock) and an area; armed, valid, invalid and out of range. Rules: white marks with a dark under-stroke, told apart from the attack X and the move ring (§7); ground shapes at 2:1 (§3); no map text; the armed cell matches its cursor (`mech-card`).
- **`mech-shots`.** The decided short bright dash (§8) flies at real speed; the lab offers rocket against shell against artillery arc and trail length. Rules: weapon families by geometry and timing, not hue (§8, input, not decided); no screen shake, big effects only for special weapons (§8); arc height is presentation only ([systems note](zh-mechanics-systems.md), S3); the default stays unless a candidate keeps its benchmark row in budget.
- **`mech-rank`.** Chevrons are decided and drawn dormant (`world_view.gd`; user, 2026-11-08); the lab confirms placement and whether heroic glows. Rules: a mark on a unit (§7); enemies show theirs ([design answers](design-answers-2026-11-08.md), veterancy); glow only as a state signal (§1 Q10).
- **`mech-tiers`.** Per tier: extra parts or a barrel change; a band only in a neutral or white slot. Rules: boxes and cylinders in colour slots, no wedge (§3); faction never by colour, owner colour ownership only (§6, §7); zoom 0.5 draws the zoom 1 parts and zoom 2 keeps the outline (§9), so a tier reads from the zoom 1 parts; a primary feature, not a tiny accessory (§4, proposal); judged by "which tier is that enemy" at zoom 1 (readable counters). The pick lands in [map art shapes](map-art-shapes.md) and `shapes-picked.json`.
- **`mech-addons`.** Placement and size per host, the Overlord with each of its three. Rules as `mech-tiers`, plus: machine parts take the neutral sides and a barrel emerges from a turret (§3); true size (§4); paint order at eight headings (§9); the host's faction outline stays readable (§6).
- **`mech-drones`.** Page: shape and link to the host. Lab: hover height, station offset, orbit. Rules: ground anchor and shadow below the hover height, shadow on High only (§3, §4); parts at least 2 px at zoom 1 (§4); orbiting is ongoing work, so it may loop (§8); [Q10](../questions/next-zh-mechanics.md) decides whether a selection diamond is drawn.
- **`mech-intercept`.** Beam colour and duration; a "shot down" burst unlike a hit and unlike a missile burning out after its target died ([Q1](../questions/next-zh-mechanics.md)). Rules: no hit flash, decisive impact, quick settle (§1 Q4, §8); one of the four motion durations (§8); small, not a special-weapon effect (§1 Q7).
- **`mech-jam`.** A jammed missile bending away, unlike an intercept and a burn-out, since each asks for a different counter. Rules as `mech-intercept`.
- **`mech-changed`.** Deployed and hulk shapes; rider shown or not. Rules: a wreck is charcoal without owner colour (§8), so a living hulk keeps its owner top and must not read as a wreck; shapes as `mech-tiers`.
- **`mech-aura`.** Default: the horde ring style (§7); the lab offers ring against pulse. Rules: flat ground ring, white mark style (§7); a pulse loops only while the aura works (§8).
- **`mech-sound`.** New sounds and announcer lines from `tools/audio/`, judged on a War Room listening page like the licensed audio round. Rules: the agent map's [Sound](../agent-map.md#sound) entry; each weapon class identifiable by ear ([player-experience bar](player-experience-bar.md), factor 12).
- **`mech-stealth`.** Shimmer or outline, own against enemy, disguise, detection radius. Rules: cosmetic effects never reveal hidden units through fog (§8). Not seeded before batch B.

## Catalogue mapped to systems and order

All tiers are *proposed*.
- T1 to T4 sit inside the placed batches.
- T3 keeps the blueprint's cut of one gate per faction, each with a user playtest (user, 2026-11-07).
- The order inside a faction gate puts the smallest new system first.

| Tier | Batch | Contents | New systems |
|---|---|---|---|
| T1 Foundations | A1 | Upgrades (S1), first playable slice one player upgrade per faction; status effects (S2); veterancy; travelling shots and minimum range (S3); ground fields (S4); data-driven card; `upgrade` and `ability` commands | S1 to S4 |
| T2 Upgrades on today's roster | A1 end | Weapon, armor and speed upgrades on existing units; FRC salvage level-up branch (replaces the money departure); Junk Repair self-heal | – |
| T3 USA | A2 | Point-defence laser on Paladin and Avenger, Laser Lock, Microwave disable and garrison clearing, Ambulance heal, repair and cleanup, Battle and Hellfire drones (S5), Humvee TOW and passengers firing | S5, auras |
| T3 China | A3 | Overlord add-ons (add-on mount, propaganda aura), Dragon fire wall, Inferno firestorm, Nuke Cannon deploy, neutron shells and radiation, ECM deflection and disable, Nationalism on horde, nuclear death, Troop Crawler | add-on mount, auras, death effects, deploy |
| T3 FRC | A4 | Three salvage tiers on every eligible vehicle, Toxin Tractor and toxic shells, Battle Bus second life, Combat Cycle riders, Angry Mob regrowth, Terrorist suicide, Rocket Buggy burst, Scud toxic switch | death effects, rider change |
| T4 Information warfare | B | Stealth and detection, Scout and Sentry drones, Pathfinder, Hijacker, Jarmen Kell pilot kill, capture, Bomb Truck disguise, Black Lotus, Hacker, Radar Van scan, mines, booby traps, Demo Trap, fake buildings | stealth, capture, disguise |
| T5 Later | after B | Aircraft (Helix and its modules, Comanche barrage, Aurora, Raptor ammo and rearming, King Raptor, Chinook supplies and combat drop, MiG firestorm, Stealth Fighter bunker busters); general's powers (the light package follows batch A, the rest later); the nine generals' variants ([generals preparation](zh-generals-prep.md)); superweapons; Laser General power-dependent tanks | aircraft, ranks, powers |

**Catalogue lines not mapped yet.** The design work must place these or record them as departures:
- vehicle crushing;
- civilian building garrison and its clearance (Ranger flashbangs, Dragon, Toxin Tractor, Microwave);
- repair facilities;
- terrain traversal (Burton, Combat Cycle cliffs);
- neutral technology and captured production;
- the structure mechanics:
  - Strategy Center battle plans (the Strategy Center building is in batch A);
  - Patriot target sharing;
  - Reactor overcharge;
  - Internet Center;
  - Tunnel Network relocation and repair;
  - GLA camouflage netting;
  - Black Market;
  - Stinger Site crew replacement;
  - Supply Drop Zone and the end-game income placement (blueprint, End-game income, not placed).

Already in Wargrid: China paired infantry production, horde, transports with passengers firing, gattling ramp, power, rebuild holes, salvage weapon tiers.

## Preparation work

Precedent: `tools/zh_generals.py` turned "nine generals" into a generated, diffable report from the dump, and `tools/check_reference.py` keeps Wargrid's numbers tied to the INI.

**Before any package:**
1. **Port sheets, as subcommands of `tools/zh_generals.py`.** It already has `command_sets_of` (including `CommandSetUpgrade`), `buttons`, `walk_roster`, `object_summary` and `_module_census`.
   - `port <Object>` lists every module that has fields, with keys and line citations, and the command set resolved to buttons (`Command` type, upgrade, object, weapon slot).
   - It lists the upgrades the object reacts to, with `TriggeredBy` / `ConflictsWith` and the `Upgrade` block's type, cost and time.
   - It lists weapon sets with `Conditions`, and resolves OCLs one level to the objects they create and *their* modules.
   - A `census` subcommand counts objects per mechanic.
   - Known dump limits must be reported, not hidden: a module opener with no fields leaves no record (`zh_ini.py:154-158`), and some upgrade names are defined twice (`upgrade.ini:724`, `:796`).
   - Output goes under `build/` (never committed).
   - *Built* (2026-11-28): `port`, `port --roster` and `census [--base-only]` exist in the tool; usage in the [development notes](../development.md) and the [testing guide](../guide/13-testing-and-tooling.md).
2. **One design-input note per shared system.** It holds the Zero Hour behaviour from the source with citations, Wargrid's hook points (file, function, tick slot, snapshot and hash fields), randomness draws, performance cost, and recorded departures. It is input for the A1 design, not the design itself.
   - *Written* (2026-11-28) as one note for all systems: [design input per shared system](zh-mechanics-systems.md).
3. **A question file** (`docs/questions/`) for design points the blueprint and design answers do not settle, each with the Zero Hour default and a recommendation.
4. **A War Room seed list:** one planned round per visual family, with the mechanics it serves, blocking or advisory, War Room page or lab, and the tier it must precede.
   - *Written* (2026-11-28): [Look rounds seed list](#look-rounds-seed-list).
5. **Parity scenario specs** for the mechanics with feel-critical timing: point-defence intercept rate against a rocket volley, fire wall damage over time, poison duration, propaganda heal rate, drone station-keeping. Results go to a decision list ([parity harness](zero-hour-parity-harness.md)).

**With the package that needs it:**
- definitions lint for each new row key and the new weapon keys;
- a benchmark layout for many projectiles in flight and one for many overlapping fields, before S3 and S4 ship;
- the single integer-field list for commands.

Not proposed:
- a generic module engine mirroring Zero Hour's module classes. Wargrid's optional row keys are cheaper and already work.
- a test-matrix generator for new commands.
- a generated coverage ledger. The tables above are the map; package state stays in [STATUS](../STATUS.md).

## Per-unit findings

Written 2026-11-28 from `python3 tools/zh_generals.py port <Object>` for the 17 batch A signature units (sheets in `build/zh_mechanics/`, never committed). Helix is an aircraft and not batch A. Values come from the INI dump and are cited as `file:line` of the retail INI (`americavehicle.ini`, `chinavehicle.ini`, `glavehicle.ini`, `weapon.ini`, `system.ini`, `weaponobjects.ini`); no INI blocks are pasted. Class citations are `GeneralsGameCode` at **`967a361d7`**, the revision checked out on 2026-11-28 (the sections above were re-checked at that revision; see the [systems note](zh-mechanics-systems.md#re-check-record-2026-11-28)), under `GeneralsMD/Code/GameEngine/Source/GameLogic/Object/`. Object names: Ambulance is `AmericaVehicleMedic`, Toxin Tractor is `GLAVehicleToxinTruck`, Combat Cycle is `GLAVehicleCombatBike`.

**Checked by hand against the dump or the source** (not only the generator): the Overlord upgrade, command-set and conflict lines (`chinavehicle.ini:347-381`) and its weapon and armour sets; the Crusader drone modules (`americavehicle.ini:1487-1499`) and the drone's `UpgradeDie` (`:938-939`); the Battle Bus second-life keys (`glavehicle.ini:6291-6320`) against the module's field table in `Behavior/SlowDeathBehavior.cpp:129-130` and `Contain/TransportContain.cpp:110`.

**Dump and sheet limits found while doing this** (the sheets do not show them):
- Weapon-side object creation lists are not followed: `ProjectileDetonationOCL` (Dragon fire wall `weapon.ini:2944`, Nuke Cannon radiation `:3799`) and `FireOCL` (Inferno fire field `:3770`) create the field objects, and a sheet lists none of them. Projectile objects are not resolved either (the Inferno shell's `FireWeaponWhenDeadBehavior`, `weaponobjects.ini:5055`).
- `PayloadTemplateName` is not an OCL, so the Avenger's laser turret object (`americavehicle.ini:2281`, weapons `:2325-2326`) is missing from its sheet.
- A module that moves an object into a later weapon set is only visible through the weapon sets: Dragon, Inferno and Humvee upgrades act through `WeaponSetUpgrade`, with no key naming the weapon.
- Fields that matter and live in one place: the field objects `FireWallSegment` (`system.ini:1604`), `FireFieldSmall` (`:1694`) and `RadiationFieldMedium` (`:2255`).

### America

**Crusader** (`americavehicle.ini:1371-1591`)
- Three drone upgrades sit in one `ObjectCreationUpgrade` each, listing the other two in `ConflictsWith` (`:1487-1499`); one drone per vehicle. Costs: Scout 100, Battle 300, Hellfire 500 (`upgrade.ini:198,207,216`). The command card has exactly those three buttons (`commandbutton.ini:2926,2936,2946`).
- The drone is a separate object slaved to its master (`SlavedUpdate`, ranges 35 guard, 75 attack, 8 repair; `americavehicle.ini:898-904`). Its `UpgradeDie` removes the upgrade from the master (`:938-939`), so a killed drone can be bought again.
- Pilot ejection on death (`EjectPilotDie`, `:1565-1568`) for veteran and above; `CompositeArmor` adds 100 health to the tank (`:1510-1512`).
- The drone armour upgrade `Upgrade_AmericaDroneArmor` (`:892`) adds health to the drone, not to the tank.

**Paladin** (`americavehicle.ini:1812-2053`)
- `PointDefenseLaserUpdate` (`:1971-1976`): targets ballistic and small missiles first and infantry second, scan every 500 ms over 120 range, laser 100 damage at range 65 (`weapon.ini:377`). Class: `Update/PointDefenseLaserUpdate.cpp:123-154` scans only every `ScanRate` frames and tracks the chosen target in between.
- Same three drone upgrades as the Crusader (`:1980-1992`); the Paladin's own gun is `PaladinTankGun` 60 damage, range 150 (`weapon.ini:349`), the same shape as the Crusader's.
- Wargrid hook: a laser that intercepts is a second weapon on a timer that targets projectiles, not units; it needs S3 (projectiles) first.

**Avenger** (`americavehicle.ini:2375-2621`)
- Two lasers: `ModuleTag_Laser_One` scans every frame (`ScanRate = 0`, `:2531`), `_Two` every 100 ms (`:2539`), both range 200 and missiles only (`:2530,2538`). Class cites the same scan loop (`PointDefenseLaserUpdate.cpp:123-154`).
- The anti-ground guns are not on the tank: `OverlordContain` with one `PORTABLE_STRUCTURE` slot and `PayloadTemplateName = AmericaTankAvengerLaserTurret` (`:2545-2549`) put a turret object inside it. The tank itself has a target designator (`AvengerTargetDesignator`, `weapon.ini:485`, status damage `FAERIE_FIRE`) and a dummy air weapon.
- Armour `AvengerArmor`, health 300; cost 2000 (`:2375` header).

**Humvee** (`americavehicle.ini:3-270`)
- `TransportContain`: 5 infantry slots, `PassengersAllowedToFire`, `GoAggressiveOnExit` (`:172-180`). Passenger fire is a contain setting, not a weapon of the Humvee.
- The TOW upgrade (`Upgrade_AmericaTOWMissile`, cost 800, `upgrade.ini:90`) flips the weapon set to `PLAYER_UPGRADE` (`:90`), which swaps the dummy secondary for a ground missile and adds an air missile (`:85-90`; `weapon.ini:619,648`). One upgrade, two weapon slots.
- Drone upgrades as above (`:184-196`).

**Ambulance** (`americavehicle.ini:502-755`)
- Healing is two `AutoHealBehavior` modules: 4 per second to infantry in 100 radius and 5 per second to vehicles in 100 radius, skipping itself and aircraft (`:732-745`). Inside, passengers regenerate 25 percent per second (`TransportContain`, `:649`).
- The cleanup power `CleanupAreaPower` is a special power button (`commandbutton.ini:2201`) that sends the unit up to 300 away (`:630`); `CleanupHazardUpdate` also scans for hazards by itself every second at 100 range (`:622-624`).
- It has no gun of its own: the weapon is `AmbulanceCleanHazardWeapon`, damage type `HAZARD_CLEANUP` (`weapon.ini:2847`), so hazard cleanup is a weapon aimed at a field object.

**Microwave Tank** (`americavehicle.ini:2637-2841`)
- Three weapons: a building disabler (`SUBDUAL_BUILDING`, range 200, `weapon.ini:5766`), a garrison clearer (`KILL_GARRISONED`, range 125, `:5787`) and an area emitter that hits only ground enemies (`MICROWAVE`, radius 100, `:5807`; `RadiusDamageAffects = ENEMIES NOT_AIRBORNE`).
- `FireWeaponUpdate` fires the emitter by itself, with `ExclusiveWeaponDelay = 1000` (`:2826-2827`); the other two are the weapon set (`:2687`).
- Disable works through subdual damage on the target's body (cap, heal rate and heal amount per body, e.g. the Overlord `chinavehicle.ini:312-314`); Wargrid needs a subdual meter on bodies, not a stun flag.

### China

**Overlord** (`chinavehicle.ini:197-443`)
- Three add-ons, one `ObjectCreationUpgrade` each, mutually exclusive through `ConflictsWith` (`:347-363`); costs 1200 (Gattling), 500 (Propaganda), 400 (Bunker) (`upgrade.ini:611,621,631`). Each add-on is a separate object placed into the `OverlordContain` slot (`Contain/OverlordContain.cpp`); the card swaps through three `CommandSetUpgrade` modules (`:369-381`).
- The Gattling add-on is its own turret with its own weapons and a `StealthDetectorUpdate`; the main gun's secondary dummy weapon appears only in the upgraded weapon set (`:258`). The add-on object reacts to `Upgrade_ChinaChainGuns` itself (`WeaponBonusUpgrade`, `chinavehicle.ini:576`), so an upgrade can act on the child as well as the parent.
- Propaganda tower: `PropagandaTowerBehavior` radius 150, pulse every 2000 ms, heal 1 percent per second, higher with `Upgrade_ChinaSubliminalMessaging` (sheet, `chinavehicle.ini:664-668`). Class: `Behavior/PropagandaTowerBehavior.cpp:176,321-323` picks the plain or upgraded rate per pulse. Bunker: 5 infantry slots that fire from inside (`:758-760`).
- Nuclear Tanks upgrade (cost 2000) acts on two modules here: a death weapon (`:331`) and a locomotor set (`:334`).

**Dragon Tank** (`chinavehicle.ini:785-1015`)
- Two weapons in one turret: the flame stream (`DragonTankFlameWeapon`, range 75, 10 damage, `weapon.ini:2904`) and the fire wall (range 25, `:2931`) on a card button that fires the secondary slot (`commandbutton.ini:2060`). The fire wall drops `OCL_FireWallSegment` at the detonation (`:2944`); a segment lives 4000 ms and burns 4 damage per 250 ms in radius 10 (`system.ini:1632-1637`; `weapon.ini:3316`).
- Black Napalm switches both to upgraded versions through the weapon set (`:847`; damage 12.5, `weapon.ini:2960,2987`).
- Wargrid hook: S4 ground field with a lifetime and a periodic weapon; the segment is a plain object, not a special structure.

**Inferno Cannon** (`chinavehicle.ini:1225-1401`)
- A 300 range artillery shell, 30 damage, 4000 ms between shots (`weapon.ini:3709`). The shell carries a `FireWeaponWhenDeadBehavior` that fires `SmallFireFieldCreationWeapon` (`weaponobjects.ini:5055`), whose only job is a `FireOCL` (`weapon.ini:3770`) creating `FireFieldSmall`: 2500 ms, 5 damage per 250 ms, radius 30 (`system.ini:1715-1720`; `weapon.ini:3368`).
- Black Napalm swaps the shell for an upgraded one (`:1380`; `weaponobjects.ini:5067`).
- The weapon sets no minimum range; the shell flies an arc (`DumbProjectileBehavior` heights, `weaponobjects.ini:5034-5039`), which is S3.

**Nuke Cannon** (`chinavehicle.ini:1411-1694`)
- `DeployStyleAIUpdate`: pack and unpack take 3333 ms each, turrets work only when deployed and must centre before packing (`:1629-1633`). Header: `Include/GameLogic/Module/DeployStyleAIUpdate.h:85`.
- Minimum range 150 (`weapon.ini:3790`), damage 400 with a 60 secondary radius and infantry scatter 30 (`:3784-3788`), and a 10 000 ms reload. The shell leaves a 30 s radiation field (`ProjectileDetonationOCL = OCL_RadiationFieldMedium`, `:3799`; `system.ini:2282-2287`), 15 damage per 750 ms in radius 50 (`weapon.ini:3575`).
- Neutron shells are a second weapon in the weapon set, picked by `SWITCH_WEAPON` buttons (`commandbutton.ini:1846,1856`) and unlocked by `Upgrade_ChinaNeutronShells` (cost 2500); the neutron shell uses `NeutronBlastBehavior` with radius 70 and no airborne effect (`weaponobjects.ini:4990-4991`).

**ECM Tank** (`chinavehicle.ini:2297-2454`)
- Two weapons: a vehicle disabler (24 `SUBDUAL_VEHICLE` per 100 ms at range 200, `weapon.ini:5825`; button `commandbutton.ini:990`) and a missile jammer (100 `SUBDUAL_MISSILE` in radius 150, range 15, `:5845`). `FireWeaponUpdate` runs the jammer by itself (`chinavehicle.ini:2441-2442`).
- The jammer is a subdual-type weapon (`SUBDUAL_MISSILE`), the same damage channel as the vehicle disable. The tank has no deflection module; what a subdued missile does is in the missile's own modules, not read.
- `AutoAcquireEnemiesWhenIdle = No` (`:2398`): the disabler only fires on a player order.

**Troop Crawler** (`chinavehicle.ini:1022-1217`)
- `TransportContain` with 8 slots and an initial payload of 8 Red Guards (`:1159-1160`), 10 percent per second regeneration inside (`:1162`); `AssaultTransportAIUpdate` drives the squad (`MembersGetHealedAtLifeRatio = 0.5`, `:1151`; header `Include/GameLogic/Module/AssaultTransportAIUpdate.h:80`; behaviour in the [systems note](zh-mechanics-systems.md#smaller-additions)).
- The weapon is a marker (`TroopCrawlerAssault`, damage type `DEPLOY`, 0.00001 damage, `weapon.ini:3676`): its hit starts the assault, which sends healthy passengers out at the target (`Object/Weapon.cpp:2610-2620`). It also detects stealth (`StealthDetectorUpdate`, `:1131`).
- Wargrid already has transports with passengers firing; the new parts are the pre-filled payload and the assault order.

### GLA

**Toxin Tractor** (`glavehicle.ini:3341-3733`)
- Stream gun (`POISON`, range 100, `weapon.ini:3016`) and a ground sprayer (range 15, radius 75, `:3066`) on a card button (`commandbutton.ini:1888`). Both come in plain, upgraded and two crate-level variants (`weapon.ini:3041-3291`): twelve weapon entries that differ only in damage (stream 10, 12.5, 15, 20; sprayer 2 to 4).
- `FireOCLAfterWeaponCooldownUpdate`: after at least 4 shots in the secondary slot it creates a poison field whose life is 10 s per second spent firing, capped at 180 s (`glavehicle.ini:3698-3703`). Class: `Update/FireOCLAfterWeaponCooldownUpdate.cpp:186-200`. The field is `PoisonFieldMedium` (`system.ini:1823`, 2 damage in `weapon.ini:3439`).
- Anthrax Beta (cost 2500) swaps field, death weapon and weapon set; its `Upgrade_Veterancy_HEROIC` trigger names an upgrade the dump does not define, so heroic rank is a trigger source too. It dies leaving a toxin shell (`:3715-3722`).
- Junk Repair heals 2 per second (`:3686-3688`).

**Scorpion** (`glavehicle.ini:3-263`)
- Main gun 20 armour piercing, 1000 ms (`weapon.ini:102`). The Rocket upgrade (cost 1000, `upgrade.ini:485`) fills the empty secondary with a missile of 100 damage, one per 15 s (`weapon.ini:133`, `ClipSize 1`, `ClipReloadTime 15000`).
- The weapon sets are the crate-level matrix (`CRATEUPGRADE_ONE`, `_TWO` times `PLAYER_UPGRADE`, `:111-136`): six sets for one unit. A level-up branch for salvage tiers has to express this matrix as data.
- Junk Repair 2 per second (`:205-207`).

**Marauder** (`glavehicle.ini:5564-5816`)
- The same gun three times by tier: 2000 ms and speed 300, 1500 ms and 400, then 750 ms with a two-shot clip and 500 (`weapon.ini:17,46,74`). Tier is a weapon-set flag, no upgrade involved (`:5694-5703`).
- Health 500; needs a science and the Arms Dealer (header). Junk Repair as above.
- This is the clearest example of why salvage tiers should be a weapon-set selector over data, not an upgrade chain.

**Battle Bus** (`glavehicle.ini:6023-6378`)
- Second life: the body is `UndeadBody` with `SecondLifeMaxHealth = 650` (`:6261`), and `BattleBusSlowDeathBehavior` carries the first-death effects (probability weight 5, plus 20 percent per overkill percent, `:6291-6292`). Class: `Body/UndeadBody.cpp:76-134` turns lethal damage into a full heal to the second-life health and sets the `SECOND_LIFE` armour flag, then rolls `GameLogicRandomValue` over the slow-death modules (a random draw); `Behavior/BattleBusSlowDeathBehavior.cpp:127-149` then runs the start effects and stops the AI.
- The second life uses its own armour set (`SECOND_LIFE`, structure armour, `:6195-6217`) and passes 50 percent of damage to passengers (`:6300`). The model state is `SECOND_LIFE` (`BattleBusSlowDeathBehavior.cpp:204`).
- `TransportContain`: 8 infantry slots, passengers fire, `WeaponBonusPassedToPassengers` and `ArmedRidersUpgradeMyWeaponSet` (`:6311-6320`); the bus has only dummy weapons (`weapon.ini:8417,6595`).

**Combat Cycle** (`glavehicle.ini:501-1416`; the sheet's range also spans the cycle's variant objects)
- `RiderChangeContain` with one slot and seven rider kinds, each mapping to a model state, weapon-set flag, status and command set (`:1348-1354`). Class: `Contain/RiderChangeContain.cpp:211-234` applies those four on entry. The weapon set follows the rider (`:1146-1166`).
- The Terrorist rider adds a suicide death weapon on `STATUS_RIDER5` (`:1377-1380`, `weapon.ini:2288`) and a slower locomotor set (`:1352`); stealth comes from the rider (`StealthUpdate UseRiderStealth`, `:1384`); Jarmen Kell gets a pilot-kill secondary (`weapon.ini:918`).
- `CLIFF_JUMPER` (header) is the traversal flag the catalogue lines list as not mapped.
- Wargrid hook: rider change is one object swapping weapon set, command set and locomotor on a contain event; a rider is not a second unit.

## Risks

- **Performance.** Combat stress, horde plumbing and 3v3 rows already exceed budget ([performance ledger](performance.md)), and projectiles and fields are per-tick objects. Mitigations:
  - bucket fields on a grid;
  - stagger aura and point-defence searches by id;
  - gate every system on its benchmark row.
- **Determinism.** Point-defence re-scan delay, scatter, ECM redirect and salvage chances need simulation randomness in a fixed draw order. Every new draw shifts later ones, so trace re-pins come in planned batches.
- **Trace churn.** Travelling shots and turret aiming share one re-pin of every combat trace. The overkill-guard spike comes first in batch A and may shift the random stream again. Do both in T1, before any T3 package depends on stable traces.
- **Online compatibility.** Mixed revisions are now refused for test builds and releases; only a local non-`-dev` export can still mix ([Online play](#online-play-lockstep-wire-and-relay)).
- **HUD space.** A Crusader card has three drone cells plus orders, and an Overlord swaps its card after an add-on. The card layout test must cover the largest card per faction.
- **Selection panel.** The kind-row cap (the seventh selectable kind, [layout reference](hud-v5-layout.md)) counts drones only if they are selectable. Fields never count.
- **Scope creep.** The catalogue is a roster several times the size of M7. Hold the blueprint's rule of packages of two or three units, each with its own playable slice and owner match.

## Open points for the owner

Scope and taste only.

1. Is the data-driven command card part of T1, or a HUD package of its own before it?
2. Within each faction gate, which signature comes first? Recommendations: the Paladin laser for USA, Overlord add-ons for China, salvage tiers for the FRC.
3. Look rounds: one per visual family across all factions (fewer rounds, earlier), or per faction with its gate (later, more context)?
