# P33 A minimap that fills its slot: one page

Package row: [packages](../../packages.md) P33 (WP1 and WP2). Owner answers: [visual polish workshop](../../reference/design-answers-2026-11-08.md#visual-polish-workshop-user-2026-12-05). Lab and round built on this branch in the 2026-12-06 night run (`5b20bf37`, `45e0b089`, `aa636d5a`).

## What the player will notice

The minimap uses its square slot in the one shape the owner picked in the `minimap-projection` round: B, the upright diamond, dressed (tips reach the slot edge, leftover corners in the off-map tone with a frame line) (user, 2026-12-06), and the launcher's map preview draws the same shape. Markers are smaller and tell what they are: shape still says whose (square own, disc ally, diamond enemy), size now says what (infantry smallest, vehicles larger, buildings as large as their footprint on the minimap, never smaller than a vehicle). No fat discs. Reversed by the p33-jobs round (user, 2026-12-07): set C dots on grey ground, buildings as dark plates, an enemy rim, attacked marks blink white; see the P33 row in the design answers.

## The observation that would refute it

- In captures at 1280x800 of a 3v3 on Ashfall at minute 8, a player cannot tell an infantry group from a tank group on the minimap, or a base reads as one blob.
- On Dry Wells (the smallest map) markers grow so large against the map that two neighbouring buildings merge.
- A click or drag in a corner of the slot outside the map moves the camera somewhere other than the nearest map edge.
- The minimap's draw calls in the rendered team capture rise above today's (dots batch per shape today).

Existing data first: the B1c captures already show every shape with today's marker sizes on all three map sizes.

## First playable slice

1. The default projection becomes PICK in `map_projection.gd`; minimap, `map_preview.gd` and the fog layer follow it (B1a wired them together). Today's minimap tests are re-pinned only where they pin shape A's geometry; each re-pin names old, new, why.
2. Marker size by class: infantry, vehicle and building sizes from definitions data (the published view's kind and the definition's `class`; `air` counts as a vehicle), buildings scaled from their footprint by the minimap's cells-to-pixels factor between a floor above the vehicle size and a ceiling; remembered buildings use the same size as seen ones. Tests: per class the drawn size, the floor, the ceiling, and that shapes per owner are unchanged.
3. Captures, base (this branch before the slice: shape A, today's markers) against slice, one 1v1 on Dry Wells, one 2v2 on Breakwater, one 3v3 on Ashfall at minute 8, at 1280x800 and 2x, with the lab's capture script.
4. Focus card `p33-minimap` first in `game/data/playtest/focus.json`, questions from the refuting observations: find your base at a glance, infantry against tanks, corner clicks.

## Out

The removal of the other projections and of the lab switch (after the owner's match, at harden, so a changed mind costs a default change); radar transitions and sounds (P34); marker colours (the `mark-colours` round, P35/P36); a reduced-motion setting; any setting to choose the shape.

Ruling at harden (user, 2026-12-07): the other projections, marker sets, grounds and building styles stay as lab looks with the minimap lab, which the `mark-colours` work can reuse; their removal is a later cleanup, not part of P33.

## Decided for you (reversible on the owner's word)

- Starting sizes: infantry 3 px, vehicle 5 px, building floor 7 px and ceiling 12 px (diamond widths 1.4 times these, disc radius half), at 1x. The floor sits above the vehicle size because a 3x3 footprint spans under 5 px on every shipped map in every shape, so without it a base would read as a tank. The captures may move the sizes once against a plainly refuting observation, recorded as a ruling.
- Supply sources keep today's muted 4 px square.
