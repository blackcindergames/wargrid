# WP5 Lighter selection marks: one page

Workshop package WP5 (selection markers), the first of the visual-polish workshop packages placed before P30 (user, 2026-12-05). Input: the owner's match 1 on `day-2026-12-05` at `eb04b87e` ("selected unit marker … too fat and kind-of ugly"; private `owner-match1-feedback.md`) and the owner's workshop answers (private `workshop-decisions.md`, check in `workshop-check.json`). Branches from the `day-2026-12-05` tip because `map_marks.gd` is not on `main` yet; rebased after that branch's squash-merge.

## What the player will notice

A selected unit shows four short open white corner brackets around it instead of a closed diamond. A selected building shows the same brackets at its footprint corners, on the ground: the building's body hides the far corner. Hovering a unit, a building or a pile, and the live drag-box preview, show a faint copy of the same brackets (about 45 % opacity). Everything else stays: white over the dark under-stroke, constant screen width, no animation, no glow, health bars and owner colours unchanged.

## Observations that would refute it

- At 24 or 48 selected units the brackets read as clutter or vanish, and the selection is harder to see than today's diamonds.
- The faint hover cannot be told from the selection on sand or dark ground, or the drag preview stops reading as "these will be picked".
- Infantry brackets merge into a blob at zoom 0.5.
- The owner still calls the marks fat: the stroke, not the shape, was the problem. Today's white line (1.25 units, 1.5 buildings) is inside the workshop's 1–1.5, but the under-stroke (3.25 and 3.5 in all) is above its 2.5–3, and a Retina window doubles both; so captures include two thinner under-stroke variants and a 2x set.

Existing data first: the `eb04b87e` captures (`game/scripts/lab/marks_capture.gd`) are the baseline; the slice's captures must show the same scenes.

## How Zero Hour does it

Not traced for this slice: the shape is the owner's workshop pick after playing the built diamonds (user, 2026-12-05), not a Zero Hour default. Zero Hour's selected look (a selection flash envelope in `Drawable.cpp`, revision `0a05454`) is not looked up further; the gate's capture round judges the look.

## First playable slice

1. Units: `world_view.gd` `selected_unit_lines` and the inspected-unit mark draw `MapMarks.corner_ticks` of today's 2:1 ground diamond instead of its outline, at `UNIT_LINE`. Brackets are aligned to the diamond, not rotated with the heading. Corner share starts at 0.25, passed into `corner_ticks` (today it hardcodes `TICK_SHARE`). Tick length is 0.25 of the edge but at least 4 screen px; when 4 px would exceed 0.45 of the edge (small infantry zoomed out), that unit keeps the small closed diamond.
2. Buildings and piles: selected or inspected objects draw `corner_ticks` of their footprint at `BUILDING_LINE`, moved from the above-bodies pass to the under-bodies pass (where the move ring draws), so the body hides the far corner. Closes the open P2.3a3 "outline above or under" question: under (user, 2026-12-05).
3. Hover and drag preview: the same bracket shape and width as the selection at about 45 % opacity, white and under-stroke both scaled; building and pile hover draw in the same ground pass as their selection, so hover never reveals the hidden far corner. `MapMarks` gets a faint channel; within each layer the under-strokes still draw before any white.
4. Tests in `game/tests/test_map_marks.gd`: MM1–MM4 re-pinned to brackets (counts, share, opacity, building pass under bodies), a new check for the infantry cap. Old expectations change only where this page changes the behaviour.
5. Captures: `marks_capture.gd` extended (single infantry, tank, Twin-Gun, building; a selected building hovered; 6/24/48 selected; hover; drag; zoom 0.5/1/2; sand and dark ground; 1280x800 and a 2x set) and run for the `eb04b87e` baseline and the slice, plus two variants with a thinner under-stroke, offscreen in the Linux container.
6. Focus card `wp5-selection` for the owner's short match.

## Out

Heading rotation, any animation, health bars, minimap, move, rally and placement marks (WP4, WP6), mark colours (the blocking `mark-colours` round), the advisory `selection-brackets` round (at this package's gate), the `hud_select` draw-call row (owed at the gate).

## Decided for you

- Corner share 0.25 and hover 45 % are starting values, tuned from captures and the owner's match.
- Constant screen width and the dark under-stroke stay; brackets reuse `MapMarks.corner_ticks`.
- Hover gives up "told apart by shape" at this one spot (user, 2026-12-05); recorded in the design answers at the gate.
- Capture size 1280x800 plus a 2x set (Retina); web and Deck checks at the package gate.
- The minimum tick of 4 screen px and the 0.45 limit are starting values, like the share.
