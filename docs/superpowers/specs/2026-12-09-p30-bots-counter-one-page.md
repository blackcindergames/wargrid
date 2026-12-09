# P30 Bots that counter your tanks: one page

Row P30 in [packages](../../packages.md), with its rider: bot-lab win rates come only from varied (seeded) matches, never one match per arm (user, 2026-12-07). Branch `p30-bots-counter` from `main` `a4c90e20`. Zero Hour: fork `~/projects/GeneralsGameCode` at `7a8afad71`; retail `Data/Scripts/SkirmishScripts.scb` (sha256 `8f93862b751f289b…`), script thresholds decoded tonight from the parameter records (types and comparisons per `GeneralsMD/Code/GameEngine/Include/GameLogic/Scripts.h:722-787`); team compositions and priorities are the p33 night draft's decode (private), not re-read. Supersedes that draft (`p30-one-page-draft.md`, private); its five questions were never answered and come back below.

## Where it starts: the opening build

The row's first step is done: the 7450 netplay loss is one trajectory of a wide spread (seeded, the scripted rush wins 6 of 40, none before tick 9000), and on Dry Wells a China bot beats a USA bot 56 of 60 with the same minute-4 armies in every seed (USA 25 units worth 8275, China 30 worth 10200 or 9900) (`p30-variation.md`, private). The faction matrix gives the base rates: on Dry Wells USA beats China 8 of 120 [0.03, 0.13], on Breakwater 24 of 120 [0.14, 0.28], both seatings and start orders (`botlab-matrix.md`, private), so the lead is not the F70 seat lean.

**The minute-4 army gap is faction data and a per-faction bot setting, not a bot rule.** Bought army is 9200 against 10200 (+11 %, 1000): 400 from building prices, 600 from collectors (the bot's per-faction count, `factions.gd:13`, `:25`, at Zero Hour's prices); the rest of the 1925 in the field, 925, is production timing (fielded against bought, inferred from the minute's buys, not read from the queues). One probe match on this branch's base (Dry Wells, USA seat 1 against China seat 2, starts 1,2, seed 0; it reproduces the lab's seed-0 match: end tick 15420, minute-4 armies 8275 and 10200; probe log private):

| Ticks 0-7199 | USA | China |
|---|---|---|
| Income | 9000 | 9000 |
| Spent | 19000 | 19000 |
| Buildings (Power Plant, Supply Depot, Barracks, Vehicle Factory, heavy factory) | 800 + 2000 + 600 + 2000 + 2000 = 7400 | 1000 + 1500 + 500 + 2000 + 2000 = 7000 |
| Collectors bought (one comes free with the depot) | 2 × 1200 = 2400 | 3 × 600 = 1800 |
| Army bought | 9200 | 10200 |
| Army in the field at tick 7200 | 8275 (1 Scout Car, 2 Battle Tanks, 11 Riflemen, 11 Rocket Troopers) | 10200 (3 Medium Tanks, 3 Rotary Gun Tanks, 12 Militia, 12 Anti-Tank Troopers) |

Same income, same spend, everything spent. China's opening costs 1000 less, so it buys 1000 more army (+11 %): 400 in building prices and 600 in collectors (count times price). The other 925 is production timing: USA army bought but not yet fielded at the sample (Barracks and Vehicle Factory each hold one order; a Scout Car and a Rifleman, 925 exactly, inferred from the minute's buys, not read from the queues). The building and collector prices are Zero Hour's own (`build/zh_ini/inizh.jsonl`: `factionbuilding.ini` `AmericaPowerPlant` :4817, `ChinaPowerPlant` :17885, `AmericaSupplyCenter` :18715, `ChinaSupplyCenter` :21222, `AmericaBarracks` :21888, `ChinaBarracks` :23931; `americaair.ini` `AmericaVehicleChinook` :2203; `chinavehicle.ini` `ChinaVehicleSupplyTruck` :2003). The collector counts are bot data in the faction table (`definitions/factions.gd:13`, `:25`: 3 and 4 per depot, "one more collector per supply centre is the lever", user, 2026-11-21); Zero Hour's skirmish AI wants its side's `ResourceGatherers` plus one free (`GeneralsMD/Code/GameEngine/Source/GameLogic/AI/AIPlayer.cpp:188-216`), 2 + 1 for both America and China (`default\aidata.ini` :69 and :97, [repair-bots question](../../questions/playtest-repair-bots.md)). The bot code has no faction branch: both seats run the same `skirmish.gd`.

Two consequences, both inference (not measured): the row's "not through its economy" holds for income but not for the opening's prices; and a counter that reacts to *seen* units barely reaches this fight: wave 0 leaves at tick 5400 with what the bot bought before it saw any enemy army, and the waves' contact falls at ticks 7137 and 7232 in the seed-0 match (the lab's `contact_tick`). At contact China's army is 53 % infantry by cost, so a USA bot is in P25's anti-infantry mode and buys Riflemen and Scout Cars, which do half damage to the Rotary Gun Tank's `light_vehicle` armour (`definitions/shared.gd:7`); `china_tank` makes 45-46 % of USA's losses in minutes 1-6.

## What the player will notice

Build mostly tanks and the bot changes what it buys. Once most of the enemy army it has seen is vehicles, two of every three Barracks and line-factory buys are anti-vehicle: Rocket Troopers and Battle Tanks (usa), Anti-Tank Troopers and Medium Tanks (china), Rocket Fighters and Light Tanks (frc), and its later waves lead with them. A tank push that rolled over an infantry-heavy bot now runs into rockets and cannons. It mirrors P25's anti-infantry shift, which stays; the heavy factory keeps its turn, the frc Sapper keeps its vehicle turn.

## Observations that would refute it

- In the owner's match (usa, mostly tanks, against a china bot on Dry Wells), the bot's waves after your tanks show up carry no more Anti-Tank Troopers and Medium Tanks than before, or your tank push wins as easily as on `main`.
- With an army near half vehicles, the bot flips between the infantry and vehicle answers every few decisions and its waves look random.
- Bot lab, base against slice on the same seeds: the vehicle rule never turns on, or it turns on in nearly every bot-against-bot match after wave 1 (from wave 1 BR7 steers every bot's army toward a 70 % vehicle share, `factions.gd:14`, so the rule may answer bots more than players), or the rush's 6/40 leaves its interval.

Existing data first: the matrix and seed rows above are the base rates; nothing new runs before the slice.

## How Zero Hour does it

- **Tank watch.** Each side's complimentary team turns into a tank-defence team when a script flag is set: "USA CT - WATCH Tank" ("watches the player's enemy to see if they have enough tanks to merit making the complimentary team a tank team") sets `_CT_TANK` when `<This Player's Enemy>` owns 15 or more of the object list `Tanks`; "WATCH Tank Off" clears it below 10 (USA) or 8 (China, GLA) (`.scb` offsets 59664, 60088, 202012, 202438, 339950, 340374). The count is `PLAYER_HAS_OBJECT_COMPARISON` (`GeneralsMD/Code/GameEngine/Source/GameLogic/ScriptEngine/ScriptConditions.cpp:2894-2895`), which counts every object the player owns through `countObjectsByThingTemplate` (`:1784-1840`, count at `:1820`), seen or not. Wargrid's bots count only what they have seen (blueprint M8, fair bots, user, 2026-11-05).
- **The answer.** The tank team is two Missile Defender teams and an Avenger (USA) or Tank Hunters, a Battlemaster and an Overlord (China) (p33 draft decode). The wave teams keep their fixed compositions. The AI builds the highest-priority team whose condition holds, at random among ties (`GeneralsMD/Code/GameEngine/Source/GameLogic/AI/AIPlayer.cpp:1688-1760`).
- **Base alert.** "USA Alert Invasion Tanks" and the China version fire on 3 or more enemy `Tanks` inside `[Skirmish]MyInnerPerimeter`, the GLA version on 1 (offsets 50700, 193332, 331576), counted by `evaluatePlayerHasUnitTypeInArea` (`ScriptConditions.cpp:434-500`), a build condition in the "Build Conditions - Alerts" group; the draft read the alert team as Missile Defenders at priority 1000.

## Rules

| Rule | What it does | Status |
|---|---|---|
| R0 Opening | None proposed: the minute-4 gap is faction data (above). | Open question (Q5) |
| R1 Vehicle watch | The bot sets `vehicle_army` while vehicles are more than half the cost of the enemy army it remembers (P25's memory: 5400 ticks, dropped when the spot is seen empty) and that army is worth at least 4 × its faction's mean unit cost. Zero Hour: 15 `Tanks` on, below 10 or 8 off, through fog (above). | Open question (Q1); seen-only departs on purpose (blueprint M8) |
| R2 Anti-vehicle kinds | `Skirmish.anti_vehicle(kind)`: the weapon does full damage to `tank` armour and less to `human` (`shared.gd:4-5`): usa Rocket Trooper, Battle Tank, Heavy Tank; china Anti-Tank Trooper, Medium Tank, Twin-Gun Tank; frc Rocket Fighter, Light Tank, Scrap Tank. China's three match Zero Hour's tank team; usa and frc differ (no Avenger; the Light Tank and Scrap Tank are in, the Sapper is not). | Open question (Q3) |
| R3 Anti-vehicle turns | While R1 holds, two of three buys per Barracks and line factory are R2 kinds, counted per building on successful buys; the heavy factory keeps its turn. Zero Hour changes one complimentary team and keeps the waves. | Open question (Q2) |
| R4 Waves lead with counters | After wave 0, while R1 holds, `_take` orders R2 kinds first, as P25 orders anti-infantry first. No Zero Hour counterpart. | Open question (Q2) |
| R5 Base alert | Three or more seen enemy vehicles within `DEFENCE_RADIUS` of the bot's buildings put R2 buys first. Zero Hour: the alert scripts above. | Open question (Q4) |

No rule both follows the cited Zero Hour behaviour and carries no open question, so no test is written before the owner answers.

## First playable slice (after Q1-Q4)

1. **R1 and R2, test-first.** `_remember` (`skirmish.gd:343-374`) also sets `ctx.vehicle_army`; `anti_vehicle` beside `anti_infantry` (`:71-73`), with its line in the [sim interface](../../reference/sim-interface.md).
2. **R3 and R4, test-first.** `_turn_kinds` (`:331-341`) and `_take`'s counter order (`:916`).
3. **Re-pins:** every trace, golden series and netplay pin whose bot orders move, old, new and why; a moved digest outside the bot's orders is a stop.
4. **Lab check**, seeded: base against slice, same seeds, at least 20 per cell: usa-china both seatings on Dry Wells and Breakwater, plus the rush over 40 seeds; rates with 95 % intervals and how often R1 holds.
5. **Focus card** `p30-tank-counter` for the owner's ten-minute match (offline, Dry Wells, usa building mostly tanks against a china bot): did later waves carry more anti-tank units, did your tanks die to them, did it feel fair.

## Tests

Spec-worded, in `game/tests/test_bot_rules.gd` beside the P25 `test_mix_*` cases, through the [sim interface](../../reference/sim-interface.md) only (`Skirmish.create`, stocked fixtures, `bot_state`, `issue_opponent`, the produce commands). **Cleared for tonight: none**; each waits for the question named.

| Rule | Test | Wording | Tonight |
|---|---|---|---|
| R1 | `test_counter_vehicle_share_is_by_cost_and_must_pass_half` | With seen enemy vehicles at exactly half the remembered cost the bot buys as before; one more vehicle and two of three Barracks buys are anti-vehicle. | No (Q1) |
| R1 | `test_counter_waits_for_an_army_worth_four_mean_units` | Three seen enemy tanks under the floor change nothing; at 4 × the faction mean the turns start. | No (Q1) |
| R1 | `test_counter_unseen_vehicles_are_not_counted` | Enemy tanks the bot's team never saw leave its buys unchanged. | No (Q1) |
| R1 | `test_counter_turns_off_below_the_off_level` | Only if Q1 takes an off level: the counter holds until the seen vehicle share or count falls below it, then buys return to the least-owned turn. | No (Q1) |
| R2 | `test_counter_anti_vehicle_kinds_come_from_the_weapon_data` | `anti_vehicle` is true for exactly the nine kinds in R2 and false for Riflemen, Militia, Insurgents, Scout Cars, Rotary Gun Tanks, Armed Pickups and Sappers. | No (Q3) |
| R3 | `test_counter_two_of_three_buys_are_anti_vehicle_and_the_heavy_keeps_its_turn` | With a seen tank army, the Barracks buys Rocket Troopers twice in three, the line factory Battle Tanks twice in three, the heavy factory only heavies. | No (Q2) |
| R3 | `test_counter_turns_are_counted_per_building` | Two Barracks each count their own buys: anti, anti, other. | No (Q2) |
| R3 | `test_counter_and_the_infantry_shift_never_hold_at_once` | No seen army turns on both shifts in one decision. | No (Q1, Q2) |
| R4 | `test_counter_later_waves_take_anti_vehicle_first_and_wave_zero_keeps_cost_order` | With a seen tank army, wave 0 keeps cost order; wave 1 takes R2 kinds first. | No (Q2) |
| R5 | `test_alert_three_seen_vehicles_in_the_base_put_anti_vehicle_buys_first` | Three seen enemy vehicles within the defence radius make the next buy of every producer an R2 kind; two do not. | No (Q4) |

## Questions for the owner

1. **What turns the counter on?** Zero Hour: the enemy owns 15 or more `Tanks`, seen or not; off below 10 (USA) or 8 (China, GLA). (a) P25's mirror: seen vehicles over half the remembered cost, above the floor; (b) a seen-vehicle count with Zero Hour's on and off levels scaled to Wargrid's armies; (c) (a) plus an off level. Recommend (a): the infantry rule is approved and fair, and 15 tanks is rarely seen before minute 6; add (c) only if the match shows flipping.
2. **How big is the answer?** Zero Hour changes one complimentary team and keeps the waves. (a) two of three line buys plus waves leading with counters (R3, R4); (b) one anti-tank rider group per wave, like the P25 Sapper rider; (c) every turn. Recommend (a), the mirror of the approved P25 rule.
3. **Which kinds count against light vehicles?** Rotary Gun Tanks, Scout Cars and Armed Pickups wear `light_vehicle` armour: rockets do 50 %, cannons 100 %. (a) R2 as written (tank-armour classification); (b) answer the armour most of the seen vehicle cost wears, so cannons only against Rotary Gun Tanks. Recommend (a) for the slice and watch the match.
4. **Base alert in this slice?** (a) out, decided by the match; (b) in, as R5. Recommend (a).
5. **The Dry Wells China lead: in P30?** It is faction data that matches Zero Hour's prices, and a seen-unit counter cannot reach it. (a) out of P30: a faction balance item after F70's layout fix, as F70's row orders (user, 2026-12-01); (b) in P30 as a step 0 (for example BR7's vehicle share before wave 0). Recommend (a). Not checked: collector saturation (3 Chinooks and 4 trucks both yield 9000, so whether USA would earn the same with 2 is unknown).
6. **What counts as done?** (a) the owner's match only; the seeded lab is reported, not a bar; (b) the match, plus the lab as a guard: the rush rate and every usa-china cell stay inside or above their base intervals; (c) a usa-against-china win-rate target (faction balance, conflicts with Q5 (a)). Recommend (b).

## Decided for you

- P25's memory window, drop rule and floor are reused unchanged; turns are counted per producing building in `_buy`, as P25 counts them.
- The lab commits on `p30-botlab-variation` (`f98dbc36`, `4993b5db`: `bot_lab.gd`, `tools/bot_lab_summary.py`, its test, guide 13 and the sim-interface line) are cherry-picked onto this branch for slice step 4.
- The minute-4 verdict rests on one probe match; seeds do not vary the opening on Dry Wells (the first random draw falls after minute 4), so one match is the whole opening for one start order; starts 2,1 give China 9900 instead of 10200 (`p30-variation.md`, private) and were not probed.

## Out

The opening and faction prices (unless Q5 (b)), the base alert (unless Q4 (b)), unit target priorities, counters for air and defences, difficulty levels (M8.1), collector counts, the guide chapter, benchmark and Deck rows (package gate).
