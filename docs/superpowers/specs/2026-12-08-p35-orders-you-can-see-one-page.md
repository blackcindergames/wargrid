# P35 Orders you can see: one page

Row P35 in [packages](../../packages.md), workshop WP6 ([visual polish workshop answers](../../reference/design-answers-2026-11-08.md#visual-polish-workshop-user-2026-12-05), "Orders (WP6, P35)"). Unblocked by the `mark-colours` round; the brackets and the destination mark are white on their dark edge, only placement is coloured (user, 2026-12-07). Presentation only; no simulation pin moves. Branch `p35-orders-you-can-see` from `main` `a4c90e20`.

## What the player will notice

A move order answers at once on the ground: four open chevrons around the clicked point close in on it (about 150 ms), hold, and fade, about 400 ms in all, in place of today's closing ring. Attack-move, rally-point and resume-build clicks share that acknowledgement and show the same chevrons (user, 2026-12-08). While the units stay selected, one quiet mark stays on their move destination; a group sent to one point shows one mark, not one per unit. It goes when the units are deselected, arrive, or get a new order. Attack-move gets no quiet mark (user, 2026-12-08).

The picked picture is the workshop sheet `10-command-details` (private `day-2026-12-05/workshop/handoff/mockups/10-command-details.png`, source `.svg` beside it): "Move" and the three frames "0 ms", "150 ms" and "400 ms" (chevrons wide, converged around a small centre +, faded to the quiet destination mark). The sheet draws them turquoise; white is the later pick (`mark-colours`, user, 2026-12-07), so colour is a "differs" with that pick cited, never a match. The sheet stays private: crops of it are local-only pair-look pictures, never committed.

## Observations that would refute it

- The converging chevrons read as "something is selected there" (the workshop's own worry; its fallback is today's closing ring).
- The quiet mark is lost on sand or grey ground at zoom 0.63, or is loud enough to clutter a base when a large group is selected.
- Marks pile up: rapid repeated orders, a 100-unit group or a selected army in a fight leave several marks, or a mark stays after arrival, deselection or a new order.

Existing data first: today's ring (`MapMarks.order_ring_radius`, 18 to 4 plane units over 400 ms, `map_marks.gd:27-30`) already passed P2.3a3's matches, and the owner's match-1 verdict on move marks was "change" (user, 2026-12-05). Today's "Destinations" setting (off by default) draws a green cross per ordered own unit, selected or not (`world_view.gd:490-495`, `:561-563`); it is the closest existing data for clutter.

## First playable slice

1. **Converging chevrons** in `game/scripts/presentation/map_marks.gd` and `world_view.gd`: `add_hint` (`world_view.gd:379`, called from `match_screen.gd:851` `_show_hint` for move, attack-move, rally and resume-build) keeps its point and start; the ground-marks drawing of the hint (`world_view.gd:386-411`) draws four chevrons with the apex outward ("<" left, ">" right, "^" top, "v" bottom, as the sheet) at the tips of the 2:1 iso ellipse around the point, plus a small centre +, closing from the outer to the inner radius over 150 ms, holding, then fading so the mark is gone at 400 ms. The fade scales the dark under-stroke with the stroke (today the under-stroke keeps a fixed alpha, `map_marks.gd:100`). White with that under-stroke, at the order ring's line width. A new hint restarts it; a stalled match still closes it (wall time). `MapMarks.order_ring_radius` and the `ORDER_RING_*` constants stay (the ring is the row's fallback; `mark_colours_capture.gd:158` and PC4 read them). The ground draw and its hint prune take their time from one view field `mark_clock_usec` (-1 = wall time), so tests and captures draw an exact age.
2. **Quiet destination mark** on the same ground layer, under the bodies, like the order ring: for selected own units whose view row is `ViewRows.ORDERED`, has no combat target (`target == -1`), is not `COLLECTING`, and whose combat mode is none or `move` (by name through the view's mode list; harden narrowed it from "not `attack_move`" so a unit walking home after retaliating shows none), the order points (`order_x`, `order_y`), deduplicated by cell, each drawn as the converged chevrons at the faint level the marks already have (`MapMarks.add_faint`), kept apart from `drawn_ground_hover` (its own field, for example `drawn_destination_marks`). The rule excludes chasing units (guard, retaliate and attack chases rewrite the order to a per-unit firing cell, `combat.gd:213-236`) and attack-move slots (`combat.gd:199-204`). Units walking into a transport keep a mark (their destination is real). A dozer walking to its own construction site, to place or resume it, shows no mark; a dozer on a plain move keeps it (user, 2026-12-09, after the player-experience review; this page first said builders keep a mark). No quiet mark at a point whose hint is still live. `_refresh_ground_marks` tracks the destination marks, so deselect, arrival and a new order redraw the layer. Only while those units are selected. `WorldView.order_marks()` and the "Destinations" setting stay untouched (VR1 in `test_view_rows.gd:83` hashes `order_marks()`).
3. **Tests (red first)**, in `game/tests/test_view.gd` beside H1/H2 and in `game/tests/test_map_marks.gd` beside PC4: listed below. New accessors are reached through `has_method` guards (as `test_map_marks.gd:334-344`), so every check fails by name. H1, H2 and PC4 pin today's ring; their re-pin to the chevrons is part of this slice (geometry and timing only, colour and width unchanged).
4. **Pair look**: offscreen captures with a new `game/scripts/lab/orders_capture.gd` (modelled on `placement_capture.gd`: an `--only` shot filter, its own frame cap) in the Linux container: a move order on sand and on grey ground at 0, 150, 250 and 400 ms, an attack-move and a rally click, and the quiet mark with three units selected, also with the Destinations setting on, at zoom 1 and 0.63; one image per difference from the picked frames, at the same scale (the sheet's tanks scaled to the captures' tanks) and framing (one anchor on the click point).
5. **Owner look**: focus card `p35-orders` first in `game/data/playtest/focus.json` and in `SHIPPED` of `game/tests/test_playtest.gd`, its questions from the refuting observations above.

## Tests

- OB1 `test_move_chevrons_close_then_fade` (H1 folded in, its checks kept): four chevrons at the outer radius at 0 ms, at the inner radius at 150 ms and held, stroke and under-stroke alpha falling after the hold, nothing at 400 ms; ticks do not end it; one click is one hint.
- OB2 `test_new_order_restarts_chevrons` (H2 folded in): a second hint restarts them at the new point; only one set at a time.
- OB3 `test_chevrons_white_on_dark_edge`: stroke colour white with the under-stroke, as the other marks; an attack-move hint draws the same chevrons.
- OB4 `test_mark_clock_draws_that_age`: with `mark_clock_usec` set, the drawn ground marks are the chevrons of that age, and the prune uses the same clock.
- OD1 `test_destination_mark_for_selected_ordered_units`: three selected units moved to one cell give one mark; the same units unselected give none.
- OD2 `test_destination_mark_dedups_by_cell`: two groups to two cells give two marks; 100 units to one cell give one.
- OD3 `test_destination_mark_lifetime`: read from what the ground layer drew after a processed frame (as MM17, `test_map_marks.gd:108-138`): the mark goes on deselect, when the `ORDERED` flag clears, and moves with a new order.
- OD4 `test_destination_mark_not_for_attack_on_unit`: the target stands beyond weapon reach (edge gap above 5.9 for `usa_tank`), and the fixture asserts the attacker's row has `ORDERED` before the check; a moved control unit in the same fixture shows its mark.
- OD5 `test_destination_mark_not_for_chasing_units`: selected units guarding, chasing an enemy out of range (`ORDERED` asserted), show no mark at their firing cells.
- OD6 `test_destination_mark_not_for_collectors_or_attack_move`: a selected collector on its way to a pile and a selected attack-move group show none.

## Visual numbers

Nobody picked these; each gets a pair-look step with the starting value as the default and the owner re-picks. The starting values follow the picked sheet's proportions:

- Chevron radii: outer 18, inner 12 plane units horizontally, half that vertically (the sheet's converged set is about 0.65 of its open set).
- Chevron arm: 3 plane units per side of each tip; centre +: 2 plane units half-width.
- Timing: 150 ms close, hold to 250 ms, fade to 400 ms (the row's "about 400 ms in all"; the sheet's 0, 150 and 400 ms frames).
- Quiet mark: the converged chevrons at `add_faint`'s level.
- Line width and colours: today's order ring width (1.5) and white with the dark under-stroke: the `mark-colours` pick, not new numbers.

## Decided for you

- The chevrons replace the ring inside the existing hint path (`add_hint`, `_hints`, wall time) rather than a new mark system.
- Destination dedup by cell of the order point; the mark reads only view rows the view already has; boarding units keep a mark (a dozer walking to its own site shows none: an owner decision, user, 2026-12-09, see the slice above).
- The "Destinations" setting stays unchanged beside the new mark.
- A new capture script for the orders scenes instead of extending `marks_capture.gd` (its 600-frame cap and its WP5 shots).

## Out

The attack reticle, attack-move's own shape and the rally flag (the workshop's coral and amber marks), waypoint and queue marks (queued-orders work), the refused-order X (P2.3a2), order sounds (no synth per order; the unit voice stays the one acknowledgement), the Settings reduced-motion row (lands with P34, the second of the two), the row's remaining gate-size captures (T3 covers 1280x800 and 2x), the guide chapter, benchmark and Deck rows (package gate).
