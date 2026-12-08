# P40 See the building before you place it: one page

Row P40 in [packages](../../packages.md), placed right after P32 (user, 2026-12-07). The 55 % ghost was decided in the P2.3a groundwork and design round (user, 2026-11-17 and 2026-11-19, [P2.3a answers](../../reference/design-answers-2026-11-08.md#p23a-design-round-user-2026-11-19): "the 55 % ghost comes with P2.3b's placement work"), never built in P2.3b, and found missing at the P32 match (user, 2026-12-07; private `session-notes.md`). Presentation only; no simulation pin moves. Branch `p40-ghost-body` from `main` (P32 merged).

## What the player will notice

While placing a building, the building itself stands on the spot, see-through, in your own colours, the size and shape it will have when done. P32's turquoise or coral outline, the crosses on blocked cells and the 35 % fill stay as they are; the outline and crosses sit on top of the body, the fill under it. The body follows the pointer onto free and refused spots alike and looks the same on both: the marks say whether the spot is free, the body only shows what goes there. Credits never change it. It goes when placement ends (a build accepted offline, Esc, `V`, builder lost).

The picked picture is HUD v5's placement states, [`full-place.webp`](../../images/hud-v5/full-place.webp) and [`full-blocked.webp`](../../images/hud-v5/full-blocked.webp) (world layer: private `hud-v5/world/world.js:178`): the ghost is drawn opaque off screen and laid on at 55 % "so triangle seams do not show through", after every piece, in the owner's colours in both the free and the blocked state, with the cell marks above it. The pair look compares against these two pictures.

## Observations that would refute it

- On a refused spot the body hides what blocks it: a unit or a building edge behind or under the ghost can no longer be seen, so the player does not know which way to nudge (the critic's point in the RTS sweep: "it hides blockers in 2.5D"; private `research/rts/reports/sweep-5-scenarios.md:345`).
- At zoom 0.63 on sand, or on the grey ground, the 55 % body over the 35 % coral fill turns the footprint into one muddy patch and the crosses or the thin outline get lost.
- The ghost reads as a real building (a player thinks it is already placed), or flickers when the answer for a new spot arrives.

Existing data first: `full-blocked.webp` already shows the ghost over a building and a unit with white crosses above it at zoom 1, and it read as picked; it predates the coral marks and has no grey ground and no farthest zoom, which is what the rider's owner look covers. Zero Hour draws the ghost at opacity 0.45 (`InGameUI.cpp:101`, `:1579`, `:3065` at `0a05454`) and tints it red as a whole when illegal (`:102`, `:1490`); Wargrid's 55 % and the plain owner colours on a refused spot are the owner's picks (55 %: 2026-11-17 groundwork, private `p2-3a-groundwork.md:127`; colours: the picked picture), with the coral marks carrying the refusal instead of a red body.

## First playable slice

1. **Ghost layer** in `game/scripts/presentation/world_view.gd`: a child `PlacementGhost`, a `CanvasGroup` with `show_behind_parent = true` added after `Bodies`, so it draws above every body and before the view's own marks pass (`collect_marks`, which holds P32's outline and crosses); `self_modulate.a = 0.55` fades the group as one picture (Godot's `CanvasGroup` doc: overlapping parts are not "more opaque than intended" when `self_modulate` is set on the group). Its child draws one `WorldBatch` with a single item: `WorldBatch.structure_items` of `{id, kind, owner: local_player, origin, completed: true}`, at `detail()`, no shadows, the view's `bright_owners`.
2. **Fed by `set_build_preview`** (`world_view.gd:859`, already given `cells` and `kind`): the origin is the cells' top-left, the body and its batch are rebuilt only when kind or origin changes (the early return for a repeated answer stays), and `valid`, `crossed` and `site_error` never reach the body. An empty `cells` hides the layer and empties the batch. New read accessors for the tests: `placement_body() -> {kind, owner, anchor}` (empty when not placing) and `placement_batch()`. `orders.gd` needs no change: `_show_ghost` and `_clear_placement` already call `set_build_preview`.
3. **Tests (red now)**: `game/tests/test_map_marks.gd` PG1 to PG4 and `game/tests/test_base_scene.gd` PG5 and PG6, below.
4. **Pair look**: offscreen captures with `game/scripts/lab/marks_capture.gd` in the Linux container (as P31 and P32): free and refused ghost on sand and on grey ground, beside a unit, at zoom 0.63 and 1, one image per difference from the two pictures above.
5. **Owner look** (the row's rider): a short look at the ghost on sand and grey ground, beside a unit and at the farthest zoom; the focus card `p40-ghost-body` first in `game/data/playtest/focus.json` and in `SHIPPED` of `game/tests/test_playtest.gd`.

## Tests

- PG1 `test_placement_body_at_55_percent`: the layer is a `CanvasGroup`, visible, `self_modulate.a` 0.55; `placement_body()` names the placed kind, the local player and the footprint centre; `placement_batch()` equals a `WorldBatch` built for that completed building in the owner's colours.
- PG2 `test_placement_body_draws_under_the_marks`: the layer is behind the parent and after `Bodies`; the coral outline and the blocked cell's cross stay in the marks pass.
- PG3 `test_placement_body_follows_the_spot`: free spot, then a refused spot elsewhere: the body moves, stays at 55 % and keeps the owner's colours; another kind draws its own body.
- PG4 `test_placement_body_ends_with_placement`: empty cells hide the layer and empty the body and batch.
- PG5/PG6 `test_ghost_body_follows_placement` (scene): the body stands on a refused spot (the builder's cell); on a free spot short of credits it is the plain body; Esc ends placement and the body goes.

## Visual numbers

- Body opacity 55 %: decided (user, 2026-11-17 and 2026-11-19).
- Owner colours on free and refused spots, drawn above every unit and building, marks above it: the picked HUD v5 pictures.
- No other new visual number; the outline, crosses, fill and colours are P32's and stay.

## Decided for you

- One `CanvasGroup` layer after `Bodies` instead of a depth-sorted item in the bodies batch: a per-triangle 55 % in the batch would show the body's hidden faces, and the picture draws the ghost after every piece.
- The body is the completed building at full height, no damage stage, no shadow.
- `placement_body()` and `placement_batch()` as the test surface; the body rebuilds only when kind or origin changes.

## Out

A red or coral body on refused spots (Zero Hour's tint; not the picture), drawing the ghost behind units in front of it, the blocker highlight on units in the footprint, orientation or exit-lane marks, P32's colours and fill, sounds, the guide chapter (05 Placement), benchmark and Deck rows (package gate).
