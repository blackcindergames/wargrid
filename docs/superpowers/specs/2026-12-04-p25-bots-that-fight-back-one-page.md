# P25 Bots that fight back: one page

Prepared at night; approved by the owner as planned, 2026-12-04.

Package row: [packages](../../packages.md#day-lane) P25. Placed right after P15 by the owner's P15 match 2 (user, 2026-11-30): a bot Twin-Gun chased retreating units past the owner's defence tower and ignored it, and infantry-only armies beat today's bot.

## What the player will notice

Pulling back behind your tower works. A bot wave that chases your retreating tank into your tower's fire turns on the tower within about 10 s instead of driving past it, and a bot unit no longer follows a fleeing unit into a defence that was not yet shooting at it. If you build mostly infantry, the bot's later waves carry more of its anti-infantry units: Riflemen and Scout Cars (usa), Militia and Rotary Gun Tanks (china), Insurgents and Armed Pickups (frc). An frc bot trains Sappers and keeps them out of its waves; a Sapper walks out only to blow up a tank, a building or a cluster of units worth at least twice its cost. Not a change: a bot's idle units already drop a target at weapon range and answer fire, defences included, because a bot seat runs the player's unit rules.

## Observations that would refute it

- In the owner's match, a bot unit that a tower is hitting still chases a retreating unit past it after 10 s, or a wave visibly flips between targets more often than every 10 s.
- Against an infantry-only build, the bot's later waves carry no larger share of anti-infantry units, and the infantry rush still wins as easily.
- A bot Sapper marches inside a wave, blows up on a single soldier, or kills more of its own side than the enemy's.
- In the bot lab, non-mirror rows stop ending, an idle floor fails, or the one-tower row no longer kills the tower (the P7 stall bars).

Data that already exists, read before anything new is run (Wargrid at 3b62131e):

- **The unit rules are already the player's.** Real matches and the bot lab seat bots with controller `"human"` (`offline_driver.gd:50`, `online_driver.gd:90`, `bot_lab.gd:64`). So a bot guard drops a target at weapon reach (`combat.gd:117`) and joins retaliation, which skips only `"ai"` victims (`combat.gd:739`); both are pinned (`test_bot_rules.gd:112`, `test_defences.gd:97`). Only the recorded-match benchmark, the headless client's default and test fixtures use `"ai"`.
- **The chase came from an order the bot gave.** An `attack` order never lets go (`_pursue`, `combat.gd:205-210`). A hurt wave picks a detour only while none stands (`skirmish.gd:356`). `_end_detour` (`:390-399`) keeps the detour while any wave unit is within 10 cells and hits keep coming, and a tower's hits keep coming (`:354`). The wave never learns who hit it: `_hurt` compares hit points only (`:383-388`). `_defend` (`:796-814`) is the other `attack` source. The owner's case has not been reproduced; the detour lock is the leading candidate.
- **Mix:** `unit_for` takes the producer's least-owned kind (`skirmish.gd:61-66`). Nothing reads the enemy's units; `_observe` keeps one enemy cell (`:519-531`).
- **Sapper:** not in any bot list (`definitions/factions.gd:41`).
- **Rider:** the blocked-chase branch drops the target and stops the unit (`combat.gd:134-137`). `_plan_trip` then sees a stopped fetcher with a wanted crate and marks the crate failed for `FETCH_SKIP_TICKS` 600, which is 20 s (`salvage.gd:175-186`, `:182`). A `"human"` guard never chases (`combat.gd:117`, `:174-176`), so today this fires only on `"ai"` seats.
- **Bot-lab rows** have no order, target or seen-army field, and no seat builds only infantry (private P25 research, 2026-12-01). So no row shows the problem; the first evidence is step 1's tests and the owner's match.

## How Zero Hour does it

Source: EA `CnC_Generals_Zero_Hour` 0a05454, `GeneralsMD/Code/GameEngine/Source/`. Fork `GeneralsGameCode` 0f43d371d. Data: retail INI (`zh_ini.py dump`), and the retail `SkirmishScripts.scb` read through `strings` only (team and script names, not decoded).

- **Range:** a human player's unit looks for targets only within weapon range when the AI scans for it (`AIUpdate.cpp:4625-4631`). Its approach fails when the target is out of range and the AI gave the last command (`AIStates.cpp:2608-2614`). A computer unit chases with no range leash except in guard states: vision × `GuardOuterModifierAI` 1.333 from the guard point, or 10 s (`aidata.ini:17`, `GuardChaseUnitsDuration` 10000 at `aidata.ini:20`).
- **Fighting back:** nearby friends answer fire only when the victim belongs to a human player (`ActiveBody.cpp:692`, "Only human players retaliate" `:748-749`). Structures are valid attackers, so defences count. A computer unit reads its last attacker only in the Passive mood (`AIUpdate.cpp:4595-4607`) and in guard states (`AIGuard.cpp:64`, `:177`). The fork fixes the guard inner and return states' return-fire conditions behind `RETAIL_COMPATIBLE_CRC` (fork `AIGuard.cpp:182-186`). So Zero Hour's computer waves do not turn on a shooter; P25 departs from it on purpose, on the owner's match.
- **Mix:** the engine has no counter rule. It builds the team with the highest `ProductionPriority`, choosing at random among ties (`AIPlayer.cpp:1654-1702`), and scripts raise or lower a team's priority (`Team.cpp:950-960`). The counter lives in the scripts: per-faction "complimentary teams" (`USA CT - WATCH Infantry`, `GLA CT - Tank 1 Build Cond`, ...). As far as can be inferred, they count the enemy's whole army through fog (`ScriptConditions.cpp:1816`, `countObjectsByThingTemplate`). The thresholds have not been decoded. Wargrid counts only what the bot has seen.
- **Suicide infantry (the Terrorist):** the GLA scripts place it in two kinds of team only. One is the anti-tank complimentary team `GLA CT - Tank 1`, alongside Tunnel Defenders and built under the tank build condition. The other is the generals' Hard fifth-wave `GLA H 5TH Suicide` teams. Complimentary teams merge into the attacking team (`GLA CT - Merge Into`). The unit acquires targets by itself when idle (`glainfantry.ini:1371`). Team sizes and attack-priority values have not been decoded.

## First playable slice

1. **Fight back (test-first, `skirmish.gd` only).** When a wave is hurt, its detour candidates are first its *shooters*: armed enemies in `bot_state(seat)` whose weapon reach (edge to edge, as `Combat.reach_of`) covers at least one hurt wave unit, defences included. `_best` picks among them from the hurt units' centre, as today. With no visible shooter, today's rule applies (armed enemies within `DETOUR_REACH`). A wave already on a detour picks again on a new hit once 300 ticks have passed since its last switch; picking the current target again is not a switch. Tests, on seats with controller `"human"` (assert it from `snapshot().players`):
   - A wave on a detour onto an enemy tank that stays within 10 cells. An enemy Tunnel Hub (needs no power) starts hitting a wave unit. At the first bot decision at least 300 ticks after the detour began, the wave's `attack` order names the Tunnel Hub. Red today: the detour holds.
   - A second shooter's hit within 300 ticks of the last switch leaves the order on the current target.
   - An armed enemy nearer the hurt units whose reach covers none of them loses to a shooter.
   - A shooter outside `bot_state(seat)` (in fog) is never named.

   Interface: `Simulation.new` + `add_player`, `spawn`, `issue_command` (`attack`, `move`, `defence_attack` for the human side), `step`, `tick`, `Skirmish.issue_opponent(sim, seat)` and `Skirmish.decides(tick, seat)` (as `test_bot_rules.gd` uses them), `snapshot().pending_commands` (the bot's order and its `target_id`), `bot_state(seat)` (visibility premise), `combat_events()` (premise: the Tunnel Hub's `shot` hit a wave unit), `remove_object` (tests only).
2. **Let go (test-first).** The owner's rule, after PurpleWave. A wave unit chasing a unit that has left every wave unit's weapon reach is not led into the reach of a visible armed enemy that is not among its shooters. The wave drops that detour and marks it `let_go` (the existing `LET_GO_TICKS`), the chasers stop where they are, and the wave returns to its objective at the next decision.
3. **Mix shift (test-first).** The bot remembers enemy army units it has seen in `bot_state` (id, kind, last tick seen). While infantry is more than half of their cost, two of every three barracks and line-factory picks are anti-infantry; the heavy factory keeps its turn. A kind is anti-infantry when its weapon's damage type does 100 % against `human` armour and less against `tank` armour (`definitions/shared.gd:4-5`). That gives the six kinds named above, with no new field.
4. **Sapper (test-first).** The frc barracks' bot list gains the Sapper as a third kind, picked like the others when its turn comes. Sappers are left out of wave sizes, waves and `_defend`. An idle bot Sapper is sent with an `attack` order on the seen enemy whose blast pays most. It pays when the enemies inside `primary_radius` 0.72 of the target (`shared.gd:31`) cost at least twice the Sapper's 200 (`frc.gd:10`), counted per unit (`Skirmish.unit_cost`). Only targets within `DETOUR_REACH` of a wave unit or `DEFENCE_RADIUS` of a bot building count. Every vehicle and every standing building passes the test, and so do two Riflemen or three Militia or Insurgents; a lone soldier and a rebuild hole do not.
5. **Fetcher rider (test-first).** A blocked chase no longer counts against the crate: the fetcher picks its trip up again until `fetch_until`, and the crate is marked failed only when the trip itself ends without the crate. The test runs on an `"ai"` seat, the only one where this happens today.
6. **Re-pins** of every trace and golden series whose bot orders move, with values read from the runs.

**Owner match (ten minutes, offline, Dry Wells):** usa, infantry only plus one defence, against an frc bot. Lure a bot unit past the defence once. A `p25-fight-back` focus card asks three things: did bot units turn on your tower, did later waves carry more anti-infantry, and did the Sappers hit something worth it.

## Out

- Zero Hour's guard leash (owner: only if the match still shows long chases).
- Changing the player's unit rules, or the `"ai"` controller branches in `combat.gd` beyond the rider.
- A last-attacker record in the simulation (a snapshot change). Step 1 infers the shooter from what the bot can see.
- Zero Hour's complimentary-team scripts and attack-priority sets; counters for air, stealth or base defence.
- Any other way of setting off a Sapper, and the hold-charge guard (design answers, Sapper trigger, user, 2026-12-01).
- Retreat, difficulty levels, M8 B4 and B5.

## Decided for you

Reversible on the owner's word.

- **Who hit the wave** is inferred from positions and weapon reach of enemies the bot sees. This needs no new simulation state, and a shooter in fog stays unknown, as it is for a player.
- **Switch cap 300 ticks:** the owner's "about once per 10 s", which is NullBot's figure and also Zero Hour's `GuardChaseUnitsDuration`.
- **Seen-army memory:** a unit counts for 5,400 ticks (3 min) after it was last seen. *Untraced:* Wargrid's own window; Zero-K fades old sightings against its own income instead.
- **Infantry share by cost**, army units only (no builders or collectors). The two-of-three turn is counted per producing building.
- **Sapper count and targets:** the least-owned turn means about one barracks pick in three, and one in six while the anti-infantry rule holds. *Untraced:* the pay rule (enemy cost in the blast at least twice the Sapper's cost) and the area it may strike in; Zero Hour's script team sizes and priority values have not been decoded.
- **Rider scope:** fixed and tested on the `"ai"` seat. It does not change the owner's match.
- **Interface doc:** `Skirmish.issue_opponent` and `Skirmish.decides` get a line in [sim-interface](../../reference/sim-interface.md) in the same branch.

## Settled

[P25 bot answers](../../reference/design-answers-2026-11-08.md#p25-bot-answers-user-2026-12-01) (user, 2026-12-01): P25 changes the bot's own orders only; a hurt wave retargets who hit it, defences included, at most about once per 10 s; the PurpleWave let-go rule; two of three anti-infantry picks with the heavy factory's turn kept.
