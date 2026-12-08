# P37 A Twin-Gun with weight: one page

Row P37 in [packages](../../packages.md), the WP7 pilot of the visual polish workshop (user, 2026-12-05). Three closed rounds set it: [`twin-gun-weight`](../../../warroom/rounds/twin-gun-weight/round.yaml) "body C, taller (today's body stretched to 4.3); shadow B, a flat 2:1 shadow as far as each vehicle's hull reaches (riflemen keep 12 x 12 px)" (user, 2026-12-06); [`twin-gun-grey`](../../../warroom/rounds/twin-gun-grey/round.yaml) "A, today's lit side `#1c2e39` stays on both grounds; this reverses sides B" (user, 2026-12-07); [`p37-shadow-looks`](../../../warroom/rounds/p37-shadow-looks/round.yaml) "the hull shadow stays the grid-aligned rhombus as picked, centred, 30 % on every ground, darkening where shadows overlap; vehicle hull shadows show at every quality, not only High (riflemen keep today's rule)" (user, 2026-12-08; [answers](../../reference/design-answers-2026-11-08.md#p37-shadow-looks-user-2026-12-08)). The director, player-experience and accessibility check the owner asked for ran in the p40 night (private `p37-shadow-check.md`). Presentation only; no simulation pin moves. Branch `p37-twin-gun-weight` from `main` `e13f3426`.

## What the player will notice

The China Twin-Gun stands a head taller than the Battle and Rotary Gun Tanks beside it (4.3 height units, 15 px at zoom 1, against their 3.0), and every vehicle sits on a flat dark rhombus as wide as its hull: the Twin-Gun's 68 x 34 px at zoom 1 (43 x 21 at 0.63), a Battle Tank's 39 x 20, where today every unit gets the same 12 x 12 px diamond and the Twin-Gun's hides under its hull. The shadow stays put on the grid while the hull turns, is centred, and is drawn on Low quality too, so a player whose game fell back to Low still sees it. Riflemen and the other troops on foot keep today's small diamond, on High only. Health bars ride on the taller body. The lit side colour does not change.

The picked picture is `twin-gun-grey` A (`heavies.html` state `grey-today`: taller body, hull shadow, today's lit side), in the captures' crop: [`picture-sand-z063.webp`](../../images/p37-shadow-looks/picture-sand-z063.webp), [`picture-sand-z1.webp`](../../images/p37-shadow-looks/picture-sand-z1.webp), [`picture-grey-z063.webp`](../../images/p37-shadow-looks/picture-grey-z063.webp), [`picture-grey-z1.webp`](../../images/p37-shadow-looks/picture-grey-z1.webp). The pair look compares against these four.

## Observations that would refute it

- At zoom 0.63 the Twin-Gun still reads as one of the line tanks: the player cannot pick it out of a mixed China group at a glance.
- The rhombus reads as a dark ground tile or a patch beside the tank, not as its shadow, or its wings visibly grow and shrink as the hull turns (the director's two risks).
- In a tight group, overlapping shadows turn into dark blotches, or a shadow in front darkens a horde ring, selection bracket or health bar.
- Low quality costs measurable frame time, or the Deck frame goal moves.

Existing data first. The `p37-shadow-looks` captures are already the game's renderer (`game/scripts/lab/shadow_capture.gd`, lab-drawn shadows under today's bodies), on both grounds, at 0.63 and 1, at Low and in a tight horde: visible shadow pixels per group at 0.63 go from 55 today to 209, and from 0 to 154 at Low; one Twin-Gun shows 32 to 80 px over eight headings (the growing wings, in stills); darken and cap differ in 15 px per block of nine at 0.63. The night check's director seat found the shadow "adds little weight; in the stills the taller body does nearly all the work", barely showing at 0.63, and the accessibility seat measured the 30 % shadow on grey ground at ΔE 15 to 17, under the project's bar of 20, today's darkness, not added by the pick (private `p37-shadow-check.md`). The body step measured C at about 5 % more drawn area and 1 to 2 px taller at 0.63 (545 to 577 px). What no data shows yet: the taller body in the game (every capture has today's 3.35 body), motion, marks and bars over the new body, the vehicles not in the picture, and the Low frame cost (the latest benchmark on `main`, `9f6e17c6`, is High only). The Deck frame goal is already exceeded on `main` (CPU p95 179 % of the limit, `b6950a59`); P37 reports its rerun as is.

## First playable slice

1. **Taller body** in `shapes.gd:110-113` `tank_china_heavy`: every prim's height offset and size times 4.3 / 3.35, as `heavies.js` builds `weight.tall` (`shrink(china.A, 1, …, 4.3 / 3.35)`); ground sizes unchanged, so the shape audit's 0.75 hull reach holds. Health bars and the click box already follow the baked body (`WorldBatch.pick_extent`); the selection brackets are checked in the marks capture.
2. **Hull shadow** in `world_batch.gd`: a ground unit whose role is not in `INFANTRY_ROLES` gets a 2:1 rhombus of half size 32√2 · r by 16√2 · r px, r its hull reach in cells (the picture's `shadowSize`), at `Palette.SHADOW`, centred on the anchor, never turned. Others keep `GROUND_SHADOW_RADIUS` and `SHADOW_RADIUS` (`:21-22`, `:149`).
3. **Draw order and quality** in `build` (`:239-254`): one pass of all shadows, then horde and crate rings, then bodies; hull shadows ignore the `shadows` flag (`world_view.gd:374`, High only), which keeps gating the small ones.
4. **Tests (red first)**: below.
5. **Pair look**: `shadow_capture.gd` with a look that keeps the game's own shadows, same 1280 x 720 frame and 1280 x 384 crop as the pictures: the group on sand and grey at 0.63 and 1, Low on sand at 0.63, a tight horde with selection brackets and health bars (build detail, user, 2026-12-08), and one image of the vehicles not in the picture (Scout Car, Armed Pickup, dozers, collector truck, FRC tank, USA and FRC heavies). Known differences stay "differs": the Power Plant body, hard pixel edges, the ground pattern, the picture's labels.
6. **Match**: ten minutes as China with Twin-Guns; focus card `p37-twin-gun-weight` first in `game/data/playtest/focus.json` and in `SHIPPED` of `game/tests/test_playtest.gd`.

## Tests

- SH12 in `test_shapes.gd` `test_unit_heights`: the Twin-Gun's top is 4.3 units (15.05 px) at every detail; line tanks stay 3.0.
- WB `test_hull_shadow_reaches_the_hull`: the Twin-Gun's shadow quad is the 2:1 rhombus of its hull reach (68 x 34 px ± 1), centred on the anchor, at 30 % black; a Battle Tank's 39 x 20; a rifleman's the 12 x 12 diamond.
- WB `test_hull_shadow_fixed_to_the_grid`: the same quad at every heading bucket.
- WB `test_hull_shadow_at_every_quality`: with the flag off a vehicle still adds its two shadow triangles, a rifleman and an aircraft none. WB14 (`test_world_batch.gd:180`) moves from a tank to a rifleman.
- WB `test_shadows_draw_before_rings`: a Twin-Gun in front of a horde unit: every shadow triangle precedes every ring triangle.
- WB `test_golden_output` re-recorded once, the shadow change named in the report.

## Visual numbers

- Body 4.3 tall, today's body stretched: picked (user, 2026-12-06).
- Shadow 2:1, as far as the hull reaches, 30 % black on every ground, centred, grid-fixed, overlaps darken, vehicles at every quality, troops on foot unchanged: picked (user, 2026-12-06 and 2026-12-08).
- Lit side `#1c2e39` unchanged: picked (user, 2026-12-07).
- Not picked, pair-look images: the rule's result on vehicles the pictures never drew. Owner question: aircraft keep today's 16 px diamond, High only (recommended; a lifted body's hull reach is not where its shadow falls), or take the hull rule?

## Decided for you

- Hull reach computed once per role from the baked hull parts at detail 0 over the 64 headings, the shape audit's and the picture's measure, cached like `top_lift`; no per-kind table.
- "Vehicle" means a ground unit outside `WorldBatch.INFANTRY_ROLES`, so the Sapper keeps the small shadow.
- Low benchmark row: the rendered `movement_benchmark.tscn -- --quality low`, `main` and branch back to back (opens a window: asked first, batched with the other visible checks).

## Out

A lighter lit side (reversed), a turning, offset or darker-on-grey shadow and capped overlaps (answered A), infantry shadows going 2:1 (P2.4), building shadows, the Battle and Rotary Gun Tanks and the other heavies (P2.4 re-checks its line-tank picks after this result), Twin-Gun numbers (the Dry Wells input waits for P30). Artillery: its units on `artillery-prep` will take the hull shadow from this rule with no artillery work, but its open `artillery-looks` round draws today's 12 x 12 px shadow, drawn before the picks; re-rendering or reading those pictures as "differs" belongs to the artillery package. At the package gate, not the slice: the art bible's High-only and one-tank-height lines, the workshop's art text beside the art bible as "proposed" (owed by the row), guide chapter, benchmark and Deck rows.
