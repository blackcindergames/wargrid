# P35 Orders you can see: one page

Row P35 in [packages](../../packages.md), workshop WP6 ([visual polish workshop answers](../../reference/design-answers-2026-11-08.md#visual-polish-workshop-user-2026-12-05), "Orders (WP6, P35)"). Unblocked by the `mark-colours` round; the brackets and the destination mark are white on their dark edge, only placement is coloured (user, 2026-12-07). Presentation only; no simulation pin moves. Branch `p35-orders-you-can-see` from `main` `a4c90e20`.

## What the player will notice

A move order answers at once on the ground: four open brackets around the clicked point close in on it (about 150 ms), hold, and fade, about 400 ms in all, in place of today's closing ring. While the units stay selected, one quiet mark stays on their destination; a group sent to one point shows one mark, not one per unit. It goes when the units are deselected, arrive, or get a new order.

The picked picture is the workshop sheet `10-command-details` (private `day-2026-12-05/workshop/handoff/mockups/10-command-details.png`): "Move" and the three frames "0 ms", "150 ms" and "400 ms" (brackets wide, converged around a small centre +, faded to the quiet destination mark). The sheet draws them turquoise; white is the later pick (`mark-colours`, user, 2026-12-07), so colour is a "differs" with that pick cited, never a match.

## Observations that would refute it

- The converging brackets read as "something is selected there" (the workshop's own worry; its fallback is today's closing ring).
- The quiet mark is lost on sand or grey ground at zoom 0.63, or is loud enough to clutter a base when a large group is selected.
- Marks pile up: rapid repeated orders or a 100-unit group leave several marks, or a mark stays after arrival, deselection or a new order.

Existing data first: today's ring (`MapMarks.order_ring_radius`, 18 to 4 plane units over 400 ms, `map_marks.gd:27-30`) already passed P2.3a3's matches, and the owner's match-1 verdict on move marks was "change" (user, 2026-12-05). Today's "Destinations" setting (off by default) draws a green cross per ordered own unit, selected or not (`world_view.gd:490-495`, `:561-563`); it is the closest existing data for clutter.

## First playable slice

1. **Converging brackets** in `game/scripts/presentation/map_marks.gd` and `world_view.gd`: `add_hint` (`world_view.gd:379`, called from `match_screen.gd:851` `_show_hint`) keeps its point and wall-clock start; `order_ring` and its ground-marks drawing (`world_view.gd:386-399`) become four open brackets (left, right, top, bottom of the iso ellipse around the point) plus a small centre +, closing from the outer to the inner radius over 150 ms, holding, then fading so the mark is gone at 400 ms. White with the existing dark under-stroke, at the order ring's line width. Same lifetime rules as today's ring: a new order restarts it; a stalled match still closes it (wall time).
2. **Quiet destination mark**: for selected own units whose view row is `ViewRows.ORDERED`, the order points (`order_x`, `order_y`), deduplicated by cell, each drawn as the converged brackets at the faint level the marks already have (`MapMarks.add_faint`). Only while those units are selected; gone on deselect, arrival (the flag clears) or a new order (the point moves). Attack orders on a unit show none (the P2.3a3 reticle covers them); the builder checks what `order_x` holds for an attack (`game/scripts/simulation/view_rows.gd`, around the `ORDERED` bit at :112) and records the rule used. The "Destinations" setting and its green crosses stay as they are.
3. **Tests (red first)**, in `game/tests/test_view.gd` beside H1/H2 and in `game/tests/test_map_marks.gd` beside PC4: listed below. H1, H2 and PC4 pin today's ring; their re-pin to the brackets is part of this slice (geometry and timing only, colour and width unchanged).
4. **Pair look**: offscreen captures with `game/scripts/lab/marks_capture.gd` in the Linux container (as P31, P32, P40): a move order on sand and on grey ground at 0, 150 and 400 ms and the quiet mark with three units selected, at zoom 1 and 0.63; one image per difference from the three picked frames, same size and framing as the crop of the sheet (one anchor).
5. **Owner look**: focus card `p35-orders` first in `game/data/playtest/focus.json` and in `SHIPPED` of `game/tests/test_playtest.gd`, its questions from the refuting observations above.

## Tests

- OB1 `test_move_brackets_close_then_fade`: four brackets at the outer radius at 0 ms, at the inner radius at 150 ms and held, alpha falling after the hold, nothing at 400 ms.
- OB2 `test_new_order_restarts_brackets`: a second hint restarts them at the new point; only one set at a time (H2's rule).
- OB3 `test_brackets_white_on_dark_edge`: stroke colour white with the under-stroke, as the other marks.
- OD1 `test_destination_mark_for_selected_ordered_units`: three selected units ordered to one cell give one mark; the same units unselected give none.
- OD2 `test_destination_mark_dedups_by_cell`: two groups to two cells give two marks; 100 units to one cell give one.
- OD3 `test_destination_mark_lifetime`: the mark goes on deselect, when the `ORDERED` flag clears, and moves with a new order.
- OD4 `test_destination_mark_not_for_attack_on_unit`: an attack order on a unit shows no destination mark.

## Visual numbers

Nobody picked these; each gets a pair-look step with the starting value as the default and the owner re-picks:

- Bracket radii: outer 18, inner 6 plane units (today's ring starts at 18; the sheet's converged set is about a third of its open set).
- Bracket arm length and the centre + size: 5 and 2 plane units.
- Timing: 150 ms close, hold to 250 ms, fade to 400 ms (the row's "about 400 ms in all"; the sheet's 0, 150 and 400 ms frames).
- Quiet mark: the converged brackets at `add_faint`'s level.
- Line width and colours: today's order ring width (1.5) and white with the dark under-stroke: the `mark-colours` pick, not new numbers.

## Decided for you

- The brackets replace the ring inside the existing hint path (`add_hint`, `_hints`, wall time) rather than a new mark system.
- Destination dedup by cell of the order point; the mark reads only view rows the view already has.
- The "Destinations" setting stays unchanged beside the new mark.

## Out

Attack reticle, attack-move and rally changes, waypoint and queue marks (queued-orders work), the refused-order X (P2.3a2), order sounds (no synth per order; the unit voice stays the one acknowledgement), the Settings reduced-motion row (lands with P34, the second of the two), the guide chapter, benchmark and Deck rows (package gate).
