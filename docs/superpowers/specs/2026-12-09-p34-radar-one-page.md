# P34 Radar that shows when it drops: one page

Row P34 in [packages](../../packages.md), workshop WP3 ([visual polish workshop answers](../../reference/design-answers-2026-11-08.md#visual-polish-workshop-user-2026-12-05), "Minimap (WP1 to WP3, P33 and P34)" and "Agent defaults"). Sounds wait for the blocking listening round `p34-radar-sounds` (radar down, radar up, placement tick). Presentation only; no simulation pin moves. Branch `p34-radar-sounds` from `main` `a4c90e20`.

## What the player will notice

When low power takes the radar away, the minimap collapses for about 200 ms (the map dims under three thin lines and "SIGNAL LOST"), then settles on a dark panel with a struck-through power bolt, "RADAR OFFLINE" and "Insufficient power". One short descending cue plays with the collapse. When power returns, a cyan line sweeps down the minimap for about 320 ms ("ACQUIRING SIGNAL" under it) and the map is back. One rising cue plays with the sweep. No brackets mark the return (a fourth bracket meaning, agent default 2026-12-05). Neither cue repeats while power stays low; the "Low power" announcer line and the top strip's `LOW POWER · DEFENCES OFF` stay as they are. Placing a building plays a tick in place of today's generic click.

The picked picture is the workshop sheet `04-power-states` (private `day-2026-12-05/workshop/handoff/mockups/04-power-states.png`): the agreed frames "Shutdown" (150 to 250 ms signal collapse), "A — System offline", "Restoration" (250 to 400 ms acquisition sweep) and "Back online" without its corner brackets, which the owner's answers drop. The sheet stays private: crops are local-only pair-look pictures, never committed. The bolt is amber on the sheet; low power keeps `warn` (agent default 2026-12-05), so its colour is a "differs" with that default cited.

## Observations that would refute it

- The collapse or the sweep reads as a glitch of the game, not as the radar going down or coming back.
- The player misses the change at play: the minimap is in the corner, the cue is lost under battle sound, or the down cue and the "Low power" line on the same edge blur into one muddle.
- Rapid power toggles (a plant finishing while another dies, a building queue filling) give a run of cues or animations.
- The tick is lost among the HUD clicks, or reads as a button press rather than a building set down.

Existing data first: today the minimap switches to "RADAR OFFLINE" and the cause at once, with no animation or sound (`minimap.gd:264-275`; MM13 in `test_minimap.gd:649`), and the owner took that power loss to the workshop after day-run match 1 (design answers, "Visual polish workshop"). The low-power line fires once per rising edge with a 3600-tick cooldown (`sound_director.gd:302`, `announcer.gd:4`), which is the same edge the down cue uses.

Zero Hour, for length and character only (GeneralsGameCode `7a8afad71`; INI from `INIZH.big`): one UI sound on each radar edge, `RadarOff` on loss and `RadarOn` on return, limit 1 (`soundeffects.ini:3974-3985`, `miscaudio.ini:8-9`), played from `Player::removeRadar`, `disableRadar`, `addRadar` and `enableRadar` (`GeneralsMD/Code/GameEngine/Source/Common/RTS/Player.cpp:3195-3262`), never for a defeated or dead player or at frame 0 (`Player.cpp:3181-3189`). Measured in memory from the Generals `Audio.big`, never copied: `gradardn` about 1.35 s, `gradarup` about 1.84 s. Placement plays `PlaceBuilding` (`gconst1a`, 3.47 s, a world sound at the builder; `Core/GameEngine/Source/GameLogic/System/GameLogicDispatch.cpp:1927-1929`, `soundeffects.ini:339-343`), not a tick.

## First playable slice

1. **Edges and cues** in `game/scripts/presentation/sound_director.gd` and `sound_cues.gd`: the director reads `Minimap.offline_reason(view, local seat)` each view; an online-to-offline edge requests `radar_down`, offline-to-online `radar_up` (both `ui: true`, `limit: 1`), on any reason (low power or a lost Headquarters, as Zero Hour's edges), only while the match was and is `ongoing` (as `_placements`, `sound_director.gd:271-276`), and never when the seat goes out (`offline_reason` is empty for an out seat, which must not read as "back online"). An edge less than 1 s after the last radar cue plays no cue at once; when that window ends, the final state's cue plays if it differs from the last cue played, so a toggle never ends on the wrong sound; the picture shows the final state throughout. `placement` gets the picked tick. Kenney picks are CC0 and enter `game/audio/sfx/` with a `CREDITS.md` row and `tools/test_audio_assets.py`; Ovani picks enter `tools/audio/licensed.py` `SFX` with a `licensed` stem; a radar cue's free fallback is its step's option A (a Kenney clip) unless the pick's note names another, and the placement tick's is today's generated click (its option A).
2. **Transitions** in `game/scripts/presentation/minimap.gd`: `_set_reason` (`minimap.gd:264`) keeps switching the state at once (dots hidden, mouse swallowed, flashes cleared) and starts a transition with its start time: the collapse over the last frame's map on going offline, the sweep on coming back. The sweep reveals the live map above the line; below it stays `OFFLINE_FILL`. Clicks work across the whole minimap from the first frame of the sweep. A new edge during a transition replaces it with the new one; there is never more than one. The age comes from one field `radar_clock_usec` (-1 = wall time), so tests and captures draw an exact age, as P35's `mark_clock_usec`.
3. **Offline look**: a struck-through bolt drawn in code above "RADAR OFFLINE" for low power, in `warn`; the cause reads "Insufficient power" (today `LOW_POWER = "Low power"`, `minimap.gd:23`; MM13 re-pins to the new words); "Headquarters lost" keeps its words and shows no bolt.
4. **Tests (red first)** in `game/tests/test_minimap.gd` beside MM13 and in `game/tests/test_sound.gd` beside `test_placement_and_errors`: listed below.
5. **Pair look**: offscreen minimap captures in the Linux container at 1280 x 800 and HUD scale 1 and 2: online, collapse at 0, 100 and 200 ms, offline (low power, then Headquarters lost), sweep at 0, 160 and 320 ms, online again; beside crops of the sheet's frames at the same size, one anchor on the minimap slot; one image per difference and per visual number below.
6. **Owner look**: focus card `p34-radar` in `game/data/playtest/focus.json` and `SHIPPED` of `game/tests/test_playtest.gd`, its questions from the refuting observations above.

## Tests

- RC1 `test_radar_cues_on_edges`: a low-power edge requests one `radar_down`; staying low requests none; power back requests one `radar_up`; a lost Headquarters requests `radar_down`.
- RC2 `test_radar_cues_quiet_outside_play`: setup, the first view, a seat going out and the end of the match request no radar cue.
- RC3 `test_radar_cues_coalesce`: down then up inside 1 s requests `radar_down` only; once the window ends, `radar_up` follows because the state differs from the last cue; down, up, down inside 1 s requests `radar_down` once and nothing after the window; the minimap shows the final state throughout.
- RC4 `test_placement_plays_tick`: a placement requests `placement`, whose sound is the picked tick, not `click`.
- RT1 `test_offline_state_is_immediate`: on the edge's frame the reason, hidden dots and swallowed mouse hold during the collapse; on return a minimap click moves the camera during the sweep.
- RT2 `test_collapse_then_offline_panel`: with `radar_clock_usec` set, the collapse draws at 0 and 100 ms and is gone at 200 ms, leaving the offline panel only.
- RT3 `test_sweep_reveals_live_map`: the sweep line sits at the top at 0 ms, halfway at 160 ms and is gone at 320 ms; the dots above the line are the live ones.
- RT4 `test_rapid_toggle_keeps_one_transition`: an edge during a transition replaces it; never two at once.
- RT5 `test_offline_look_names_the_cause`: low power shows the bolt and "Insufficient power"; a lost Headquarters shows its words and no bolt.

## Visual numbers

Nobody picked these; each gets a pair-look step with the starting value as the default and the owner re-picks. The starting values follow the sheet's agreed frames:

- Collapse: 200 ms (the frame's 150 to 250 ms); the map at 40 % brightness under three 1 px lines in `muted` at 60 % across the slot's quarter heights, "SIGNAL LOST" centred.
- Sweep: 320 ms (the frame's 250 to 400 ms); a 2 px line in `sel` cyan; "ACQUIRING SIGNAL" in `muted` centred in the unswept part.
- Bolt: 32 px tall at the 168 px slot (the sheet's bolt is about 0.19 of its panel), a 1.5 px strike across it, in `warn`.

## Decided for you

- One cue per edge on any offline reason, as Zero Hour's radar edges; the 1 s cue coalesce window.
- The transitions live in the minimap beside today's `_set_reason`, with no new HUD system.
- A radar cue's Ovani pick falls back to its step's option A; the tick's to today's click.

## Before the gate

The Settings reduced-motion row: P34 is the second of P34 and P35, so the row lands in P34 and is part of its acceptance ([packages](../../packages.md), row P34: "the reduced-motion row tested headless"). One row for all transitions: with it on, the radar shows its final state with no collapse or sweep, and P35's chevrons follow the rule P35 sets; it gets its headless test. Built after the owner's match, before the gate.

## Out

Radar providers and disable-proof radar (simulation; Zero Hour's China radar upgrade and GLA Radar Van), the low-power line's repeat (P2.6's rider and F58), the top strip's power wording, order sounds (no synth per order), the guide chapter, benchmark and Deck rows (package gate).
