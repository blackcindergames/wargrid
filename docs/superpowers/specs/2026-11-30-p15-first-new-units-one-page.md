# P15 First new units: one page

Package row: [packages](../../packages.md#day-lane) P15. Settled, not asked again: decisions 15-1 to 15-14 and the one page answers ([design answers](../../reference/design-answers-2026-11-08.md#p15)): ids and display names, the Heavy Tank's +10 % health, the Twin-Gun's primary splash only, the kind-row cap first, the looks picked in the `p15-heavies` War Room round (branch `p15-heavies-round`). Evidence: the private prep of 2026-11-30 (`p15-brief.md`, with simulated duels, a code map and the picked shapes as numbers).

## What the player will notice

Once a vehicle factory stands, each faction can build a heavy building that makes only its heavy tank: USA **Armor Works**, China **Tank Arsenal**, FRC **Scrap Yard** (2000, 45 s, as Zero Hour's Propaganda Center, which gates the Overlord). Line tanks stay the opening buy; the heavy building is a commitment the enemy can scout and raid, and losing it stops the heavies.

- **USA Heavy Tank** (1100, 550 HP, the Battle Tank's gun): the Battle Tank's hull under a wide turret. From slice 2 its point-defence laser shoots down rockets fired at it or at units near it.
- **China Twin-Gun Tank** (2000, 1100 HP, slow, turns slowly): a stepped citadel 1.2 cells long and visibly taller than the line tanks, firing two 80-damage shells in quick succession every 2.3 s.
- **FRC Scrap Tank** (800, 500 HP): its gun grows with salvage. Crates from vehicles that FRC units kill raise it from one shot every 2 s to one every 1.5 s, then to a two-barrel pair every 0.75 s. The turret grows with each tier, so the tier is visible.

Bots build the heavy building after their factory and keep producing heavies from it. The heavies share a heavy-tank glyph of their own on the cards. Selecting an army of seven or more kinds shows five kind rows and a sixth `+N kinds` row. The heavies use the picked look and stand beside today's line tanks until P2.4 redraws those.

## Observations that would refute it

- FRC armies end up nothing but Scrap Tanks. Existing data predicts this: at tier 0 the Scrap Tank already gives more health for less money than the Battle Tank, and 11 Scraps at tier 0 beat 8 Heavy Tanks of equal cost and keep 7 (private duel notes).
- The Heavy Tank is never worth building: the duels have it lose to the Scrap Tank at equal cost at every tier and only break even against Battle Tanks in groups of 9 against 11.
- A Twin-Gun push cannot be stopped by anything but rocket infantry, or a few Twin-Guns beat any mix (the duels: two Rocket Troopers, 600, kill one; China's Rotary Gun Tank cannot hurt it).
- Scrap tier 2 never shows up in a ten-minute match, or shows up and decides it.
- A heavy draws as another unit, the Scrap Tank's turret does not change after a crate, a heavy is stuck at a factory exit or in a gap, or the Twin-Gun plays the USA cannon.
- You skip the heavy building all match, or the bot's heavies arrive only after the match is decided.
- A selection of seven kinds overflows the panel or loses a kind from the header count.

Already ruled out by data: the 0.9-radius Twin-Gun leaves the factory, follows the rally and arrives on 16 of 16 start-to-start routes on the four maps, and six pass Ashfall's 1.9-cell gaps (private duel notes).

## First playable slice

1. **Rows and data:** three unit rows and four weapon rows from the Zero Hour values in the prep's conversion table; three heavy building rows (prerequisite the faction's factory, `produces` the heavy, slot `heavy_factory`) with a slot on every map start (`tools/zh_map/`); the building last in each `build_order` and its own `units_for` entry; shot sounds per weapon (`twin_gun` China cannon, `scrap_gun*` FRC cannon); card keys (builder `S`, the heavy `Q` on its building); counter lines; order voice.
2. **Kind-row cap** as specified in the [HUD v5 layout](../../reference/hud-v5-layout.md#selection-panel).
3. **Heavy glyph** shared by the three heavies (heavier hull, doubled barrel), confirmed in an advisory War Room round after the build. **Heavy buildings** in a stand-in shape distinct from the factory; their look is a War Room round after the match if the gate survives it.
4. **Shapes** as picked: Twin-Gun Tank (China A at size A), Heavy Tank (USA B), Scrap Tank (FRC "Turret grows" with three turrets, drawn from the tier in the view rows); the China hull exception (0.75, 0.94) in the shape audit; tiers 1 and 2 audited too.
5. **Re-pins** for the bot traces and digests that move, with values read from the runs.

**Owner match (ten minutes, offline, Dry Wells):** play FRC against a China bot. Build Scrap Tanks and watch a turret grow after kills, face the bot's Twin-Gun push, and box-select the whole army once. Then, if time allows, a short USA start to see the Heavy Tank and its card cell.

**Slice 2, after the match: the point-defence laser** (user, 2026-11-30, replacing the plan to ship it after P15). Shots are instant in Wargrid, so nothing is in flight to shoot down: an enemy `infantry_missile` shot whose line from shooter to target passes within 2.6 cells of a ready Heavy Tank, with the target within 4.8 cells of it, is cancelled (no damage, no splash) and a laser beam drawn instead, then that laser waits 1 s; with several ready lasers the lowest id fires (Zero Hour `americavehicle.ini:1971-1976`, `weapon.ini:378-392`: scan 500 ms, range 120, one shot per 1000 ms). New simulation code, test-first, with a short USA match after it. When travelling shots land (ground batch A1) it becomes a real interception. Zero Hour's secondary infantry zap (100 damage within 2.6 cells) is left out, a recorded departure.

**Slice 3, salvage (user, 2026-11-30, after match 1; rule settled the same evening, [design answers](../../reference/design-answers-2026-11-08.md#p15)):** idle or guarding weapon salvagers below their top tier fetch a visible crate within 3 cells of their home spot when no visible enemy is within 5 cells of it, and return, any order cancels it, bots included through the same rule; a crate goes first to a weapon salvager below its top tier, then by lowest id; the crate look and tier display from the War Room round (crate B, an FRC heap on a mat; tier B, three pips on the panel and kind rows, with the additions in the [design answers](../../reference/design-answers-2026-11-08.md#p15)), with a pickup flash and sound.

**Slice 4, the Sapper (15-6 to 15-9; built 2026-12-01):** the FRC Barracks trains `frc_suicide_infantry` (200, 5 s, 120 HP, speed 1.0, sight 8, vision 6, key E). Its one shot hits the target, everything within 0.72 of the Sapper and the Sapper itself, 500 explosion each, in the same volley; allied Sappers in the ring are spared, enemy ones die (15-8); no bot list has it (15-9), the faction guide lists it from the Barracks. A blast effect where it stood replaces muzzle, streak and hit; the shot plays the vehicle-death explosion. Owner match: FRC against a China bot on Dry Wells with the `p15-sapper` focus card.

- **Range 0.5, a recorded departure:** Zero Hour's 1 unit (0.04 cells) failed the rider's test of reaching a standing Rifleman one cell away: attackers approach to cell centres, and a Ranger's edge (radius 0.28) sits 0.32 from the next one, so any reach below that never closes. 0.5 (reach 0.4) is the round value above it.
- **Trigger (user, 2026-12-01):** only its own attack; crushing sets it off later; automatic blasts watched in the match ([design answers](../../reference/design-answers-2026-11-08.md#p15)).
- **Refuted if:** Sappers die before they arrive, so nobody trains a second batch; or three Sappers kill anything at no risk; or the blast is not seen.

## Owner match 1 (user, 2026-11-30)

FRC against a China bot on Dry Wells. "turret grow is visible and looks good." The bot won by building many rocket troopers. Whether the China bot built the Twin-Gun Tank was not watched; the second match checks it. Asks: "scrap piles must have better visualization" (an owner mock-up of a scrap pile, private) and "scrap tank should also say in the UI which upgrade tier it has". Both go to a War Room round (the crate look is the question, so it blocks its build): the crate in FRC's own look, no Zero Hour emblem, as the owner's mock-up direction beside a compact heap a salvager drives over; the tier in the HUD for every weapon salvager.

## Owner match 2 (user, 2026-11-30)

USA against a China bot. The bot fielded the Twin-Gun Tank. The laser beam was not visible: a rocket aimed at the Heavy Tank itself was cut at the tank's centre, so the beam had no length (fixed: the cut is where the line enters laser range). The owner asked for a rocket look of its own and a different beam colour; after a director, player-experience and accessibility pass: rockets are a white head with a flame and a smoke tail, every streak has a dark edge, the beam is white with a dark edge and lights when the rocket streak arrives (weapon families by shape and timing, user, 2026-11-15). Owner on that build: "the rocket style is okay, but the laser is terrible"; the laser look goes to a War Room art round. Also seen: a bot Twin-Gun chased retreating units past the owner's defence tower and ignored it, and infantry-only armies beat today's bot; both go to P25 Bots that fight back, after P15.

## Owner match 3 (user, 2026-12-01)

Slice 3 after its review fix round, with the salvage cues and the laser look D (War Room round `p15-laser`). Owner: "salvage auto pickup is good", "sounds are good", "the laser is good now", "zoom is also good". Asks: the beam should start from the barrel (built the same day); a distinct sound for a shot-down rocket, as Zero Hour's `PaladinPointDefenseLaserPulse` (goes to the night's generated-sound candidates, user, 2026-12-01). Also seen, outside P15: tanks ordered to the middle between two cliffs near the bottom start "often are obsessed with hugging the right hand cliff"; reproduced headlessly, the fix goes to P26 Tanks that leave the cliff (user, 2026-12-01). The owner also saw a Light Tank built after a crate dropped and driven near it never fetch it, below its top tier; not reproduced: a factory-built Light Tank, Armed Pickup and Scrap Tank each fetched a waiting crate 60 to 73 ticks after arriving within 3 cells; the rule's own limits (home spot more than 3.0 cells from the crate's cell centre, a seen enemy within 5 cells) remain the likely causes.

## Owner match 4 (user, 2026-12-01)

The Sapper, FRC against a China bot on Dry Wells, then a sandbox (Sappers against idle clusters, bot off). Owner: "everything seems to work fine"; shot-dead Sappers, Sappers into infantry and into buildings worked in the match; in the sandbox it "feels correct against tanks" (one blast for a line tank, three for the Twin-Gun, as Zero Hour's 500 against 370 to 1100 HP); "against infantry it's weak", which the owner holds matches Zero Hour, since a Sapper on open ground does not reach a rifle squad. Decided the same day: the trigger stays its own attack (crushing later), automatic blasts are watched, bots get the Sapper in P25, the Heavy Tank keeps 550 HP until the bot lab measures it ([design answers](../../reference/design-answers-2026-11-08.md#p15)).

## Out

Further units, asked after the match; transports, the Rocket Buggy and other ground batch A units; Zero Hour's bot wave templates for the heavies (own package); generals' points (the heavy building replaces them); a wider pathing class (decided before Emperor-sized units and P6); a second muzzle flash for the Twin-Gun's second barrel; redrawing the line tanks (P2.4); balance tuning before the match.

## Decided for you (reversible on your word)

- **Scrap clip as data:** all three Scrap guns get `clip_size` 2. Tiers 0 and 1 reload as fast as they fire (60/60 and 45/45 ticks, so their rhythm is unchanged), and tier 2 fires at 23 ticks with a 3-tick reload. No simulation line, no reset in `Salvage.collect`. Today `shots_left` is seeded from the tier-0 gun, so a tier that adds a clip never reloads.
- **Twin-Gun sight 9** instead of Zero Hour's 8, because the definitions lint DL6 needs it at radius 0.9; radius 0.9 per the size exception.
- **Heavy Tank reuses `cannon`:** Zero Hour's Paladin and Crusader guns are identical in the INI.
- **Heavy building values:** 2000, 1350 ticks (45 s), 1000 HP, 3 × 3 like the factory, sight 8, power -1 for USA and China (Zero Hour's Propaganda Center draws 2; -1 keeps one power plant enough), 0 for FRC; ids `usa_heavy_factory`, `china_heavy_factory`, `frc_heavy_factory`. Its icon reuses the factory icon.
- **Zero Hour's general's point was an exclusive pick, not a timing gate** (rank 1 is reached at second 0, `rank.ini:5-10`; Paladin against Stealth Fighter or Spy Drone, Marauder against Scud Launcher, `science.ini:88-104`, `:422-438`); a building per faction stands in for it until General's powers light.
- **Selection diamond:** sized by the weapon as today, except that the Twin-Gun gets a wider diamond to match its 1.2-cell body.
- **Bots:** the heavy building is the last `build_order` entry, and its `units_for` list holds the heavy only.
- **Before the match:** a headless bot-lab count (heavy share of army value at minute 10, Light Tanks built after the Scrap Tank is available, Scrap tier-ups) and a match card that says to drive the Scrap Tank onto a crate.
- **Kind-row cap order:** roster order unchanged (15-10), so USA and China fold their builder and collector into `+N kinds`.
- **Sapper and counters:** no counter line and no Beats or Weak entries in the guide, since counter times compare sustained fire and a weapon that fires once has none; its guide card says "Blows up beside its target · Hurts your own units nearby" instead.
- **A pack spends only what the target needs:** a Sapper whose target already takes lethal damage earlier in the same tick does not fire, as Zero Hour deals instant damage at once (GeneralsGameCode `0f43d371d`, `Weapon.cpp:1061-1067`); without it three Sappers reaching a Battle Tank together all died for one kill (review finding, 2026-12-01).
- **Sapper look:** look C from the Sapper round (user, 2026-12-01): a compact robot with owner-colour shoulder plates, a cream visor band and a glowing chest core; its card glyph follows the body and is confirmed in an advisory round.

## Questions for the owner

Answered (user, 2026-11-30): Scrap tier 2 at Zero Hour's values; China hull 0.75 as picked; port as picked; heavies plus the Sapper, the rest asked after the match. After a director, player-experience and engine-gating pass the same day (all three found that ungated heavies leave one useful tank per factory card): a heavy building per faction gates the heavies (15-1 reopened; Beyond All Reason's advanced factory and OpenRA's prerequisites gate the same way), named Armor Works, Tank Arsenal and Scrap Yard; the point-defence laser is built in P15 as slice 2; the heavies get a glyph of their own now.
