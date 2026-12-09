# P38 A roster for the lobby: one page

Row P38 in [packages](../../packages.md), workshop WP8 ([visual polish workshop answers](../../reference/design-answers-2026-11-08.md#visual-polish-workshop-user-2026-12-05), "Play menu (WP8, P38; after ally-bots is on `main`)"). Unblocked: the Later item Team up with a bot (ally-bots) is on `main` (`0640acaf`). Launcher only; no simulation, relay or `protocol/` change. Branch `p38-lobby-roster` from `main` `a4c90e20`.

## What the player will notice

Each bot row ends in a small three-dot button instead of today's X. It opens a menu with "Move to other team" and "Remove bot"; nothing happens until the player picks an entry, so a stray click no longer deletes a bot (this reverses the one-click X of 2026-11-26). Mouse and keyboard reach the menu like any other control.

Each row starts with a coloured disc in the player's colour. The disc holds the number of the start that player holds on the map, the same number the map's marker shows, so "3" in the row is the "3" on the map. It stays empty until a start is picked for that player.

Start picking works both ways: select a row, then click a start, and that player takes it. With no row selected, a click places you first, then each bot, as today. The two team panels carry a neutral accent: their label and a grey bar, never the blue and red of the relation hue families.

The picked pictures are the workshop sheets `15-lobby-approved` (2v2) and `16-lobby-approved-1v1` (private `day-2026-12-05/workshop/handoff/mockups/`, `.svg` sources beside them), with the "Contextual menu" and "Linked starting positions" panels of `14-lobby-controls`. They stay private: crops are local-only pair-look pictures, never committed. Where they differ from the recorded decisions:

- Team panel accents: the sheets draw a blue bar for Your team and a coral bar for Opponents; the row's "neutral team panel accents" (the workshop's agent default: label plus grey bar) wins, so the bar is a "differs" with the row cited.
- Team labels: the sheets set "YOUR TEAM" and "OPPONENTS" in blue and coral capitals; the neutral accent keeps today's heading words and colour ("Your team", "Opponents"), a "differs".
- Menu wording: the controls sheet reads "Move to opponents"; the row's words are "Move to other team". The build starts with the row's words (owner question 2).
- Sheet 15 shows no Ally/Enemy toggle in the bot rows; today's rows have one (owner question 3).
- Free starts: sheet 16 (1v1) draws starts 2 and 4 numbered and filled in green and orange though nobody holds them, and both sheets number every row; the row says "empty until picked". The build starts with the row: held starts and rows numbered, free starts today's dashed ring without a number, rows empty until picked. A "differs" on both points.
- Start plates: the sheets put each start on a sand hexagon plate; the preview keeps today's markers on the map. A "differs".
- Full lobby: the controls sheet's "Full lobby" panel keeps "+ Add ally bot" visible but disabled beside the reason; today the add buttons hide at the start count and the count line says why (LL2). Out of this slice, a "differs".
- Map hint: sheet 15 reads "Select a player, then a start position."; mock-up text is not a pick, so the build keeps Wargrid's hint and adds the select-first way to it (slice step 3).

## Observations that would refute it

- The three-dot button is not found: a player who wants to remove or move a bot hunts for it, or reads the dots as decoration.
- Two clicks for a removal feel slow when trimming a full lobby.
- The numbers do not read as "which start is mine": players look at the colours, not the digits, or confuse the start number with the bot's name number ("Bot 2" holding start 3).
- Select-then-click is not discovered, or a selected row stays selected and the next click moves the wrong player.

Existing data first: the owner's own complaint ("one-click X") is the reason for the row (user, 2026-12-05); today's map markers already carry the player colours (`map_preview.gd:147-158`), so colour alone links rows and starts in 1v1 and 2v2. The bot-name and start-number collision is visible in sheet 15 itself (Bot 2 holds start 2, Bot 1 holds start 3).

## Does start picking touch `protocol/`?

No. The relay forwards `settings` (host only) and `pick` as opaque JSON objects (`relay/room.go:300-344`); `protocol/vectors` (`settings.json`, `pick.json`) and the conformance suite fix only the envelopes. The host already sends every start it sets in `settings.chosen`, bots included (SP2, `test_launcher.gd:2944`), and the guest already adopts the settings' placement of its own marker (SP3). Row-then-start for your own row and the bots' rows is launcher-only, offline and in Host game.

What stays open is a rule, not wire: whether the host may select the friend's row and place the friend (owner question 1). Either answer rides on `settings.chosen`; neither needs a relay or protocol change. No test for it is written until it is answered.

## First playable slice

1. **Row menu** in `game/scripts/launcher.gd` `_make_row`: bot rows get a `MenuButton` named `Menu` in place of `_remove_button` (`launcher.gd:581`, `:656-666`), the `ACTION_WIDTH` square at the action column's right edge, focusable, Enter and Space open it. Its face is three vertical dots drawn as an icon like `REMOVE_ICON` (`ui/remove_x.svg`), not the "⋮" character: Public Sans has no such glyph and the browser build draws a box. Its popup holds "Move to other team" (Skirmish only; it calls `_switch_side`) and "Remove bot" (`_remove_bot`), acting on `id_pressed`; disabled while asked, as the X is today. Host game's menu holds "Remove bot" only: online bots stay on team 2 (ally-bots one page, Out). Guest rows get no menu.
2. **Start numbers**: the row's `Swatch` becomes a disc in the player's colour holding a `Number` label: the start the player holds (`_spots` offline and on the host, `_guest_spots()` on the guest, so the guest's own confirmed start shows and a rejoin adopts none, SP6), empty until picked, cleared on a map change. The ink is chosen per hue (`_number_ink(hue)`) so it reads at 4.5:1 or more. The map preview draws the same number inside each held start's 10 px marker and records it in `drawn_numbers` (start → text) and `drawn_number_rects` (start → drawn rect), beside `drawn_starts`.
3. **Start picking both ways**: a click on a row (not on its dropdown or menu) selects it; the next start click places that player and clears the selection; Esc or a second click on the row clears it. With no row selected, today's order holds (you, then each bot). The map hint keeps Wargrid's `HINT_BOTS` and adds the select-first way, starting wording "Click a free start to place yourself, then each bot, or select a player first. The game places the rest."
4. **Neutral team panels**: the `Team1` and `Team2` boxes become panels with their label and a grey bar on the left edge.
5. **Tests (red first)**, in `game/tests/test_launcher.gd`, listed below; RM1 to RM3, SN1 and SN2 are written tonight, the rest with the build. Re-pins with the build (the one-click X and, if question 3 removes it, the toggle): LL3 `test_lobby_remove_bot`, the X column check in `test_lobby_guide` (`:2005`), LL5 in `test_lobby_code_at_host_game` (`:2050`), LL6c (`:2152`), `test_lobby_look_lines_up` (`:2823`). The swatch readers re-pin if the disc stops being a `ColorRect` with `color`: LL1 (`:1908`), M14 in `test_waiting_lists_bot_slots` (`:1682`, `:1684`), `test_waiting_edges_neon` (`:1699`), and AY18 (`:3417`, `:3422`), whose `as ColorRect` cast then becomes a script error rather than a failed check. With question 3: AY15 `test_lobby_ally_bots`, `test_lobby_full_map_without_opponent`, `test_lobby_mode_round_trip_keeps_an_opponent` (`:3381`), `test_lobby_colours_by_family` (`:3416-3419`) and the "skirmish no opponent" state of `test_lobby_layout_sizes` (`:2695`).
6. **Pair look**: offscreen captures of the Play page in Skirmish 2v2 and 1v1 on Breakwater, at 1280x720, 1280x800 and 1920x1080, beside sheets 15 and 16 at the same scale and framing (anchor: the Players heading); one more with the menu open beside the controls sheet's "Contextual menu" panel; one of the three-dot icon at 1x and 2x beside the sheet's glyph; one image per difference and per visual number below.
7. **Owner look**: a focus card `p38-roster` with questions from the refuting observations, then a ten-minute session of setting up matches.

## Tests

- RM1 `test_lobby_row_menu` (written): at 1280x720, 1280x800 and 1920x1080, in Skirmish and Host game, each bot row has a `Menu` (`MenuButton`) and no `Remove`; its items are "Move to other team" and "Remove bot" in Skirmish, "Remove bot" in Host game; it takes keyboard focus, is at least 32 px square, sits inside its row with its right edge under the Guide button's; the page passes the layout checks.
- RM2 `test_lobby_row_menu_acts` (written): "Move to other team" moves Bot1 to your team and back; "Remove bot" removes that bot only, with no confirm, in Skirmish and in Host game.
- RM3 `test_lobby_row_menu_keys_and_fit` (written): at 1280x720 with three bots, Enter and Space on the focused menu of the lowest bot row open it without starting the match, and the open menu fits on screen.
- SN1 `test_lobby_start_numbers` (written): at the three sizes, every row has an empty `Number` before any pick; after you take start 3 and the next click places Bot 1 on start 2, the rows read 3, empty, 2 and the preview's `drawn_numbers` holds 3 and 2; each map digit fits inside its 10 px marker; each number sits inside its disc, inside its row; a map change empties every number; a guest whose own start the host confirms in a settings message after the welcome sees the host's, its own and the bot's numbers.
- SN2 `test_lobby_start_number_ink` (written): `_number_ink(hue)` reads at 4.5:1 or more on every player hue (`OWNER_BASE`, `OWNER_BRIGHT`, the ally and enemy families, so Neon included), and each row's number is drawn in an ink that reads on its hue.
- SP7 `test_start_pick_selected_row`: selecting Bot 2's row and clicking a free start places Bot 2 there and clears the selection; selecting a placed row and clicking its own start frees it; with no row selected the old order holds (SP1 unchanged).
- SP8 `test_start_pick_selected_row_host`: in Host game the host's own and the bots' rows can be selected and placed; the friend's row follows owner question 1.
- RM4 `test_lobby_row_menu_disabled_while_asked`: once Start match is asked, every row menu is disabled (as LL6c pins the X today).
- SN3 `test_lobby_start_numbers_host_view`: in Host game the host's, the friend's and the bots' rows show the starts in `_spots`, the friend's after its pick is folded in.
- SR1 `test_lobby_selected_row_look`: a selected row looks different from a hovered and from a focused row (fill plus underline against the focus ring), and selection survives focus moving away.
- TP1 `test_lobby_team_panels_neutral`: both team panels carry the same grey bar, no relation hue.

## Visual numbers

Nobody picked these; each gets a pair-look image with the starting value, and the owner re-picks. Starting values scale sheet 15 (760 px wide) to the launcher's 1280 logical px (factor 1.68):

- Row disc: 24 px across (sheet r = 7), the player's colour, the number bold at 13 px (sheet 8 px).
- Number ink per hue: the sheet's dark ink `#14202a` reads under 4.5:1 on red `d6120c` (3.11), purple `7242fe` (3.09), Neon purple `a040ff` (3.68), Neon blue `2f7bff` (4.25) and teal `0e92a7` (4.48). Starting values: white on `d6120c` and `7242fe` (5.32, 5.35), black on `a040ff`, `2f7bff` and `0e92a7` (4.67, 5.40, 5.69), `#14202a` on every other hue (4.52 to 12.69). Lightened and darkened family shades past the tested sides stay outside the bar, as the ally-bots colour bar.
- Map marker number: the same ink and weight inside today's 10 px marker, at 11 px; the sheet's cream marker edge (`#f1e7cd`, 0.8) versus today's dark edge.
- Free starts: no number and today's dashed ring (sheet 16 numbers and fills them, see the differences above).
- Menu button: the `ACTION_WIDTH` square, three dots drawn as an icon about 15 px tall in the muted text colour (sheet: a "⋮" at 9 px, `#a6b7c3`).
- Menu popup: the controls sheet's panel (fill `#233540`, edge `#506875`, radius 4) with a separator and "Remove bot" in the coral text `#efaaa2`.
- Selected row: the launcher's selected look (fill plus underline, the workshop's selected-versus-focus default); nothing is drawn for it on the sheets.
- Team panel bar: 3 px grey on the left edge (sheet: 3 px in the team's hue).

## Decided for you

- The menu is a Godot `MenuButton` named `Menu`; tests act through the popup's `id_pressed`.
- Host game's menu has no "Move to other team" (online bots stay on team 2) rather than a disabled entry.
- The row number reads `_spots` and `_guest_spots()`; no new state.
- The map's numbers are drawn by `MapPreview` beside its markers and exposed as `drawn_numbers` and `drawn_number_rects` for tests, like `drawn_starts`; the ink comes from one launcher function, `_number_ink(hue)`.

## Owner questions

1. In Host game, may the host select the friend's row and place the friend? Today the friend picks their own start and the host cannot take it (SP2). Recommendation: no; the friend places themselves, the host places itself and the bots. No protocol change either way.
2. Menu wording: the row's "Move to other team", or the controls sheet's "Move to opponents" / "Move to your team" (today's toggle tooltips say "Move this bot to the opponents" and "Move this bot to your team")? Recommendation: Wargrid's own words, naming the target side: "Move to the opponents" on an ally, "Move to your team" on an opponent (today's tooltips without "this bot"); the build starts with the row's words until answered.
3. Does the Ally/Enemy toggle leave the bot rows now that the menu moves bots? Sheet 15 has none. Recommendation: yes, it leaves; the headings already say which side a bot is on.

## Out

Predicted starts (2026-11-27 stands, user, 2026-12-05); the rest of WP8: the tabs' look, the "N / N slots" count at the top, add buttons kept visible but disabled on a full lobby, hexagon start plates, a map browser, difficulty, the footer summary's new wording, controller input beyond keyboard focus; the friend's colour pick and humans on both sides (P11); the guide chapter, benchmark and Deck rows (package gate). The Settings reduced-motion row belongs to P34/P35, not here.
