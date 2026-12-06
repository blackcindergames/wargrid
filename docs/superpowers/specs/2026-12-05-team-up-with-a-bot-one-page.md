# Team up with a bot (offline seat): one page

Day run 2026-12-05, lane 3 of six on one integration branch; scope approved by the owner (user, 2026-12-05): the Later item "Team up with a bot" in [packages](../../packages.md), seat only, plus F61. Lobby, match setup, team presentation and the replay path; no simulation rule change.

## What the player will notice

The offline lobby lets you add a bot to your own side. In the match your allies look like allies. A match with bots on your side starts and plays (2v2 on Breakwater, 3v3 on Flashpoint). The result panel groups your team and shows enemy units lost.

## Observations that would refute it

- An allied bot that attacks its human or never leaves base in a headless 2v2 and 3v3 with `teams=1,1,2,2` and `1,1,1,2,2,2` (earlier bot runs show both layouts fighting and ending).
- Any existing default setup changing: the pins MS8 (`test_match_settings.gd:87-88`) and OB1, OB4 (`test_offline_bots.gd:37,62`) stay as they are.

## First playable slice

- **Setup.** `MatchSettings.teams` takes a per-bot team list while `teams(seats, bot_count)` keeps its output. The offline path carries it: `launcher.gd:483`, `:968`, `:974` (saved picks), `offline_driver.gd:257`, `match_screen.gd:846` (restart and rematch); `SkirmishMain` has no teams field yet. Host mode keeps its bots on team 2 (`launcher.gd:478-483`, P7 unchanged), also after switching the mode from skirmish to host (`launcher.gd:267-275`). Teams need not be equal.
- **Replay.** The playtest header already carries `teams` (`match_screen.gd:260`), but `tools/playtest_session.py:127-141` drops them, `tools/replay_session.sh:27-32` passes none and `headless_client.gd:258-263` rebuilds them as "every bot on team 2". All three carry the teams through, with a replay test of an ally match.
- **Places that assume a bot is an enemy or a team has one human:** the debug fog toggle (`match_screen.gd:788-794`, first bot's team), the lobby summary "vs N bots" and `_hue` (`launcher.gd:616-622`, `:645-647`), `ping_marks.gd:9`'s fixed ally colour. Pings stay hidden offline.
- **Lobby, in a newcomer's words.** Today the button reads "+ Add enemy bot" (`launcher.tscn:274`) and the headings read Team 1 and Team 2. Offline: headings "Your team" and "Opponents" with an add button under each, an Ally/Enemy toggle on a bot row, Start refused with its reason when no bot is on the other team, the preview's starts coloured by team, the map list showing the player count ("Flashpoint · 6 players").
- **Who is on your side, in the match.** Today offline `offline_driver.gd:244` `teammate()` returns 0, so `match_screen.gd:244` clears the team colours and the allied bot is drawn in enemy red; the result panel groups "Your team" only for a human teammate (`match_screen.gd:745-760`); the "You are out" and "You and X vs N bots" lines exist only online (`online_driver.gd:457-467`); `teammate()` names one player, not two allies; `Palette.BOT_SLOTS` has two entries. Build:
  - World player colours for every offline match with more than two players, by hue family: you blue, each ally its own cool hue, each enemy its own warm hue; the minimap's shapes are the cue beside colour (user, 2026-12-05). 1v1 keeps today's colours. This lane owns the colours; the minimap reads them.
  - Result rows grouped with an ally mark, and F61 on the same panel: "Enemy units lost", the opposing team's summed `units_lost` (exact in 1v1, a team total otherwise).
  - A start line naming the sides.
  - An offline "You are out, your allies play on" line: the simulation already plays on when a human is defeated while a teammate lives (`simulation.gd:207-214` ends the match only when at most one team still holds a victory building), so today the human would watch in silence.

## Tests

The setup; lobby layout tests for 1v3, 3v1, 3v3 and no opponent; a headless offline team match with an ally through the simulation interface; the defeated-human-with-living-ally case naming the outcome above; a test per presentation item; the result-panel layout test; every colour pair against the distance bar of 20, also under simulated deuteranopia, for sides of up to three players. A miss is reported to the owner, never waved through. Sides of four or more (1v5 on Flashpoint) reuse the family's hues with a shade and are named in the report as outside the tested bar.

## Decided for you

- F61 counts the opposing team's summed `units_lost`: kills per player do not exist in the simulation (`simulation.gd:115`, `:119-135`), and adding them would be a simulation change.
- The lobby wording above is a default; it joins the day's advisory War Room round with the hues.

## Out

The ally riders (defends your base, tells you, comes along, answers pings), online bot teams (P7 stays), ready-up and humans on both sides (P11). A plain self/ally/enemy colour switch with editable colours is recorded as a rider on the Later item "Play it your way".
