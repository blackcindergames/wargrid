# P37 pair look

The built game (`shadow_capture.gd` looks `built-*`, the game's own shadows) beside the picked picture, `twin-gun-grey` A, in [`p37-shadow-looks`](../p37-shadow-looks/): same 1280 x 720 frame, same 1280 x 384 crop. A 50 % blend of each `built-<ground>-<zoom>` over `picture-<ground>-<zoom>` shows no doubled unit, so the anchors line up.

| Capture | Picked picture |
|---|---|
| [`built-sand-z063`](built-sand-z063.webp) | [`picture-sand-z063`](../p37-shadow-looks/picture-sand-z063.webp) |
| [`built-sand-z1`](built-sand-z1.webp) | [`picture-sand-z1`](../p37-shadow-looks/picture-sand-z1.webp) |
| [`built-grey-z063`](built-grey-z063.webp) | [`picture-grey-z063`](../p37-shadow-looks/picture-grey-z063.webp) |
| [`built-grey-z1`](built-grey-z1.webp) | [`picture-grey-z1`](../p37-shadow-looks/picture-grey-z1.webp) |
| [`built-low-sand-z063`](built-low-sand-z063.webp), Low quality | none (the picture is High) |
| [`built-marks-sand-z063`](built-marks-sand-z063.webp), [`-z1`](built-marks-sand-z1.webp), [`built-marks-grey-z063`](built-marks-grey-z063.webp), [`-z1`](built-marks-grey-z1.webp): per owner a block of nine, one per cell, five Medium Tanks in a horde and four Twin-Guns, all selected and at 60 % health | none |
| [`built-vehicles-sand-z063`](built-vehicles-sand-z063.webp), [`-z1`](built-vehicles-sand-z1.webp): Scout Car, Armed Pickup, USA and China Bulldozers, Supply Truck, FRC tank, Medium Tank, USA and FRC heavies | none (not picked: the rule's result on vehicles the picture never drew) |

## Differences from the picked picture

- differs: the Power Plant sits on a lighter foundation plate with an owner-coloured rim and shows no roof seams; the picture draws a bare slab with four roof quarters.
- differs: hard pixel edges; the picture's edges are soft. At 0.63 thin parts (the Rotary Gun Tank's barrels, the Twin-Gun's roof hatch and barrels) break into stair-stepped pixels where the picture blends them.
- differs: the Twin-Gun's roof shows dark streaks between and beside the barrels and a lighter left deck face; the picture draws clean faces there.
- differs: the ground pattern (tile shading) is the game's, not the picture's.
- differs: the picture's labels ("In a group at zoom 1", owner names) are not in the game.
- differs (Low capture, against the High picture): the riflemen have no shadow and the Power Plant's drums are coarser.

Shadow sizes, positions and darkness show no difference in a 10 % luminance difference mask on sand and grey at both zooms; only edges, the Power Plant and the labels light up.
