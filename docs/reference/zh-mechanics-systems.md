# Zero Hour mechanics: design input per shared system

Input for the ground batch A1 design: for each shared system of the [mechanics preparation](zh-mechanics-prep.md) (S1 upgrades, S2 status effects, S3 projectiles, S4 ground fields, the command card, the online path, and the smaller additions), what Zero Hour does in its source, where it would attach in Wargrid, which random draws and costs it brings, and which departures are worth recording. It is not the A1 spec and holds no test lists. Everything Wargrid-side is *proposed* unless it quotes a decision; decided constraints are quoted, never reopened. Open design points go to the question file (D4), not here.

Sources:
- Zero Hour: the fork `~/projects/GeneralsGameCode` at **`967a361d7`** (checked out 2026-11-28). Paths are under `GeneralsMD/Code/GameEngine/` unless they start with `Core/`; `Object/` is short for `Source/GameLogic/Object/`. INI values come from the local dump (`python3 tools/zh_ini.py dump`), cited `file:line` of the retail INI.
- Wargrid: `main` at **`38dde7f8`** (read with `git show`), since the A1 packages start from `main`, not from this branch. Line numbers were first read at `2cd94feb`; `game/`, `relay/`, `tools/` and `.github/` are unchanged between the two.
- Decisions: [batch A systems](design-answers-2026-11-08.md#ground-batch-a-systems-user-2026-11-09), [veterancy](design-answers-2026-11-08.md#veterancy-ground-batch-a) and [turret aiming](design-answers-2026-11-08.md#turret-aiming-user-2026-11-10-impact-note) answers.

## Rules every system shares

- **Time.** Zero Hour runs 30 logic frames per second; Wargrid runs 30 ticks per second (`skirmish.gd:12`), so one frame is one tick. Integer INI durations become frames as `ceil(ms * 30 / 1000)` (`parseDurationUnsignedInt`, `Core/GameEngine/Source/Common/INI/INI.cpp:1816-1820`); `parseDurationReal` (`:1808-1811`) does not round. Use the same rounding when converting values.
- **Zero Hour's random draws are mostly integer.** `GameLogicRandomValue(lo, hi)` returns an `Int` (`Core/GameEngine/Include/GameLogic/LogicRandomValue.h:33,39`), so a call like `GameLogicRandomValue(0, 2*PI)` picks one of seven headings, and a jam offset of `(-scatter, scatter)` is a square of integer steps. With the fork's non-retail build a degenerate range (`lo >= hi`) consumes no draw (`Core/GameEngine/Source/Common/RandomValue.cpp:274-275`).
- **Wargrid's draws** go through `next_random()` (`simulation.gd:76`); every extra draw shifts every later one ([determinism rules](determinism-rules.md)). Today's draw sites are horde first checks (`horde.gd:13`), infantry scatter (`combat.gd:504`, `:514`) and salvage crates (`salvage.gd:15`, `:48`). A new draw is a re-pin; a draw Zero Hour spends on something the player cannot see is a candidate departure (listed per section).
- **No trigonometry.** `sqrt` is the only allowed float function, so directions, arcs, lead and fire-wall lines are built from normalised vectors, not angles.
- **Snapshot for free, hash ring by choice.** `_snapshot()` (`simulation.gd:863`) copies whole unit dictionaries (`_entity_copy`, `:773-778`) and whole player dictionaries (`_player_snapshots`, `:943-955`), so any new key on a unit or player enters the lockstep digest without extra code. New top-level state follows the `crates` and `chases` pattern: a key added only when non-empty (`:873-874`), which keeps today's pinned digests unchanged until the system is used. The per-tick ring (`_tick_hash`, `:699-729`) reads only tick, RNG, unit id/owner/hp/position, building id/hp/work/head-of-queue work, source id/boxes and player id/credits, and is off in offline matches (`:731`); each system below says whether that is enough.
- **Two damage passes today.** Units fire in `Combat.fire` (`combat.gd:353`; deaths `:372-387`: killers, salvage crate, death count, death event, `remove_object`). Building defences fire right after in `Combat.fire_defences` (`:392-426`, `simulation.gd:686-687`), with their own damage dictionary, retaliation trigger and a death loop without killers or `Salvage.on_death`. A transport's death also removes its riders (`containers.gd:189`, `:215-217`). *Proposed:* one shared **post-pass** after both, between `simulation.gd:687` and `_evaluate_match` (`:690`): projectile impacts, field pulses and effect ticks sum into one damage dictionary and die through one death helper with `Combat.fire`'s hooks. Defence kills then gain killers but no crates and no rank: settled in [D4](../questions/next-zh-mechanics.md) Findings.
- **View rows.** `view_rows.gd` packs units into columns; its `flags` byte uses bits 1 to 64 (`view_rows.gd:5-11`), so one bit is left. Status display needs a new column, not more flags.

## S1 Upgrades

### Zero Hour

- **Templates.** `UpgradeTemplate` (`Include/Common/Upgrade.h:159`; fields `Source/Common/System/Upgrade.cpp:115-128`): `Type` `PLAYER` or `OBJECT`, `BuildCost`, `BuildTime`. Build frames are `BuildTime * 30` with no power modifier (`Upgrade.cpp:155-166`, a `@todo` at `:164`). Each upgrade is one bit in a mask (`:379-386`).
- **Veterancy is an upgrade source.** Three hidden object upgrades `Upgrade_Veterancy_VETERAN/ELITE/HEROIC` are created at start (`Upgrade.cpp:258-277`), and a rank change re-runs the upgrade modules (`Object/Object.cpp:3176-3184`). That is why the Toxin Tractor's `Upgrade_Veterancy_HEROIC` trigger has no INI definition.
- **Modules fire once.** `UpgradeMux::wouldUpgrade` (`Object/Upgrade/UpgradeModule.cpp:124-156`) fires when the combined mask (player upgrades OR object upgrades, `Object.cpp:2520-2549`) holds any trigger (all with `RequiresAllTriggers`) and none of `ConflictsWith`, and the module has not run yet. `RemovesUpgrades` runs before the effect (`:159-166`).
- **Conflicts block activation only.** They never undo an effect that already ran. `Object::affectedByUpgrade` (`Object.cpp:4603-4628`) asks whether any module would still fire; a conflicting upgrade already owned makes it false, which is the "greyed" state of an object-upgrade button.
- **Removal re-arms, never undoes.** `Object::removeUpgrade` clears the bit and resets the modules; the source says it is "not removing anything in the sense of undoing the effects" (`Object.cpp:4650-4663`). `UpgradeDie` calls it on the drone's producer (`Object/Die/UpgradeDie.cpp:58-87`), so the host can buy the drone again and its `ObjectCreationUpgrade` spawns a new one.
- **Later objects get player upgrades.** `initObject` runs the modules (`Object.cpp:534`), and a completed player upgrade runs them on every object of the player (`Source/Common/RTS/Player.cpp:3117-3144`).
- **Queueing** (`Object/Update/ProductionUpdate.cpp`):
  - refused when the queue is full, the object already has it or is no longer affected, it is already queued here, the button is not on the object's command set (`canProduceUpgrade`, `Object.cpp:6317-6333`), or a player upgrade is already complete or in production anywhere (`:261-325`, `:292-294`);
  - the cost is withdrawn at queueing (`:303-304`);
  - the queue is shared with units and serial (`:572`);
  - cancel refunds in full at any progress (`:1054-1084`, `:1068`);
  - the building's death refunds every queued entry (`onDie`, `:1146-1153`), while a completed player upgrade stays.
- **Effects** (`Object/Upgrade/`):
  - `WeaponSetUpgrade`, `ArmorUpgrade` and `LocomotorSetUpgrade` each set one flag that the weapon, armour or locomotor set chooser reads (`WeaponSetUpgrade.cpp:51-57`, `ArmorUpgrade.cpp:87-98`, `LocomotorSetUpgrade.cpp:52-57`); the flag is one-way.
  - `WeaponBonusUpgrade` sets the `PLAYER_UPGRADE` bonus condition (`WeaponBonusUpgrade.cpp:86-92`).
  - `MaxHealthUpgrade` has four modes, `SAME_CURRENTHEALTH` (default), `PRESERVE_RATIO`, `ADD_CURRENT_HEALTH_TOO` and `FULLY_HEAL` (`Include/GameLogic/Module/BodyModule.h:73-93`, `Object/Body/ActiveBody.cpp:903-954`).
  - `CommandSetUpgrade` swaps the card (`CommandSetUpgrade.cpp:67-103`).
  - `ObjectCreationUpgrade` runs an object creation list once (`ObjectCreationUpgrade.cpp:92-99`).
- **Prerequisites for upgrades** are only money and a science (`Core/GameEngine/Source/GameClient/GUI/ControlBar/ControlBarCommand.cpp:1220-1285`); there is no building prerequisite beyond the button being on that building's card.
- **No random draws** in the upgrade or queue code.

### Decided constraints

- "Researched upgrades stay when the building that researched them is destroyed."
- "Add-ons die with their vehicle."
- "Prerequisites are checked only at queueing: queued units finish after the prerequisite is lost, new orders are refused until it is rebuilt."
- Veterancy: "Four levels: Regular, Veteran, Elite, Heroic"; "XP only from kills, per unit type"; bonuses "damage 110/120/130 %, rate of fire 120/140/160 %, max health 120/130/150 %"; "current health keeps its ratio".

### Wargrid hooks (*proposed*)

- **Data:** an `UPGRADES` table in `definitions/shared.gd` (`scope`, `cost`, `ticks`, `prerequisite`, `conflicts`), and an optional `upgrades` row key of `{on, effect, …}` entries, as in the prep note. The closed effect enum mirrors the modules above. `on` may also name a veterancy rank, which covers Zero Hour's veterancy-as-upgrade trick without a hidden upgrade.
- **Queue:** reuse `building.queue` with an entry `{id, upgrade, paid_cost, work}` beside unit entries, through `Production.enqueue`, `cancel` and `refund_all` (`production.gd:8-26`). This keeps Zero Hour's serial shared queue, charge at queueing, full refund and refund on building death, but readers that take `entry.kind` as a unit kind must branch: `production.gd:102-109`, `hud.gd:793`, `:946-948`, `:1142`, `:1177-1179`, `hud_model.gd:159-168`, `:192`, `:228-229`, `skirmish.gd:189`, `:734`, `orders.gd:653`, `sound_director.gd:272`. `_tick_hash` already reads the head entry's `work` (`simulation.gd:721-722`).
- **Unit-side queue:** Zero Hour gives every unit with object upgrades its own `ProductionUpdate` (`ControlBarCommand.cpp:1251-1255`). *Proposed:* an optional `queue` key on the unit (it reaches the snapshot through `_entity_copy`), stepped by `Production.step` after the buildings, with its head `work` added to the ring as a building's is.
- **State:** player upgrades as a sorted `upgrades` array on the player record, object upgrades as an optional `upgrades` key on the unit. Both reach the snapshot through the whole-dictionary copies. The ring sees the credits at queueing and the effects (hp, positions) afterwards, so it needs no new words.
- **Applying effects:** run the effects once when the upgrade completes and once in `Simulation.spawn` (`simulation.gd:119`), mirroring `initObject`. Hook only there: `Production.spawn_unit` and `spawn_air` both call it (`production.gd:55`, `:75`). Prefer flags read at use (`Combat.weapon_of`, `combat.gd:474`, already picks salvage tiers) over rewriting stored values. Max health is the exception, because `hp` is stored.
- **Removal:** a follower's death removes the upgrade name and re-arms the effect, like `UpgradeDie`; nothing is undone.
- **Lint:** `upgrades` and the `UPGRADES` table into `KNOWN_KEYS` (`game/tests/test_definitions_lint.gd:7`) and reference checks, with the first package that adds a real upgrade.

**Randomness:** none. **Cost:** a player upgrade's completion touches every unit of the player once; nothing runs per tick.

**Departures worth recording:**
- Zero Hour ignores power for upgrade build time, while Wargrid production slows with low power (answered: research slows at the same rate, [D4](../questions/next-zh-mechanics.md) Q6, user, 2026-11-29).
- Zero Hour routes an upgrade to "the current selection" (`Core/GameEngine/Source/GameLogic/System/GameLogicDispatch.cpp:1784-1794` ignores the producer id it is sent). Wargrid's command names its building or units, because the simulation holds no selection.

## S2 Timed status effects

### Zero Hour

Zero Hour has no single effect list. It has one mechanism per kind, and the differences matter:

| Kind | Class | Rule | Cited |
|---|---|---|---|
| Poisoned | `PoisonedBehavior` | A dose counts only if health dropped. A new dose resets the end to `now + PoisonDuration`, keeps a running tick timer (it can only move earlier) and overwrites the tick amount with the latest dose's after-armour damage. Ticks are `UNRESISTABLE`, so armour is not applied twice. Any healing cures it. | `Object/Body/ActiveBody.cpp:613-623`; `Object/Behavior/PoisonedBehavior.cpp:87-91`, `:95-100`, `:122`, `:161`, `:167`, `:169-173` |
| Burning | `FlammableUpdate` | Flame damage counts down `FlameDamageLimit` (default 20, refilled after `FlameDamageExpiration`, default 2 s). At zero the unit is aflame for `AflameDuration` and takes `AflameDamageAmount` every `AflameDamageDelay`. After `BurnedDelay` it is burned for good and never ignites again. | `Object/Update/FlammableUpdate.cpp:51-52`, `:100-129`, `:133-174`, `:198-226`, `:266-272` |
| Subdued (Microwave, ECM) | `ActiveBody` subdual meter | Subdual damage (`SUBDUAL_VEHICLE`, `_BUILDING`, `_MISSILE`, `_UNRESISTABLE`) fills a meter capped at `SubdualDamageCap`. The unit is subdued while the meter is at or above its **max health**. The meter drains `SubdualDamageHealAmount` every `SubdualDamageHealRate`, and each new hit restarts that wait. A projectile that crosses the line is jammed instead. | `Core/GameEngine/Include/GameLogic/Damage.h:119-151`, `ActiveBody.cpp:497-516`, `:1263-1341`; `Object/Helper/SubdualDamageHelper.cpp:56-86` |
| Disabled | `Object::setDisabledUntil` | Thirteen independent types, each with its own end frame; re-applying overwrites. Timed types clear in a per-frame sweep. While disabled, an update module runs only if its mask allows it (the fork's non-retail build makes the mask exclusive), so point-defence lasers and field emitters stop; a propaganda tower keeps updating to remove its bonuses. A subdued unit cannot attack. | `Include/Common/DisabledTypes.h:42-60`, `Object.cpp:2203-2211`, `:2427-2442`, `:3298-3299`; `Source/GameLogic/System/GameLogic.cpp:3870-3879`, `:3932-3941`; `Include/GameLogic/Module/PropagandaTowerBehavior.h:92-95` |
| Status damage (Avenger designator) | `StatusDamageHelper` | One timed status at a time. The same status resets the timer, and a different one replaces it. The Avenger re-paints every 200 ms with a 200 ms status. The rate-of-fire bonus (+50 %, `gamedata.ini:327`) sits on the *shooter* and is re-checked only when it fires. | `Object/Helper/StatusDamageHelper.cpp:80-93`, `Object/FiringTracker.cpp:85-100`; `weapon.ini:485-500` |
| Weapon bonus (propaganda, horde, rank, upgrades) | `Object::setWeaponBonusCondition` | Bit flags, so two sources of one condition do not stack and the first to clear wins. Different conditions add (125 % and 150 % make 175 %). Any flag change restarts the running reload from now with the new delay. | `Object.cpp:4848-4871`; `Object/Weapon.cpp:1913-1933`, `:2051-2090`, `:3581-3624` |

### Decided constraints

- "Hazard damage follows Zero Hour's armour table: tanks 25 % poison and 50 % radiation, trucks 50 % poison, buildings 1 % poison and 0 % radiation, Hazmat troops immune."
- Veterancy: "Elite and Heroic self-heal 10 HP per 1000 ms, starting 5000 ms after the last hit."
- Refresh versus stacking is a per-effect rule and is not decided ([prep note S2](zh-mechanics-prep.md#s2-timed-status-effects)); open as D4 Q7. The table above gives each kind's Zero Hour default.

### Wargrid hooks (*proposed*)

- **State:** an optional `effects` dictionary on the unit or building record, keyed by kind, each `{until, next, amount, source}`. Units reach the snapshot through `_entity_copy`, buildings whole through `_sorted_copies` (`simulation.gd:872`, `:935-941`); the Microwave subdues buildings too. Subdual is a meter (`subdual`) beside `hp`, not an effect with an end tick. The Microwave and ECM finding in the prep note's per-unit section depends on that.
- **Stepping:** keep a sorted set of affected ids (like `_chases`, `simulation.gd:874`) so `Effects.step` never walks every unit. It runs in the shared post-pass ([Rules](#rules-every-system-shares)), after impacts and field pulses, so an effect applied by this tick's hit is first read next tick.
- **Readers:** combat reads `disabled` and the bonus flags in `Combat.plan`, `fire` and `fire_defences`; movement reads `disabled` in the move loop (`simulation.gd:667-670`); `Production.step` reads it for buildings. No reader touches another system's state.
- **Lint:** a weapon's `effect` and `subdual` fields and the kind keys for subdual cap and drain, with S3's weapon-key lint.
- **Ring:** poison and burning change `hp`, which the ring already reads. A subdual meter that has not reached its threshold yet changes nothing the ring sees; add the meter to `_tick_hash` only if a desync hunt needs it.
- **View:** one byte column of status bits (poisoned, burning, disabled, bonus, designated) in `view_rows.gd`.

**Randomness:** none. **Cost:** the affected-id set and sleep-to-next-due (Zero Hour's modules sleep to their next deadline, `PoisonedBehavior.cpp:144-151`) keep the cost proportional to affected units.

**Departures worth recording:**
- Zero Hour restarts the running reload on every bonus-flag change, so a propaganda pulse can delay a shot that was about to fire. Wargrid ships the same rule: `Combat.restart_wait` (`combat.gd:598-602`) runs on every horde-bonus change (`horde.gd:101`) and ramp-level change (`combat.gd:591`). Open as D4 Q11; the recommended default there keeps it, since dropping it re-pins the horde and ramp traces.
- Zero Hour keeps the designator bonus on the shooter until its next shot at an unmarked target. Open as D4 Q8; the recommended default there keeps Zero Hour's rule, which needs no link from target to shooters.

## S3 Projectiles

### Zero Hour

- **Two kinds of travelling shot** (`Object/Weapon.cpp`, `WeaponTemplate::fireWeaponTemplate`, `:764-1190`):
  - A weapon without `ProjectileObject` deals **delayed damage**: `distance / WeaponSpeed` frames later, at the victim's *current* position if it still lives (`:1026-1099`, `:1361-1365`). That is a bullet that cannot be dodged. A laser deals its damage at once (`:1035-1057`).
  - A weapon with `ProjectileObject` creates an object (`:1102-1161`). The damage is dealt when that object detonates (`:1609-1615`) and is credited to the launcher (`:1562-1573`).
- **Shells** (`Object/Behavior/DumbProjectileBehavior.cpp`) fly a curve fixed at launch to the victim's position, one step per frame (`:402-461`, `:579-717`); corrected 2026-12-01: retail direct-fire tank shells set `FlightPathAdjustDistPerSecond` to 100 and follow a target moving up to 100 units/s ([batch A](../questions/next-batch-a.md), Findings). They detonate on collision, at the end of the curve or at the end of their lifespan (`:465-598`).
  - What a shell hits on the way is data: `ProjectileCollidesWith` (allies, enemies, structures, walls, shrubbery, missiles) in `shouldProjectileCollideWith` (`Weapon.cpp:668-761`).
  - The intended victim is always hit; the launcher never is.
- **Missiles** (`Object/Update/AIUpdate/MissileAIUpdate.cpp`) are physics objects with ignition, fuel and a no-turn distance (`:85-104`, `:432-643`).
  - A missile that tracks a target which dies quietly destroys itself without damage, and never retargets (`:584-585`, `:793-799`).
- **Minimum range** (`Weapon.cpp`):
  - a shot inside `MinimumAttackRange` is refused (`:893-912`);
  - the attacker backs away along the line from the target to `(attackRange + minRange) / 2` plus both radii (`computeApproachTarget`, `:2093-2219`, goal `:2158-2171`).
- **Scatter:**
  - Every shot of a weapon with `ScatterRadius` (plus `ScatterRadiusVsInfantry` against infantry) draws a radius, then an angle (`Weapon.cpp:977-1021`, draws `:1005-1006`). The radius is uniform, so hits are denser near the centre.
  - With scatter, the projectile flies at the ground point, not the unit (`:1152-1156`).
  - `ScatterTarget` patterns draw without replacement and refill on reload (`:2702-2729`, `:1980-1990`).
- **Target classes:** `getVictimAntiMask` (`Object/WeaponSet.cpp:426-469`) classifies a target as small missile, then ballistic missile, then projectile, then mine, then airborne, then ground; a weapon engages only the classes in its `Anti…` flags (`:706`, `:750`, `:919`). Small missiles carry `KindOf PROJECTILE SMALL_MISSILE` (`weaponobjects.ini:2922`).
- **Point defence** (`PointDefenseLaserUpdate`, `Object/Update/PointDefenseLaserUpdate.cpp`):
  - It runs every frame while the host is not disabled (`:123-155`). It scans every `ScanRate` (`:146-153`) and otherwise only re-checks its tracked target.
  - The scan picks the closest enemy of the primary types in range, then secondary in range, then primary and secondary out of range (`:241-369`).
  - The laser **fires at its weapon's shot delay** (500 ms for the Avenger lasers, `weapon.ini:404`, `:423`), with no rate-of-fire bonus (`:199-222`). It does not fire every frame.
  - It draws a 0-3 frame re-scan delay when the target leaves range (`:182`) or dies (`:227`).
  - `PredictTargetVelocityFactor` has no effect: the predicted position is computed, then the distance is taken from the unmoved target (`:311-320`).
  - A projectile dies like any object, when the laser's damage empties its body (`RocketBuggyMissile`, 100 health, `weaponobjects.ini:2924`).
- **ECM** (`FireWeaponUpdate`, `Object/Update/FireWeaponUpdate.cpp`):
  - It fires its own weapon whenever that weapon is ready (`:91-128`), centred on the host.
  - It stays off for `ExclusiveWeaponDelay` after the host's last real shot (`:123-125`; 1000 ms on the ECM tank, `chinavehicle.ini:2441-2442`).
  - The jammer is subdual damage. A missile whose meter crosses its max health is jammed (`ActiveBody.cpp:1317-1324`). It drops its target and flies to a point offset by two integer draws in `(-DistanceScatterWhenJammed, +…)`, default 75. It keeps its warhead and detonates there (`MissileAIUpdate.cpp:811-843`, draws `:827-828`, `:617-637`).
  - Whether one pulse jams a given missile depends on its armour against `SUBDUAL_MISSILE`, which was not looked up.

### Decided constraints

- "All rockets and shells travel, the existing ones and the Patriot assist weapon included", with one re-pin of every combat trace that also covers turret aiming (blueprint Ground batch A; turret aiming answers).
- The USA defence's misses against infantry come from flight time, "no malus or miss chance", built with A1's travelling shots (F47 in `main`'s [STATUS](../STATUS.md), user, 2026-11-24).
- "A shell flies to where its target stood when it was fired; a fast unit can dodge." (Wrong: corrected 2026-12-01, no vehicle dodges a tank shell; re-decided by the user that day, [batch A](../questions/next-batch-a.md).)
- "Tank shells hit structures and walls on the way."
- "Tank shells scatter against infantry by Zero Hour's per-weapon radius (Crusader 10 units), using the simulation's seeded random."
- "A unit ordered to attack inside its minimum range backs away until the target is past it, then fires."
- "A tank's turret must point at its target before it fires."

### Wargrid hooks (*proposed*)

- **Two tiers, as in Zero Hour:**
  - a `delayed` list of `{tick, attacker, target, weapon}` for bullets, which hits the target wherever it is;
  - a `projectiles` list for rockets and shells, `{id, owner, attacker, weapon, pos, aim, speed, class, until}`.
  - Weapons gain `projectile` (`shell` or `missile`), `speed`, `min_range` and `anti` keys. Weapon keys are not linted today, so lint them with S3.
- **Tick slot:** shots launch where they fire today, in `Combat.fire` and `Combat.fire_defences` through one launch helper, so defence rockets travel too. The shared post-pass ([Rules](#rules-every-system-shares)) then runs:
  1. point defence picks and shoots projectiles;
  2. projectiles advance and resolve impacts through `_hit` and `_splash` (`combat.gd:494`, `:500`) into the post-pass `damage` dictionary;
  3. field pulses (S4) and effect ticks (S2), then the one death helper.
  Presentation gets `launch`, `impact` and `intercept` entries in `_combat_events`; it draws a dash today (`world_batch.gd`).
- **State:** both lists as top-level snapshot keys when non-empty, with their own `next_projectile_id`. They are not entities, so they cost nothing in `_tick_hash`, view rows or `_entities` walks. The ring sees an impact one flight time later through `hp`. A desync inside a flight shows a few ticks late, which is acceptable for bisection.
- **View:** shots in flight as a separate array in `view_state`, like fields (S4), so presentation draws positions instead of interpolating from `launch` events.
- **Geometry without trigonometry:** a shell's track is a straight ground segment advanced by `speed` per tick (direction normalised with `sqrt`); the arc height is presentation only. A shell checks the cells it crosses for structures and walls (decided), by walking the grid cells between the last and the next position.
- **Point defence:** bucket projectiles by grid cell each tick, as `_splash_index` does for victims (`combat.gd:523`), and stagger laser scans by id over `ScanRate` (`(id + tick) % scan == 0`).
- **Minimum range:** `Combat.plan`'s approach (`_approach`, `combat.gd:208`) gains the back-away goal at `(range + min_range) / 2`.

**Randomness:**
- infantry scatter already draws 2k+1 numbers per shot, at least 3: the `_scatter` rejection loop draws two per try (`combat.gd:512-517`, about 1.27 tries on average) and `:504` draws the radius. Its uniform direction and radius already match Zero Hour's density;
- an ECM jam draws two;
- the point-defence re-scan draws one per lost target. *Proposed* departure: replace it with a fixed delay or an id-based offset, since the player cannot see it.

**Cost:** this is the risk row. Combat stress p95 is at 161 % of budget (row auto 2871d40e in the [performance ledger](performance.md)), and every rocket becomes an object for about a second. The benchmark layout with many projectiles in flight comes before S3 ships (prep note).

**Departures worth recording:**
- *Proposed:* drop the point-defence prediction factor; it does nothing in Zero Hour.
- *Proposed:* a jammed missile's offset as a disc, not Zero Hour's integer square.
- Zero Hour's missile whose target died vanishes without damage. Open as D4 Q1; the recommended default there keeps Zero Hour's rule.

## S4 Ground fields

### Zero Hour

- **A field is an ordinary object:** `FireWeaponUpdate` firing its weapon at its own position, plus a lifetime.
  - `PoisonFieldMedium` has 100 health, `HazardousMaterialArmor`, poison every 500 ms over radius 80 for 30 s (`system.ini:1823-1876`; `weapon.ini:3439`).
  - `FireWallSegment` is immortal and unattackable, with flame damage 4 every 250 ms over radius 10 for 4 s (`system.ini:1604-1646`; `weapon.ini:3316`).
  - `LifetimeUpdate` kills at the end, so death effects run (`Object/Update/LifetimeUpdate.cpp:42-90`). `DeletionUpdate` removes silently (`Object/Update/DeletionUpdate.cpp:40-107`).
  - Both draw the lifetime between `Min` and `Max`. Every field cited here has `Min = Max`, so no draw happens in the fork's build.
- **Fields never stack, through data.** Each poison field carries a second emitter that fires `HazardFieldCoreWeapon` once at creation: 200 `HAZARD_CLEANUP` damage in radius 10 (`system.ini:1861`; `weapon.ini:3407`). Only field objects take that damage type (100 % in `HazardousMaterialArmor`, `armor.ini:764-768`; 0 % for tanks and structures, `:136`, `:574`). A new field therefore kills older fields within 10 of its centre. There is no engine rule for it.
- **Fields hurt their owner.** Created objects belong to the creator's player (`Object/ObjectCreationList.cpp:1320-1323`). Radius damage applies `RadiusDamageAffects` by relationship and skips only the source and its producer (`Weapon.cpp:1423-1480`, `:1435-1443`). The poison and fire-wall weapons list `ALLIES ENEMIES NEUTRALS`, and poison adds `NOT_AIRBORNE`. Radius damage has no falloff, only primary and secondary radii (`:1543`).
- **The fire wall is a stream.** The Dragon's fire-wall weapon fires a flame missile every 40 ms (`weapon.ini:2931-2989`). Each detonation creates one `FireWallSegment` where it lands (`ProjectileDetonationOCL`, `Weapon.cpp:972-974`; `objectcreationlist.ini:23-29`), so the line is the stream's trail. There is no offset list.
- **The Toxin Tractor's spill grows with firing time.** `FireOCLAfterWeaponCooldownUpdate` counts consecutive shots of its weapon slot. When the weapon could fire again but does not, it creates the field with a life of the seconds fired times `OCLLifetimePerSecond / 1000`, capped (`Object/Update/FireOCLAfterWeaponCooldownUpdate.cpp:97-178`, `:188-203`). The tractor sets 10000, so it gets 10 s of field per second sprayed, capped at 180 s (`glavehicle.ini:3698-3703`).
- **Fire spreads deterministically.** A burning object ignites the closest flammable object in range on every try. The only draw is the delay to the next try (`Object/Update/FireSpreadUpdate.cpp:117-180`).
- **Cleanup** is a weapon: the Ambulance attacks objects of kind `CLEANUP_HAZARD`, found by its own scan (`Object/Update/CleanupHazardUpdate.cpp:219-267`).

### Decided constraints

- "Poison and radiation fields hurt everything on the ground, own and allied units included, not aircraft."
- "A small poison field lives a fixed 10 s; a new field cleans its spot first, so fields never stack."
- The hazard armour table quoted under S2.
- "The FRC Palace's garrison cannot be cleared by flame or toxin clear-building weapons."

### Wargrid hooks (*proposed*)

- **State:** a `fields` list, one row per field `{id, owner, kind, center, radius, weapon, period, next, until}`, plus a cell bucket built from it. It is a top-level snapshot key when non-empty, not entities.
- **Creation:** from a weapon impact (S3), a death effect or an ability. A new poison or radiation field first removes every poison or radiation field whose centre lies within its clean radius (10), as Zero Hour's cleanup weapon does: all those fields share `HazardousMaterialArmor` (`system.ini:1842`, `:2270`), so poison and radiation clear each other, while fire fields have no such armour and are never cleaned. That is the decided "cleans its spot" rule, done as a rule instead of a weapon.
- **Pulses:** a field whose `next` is due runs `Combat.splash_victims` (`combat.gd:545`) with its weapon's `affects` into the post-pass damage dictionary, and poisons or ignites through S2. All pulses share one index built per tick, as `Combat.fire`'s `splash_box` does; without a passed-in index each call walks every entity and building (`:546`, `:523-538`). Fields step after projectile impacts, so a shell that creates a field does not pulse in the same tick.
- **Fire wall:** Zero Hour lays it as a stream of projectiles. Open as D4 Q2; the recommended default there is a line of segments laid along the attack direction in one tick (fewer objects, same footprint), which would be a recorded departure.
- **Toxin spill:** a per-unit counter of consecutive secondary shots and the tick they began, both on the unit, so the snapshot holds them.
- **Ring:** fields change `hp`, which the ring reads. The field list itself stays out of the ring.
- **View:** fields as a separate array in `view_state` (`simulation.gd:824` adds crates the same way).

**Randomness:** none if lifetimes are fixed, as all the cited ones are.

**Cost:** field pulses are splash queries. Periods are 8 to 15 ticks and fields start on different ticks, so 30 fields mean about 2 to 4 queries per tick over one index build. The benchmark layout with many overlapping fields comes before S4 ships.

## Command card, `upgrade` and `ability`

### Zero Hour

- **Card structure:**
  - A `CommandSet` is up to 18 numbered `CommandButton`s, 14 shown (`Core/GameEngine/Include/GameClient/ControlBar.h:413-423`).
  - A button has a `Command` type (about 35 `GUICommandType`s, `:167-224`), the upgrade, object, special power or weapon slot it acts on, and `Options` flags such as `NEED_TARGET_POS`, `NEED_TARGET_ENEMY_OBJECT`, `CHECK_LIKE`, `NOT_QUEUEABLE`, `MUST_BE_STOPPED` and `OK_FOR_MULTI_SELECT` (`:73-103`).
- **Button states** (`getCommandAvailability`, `Core/GameEngine/Source/GameClient/GUI/ControlBar/ControlBarCommand.cpp:1008-1470`): hidden, restricted (grey), not ready (clock overlay), can't afford (full colour, disabled) and active (checked).
  - For upgrades the code swaps the two labels against its own comments: owned, queued or blocked by a conflict returns can't afford, lacking money returns restricted (`:1225-1231`, `:1261-1267`). The tooltip then gives the conflict or "purchased" text (`Core/GameEngine/Source/GameClient/GUI/GUICallbacks/ControlBarPopupDescription.cpp:455-490`).
  - A disabled unit's buttons are restricted except sell, evacuate, exit, beacon delete, rally, stop and switch weapon (`:1079-1085`).
- **Messages** (`GameLogicDispatch.cpp`):
  - upgrade: `MSG_QUEUE_UPGRADE` with the upgrade's name key (`:1784-1794`);
  - fire weapon: `MSG_DO_WEAPON*` with slot, shot count and target (`:995-1005`, `:1054-1139`), which locks the weapon slot temporarily;
  - switch weapon: `MSG_SWITCH_WEAPONS` with a slot, a permanent lock (`:1077-1086`);
  - special power: `MSG_DO_SPECIAL_POWER*` with the power id, the options and an optional target object, or a location and angle (`:1156-1288`). Each member re-checks science and readiness (`Source/GameLogic/AI/AIGroup.cpp:2681-2712`).
- **Special-power timer** (`Object/SpecialPower/SpecialPowerModule.cpp`):
  - A power is ready when its frame has passed and it is not paused (`isReady`, `:292-319`). It starts on cooldown unless `StartsReady` (`:99-146`, `:399-407`), which the retail-compatible build ignores (`:401-403`).
  - Pauses are counted and extend the ready frame (`:847-891`).
  - `SharedSyncedTimer` makes the timer player-wide (`Source/Common/RTS/Player.cpp:3324-3397`).
  - Between `afc2a103f` and `967a361d7` the fork added `canDoSpecialPower()`: no use or "ready" while disabled, paused or under construction.
  - No random draws.

### Wargrid hooks (*proposed*)

- **Card as data:** a row lists `card` cells (`produce`, `upgrade:<id>`, `ability:<id>`, `order:<id>`). `HudModel.card` (`hud_model.gd:79-93`) reads them instead of growing branches. Hotkeys stay on the role grid (`GRID_KEYS`, `:68`). The HUD has four cell looks (`well`, `blocked`, `ready`, `armed`; `hud.gd:766-776`) and no cooldown or "not ready" look, so how Zero Hour's five states map onto them is D4 Q9; the "chosen, others blocked" look is a War Room question (prep note Presentation).
- **`upgrade` command:** `{building_id, upgrade}` for player upgrades, `{entity_ids, upgrade}` for object upgrades (each unit queues its own, in the unit-side queue of S1). Validation follows Zero Hour's refusal list above. Cancelling a building's entry reuses `cancel_production`; a unit-side entry needs `cancel_production` to accept a unit id, since today it requires `building_id` and refuses any id that is not a building (`simulation.gd:231`, `:307`). `_payload_fields` (`:223-241`) requires every listed field and type-checks only those, so the two `upgrade` shapes and `ability`'s optional target need explicit `_validate` branches, as `group_speed` has (`:252`).
- **`ability` command:** `{entity_ids, ability}` plus `target_id` or `target` when the ability needs one. Covers fire wall, Laser Lock, switch weapon (the Nuke Cannon's neutron shells) and toggles. Ability readiness is a per-unit `ready_tick`, paused while disabled, like `SpecialPowerModule`.
- **The wire trap goes away if the commands reuse existing field names.** `building_id`, `production_id` and `target_id` are already in both integer lists (`_COMMAND_INTS`, `wire.gd:18`; the `_validate` id list, `simulation.gd:258`), and `entity_ids` is already converted as an integer array (`wire.gd:75`). `upgrade` and `ability` are strings, and `target` stays a float pair. So neither command needs a new integer field. Any new integer field still needs both lists, or the shared list the prep note proposes.

## Online path

Re-checked at `2cd94feb`, unchanged at `38dde7f8`. The prep note's version of this section was read at `706eccba` and has been updated from this check.

- **The relay needs no change.**
  - It reads only the tick envelope: integer `seat` and `tick`, a `commands` array and the hash (`relay/envelope.go:110-116`). Messages are at most 64 KiB (`:12`).
  - `Wire.PROTOCOL` is now **3** (`wire.gd:3`; it was 2 at `706eccba`). New command types do not change the envelope, so it stays.
- **Mixed revisions.** The relay refuses a join whose `build` differs (`relay/room.go:241-242`).
  - Since `706eccba`, test builds (version ending `-dev`) send version plus commit (`playtest_settings.gd:21-27`; `launcher.gd:1369-1370`; `headless_client.gd:100`), so two different test builds never share a room.
  - Release builds still send only `application/config/version`. The release workflow refuses a tag that does not match that version (`tools/release_version.py`, run at `.github/workflows/release.yml:28`), so two releases cannot share a version. The prep note's "must make the build string change" is therefore met for releases and test builds. Only a local non-`-dev` export from an unreleased tree can still meet a release with the same version.
- **The wire layer** converts JSON floats back to integers for `_COMMAND_INTS` (`wire.gd:18`) and the `entity_ids` and `origin` arrays (`wire.gd:69-82`). A seat's own frame goes through encode and decode (`lockstep.gd:196-198`), so a missing conversion is rejected the same way on every seat: no desync, just a dead button online.
- **Test gap.** `test_wire.gd:6` still omits `enter` and `unload` from its command list. Its W0 check (`:23-28`) proves only that the listed types exist, not that every simulation type is listed. The prep note's backup B1 covers this.
- **Lockstep:**
  - `submit` stamps tick, player and sequence and refuses a frame over 64 KiB minus 256 bytes (`lockstep.gd:9`, `:79-92`);
  - commands apply sorted by `_command_before` (`simulation.gd:415`);
  - each seat records its own and its bots' rejections (`lockstep.gd:152-164`);
  - every 30 ticks a digest of the snapshot is exchanged (`lockstep.gd:43`, `:185-186`; `state_hash.gd:10`).
- **Per new command:** a `test_wire.gd` round trip with integer types, a `test_lockstep.gd` same-tick case on two seats, and `sh tools/run_netplay.sh match`. With the field reuse above, the round trip needs no `wire.gd` change.

## Smaller additions

**S5 Followers (drones).** `SlavedUpdate` (`Object/Update/SlavedUpdate.cpp`) runs its logic every 7 frames (`Include/GameLogic/Module/SlavedUpdate.h:35`).
- The drone's priorities are: repair the master when the master's health is low, then attack the master's target within `AttackRange`, then scout, then idle repair, then guard (`:209-280`).
- Guarding returns it to a pin offset from the master when it strays past 15 or past twice `GuardMaxRange`. The pin's angle is one of seven integer headings (`:711-716`, `:54-55`).
- A drone within `DistToTargetToGrantRangeBonus` of the target gives the master `DRONE_SPOTTING` (`:339-344`).
- Drones are unselectable (`:704-731`). Whether Wargrid's drones take a selection-panel row (the prep note's risk) is D4 Q10.
- When the master dies, an upgrade-made drone is disabled as unmanned and falls (`:146-161`). Its death removes the master's upgrade (S1).
- Only the Scout Drone, a batch B unit, grants `DRONE_SPOTTING` (`americavehicle.ini:1053`), and only `RangerAdvancedCombatRifle` and its cinematic copy read it (`weapon.ini:744-746`), so the bonus does nothing in batch A.
- *Proposed:* a unit key `follows`, Zero Hour's priority list as above, the logic recomputed every 7 ticks staggered by id, and the pin angle taken from the id, not drawn. The Zero Hour draws cost one per drone per state change and are invisible.

**Add-on mount.** `OverlordContain` (`Object/Contain/OverlordContain.cpp`) is a one-slot transport whose rider is a `PORTABLE_STRUCTURE`, filled at creation from `PayloadTemplateName` (Avenger, `:107-155`) or by an upgrade's OCL (Overlord).
- While a rider sits in it, every containment call is redirected to the rider's own container (`:176-194`, `:257-509`). That is how infantry enter the Battle Bunker on an Overlord.
- The rider's experience goes to the host (`:360-395`).
- When the host dies, the rider is killed first, then the transport death runs (`:204-224`).
- Only infantry and the rider may fire from inside (`:572-588`).
- *Proposed:* an `addon` key holding the child unit's id, kept apart from `contains`, with redirect for `enter` when the add-on accepts infantry. On the host's death, `remove_object` kills the add-on before `Containers.object_removed` runs.

**Auras.** `PropagandaTowerBehavior` (`Object/Behavior/PropagandaTowerBehavior.cpp`) scans allies, never structures, every `DelayBetweenUpdates` (Overlord 2000 ms, `chinavehicle.ini:664-668`).
- Each frame it heals tracked units by percent / 30 of max health and sets `ENTHUSIASTIC` (+25 % rate of fire, `gamedata.ini:322`), plus `SUBLIMINAL` with the upgrade (`:221-347`).
- Healing is sole-benefactor: a second tower cannot heal the same unit inside the first one's window (`Object.cpp:2003-2036`).
- Leaving the radius, death, sale or disable removes the bonus (`:140-146`, `:497-514`).
- The Ambulance's `AutoHealBehavior` pulses flat health every `HealingDelay` to allies in a radius. Its only draw is a random first delay per object (`Object/Behavior/AutoHealBehavior.cpp:104`, `:232-309`).
- *Proposed:* one `aura` key, heal applied once per period instead of per tick (same total), stagger by `(id + tick) % period` instead of the random first delay, and the bonus as an S2 flag.

**Death effects.** Three mechanisms:
- `FireWeaponWhenDeadBehavior` fires a weapon at the death position. It checks its upgrade trigger, death type, rank and status, skips objects under construction, and re-checks conflicts at death (`Object/Behavior/FireWeaponWhenDeadBehavior.cpp:78-113`).
- `CreateObjectDie` spawns a replacement, optionally carrying the old health (`Object/Die/CreateObjectDie.cpp:55-161`).
- `SlowDeathBehavior` picks one of the object's slow-death modules by weighted roll, **one draw per death**, plus delay and fling draws (`Object/Behavior/SlowDeathBehavior.cpp:480-515`, `:256-258`).

The Battle Bus's `UndeadBody` turns the first lethal hit into a full heal to `SecondLifeMaxHealth`. It sets the `SECOND_LIFE` armour and runs the same weighted roll itself (`Object/Body/UndeadBody.cpp:81-148`, draw `:134`). Unresistable damage bypasses the second life.

*Proposed:* an `on_death` key evaluated in the shared death helper ([Rules](#rules-every-system-shares)) beside `Salvage.on_death` (`combat.gd:384`), and a second life as a unit flag checked before `remove_object`. With one slow-death choice per kind there is nothing to roll, so Wargrid needs no draw.

**Deploy.** `DeployStyleAIUpdate` (`Object/Update/AIUpdate/DeployStyleAIUpdate.cpp`) has **no button**: the unit deploys by itself when it attacks a target in range or idles on guard, and packs when it is given a path (`:106-225`).
- Unpack and pack take `UnpackTime` and `PackTime` (Nuke Cannon 3333 ms each, `chinavehicle.ini:1629-1630`).
- A reversed transition resumes from where it was (`:297-311`).
- During a transition the unit can neither move nor fire (`:240-271`).
- The prep note's "card toggle" for deploy is therefore a Wargrid choice, not Zero Hour's behaviour; open as D4 Q4.

**Rider change.** `RiderChangeContain` (`Object/Contain/RiderChangeContain.cpp`) maps up to eight rider kinds to a model state, weapon-set flag, status, card and locomotor set, applied on entry (`:69-92`, `:185-265`).
- A new rider evicts the old one. Veterancy passes from the rider to the bike and back (`:306-312`).
- A rider who leaves scuttles the bike: it is unselectable and dies after `ScuttleDelay` (`:320-379`).
- A rider dies with the bike (`:273-277`).
- *Proposed:* the rider table as a row key, the swap done in `Containers` on board and exit.

**Assault transport** (Troop Crawler, `Object/Update/AIUpdate/AssaultTransportAIUpdate.cpp`). An attack order makes the transport fire a dummy `DEPLOY` weapon that marks the target (`Weapon.cpp:2610-2620`).
- Passengers at full health then leave and attack. Wounded ones, below `MembersGetHealedAtLifeRatio`, return to heal inside (`:269-315`, `:406-431`).
- On the transport's death the members keep the original order (`:454-475`). It draws nothing.

## Randomness and cost at a glance

| System | Zero Hour draws | *Proposed* Wargrid draws | Per-tick cost driver |
|---|---|---|---|
| S1 upgrades | none | none | none (completion walks the player's units once) |
| S2 effects | none | none | affected-id set only |
| S3 projectiles | scatter 2 per shot; jam 2; point-defence re-scan 1 per lost target | scatter 2k+1 (exists); jam 2 | projectiles in flight, point-defence scans over buckets |
| S4 fields | lifetimes (none when Min = Max); fire spread delay | none | splash query per due field |
| S5 followers | pin angle, wander, repair timers | none (id-based) | station recompute every 7 ticks, staggered |
| Auras | first heal delay (AutoHeal) | none (id stagger) | one radius query per aura per period |
| Death effects | one weighted roll per death; delays; flings | none with one slow death per kind | death loop only |

## For the question file

Points this note surfaces that the [batch A answers](design-answers-2026-11-08.md#ground-batch-a-systems-user-2026-11-09), the answered [next-batch-a questions](../questions/next-batch-a.md) and the blueprint do not settle. Each is asked in [D4](../questions/next-zh-mechanics.md) with the Zero Hour default and a recommendation; this note decides none of them:
- missile whose target died (Q1); fire wall as a laid line or a stream (Q2); Toxin Tractor spill size and life (Q3); Nuke Cannon deploy (Q4);
- fire spread in A1 (Q5); low power and upgrade research (Q6); poison refresh per kind (Q7); designator bonus after the paint (Q8);
- button states and a "not ready" look (Q9); drones in the selection panel (Q10); reload restart on a bonus change (Q11).
- Defence kills and salvage crates: settled in D4 Findings, no crates and no rank.

## Re-check record (2026-11-28)

- Zero Hour citations in the prep note's sections before "Per-unit findings" were read at `afc2a103f`. Between that revision and `967a361d7` only one cited file changed: `Object.cpp` gained a line at `:1858`, so `affectedByUpgrade` moved from `:4602-4626` to `:4603-4628`.
- Corrected from the prep note:
  - `PoisonedBehavior` refresh is `:167` (duration) and `:169-173` (tick timer);
  - the jam call is `ActiveBody.cpp:1317-1324`;
  - the exclusive delay is `FireWeaponUpdate.cpp:123-125`;
  - the point-defence laser fires at its weapon delay, not every frame;
  - the field-life formula is `FireOCLAfterWeaponCooldownUpdate.cpp:188-203`.
- The PointDefenseLaser, ECM and PoisonedBehavior claims otherwise hold.
- Online-play citations moved with `main` and were re-read at `2cd94feb` ([Online path](#online-path)). All Wargrid code facts hold on `main` `38dde7f8`, whose `game/`, `relay/`, `tools/` and `.github/` match `2cd94feb`; the worktree's own `game/` is older and was not used.
- Review fixes (2026-11-28): the disabled-update rule is `GameLogic.cpp:3870-3879` (`:3817-3831` is dead `#ifdef` code); `SpecialPowerModule` ranges are `:292-319` and `:399-407`; the poison "health dropped" rule is `ActiveBody.cpp:613-623`.
- `AssaultTransportAIUpdate` and `DeployStyleAIUpdate` are read above and confirmed against the per-unit findings.
