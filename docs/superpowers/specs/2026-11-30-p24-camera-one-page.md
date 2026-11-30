# P24 A camera like Zero Hour: one page

Package row: [packages](../../packages.md#day-lane) P24 and its context-cursor rider. Background: [zoom question](../../questions/zoom-levels.md) (user, 2026-11-29). Owner answers before the match (user, 2026-11-30): default at the farthest stop, closest stop at zoom 2, wheel zoom while placing or box-selecting, short middle click resets. Fact-checked against `main` 755711cd, Zero Hour (`CnC_Generals_Zero_Hour` 0a05454) and Godot 4.7.2-stable; the full notes and scratch probes are in `p24-one-page-draft.md` (private).

## Units

"Cells across" counts diamonds along the screen width: 1280 px base / (64 px diamond × zoom) = 20 / zoom (`game/scripts/presentation/isometric.gd`, `view_caps.gd`). All counts inferred, at the centre line.

| View | Zoom | Diamonds across |
|---|---|---|
| P24 farthest and default | 0.445 | 44.9 |
| Wargrid before P24, farthest | 0.5 | 40 |
| Wargrid before P24, default | 1.0 | 20 |
| P24 closest | 2.0 | 10 |
| Zero Hour farthest (height 310, its start view) | ≈1.49 | 13.4 |
| Zero Hour closest (height 120) | ≈3.85 | 5.2 |

Zero Hour's widest view is about Wargrid's zoom 1.5, so the P24 range is wider than Zero Hour's: Wargrid's choice, not parity (challenge for the gate, below).

## What the player will notice

- The wheel and the pinch move in small eased steps instead of three jumps that halve or double the view: 13 notches from 45 to 10 diamonds across, 12.25 % each, every step eased over 150 ms with the point under the cursor kept under it (user, 2026-11-15).
- A match starts at the farthest view, a little wider than before (45 against 40), the same for every player; no full-map view in a match. Zero Hour starts and resets there too, "otherwise players will just zoom to max always" (`W3DView.cpp:1976-1990`).
- The wheel also zooms while placing a building or dragging a selection box.
- A short middle click eases back to the farthest view, as in Zero Hour (`LookAtXlat.cpp:265-278`); middle-drag still grabs the map.
- Payoff: two notches in show the base with the forward army or the nearest supply field, one more for the fight, without the view jumping. Following a whole army route on Ashfall does not fit on one screen; that is P3's minimap.

## The observation that would refute it

The claim is that in-between stops fix the owner's problem (user, 2026-11-29), so the player uses several stops instead of parking at one. Existing data leans the other way: only the farthest step was useful (user, 2026-11-25), and the P22 War Room round calls zoom 0.5 "your default". **Refuted if** the match record shows at least 80 % of match time at one stop and fewer than three zoom changes (thresholds proposed; a change counts once its stop is held for a second, so one flick through four stops is one change). The match record carries the zoom changes for this; the playtest card asks one free-text line: "Where did the zoom stop short, too close or too far?"

## First playable slice

Stops at zoom 2^(k/6), k = -7 (0.445, default) to 6 (2.0), so 0.5, 1.0 and 2.0 stay exact stops and the detail thresholds, benchmarks and P22 captures keep meaning the same views. An integer target stop clamped at both ends; a notch mid-ease retargets and restarts the 150 ms ease (log space) from the zoom on screen; the cursor anchor adjusts the position every ease frame through the normal camera move, so clamping and pans still apply; the detail swap happens once per step at the midpoint. Wheel: one stop per event. Pinch: accumulates to one stop per ratio. Restart and rematch reset to the default stop. Zoom changes go into the match record as `[tick, stop]` pairs. Zoom works while placing or box-selecting; a short middle click (under 300 ms, raised from 170 ms after the owner's match, user 2026-11-30; at most 5 px) returns to the default stop.

Headless first evidence: the cursor point stays within 1 px across a step away from clamped edges, the ends clamp, restart returns to the default, a pinch steps once per ratio, the wheel works while placing, a short middle click resets and a drag does not. Then the owner plays ten minutes.

Fog at the new default was checked before any code with offscreen captures at 0.445 to 1.122 on Dry Wells (private): lit and fogged ground stay apart at every stop, an odd zoom shows no seams, riflemen are about 7 px tall at the farthest stop (as at 0.5 today), map labels are unreadable below about 0.8 (P2.5 removes them). On a corner start more than half the first screen is grey canvas until the camera limit is built; the owner chose the farthest default knowing this (user, 2026-11-30).

## After the match

Aimed at what the match shows: the camera limit about a quarter screen past the map edge (user, 2026-11-15); a rendered benchmark at the farthest stop (`--zoom 0.4454`, about 26 % more ground than 0.5); a pick test on infantry at the farthest stop; the web build with a trackpad (browsers deliver trackpad scroll and pinch as bursts of wheel events, so the one-stop-per-event wheel runs through all stops; Windows precision touchpads send many small wheel events too (Godot `display_server_windows.cpp:6471-6484`, found by the slice review, not reproduced); known limit, the smallest fix is a cooldown between steps); whether fights at the screen edge should be heard at the far stops (world sounds drop beyond 1145 plane px from the centre, `sound_player.gd`); keyboard zoom and reset keys only if the match or a friend asks for them (user, 2026-11-30); final numbers. Context cursors are the second slice, after a blocking War Room round on their look.

## Challenges for the gate

- **Range:** placed as "close to Zero Hour's", but every P24 stop is wider than Zero Hour's widest. Recommendation: keep the range and record it as Wargrid's choice.
- **Wider screens:** "the same for every player and screen" meets the P2.3a1 stretch, which shows about 31 % more width in a 21:9 window. Zero Hour fixes the horizontal field, so every aspect sees the same width. Recommendation: per-aspect zoom.

## Out

Full-map view in a match; farther zoom for observers and replays (later, user, 2026-11-29); camera rotation and pitch; camera spots; keyboard zoom keys; keyboard pan while busy, minimap, H, Space and the alert jump (P3); pan speed (already divided by zoom); sight range and fog brightness; pile and construction labels (P2.5).

## Decided for you

Stop ratio 2^(1/6) so the old steps stay exact; geometric stops, not continuous; the 150 ms ease and cursor anchor kept although Zero Hour zooms on the view centre; a notch mid-ease retargets; one stop per wheel event with no rate limit (after the match: wheel bursts add up to one stop each, see the codebase guide, chapter 5); pinch accumulates; zoom changes in the match record; cursors as a second slice; camera limit and sound earshot after the match.

## Gate answers (user, 2026-11-30)

- **Range: the reference engines' standard, not Zero Hour alone.** The P24 range was placed from a comparison that read Zero Hour's terrain squares as Wargrid cells (corrected in the [zoom question](../../questions/zoom-levels.md)). Compared by infantry height at each engine's farthest normal zoom on a 1080p screen (inferred from source, ±30 %): Warzone 2100 about 9 px, 0 A.D. about 10, OpenRA about 18, Zero Hour about 47, Beyond All Reason an 8 px icon over a whole-map view. The owner asked to follow that standard (user, 2026-11-30): the farthest stop moved from 0.445 to 0.63 (`STOP_FARTHEST` -4, 11 stops, 32 diamonds across), where a rifleman is about 15 px tall, the median of the four. The closest stop stays 2.0: 3.2 times the farthest, against 2 to 4 in the references.
- **Wide screens:** kept as is. OpenRA, Beyond All Reason, 0 A.D. and Warzone 2100 all show more width in a wider window; only Zero Hour fixes the horizontal field (`W3DView.cpp:232`).
- **Corner starts:** accepted; at 0.63 Broken Crown opens on 20 to 22 % canvas. Zero Hour instead keeps the camera about half a screen inside the playable area and draws real terrain past it; recorded as a Later candidate.
- **Earshot:** the raise to the screen corners was dropped with the narrower range (1166 px against 1145 at 0.63).
- **Far-view infantry:** shipped; a minimum click size or icons are a Later candidate if friends' matches ask for it.
- **Web trackpad:** two stops per gesture, sometimes three, in Safari on the owner's MacBook; Firefox and Chrome not reported.
