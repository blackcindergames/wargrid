# Next: Zero Hour mechanics, design points and placement (ground batch A and later)

Sources. **ZH src** = `~/projects/GeneralsGameCode` at `967a361d7`, paths under `GeneralsMD/Code/GameEngine/` unless they start with `Core/`; `Object/` is short for `Source/GameLogic/Object/`. **INI** = retail `INIZH.big` through `python3 tools/zh_ini.py dump`, cited as entry:line. **Wargrid** = `main` at `38dde7f8`. **BAR** = `~/projects/Beyond-All-Reason` at `30315f739d`, **Zero-K** = `~/projects/Zero-K` at `7465c1286`. Input: the [design input per shared system](../reference/zh-mechanics-systems.md) ("For the question file") and the [mechanics preparation](../reference/zh-mechanics-prep.md) ("Catalogue lines not mapped yet").

Two wizard rounds in one file: Q1-Q11 and Q23 are design points the systems note and the [look rounds](../reference/zh-mechanics-look.md) surface, Q12-Q22 place the catalogue lines that are not mapped yet. Each round stays inside the 8 to 15 of [RULES](RULES.md).

Already decided, not asked: the [batch A answers](next-batch-a.md) (all Zero Hour defaults, user 2026-11-09) and the other [batch A systems answers](../reference/design-answers-2026-11-08.md#ground-batch-a-systems-user-2026-11-09); veterancy; turret aiming; infantry crushing (unit avoidance answers, placed with the advanced avoidance crusher rules); Patriot target sharing (**inferred**: the blueprint decides only that its assist weapon travels with A1's shots, blueprint Ground batch A); Supply Drop Zone, Internet Center, Hacker money and Black Market in ground batch A (user, 2026-11-09, confirmed 2026-11-18); oil derricks as the first tech building, other capturable buildings not important (user, 2026-11-15); civilian buildings and walls as pathing obstacles after P5 and P6 (user, 2026-11-15); camouflage and capture in batch B (blueprint). The prep note's three open points for the owner stay there and are not repeated here.

**Answered 2026-11-29: every recommendation, Q4 with a committed deploy**; recorded in the [design answers](../reference/design-answers-2026-11-08.md#zero-hour-mechanics-rounds-user-2026-11-29).

## Findings (short, cited)

- **source** Salvage crates in Zero Hour depend on the killer: `SalvageCrateData` needs a killer of kind `SALVAGER` whose player has `SCIENCE_GLA` (INI `crate.ini:119-125`; `Object/Die/CreateCrateDie.cpp:96-100`, `:145-171`). Only GLA units carry `SALVAGER` (INI, e.g. `glavehicle.ini:179`, `glainfantry.ini:1085`); no structure does. Wargrid's `Salvage.on_death` also needs a hostile killer with a `salvage` key, which only units have (`salvage.gd:10-12`). So merging the defence death loop (`combat.gd:392-426`) into one death helper adds no crates; it is an implementation detail, not asked. No base Zero Hour structure has `ExperienceRequired` (INI scan), so a defence's kill credit earns it no rank either.
- **source** Zero Hour slows unit production at low power (`Core/GameEngine/Source/Common/Thing/ThingTemplate.cpp:1602-1605`) but not upgrade research (`Source/Common/System/Upgrade.cpp:155-166`, `@todo` at `:164`). Wargrid slows all production to 50-80 % at low power (`economy_definitions.gd:11-15`, applied in `Production.step`, `production.gd:94-102`).
- **source** Zero Hour has five button states; the "not ready" state disables the button and sets a `NOT_READY` status that draws a clock overlay (`Core/GameEngine/Source/GameClient/GUI/ControlBar/ControlBarCommand.cpp:855-858`, returned at `:1323`, `:1421`). Wargrid's four cell looks (`well`, `blocked`, `ready`, `armed`, `game/scripts/match/hud.gd:726`, `:769-776`) already show "can't afford" and "not allowed" as `blocked` with a reason line (credits short: user, 2026-11-21), so only "not ready" has no look.
- **source** Modern RTS: Zero-K shows a special weapon's reload as a bar in the selection panel (`LuaUI/Widgets/gui_chili_selections_and_cursortip.lua:734-743`), while the command button only has a disabled colour (`gui_chili_integral_menu.lua:1449-1462`). BAR hides disabled commands from its order menu (`luaui/Widgets/gui_ordermenu.lua:613`); no cooldown drawing was found there.
- **source** Drones are unselectable in Zero Hour (`Object/Update/SlavedUpdate.cpp:704-731`), Zero-K (`LuaRules/Gadgets/unit_carrier_drones.lua:225`) and BAR (`luarules/gadgets/unit_carrier_spawner.lua:48-50`, set on spawn `:514`).
- **source** Every faction building that holds infantry is immune to clear-building attacks: China Bunker (INI `factionbuilding.ini:29737`), USA Fire Base (`:34536`), GLA Palace (`:16997-17001`), and the tunnel by code (`Include/GameLogic/Module/TunnelContain.h:94`). Clearing only bites on civilian buildings (185 garrisonable civilian objects in the INI, e.g. `civilianbuilding.ini:849`; the check is `Object/Body/ActiveBody.cpp:458`, `Object/Weapon.cpp:635`).
- **source** Every base War Factory and the Arms Dealer repair docked vehicles, a full heal in 5 s (`RepairDockUpdate`, INI `factionbuilding.ini:24971-24972`, `:25868-25869`, `:27801-27802`). Wargrid's decided repair covers builders repairing buildings only ([repair answers](../reference/design-answers-2026-11-08.md#repair-friends-playtest-user-2026-11-08)).
- **source** Wargrid's Tunnel Hub already shares one passenger list per player and heals riders in 5 s (`frc.gd:15`, `containers.gd:25`, `:74-79`), matching `TimeForFullHeal 5000` (INI `factionbuilding.ini:15093`). Tunnel relocation and repair are therefore not asked.

## Questions: design points (round 1)

Q1. When a homing missile's target dies before impact, what happens to the missile?
   a) It burns out and vanishes without damage — ZH default (`Object/Update/AIUpdate/MissileAIUpdate.cpp:270-278`, `:584-585`, `:793-799`)   b) It explodes where the target last stood   c) It picks a new target nearby
   Recommendation: a, because it is Zero Hour and needs no retarget search. Why it matters: it decides whether a rocket volley at a dying tank wastes its damage or splashes the units next to it.

Q2. How does the Dragon Tank lay its wall of fire?
   a) As a stream of flame shots, each one leaving a burning patch where it lands — ZH default (INI `weapon.ini:2931-2989`; `Object/Weapon.cpp:972-974`; INI `objectcreationlist.ini:23-29`)   b) As a fixed line of burning patches laid at once along the attack direction
   Recommendation: b, because it is the same footprint with far fewer objects in flight, and the player sees a wall either way. Why it matters: a stream follows a moving target and costs one projectile per 40 ms; a laid line is cheaper and easier to read.

Q3. When the Toxin Tractor stops spraying, how large and long-lived is the pool it leaves?
   a) A medium field after at least 4 shots, 10 s of life per second sprayed, at most 180 s — ZH default (INI `glavehicle.ini:3698-3703`; `Object/Update/FireOCLAfterWeaponCooldownUpdate.cpp:188-203`)   b) The small field with the decided fixed 10 s
   Recommendation: a, because the growing pool is the tractor's identity; the decided "cleans its spot first" rule applies to the medium field too. Why it matters: a long spray can deny an area for up to three minutes.
   Clarifies [next-batch-a](next-batch-a.md) Q9 (fixed 10 s per field), which had only the small field in view; its "Zero Hour default" intent points to a.

Q4. How does the Nuke Cannon switch between driving and firing?
   a) By itself: it sets up when it attacks or guards and packs up when ordered to move, 3.3 s each way — ZH default (`Object/Update/AIUpdate/DeployStyleAIUpdate.cpp:106-225`; INI `chinavehicle.ini:1629-1630`)   b) Only by a deploy button on its card   c) By itself, plus a button to stay deployed
   Recommendation: a, because it is Zero Hour and needs no extra command or cell. Why it matters: the prep note's card toggle was a Wargrid idea, not Zero Hour's behaviour.

Q5. Does fire spread from a burning unit or building to its neighbours in the first systems package (A1)?
   a) Yes: a burning object sets the closest flammable object in range alight, try after try — ZH default (`Object/Update/FireSpreadUpdate.cpp:117-180`)   b) Not in A1; only what a flame weapon hits burns, spread comes with the China gate (A3)   c) Never
   Recommendation: b, because A1's first slice stays small and no flammability data exists yet. Why it matters: spread turns flame weapons into area denial and needs a per-kind flammable flag.

Q6. Does low power slow upgrade research as it slows unit production?
   a) No, research runs at full speed — ZH default (`Source/Common/System/Upgrade.cpp:155-166`)   b) Yes, at the same 50-80 % rate as production (`economy_definitions.gd:11-15`)
   Recommendation: b, because one rule for everything a building makes is easier to learn, and Zero Hour's own source marks the missing power check as a to-do (`Upgrade.cpp:164`). Why it matters: it decides whether a power raid also delays upgrades.

Q7. When a unit is poisoned again, set on fire again or hit by a second disable, how do the effects combine?
   a) Per kind, as Zero Hour: poison restarts its duration and keeps its tick timer, burning counts down a flame meter, disables overwrite their end time — ZH default (`Object/Behavior/PoisonedBehavior.cpp:167`, `:169-173`; `Object/Update/FlammableUpdate.cpp:100-129`; `Object/Object.cpp:2203-2211`)   b) One rule for every effect: a new dose restarts the duration   c) Doses stack and add damage
   Recommendation: a, because each kind's rule shapes how its weapon feels (poison is a steady tick, not a burst). Why it matters: the prep note left refresh versus stacking open per effect.

Q8. After the Avenger's designator stops painting a target, how long do other units keep firing faster at it?
   a) Until their next shot at a target that is no longer painted, so one more fast reload — ZH default (`Object/FiringTracker.cpp:85-100`; `Object/Helper/StatusDamageHelper.cpp:80-93`)   b) It stops when the paint wears off, 200 ms after the last paint (INI `weapon.ini:485-500`)
   Recommendation: a, because it needs no link from the painted target back to every shooter and the difference is one shot. Why it matters: b needs extra state per shooter for a gain the player barely sees.

Q9. How does a command cell show that an ability is recharging?
   a) The cell is disabled with a clock overlay until ready — ZH default (`Core/GameEngine/Source/GameClient/GUI/ControlBar/ControlBarCommand.cpp:855-858`)   b) The cell looks blocked; the remaining time shows as a bar in the selection panel — Zero-K (`gui_chili_selections_and_cursortip.lua:734-743`)   c) The cell stays as it is and only the tooltip gives the time
   Recommendation: a, with the exact look chosen in a War Room round, because the cell is where the player looks before pressing it. Why it matters: the HUD has no "not ready" look today, and fire wall, Laser Lock and overcharge all need one.

Q10. Do drones get their own row in the selection panel when their host is selected?
   a) No, drones cannot be selected and take no row — ZH default (`Object/Update/SlavedUpdate.cpp:704-731`); Zero-K and BAR do the same (`unit_carrier_drones.lua:225`, `unit_carrier_spawner.lua:48-50`)   b) Yes, a row per drone kind   c) No row, but a drone count on the host's row
   Recommendation: a, because every surveyed game does it and the host's card already shows the drone upgrade as owned. Why it matters: selectable drones would count toward the panel's kind-row cap ([layout reference](../reference/hud-v5-layout.md)).

Q11. When a unit's fire-rate bonus changes in the middle of a reload, does the reload restart at the new rate?
   a) Yes, the pending wait restarts from now at the new rate — ZH default (`Object/Weapon.cpp:2051-2090`, called from `Object/Object.cpp:4848-4871`), and what Wargrid ships for horde and gattling ramp (`combat.gd:598-602`, `horde.gd:101`, `combat.gd:591`)   b) No, the running reload finishes first and the new rate applies from the next one
   Recommendation: a, because it is shipped and pinned; dropping it re-pins horde and ramp traces for a barely visible gain. Why it matters: propaganda and the designator add more bonus changes, so the rule applies far more often.

Q23. How does the player aim the Dragon Tank's wall of fire?
   a) One click on a ground point; the wall runs from the tank toward it — ZH default (INI `commandbutton.ini:2061-2063`: `FIRE_WEAPON`, `NEED_TARGET_POS`, `OK_FOR_MULTI_SELECT`)   b) Drag a line; the selected Dragons spread their walls along it, like Zero-K's dragged manual fire, which spreads the selected units' target points along the drawn line (`~/projects/Zero-K` at `7465c1286`, `LuaUI/Widgets/cmd_customformations2.lua:143-149`, with Alt held `:170-173`)   c) Two clicks: where the wall starts, then where it ends
   Recommendation: a, because the wall starts at the tank (range 25, INI `weapon.ini:2931`), so its direction is the only free choice and one click gives it. Why it matters: A1's `ability` command and the `mech-target` look round both follow the answer; the round draws only the answered gesture.

## Questions: placement of catalogue lines not mapped yet (round 2)

Q12. Do vehicles repair at their own factory?
   a) Yes, a damaged vehicle drives to the War Factory or Arms Dealer and is fully repaired in 5 s, in A1 with the other repair work — ZH default (INI `factionbuilding.ini:24971-24972`, `:25868-25869`, `:27801-27802`)   b) Yes, but in a later package of its own   c) No; vehicles heal only through Ambulance, drones and Junk Repair
   Recommendation: a, because it is the one repair every faction shares and needs no new unit. Why it matters: without it a damaged tank's only fate is to fight on or die.

Q13. Can the heaviest tanks run over lighter vehicles, not just infantry?
   a) Yes, with the crusher rules in the advanced avoidance package: a tank crushes anything of a lower crush level, so the Overlord (level 3) crushes Humvees and tanks (level 2) — ZH default (`Object/Object.cpp:1231-1233`; INI `chinavehicle.ini:280`, `americavehicle.ini:112`, `:1438`)   b) Yes, but with the Overlord in the China gate (A3)   c) No, only infantry are crushed
   Recommendation: a, because it is one level rule beside the decided infantry crushing, in the same code. Why it matters: it is a large part of the Overlord's threat.

Q14. When do the Strategy Center's battle plans (bombardment, hold the line, search and destroy) arrive?
   a) With the Strategy Center in the USA gate (A2); search and destroy's stealth detection joins in batch B — ZH default for the building (INI `factionbuilding.ini:7019-7056`)   b) The Strategy Center arrives in A2 as a prerequisite only, plans later   c) With general's powers
   Recommendation: a, because the plans are the building's only purpose and use the S2 bonus effects A1 builds. Why it matters: the Strategy Center is already a batch A building.

Q15. When does the China reactor's overcharge (more power, slowly damaging the reactor) arrive?
   a) In the China gate (A3), as a toggle on the reactor's card — ZH default (INI `commandset.ini:950`, `commandbutton.ini:1052`, `factionbuilding.ini:17924`; `Object/Behavior/OverchargeBehavior.cpp:115`, `:224`)   b) Later, with the end-game economy work   c) Not at all
   Recommendation: a, because it is one toggle with the `ability` command and a fixed health drain of 3 % per second. Why it matters: it gives China a way out of low power at a cost.

Q16. When does the FRC Stinger Site arrive, and with its crew?
   a) In the FRC gate (A4), with three soldiers that can be shot one by one and are replaced 30 s after dying — ZH default (INI `factionbuilding.ini:16169-16171`)   b) In A4 as a plain defence building without crew   c) Later
   Recommendation: a, because the crew is the building's identity and builds on the Tunnel Hub's spawned defenders (`frc.gd:15`). Why it matters: the blueprint lists the Stinger Site in no milestone yet.

Q17. When can infantry garrison civilian buildings on the map?
   a) In its own package right after civilian buildings arrive as pathing obstacles — ZH default for the behaviour (185 garrisonable civilian objects, e.g. INI `civilianbuilding.ini:849`)   b) With the FRC garrison in A4   c) Not at all; only faction buildings take garrisons
   Recommendation: a, because civilian buildings do not exist on Wargrid maps until that obstacle item lands. Why it matters: town fights are a large part of Zero Hour's maps.

Q18. When do the garrison-clearing weapons (Ranger flashbangs, Dragon Tank, Toxin Tractor, Microwave Tank) clear buildings?
   a) Together with civilian garrisons (Q17), since every faction building that holds infantry is immune — ZH default for immunity (INI `factionbuilding.ini:29737`, `:34536`, `:16997-17001`; `Include/GameLogic/Module/TunnelContain.h:94`)   b) With each unit in its faction gate, with nothing to clear until civilian garrisons exist   c) Not at all
   Recommendation: a, because clearing has no target before civilian garrisons. Why it matters: it moves clearing out of the faction gates, where the prep note's proposed tiers put it, into the civilian-garrison package.

Q19. When can units cross cliffs (Combat Cycle, Colonel Burton)?
   a) With Burton in batch B, as one passability change for both; the Combat Cycle drives on the ground until then — ZH default for the ability (INI `glavehicle.ini:1232`, `americainfantry.ini:371`)   b) With the Combat Cycle in the FRC gate (A4)   c) Not at all
   Recommendation: a, because cliff paths are a second passability layer in the new movement code and are worth building once. Why it matters: raised cliff cells block every unit today ([map art answers](../reference/design-answers-2026-11-08.md#map-art-faction-shapes-m75-user-2026-11-13)).

Q20. When do the Internet Center's satellite hacks (what enemy command centers see, always; then what every enemy object sees, for 20 s every 4 minutes; GeneralsGameCode 967a361d7 `SpyVisionUpdate.cpp:189-200`) arrive?
   a) With the Internet Center in batch A, after fog of war (P22) — ZH default (INI `factionbuilding.ini:34016-34027`; `upgrade.ini:327`, `:335`)   b) With batch B's information warfare   c) Not at all
   Recommendation: a, because they are plain upgrades on a building batch A already brings, and fog (P22) is already placed in the day lane. Why it matters: without fog they have nothing to reveal.

Q21. When a player captures an enemy factory (capture comes in batch B), what can it build?
   a) The enemy faction's units from that factory's card — ZH default (**inferred**: the captured building keeps its command set, and its units' prerequisites are buildings the capturer now owns; batch A finding on prerequisites, `Object/Update/ProductionUpdate.cpp:363`)   b) Nothing; it can only be sold   c) The capturer's own units
   Recommendation: a, because mixed armies from captured buildings are one of Zero Hour's surprises. Why it matters: it decides whether capture is a raid tool or a tech grab.

Q22. When does the FRC's camouflage netting (an upgrade that hides the Tunnel Hub and Stinger Site) arrive?
   a) With stealth in batch B — ZH default for the upgrade (INI `upgrade.ini:570-576`; `factionbuilding.ini:15140`, `:16201`)   b) With the generals' variants   c) Not at all
   Recommendation: a, because stealth needs fog's visibility model and the other camouflage upgrades already go to batch B. Why it matters: it is the only stealth on base FRC buildings.
