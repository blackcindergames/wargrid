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

## Out

A gain key in the game, any change to the `Voice` bus, other cues' levels.
