# P39 Cursors that show what a click does: one page

Row P39 in [packages](../../packages.md); picks in the [design answers](../../reference/design-answers-2026-11-08.md#p39-cursors-user-2026-12-10) (round `p39-cursors`, user, 2026-12-10); design input: the click resolver of Order controls ("one pure read-only function returning {command, pointer, reason}, with a test that the pointer's command equals the submit", user, 2026-11-16) and Zero Hour's invalid-order hint (`MSG_DO_INVALID_HINT`). Presentation plus one read-only pump field; no simulation rule and no pin moves. Branch `p39-cursor-round` from `main` `a8ab408c`.

**Amended 2026-12-12** ([P39 cursor re-pick](../../reference/design-answers-2026-11-08.md#p39-cursor-re-pick-user-2026-12-12)): picked in play, move and attack-move are four outward chevrons with an open centre and a + only for attack-move, in a 24 px look (a 26 px image, 52 at 2x); every cursor has one thin edge; the pointer is 15 to 20 % smaller. This replaces the closed chevrons and the reticle inside them below, the move, attack-move, edge, feather and pointer numbers under Visual numbers and Decided for you, and CU9's 40 and 80 px and move +; CU13 pins the new look. Current numbers: `game/scripts/presentation/cursors.gd`. The attack reticle, the cannot ring and the pan arrow stand.

## What the player will notice

The pointer says what a click will do before the click, in the map marks' white-over-dark language (set C everywhere):

- **Attack:** the map's attack reticle at 1.5x over an enemy your selection can attack (and over a target your selected defence can fire at).
- **Move:** P35's closed chevrons over ground your selection can be sent to.
- **Cannot:** the struck ring where the simulation would refuse the click: a rock no free cell within reach of, a worker-only selection on an enemy, a mixed selection on a supply pile, an armed attack-move to a refused spot.
- **Pointer:** the arrowhead everywhere else: nothing selected, over your own units and buildings (a left click selects them), over the HUD, menus, while placing a building or dragging a box, and for clicks without a cursor of their own (gather, enter, resume a build, set a rally point).
- **Pan:** the notched arrowhead in the direction the view moves, during a right-drag pan and while the pointer is in the edge band.
- **Armed attack-move:** the reticle inside four closed chevrons, instead of today's system cross. The armed ping keeps the system cross.

Fog leaks nothing: over a cell your team does not light now the cursor never asks the simulation and shows the plain move cursor (Wargrid reveals the map at start, so "unexplored" is "not lit now", the rule P22 gave build placement).

## Observations that would refute it

- The cursor and the click disagree: a cursor says move and the click attacks, or says cannot and the click is taken. The resolver is the click's own code, so this would be a bug, not a design flaw; CU7 pins it.
- The cursor flickers while the pointer sweeps across rock or a crowd. The check answers one tick later; until then an answer stands for the same order on the same cell, and a refusal also stands over further rock, or further off-map cells (CU15); rock within reach of open ground, which the simulation snaps and accepts, can show cannot for that one answer.
- Players cannot tell move from attack-move while alternating them in a fight (the row's card check, user, 2026-12-09).
- The cursor looks soft or the wrong size on the owner's Mac (see "Differs" below).

Existing data first: today's three system shapes (arrow, cross while attack-move or the ping is armed, four-way arrow while right-drag panning; `orders.gd`, `mouse_pan.gd` at `a8ab408c`) have no refusal hint at all; the row's test table lists the clicks that fail silently today.

## First playable slice

1. **One resolver** in `game/scripts/match/orders.gd`: `resolve(plane) -> {command, reason}` builds the command a click at that point sends now (the armed attack-move's left click, else the right click's defence attack, attack, gather, enter, resume build, rally or move, in today's order) or the refusal the click says instead (mixed gather, no builder). The right click and the armed left click submit exactly `resolve(...).command`; the old three right-click branches are gone.
2. **The simulation's own check, off the main thread:** a standing request like the placement preview. `SimPump.Job.check` carries the cursor's command; `run_job` answers it after the step with `Simulation.check_command` (tick and sequence stamped as `SeatSim` does) in `Note.check`; both drivers keep `request_check` and `check_answer`. Recomputed on every input event (motion, keys, so modifier keys too), on every state refresh and every frame for the pan; only a change reaches the system cursor.
3. **System cursors drawn at startup** (`game/scripts/presentation/cursors.gd`): the shapes are vectors (the map marks' reticle and chevrons from `map_marks.gd`, set C's ring, arrowheads) rasterised per pixel by coverage into an `Image` at the screen's scale, cached per process, set as the arrow's custom image (`Input.set_custom_mouse_cursor`), so HUD and menus show the pointer under them; reset when the match closes. The round's lab drawing (`cursor_capture.gd`) now draws these same images.
4. **Pair look:** `cursor_capture.gd` captures the built cursor images at the round's framing (each `*-c-*` picture of the round, plus the new move and attack-move cursors), offscreen.

## Tests (game/tests/test_cursors.gd)

- CU1 attack over an enemy tank, move over open ground, the pointer over an own tank and with nothing selected.
- CU2 cannot from the simulation's answer: a rock cell beyond reach ("Target must be walkable and within map"), a worker-only attack, a mixed gather (the click's own refusal); a walled-off walkable cell shows move because the simulation accepts it (the units end `blocked`: P2.3a2's line); gather shows the pointer.
- CU3 today's silent fallbacks: an enemy helicopter the tanks cannot hit shows move (the click moves under it); a loaded enemy transport shows attack on the transport.
- CU4 the masked FRC rebuild site ([F55](../../STATUS.md#findings-list)): the cursor answers for the rebuild site over the hole, never the masked hole.
- CU5 a grey cell: plain move and no check asked.
- CU6 armed attack-move: its cursor over ground, cannot where refused, gone when disarmed.
- CU7 the right click sends the order the pointer showed: move, attack and gather.
- CU8 pan, as the system cursor gets it: a right-drag down-left shows the down-left arrow; the right edge band shows the right arrow; losing focus takes it away on the next frame without a new view.
- CU9 the images: 32 px at 1x and 64 px at 2x (attack-move 40 and 80), hotspot inside, the move + white on the hotspot, the pan tip ahead; eight-way snapping.
- CU10 the armed ping's cross leaves HUD panels the pointer image, not the last map cursor.
- CU11 an answer stands only for its own order and cell: open ground right after a refused rock shows move; an empty request drops the last answer.
- CU15 a sweep across refused rock keeps cannot on each new cell before its own answer (review fix, 2026-12-12).
- CU16 the bars past a stretch cap show the pointer; CU5 also covers a remembered pile, which is never checked (review fixes, 2026-12-12).
- CU12 F55 ([design answers](../../reference/design-answers-2026-11-08.md#f55-rebuild-site-click-user-2026-12-10)), reproduced first: while the laborer rebuilds, the click and the hover both take the site, never the hole under it; an own builder there shows cannot and the click answers the simulation's "Foundation is being rebuilt" (shown as "Already being rebuilt" once P2.3a2's words land); an own tank gets an own unfinished building's rule (select one builder). CU4 adds that the hover marks an enemy site too.
- Existing cursor pins re-pinned to the named cursors: MP4 and MP13 (`test_mouse_pan.gd`), SL4 (`test_hud.gd`).

## Visual numbers

Picked as shown in the round (set C's starting values, user, 2026-12-10): white `#FFFFFF` lines 2.5 px over a `#0E1216` edge 4.5 px; filled shapes with a 1.5 px edge outside; attack the map reticle at 1.5x (ring 9 px, ticks to 4.5 px); cannot a 9 px ring with a 45-degree slash; pointer the arrowhead 0,0 / 0,20 / 5.5,14.5 / 14,14 with its tip on the hotspot; pan the notched arrowhead 9 px ahead, 6 behind, 13 wide, 3 px notch; 1x pixels, doubled at 2x.

Nobody picked these (recommended values, built so; the pair look shows them):

- Move chevrons: tips on a circle of radius 13 px, arms 6 px and centre + 4 px half-width (twice the map mark's), so the cursor stays in the 32 px class. The map's 2:1 squash crowds the + at 32 px (P35's mark is 24 x 12 px at zoom 1); on a circle the four chevrons read apart.
- Attack-move: the attack reticle (9 px) with the same chevrons on a circle of radius 17 px and no centre +, a 40 px image; on the 2:1 ellipse the chevrons would need about 70 px to clear the reticle.
- Pointer hotspot 2 px inside the image corner so the edge around the tip is not cut.

## Differs

- **macOS and the browser show cursor pixels as points** (Godot 4.7.2 `platform/macos/display_server_macos.mm` `cursor_set_custom_image`: `initWithSize:NSMakeSize(texture_size.width, texture_size.height)`; master of 2026-11-26 unchanged): a 64 px image there is 64 points, twice the picked size on a Retina screen. The build gives macOS and the Web the 32 px image, which the system scales up, so on the owner's Retina Mac the cursors are the picked size but softer than the round's 2x pictures. Windows takes its DPI scale and Linux its screen scale, sharp at each size.

## Decided for you

- The check rides every tick job as a standing request (like the placement preview), never a blocking query: the worker owns the simulation, and a query per mouse motion would stall the main thread.
- An answer stands for the same order on the same cell until the next arrives (one tick), and a refusal also over further rock, or further off-map cells; open ground shows its plain cursor meanwhile.
- The arrowheads copy how the round's pictures drew them (Godot's antialiased polyline under an unsmoothed fill: mitred corners, 1.25 px feather), as the owner's pair look asked (2026-12-10).
- "Unexplored" is "not lit now" (no explored state exists, P22); a target outside the map is still checked (it hides nothing).
- One image swaps under the system arrow shape rather than spare cursor shapes; the ping's system cross and the HUD's pointing hand and help cursors stay.
- Clicks without a picked cursor (gather, enter, resume build, rally) show the pointer, or cannot when refused.

## Out

The repair cursor (no repair order yet), own cursors for gather, enter, rally and resume build, the ping's cursor, a cursor that grows with the window, any fix to the other silent fallbacks (CU3 pins them), a sharp 2x cursor on macOS (needs an engine change), the guide chapter beyond the presentation one, benchmark and Deck rows (package gate).
