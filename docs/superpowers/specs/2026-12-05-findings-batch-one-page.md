# Findings batch F75, F30, F59: one page

Day run 2026-12-05, lane 5 of six on one integration branch; scope approved by the owner (user, 2026-12-05). Findings rows: [status](../../STATUS.md). Presentation only. F61 moved to the ally-bots lane, which rebuilds the result panel.

## What the player will notice

- **F75:** the build card says what a building lets you do, one line per building in the `ABILITY_LINES` style (`hud_model.gd:147`), for example that a supply depot lets you gather.
- **F30:** the refusal beep is clearly audible beside the other sounds and the music.
- **F59:** the announcer voice sits a little lower in the mix.

## Observations that would refute it

- A build-card line that repeats the "Needs X" line, overflows the card, or is missing for a buildable kind of any faction (layout test over every kind).
- In the owner's listening step, the beep is still lost or now harsh at the picked gain; the announcer is too quiet against unit voices.

## First playable slice

- **F75:** one line per buildable kind of every faction that fits the card, never repeating the "Needs X" line. The word table goes on this page before the build and gets the player-experience pass; a layout test covers every kind.
- **F30:** the `error` cue at +10 dB. The owner picks among +6, +10 and +14 by ear in the day's advisory round's listening step; no key in the game.
- **F59:** the announcer 3 dB quieter as a default, on the announcer's own player (`sound_player.gd` `_voice`), not on the `Voice` bus it shares with the unit voices (`:32-36`). It joins the listening step.

## F75 word table

One `ABILITY_LINES` entry (`hud_model.gd:147`) per kind in a builder's `builds` list: six for USA and China, five for FRC. The card's Reason line already says "Needs X", so no line names a prerequisite; a line says what the finished building gives you.

Room: the card is 248 px (`CELL_CARD_WIDTH`, `hud.gd:47`) less the `HudSlab` panel's 8 + 8 px content margins (`game/ui/game_theme.tres`), so 232 px for the 13 px PublicSans Regular body line (`hud.gd:946`). Widths below come from `Font.get_string_size` at 13 px, the call `_text_width` makes, with the font's import settings (no hinting, half-pixel positioning). A line too wide for one row breaks at ` · ` (`_fit_line`, `hud.gd:960`), so the width column is the widest row the card shows.

| Kind | Building | Line | Widest row (px) |
|---|---|---|---|
| `usa_power_plant` | Power Plant | Gives 5 power to run your base | 186 |
| `usa_supply_center` | Supply Depot | Lets you gather supplies · Comes with a Supply Helicopter | 193 |
| `usa_barracks` | Barracks | Trains Riflemen and Rocket Troopers | 222 |
| `usa_factory` | Vehicle Factory | Builds Scout Cars and Battle Tanks | 211 |
| `usa_heavy_factory` | Armor Works | Builds Heavy Tanks | 117 |
| `usa_defence` | Missile Battery | Shoots missiles at attackers · Stops on low power | 169 |
| `china_power_plant` | Power Plant | Gives 10 power to run your base | 191 |
| `china_supply_center` | Supply Depot | Lets you gather supplies · Comes with a Supply Truck | 164 |
| `china_barracks` | Barracks | Trains Militia and Anti-Tank Troopers | 220 |
| `china_factory` | Vehicle Factory | Builds Medium and Rotary Gun Tanks | 225 |
| `china_heavy_factory` | Tank Arsenal | Builds Twin-Gun Tanks | 137 |
| `china_defence` | Rotary Gun Tower | Spins up to fire faster · Stops on low power | 131 |
| `frc_supply_center` | Supply Cache | Lets you gather supplies · Comes with a Laborer | 148 |
| `frc_barracks` | Barracks | Trains infantry, including Sappers | 202 |
| `frc_factory` | Vehicle Yard | Builds Light Tanks and Armed Pickups | 231 |
| `frc_heavy_factory` | Scrap Yard | Builds Scrap Tanks | 115 |
| `frc_defence` | Tunnel Hub | Units inside heal, exit at any hub · Comes with two Rocket Fighters | 195 |

Each claim traced to the definitions and simulation: power from `power` in the kind rows; "Comes with" from `spawns_on_complete`; "Stops on low power" from `powered` and `combat.gd` `_is_dark`; "Spins up" from the `rotary_tower_gun` `ramp`; the Tunnel Hub's shared `tunnel` pool and `_heal` in `containers.gd`. FRC Barracks names only Sappers because "Trains Insurgents, Rocket Fighters and Sappers" is 284 px. The FRC rebuild from rubble is left out: it holds for every FRC building and says nothing about one. The layout test asserts every kind has a line, no line contains "Needs", and every ` · `-separated row fits the room.

## Out

A gain key in the game, any change to the `Voice` bus, other cues' levels.
