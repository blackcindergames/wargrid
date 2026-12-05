# P25 Bots that fight back: one page

Prepared at night; approved by the owner as planned, 2026-12-04.

Package row: [packages](../../packages.md#day-lane) P25. Placed right after P15 by the owner's P15 match 2 (user, 2026-11-30): a bot Twin-Gun chased retreating units past the owner's defence tower and ignored it, and infantry-only armies beat today's bot.

## What the player will notice

Pulling back behind your tower works. A bot wave that chases your retreating tank into your tower's fire turns on the tower within about 10 s instead of driving past it, and a bot unit no longer follows a fleeing unit into a defence that was not yet shooting at it. If you build mostly infantry, the bot's later waves carry more of its anti-infantry units: Riflemen and Scout Cars (usa), Militia and Rotary Gun Tanks (china), Insurgents and Armed Pickups (frc). An frc bot trains Sappers and sends them along with its attacks; a Sapper runs out of the wave only to blow up a tank, a building or a cluster of units worth at least twice its cost (a Sapper that charges by itself, for example in retaliation, is the unit rules' and is watched in the match). Not a change: a bot's idle units already drop a target at weapon range and answer fire, defences included, because a bot seat runs the player's unit rules.

## Observations that would refute it

- In the owner's match, a bot unit that a tower is hitting still chases a retreating unit past it after 10 s, or a wave visibly flips between targets more often than every 10 s.
- Against an infantry-only build, the bot's later waves carry no larger share of anti-infantry units, and the infantry rush still wins as easily.
- A bot Sapper stays at the Barracks while a wave leaves, is sent onto a single soldier, or kills more of its own side than the enemy's.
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

1. **Fight back (test-first, `skirmish.gd` only).** When a wave is hurt, its detour candidates are first its *attackers*: visible enemies in `bot_state(seat)` whose `combat.target_id` names a wave unit, defences ranked before units, `_best` within each group from the hurt units' centre. Next come *shooters*: armed enemies whose weapon reach (edge to edge, as `Combat.reach_of`) covers at least one hurt wave unit. With neither, today's rule applies (armed enemies within `DETOUR_REACH`). Remembered buildings (`ghost: true`) are never attackers or shooters. After any switch the wave picks again only once 300 ticks have passed, whether the detour still stands or ended (calm or let go); picking the current target again is not a switch. A deaths-only hit (`_hurt` returns `[]`) keeps today's fallback to the wave's centre. Tests, on seats with controller `"human"` (assert it from `snapshot().players`):
   - A wave on a detour onto an enemy tank that stays within 10 cells. An enemy Tunnel Hub (needs no power) starts hitting a wave unit. At the first bot decision at least 300 ticks after the detour began, the wave's `attack` order names the Tunnel Hub. Red today: the detour holds.
   - A second shooter's hit within 300 ticks of the last switch leaves the order on the current target.
   - An armed enemy nearer the hurt units whose reach covers none of them loses to a shooter.
   - A shooter outside `bot_state(seat)` (in fog) is never named.
   - Added after the 2026-12-04 review: an attacker beats a higher-scoring nearer enemy that is not targeting the wave; a defence beats a unit among attackers; a remembered (ghost) Tunnel Hub that went dark before the hit is never named; at the cap a re-pick still prefers an attacker over a better-scored armed enemy; P25b checks the second hub's own shots and runs through the next cap to require that switch; the hubs stand 2 cells north of the wave, not on it.

   Interface: `Simulation.new` + `add_player`, `spawn`, `issue_command` (`attack`, `move`, `defence_attack` for the human side), `step`, `tick`, `Skirmish.issue_opponent(sim, seat)` and `Skirmish.decides(tick, seat)` (as `test_bot_rules.gd` uses them), `snapshot().pending_commands` (the bot's order and its `target_id`), `bot_state(seat)` (visibility premise), `combat_events()` (premise: the Tunnel Hub's `shot` hit a wave unit), `remove_object` (tests only).
2. **Let go (test-first).** The owner's rule, after PurpleWave, for every bot chase: wave detours and units sent by `_defend`. Measured on the chased target's position at each decision: when it is fleeing (farther from its chasers than at the previous decision), stands inside the reach of a visible finished armed enemy of its own team that is not among the chasers' attackers, and is outside the reach of the chasing unit, that unit stops chasing and holds at its own range (settled answer); a wave marks the target `let_go` (the existing `LET_GO_TICKS`) and returns to its objective at the next decision, a `_defend` unit is walked back like an idle one. Judged per chasing unit, so one long-range unit in reach does not keep short-range ones chasing. Tests include a mixed-range wave and a `_defend` chaser whose intruder walks off past a Tunnel Hub. Reference engines release defenders when the foe leaves (0 A.D. Petra beyond 200 units of every allied Civic Centre, `defenseManager.js:353-377`) or stays out of sight (OpenRA `ProtectionStates.cs:30-60`).
3. **Mix shift (test-first).** The bot remembers enemy army units it has seen in `bot_state` (id, kind, last tick seen). While infantry is more than half of their cost, two of every three barracks and line-factory buys are anti-infantry, counted in `_buy` on successful buys; the heavy factory keeps its turn. A stocked-fixture test checks the next launched wave's roster too: waves take the most expensive ready units first (`skirmish.gd:759`), so if the shift does not show there, waves take anti-infantry first while the rule holds (owner, 2026-12-04; most reference bots fill squads from whatever is ready, PurpleWave fills them by counter value). A kind is anti-infantry when its weapon's damage type does 100 % against `human` armour and less against `tank` armour (`definitions/shared.gd:4-5`). That gives the six kinds named above, with no new field.
4. **Sapper (test-first).** The frc barracks' bot list gains the Sapper as a third kind, picked like the others when its turn comes. Sappers are left out of wave sizes, waves, `_defend`, the wave-cost mean and the teammate-ready value (the frc opening mean stays 387). An idle bot Sapper is sent with an `attack` order on the seen enemy whose blast pays most. It pays when the target plus the enemies inside `primary_radius` 0.72 (`shared.gd:31`) of the Sapper's projected firing position, as `combat.gd:594` places the blast, cost at least twice the Sapper's 200 (`frc.gd:10`), counted per unit (`Skirmish.unit_cost`). Only targets within `DETOUR_REACH` of a wave unit or `DEFENCE_RADIUS` of a bot building count. Every vehicle and every standing building passes the test, and so do two Riflemen or three Militia or Insurgents; a lone soldier and a rebuild hole do not.
5. **Fetcher rider (test-first).** A blocked chase no longer counts against the crate: at the blocked-chase transition, while that cause is known, the fetcher picks its trip up again until `fetch_until`; an ordinary failed trip still marks the crate failed. The test runs on an `"ai"` seat, the only one where this happens today, beside an unreachable-crate control whose result does not change.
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

- **Who hit the wave** is read from the `combat.target_id` of enemies the bot sees (owner, 2026-12-04), reach as the fallback. This needs no new simulation state, and a shooter in fog stays unknown, as it is for a player. Seven of eight reference bots read an engine attacker record instead (PurpleWave infers it, as here); a shell in flight from a gun that has switched targets is missed.
- **Unseen target ends a defence:** a `_defend` unit whose target is not in `bot_state` walks home, as OpenRA's protection squad backs off from an unseen target (`ProtectionStates.cs:30-60` at b70cab2b43); without it a fast intruder that leaves sight is chased by its true position (`combat.gd:206`) past any leash.
- **Attackers within `DETOUR_REACH`:** an attacker counts only within 10 cells of a wave unit, the distance at which a detour is let go; a farther one would be dropped at the next decision while the switch cap blocks the real shooter (step 1 review).
- **Switch cap 300 ticks:** the owner's "about once per 10 s", which is NullBot's figure (`throttled(10000)`, `tactics.js:532-535`) and also Zero Hour's `GuardChaseUnitsDuration`.
- **Seen-army memory:** a unit counts for 5,400 ticks (3 min) after it was last seen. *Untraced:* Wargrid's own window; Zero-K fades old sightings against its own income instead.
- **Infantry share by cost**, army units only (no builders or collectors). The two-of-three turn is counted per producing building.
- **Sapper count and targets:** the least-owned turn means about one barracks pick in three, and one in six while the anti-infantry rule holds. *Untraced:* the pay rule (enemy cost in the blast at least twice the Sapper's cost) and the area it may strike in; Zero Hour's script team sizes and priority values have not been decoded.
- **Rider scope:** fixed and tested on the `"ai"` seat. It does not change the owner's match.
- **Interface doc:** `Skirmish.issue_opponent` and `Skirmish.decides` get a line in [sim-interface](../../reference/sim-interface.md) in the same branch.

## Settled

Review answers (user, 2026-12-04, after a GPT astra and a Fable review and a reference-engine check): attackers by `combat.target_id` with defences first, then reach; the let-go rule covers `_defend` chasers; the mix shift is tested on wave rosters before wave picking changes.

Step 2 review answer (user, 2026-12-04): let go applies only to a fleeing target, as in PurpleWave; a target that holds still under its tower is fought.

Step 3 review answers (user, 2026-12-04, after reading PurpleWave `PvTArmy.scala` and Zero-K `ai_CAI.lua`, which both damp early sightings): the mix shift turns on only once the remembered army costs at least 4 × the bot faction's mean unit cost; a remembered unit is dropped when the bot sees the spot it was last seen and it is not there (it died or left in view), as Zero-K drops a unit that died in sight.

Step 4 review answer (user, 2026-12-04): a Sapper's pay counts damage dealt, each enemy in the blast at cost × min(1, blast damage / its hit points), so it goes for what it kills; this replaces "every standing building passes" in step 4.

Owner match 1 answer (user, 2026-12-04; infantry-only match, Sappers shot down on the way in): a bot Sapper's target is a vehicle or a building that pays twice its cost; infantry in the blast still adds to the pay, but infantry is never the target itself, as Zero Hour's bot keeps the Terrorist (120 hp, cost 200, `glainfantry.ini:1340`, `:1364`) in its anti-tank team.

Sapper buys (user, 2026-12-04, after a director, a player-experience and a web-research pass, all for vehicles and buildings): the frc Barracks skips its Sapper turn until the bot remembers a seen enemy vehicle (step 3's memory), as Zero Hour builds its anti-tank team under the tank build condition.

Defend leash (user, 2026-12-04, owner match 1: twice the bot's whole home army chased one Rifleman about 20 cells out for 23 to 26 s and the due wave left with 1 to 3 units; the one page had deferred a leash "only if the match still shows long chases"): a unit sent by `_defend` walks home once its target is more than `DEFENCE_RADIUS` from every bot building, as 0 A.D.'s Petra releases defenders (`defenseManager.js:353-377` at 3fe95730f8).

Leash ring and Sapper pace (user, 2026-12-04, after the review of 747f0ec9 measured a Scout Car pacing across the 10-cell line pinning the home army until the wave's wait cap): defenders engage within `DEFENCE_RADIUS` but walk home only once the target is more than 16 cells from every bot building, the wider release ring of Petra (engage in own territory, release beyond 200 units of every allied Civic Centre, `defenseManager.js:353-377`). The Sapper takes at most every third Barracks buy while a vehicle is remembered; skipped turns are not paid back.

Blocked move targets (user, 2026-12-04, owner match 2: the bot's first wave and scout aimed at the owner's start cell, which a Power Plant covered, and the simulation refused the order for 7 minutes, a P22 bug): a move or attack-move whose target cell is blocked is accepted and goes to the nearest free cell within 10 cells, refused as today only when none is free, as every reference engine does (OpenRA `Mobile.cs:768-790` at b70cab2b43, a 1 to 10 cell ring; Zero Hour `AIPathfind.cpp:5355-5376` at 0a05454, a spiral of up to 400 cells; Warzone 2100 `fpath.cpp:1003-1005` at eb99ed08d and Recoil `PathFinder.cpp:424-427` at 09b138b13b, nearest reachable node). Players get the same rule.

Sappers ride with waves (user, 2026-12-05, owner match 2: the one Sapper was sent twice at a tank beside a wave about 30 cells off, walked home both times when the wave died first, and was ignored on its way home when the owner's army reached its base): when a wave launches, every bot Sapper standing idle at the rally joins it as a rider, as Zero Hour's attack teams pull in the GLA anti-tank complimentary team (`GLA CT - Tank 1`: `GLAInfantryTunnelDefender`, `GLAInfantryTerrorist`; `GLA CT - Merge Into` "tells the newly made complimentary team to merge into the generic complimentary so any other team can pull this team into it", `GLA CT - Join My Team` "tells the Complimentary Team to join my team"; retail `Data/Scripts/SkirmishScripts.scb`, sha256 8f93862b…). Riders stay out of the wave's size, cost, orders, detours and end; each decision a rider follows its wave's live members or strikes under step 4's pay rule and strike area, back to following when its target leaves that area; when the wave ends it walks back to the rally. Zero Hour's team sizes stay undecoded, so every idle Sapper at the rally rides.

Reachable snap (user, 2026-12-04, after the review of 3e3628f9 found the snap could pick a sealed pocket, a silent no-move, or the far side of a thin cliff line, a 186-cell detour on Ashfall): only free cells the ordered ground units can reach count, ties go to the cell nearest the units, as Zero Hour's `checkForAdjust` accepts a cell only when a path exists from the unit (`AIPathfind.cpp:5201-5245` at 0a05454); with no reachable free cell within 10 the order is refused as before.


[P25 bot answers](../../reference/design-answers-2026-11-08.md#p25-bot-answers-user-2026-12-01) (user, 2026-12-01): P25 changes the bot's own orders only; a hurt wave retargets who hit it, defences included, at most about once per 10 s; the PurpleWave let-go rule; two of three anti-infantry picks with the heavy factory's turn kept.
