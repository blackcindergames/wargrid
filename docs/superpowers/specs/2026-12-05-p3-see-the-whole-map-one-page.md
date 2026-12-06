# P3 See the whole map: one page

Day run 2026-12-05, lane 1 of six on one integration branch; scope approved by the owner (user, 2026-12-05). Package row: [packages](../../packages.md) P3. Presentation only; no simulation pin moves.

## What the player will notice

A minimap in the dock's bottom-left slot: dark ground, own squares, enemy diamonds, ally discs, grey where fog lies, remembered enemy buildings dim and hollow, a white view rectangle. A click or a drag moves the camera. An amber flash marks where an own or allied unit or building off screen is attacked. Without a Headquarters, or at low power, the map reads RADAR OFFLINE with a second line saying why.

After the slice: a caption in the top-left alert feed for every announcer line, arrow-key pan during a box drag, and Space falling back to the last known position.

## Observations that would refute it

- A dot for an enemy the fog hides (test against the published `view_state` rows).
- The Deck frame goal on the integration branch worse than on `main` by more than the run spread.

## First playable slice

- `presentation/minimap.gd` in the dock's 168 x 168 slot. Ground baked once: `#2f352e`, cliffs darker, from the map's static cells (`MapData`), never from the view's `blocked_cells`, which also hold building footprints (`simulation.gd:918-941`). It shares only the projection with `map_preview.gd`, whose look stays. The launcher's sand is not used: dots fail contrast on it (own blue 1.02:1).
- Buildings, supply sources (small muted squares, never amber diamonds) and unit dots come from the published view for the viewing team, so fog filters them. Draw order: ground, remembered buildings (hollow), ally, own, enemy on top; buildings larger than units.
- The view rectangle is the screen area above the dock projected onto the map (mirrors `_landing` and `_below`, `match_screen.gd:546-549`). A click glides through `centre_camera`; a drag sets the camera directly, because `centre_camera` restarts a 0.15 to 0.45 s glide on every call (`match_screen.gd:535-545`).
- Flash: the sound director records positions only for buildings (`sound_director.gd:180-186`), so unit hits come from the note's combat events (`match_screen.gd:828-832`), own and allied victims only. One flash per 10 s per bucket of 10 x 10 cells (Zero Hour's 250 units at 25 units per cell), keyed by the packed bucket.
- The selection panel moves to x = 176 as the [layout reference](../../reference/hud-v5-layout.md) says (line 108), leaving 264 px before the command slab at 1280x720; the bottom-centre lines (refusal, group, ping hint, `hud.gd:348-412`) lift 8 px above any panel they would overlap (layout reference lines 169-171). Tests RN1 and SP1 (`test_hud.gd`) pin the old positions and change with it; PI14, FV9 and FV15 (`test_fog_view.gd`) must still pass.
- Offline state, second line in the `warn` colour:

  | State | First line | Second line |
  |---|---|---|
  | Power below demand (usa, china) | RADAR OFFLINE | Low power |
  | No Headquarters | RADAR OFFLINE | Headquarters lost |

  Both at once shows `Headquarters lost`, the one power cannot fix. FRC has no power, so only the second row applies to it. `Headquarters` is the display name in all three factions, and `Low power` matches the top strip and the panel; the player-experience pass kept both rows as written.
- Input rules: a right-click on the slab is consumed and never orders the ground under it; a left-click while placement or attack-move is armed moves the camera and keeps the mode; edge scroll keeps working over the minimap as over every panel ([design answers](../../reference/design-answers-2026-11-08.md) line 113, test ES1) and pauses only while a minimap drag is held; an offline minimap moves nothing but still swallows the mouse, so no click falls through to the ground (Zero Hour `ControlBarCallback.cpp:74-75`); the view rectangle and the flash redraw every frame whatever the dot cadence.

## After the slice is green (same lane)

- A caption for every announcer line in the top-left alert feed. A caption replaces another only at equal or higher `Announcer.PRIORITY`; the Space chip shows only on captions with a position. A caption carries the spoken line (user, 2026-11-15), so the words follow the voice script ([sound spike design](2026-11-08-sound-spike-design.md), the Text column), checked by one table test that pins caption to spoken text for every voiced line; a named caption adds the kind's display name after the house separator ` · `:

  | Line (`announcer.gd`) | `PRIORITY` | Caption | Space chip: where Space goes |
  |---|---|---|---|
  | `victory` | 9 | none: the result card's title shows the word in the same refresh | none |
  | `defeat` | 9 | none, as `victory` | none |
  | `building_lost` | 8 | Structure lost · *name* | where it fell |
  | `base_under_attack` | 7 | Base under attack | the hit building (`last_attack`) |
  | `allied_base_under_attack` | 6 | Allied base under attack | the hit building |
  | `ping` | 5 | Teammate ping | the pinged spot |
  | `insufficient_funds` | 3 | Not enough credits | none |
  | `low_power` | 2 | Low power | none |
  | `construction_complete` | 1 | Construction complete · *name* | the new building |
  | `unit_ready` | 1 | Unit ready · *name* | none |

  *name* is the kind's `display_name`, as in `X ready in Y`; a layout test at 1280x720 with the longest building name checks the alert line does not clip. `low_power` says "Low power" everywhere (user, 2026-12-06), which is what the shipped voice line already says: its raw was rendered from "Low power." (`render.py` in the sound work), not the design's "Power low", so it was not re-rendered. The two attack captions keep their shipped words and their refresh on every hit. The refusal line shows the simulation's `Insufficient credits` as "Not enough credits", the caption's and the voice's words, in presentation only (`hud_capture.gd` changes with it). With Space going to every positioned alert, the pause menu's Controls row reads "Jump to the latest alert". Positions follow Zero Hour's radar events (CnC_Generals_Zero_Hour @ 0a05454: attack `Radar.cpp:1334`, construction `DozerAIUpdate.cpp:644`, beacon `BeaconClientUpdate.cpp:180`); it has none for a finished unit, and a busy factory would keep stealing Space from a base fight. `building_lost` gets one although Zero Hour has none, because it outranks and so replaces the attack caption that had the chip.
- Arrow-key pan during a box drag: today `pan_camera` returns while selecting (`match_screen.gd:486-488`); only the arrow path changes, edge scroll during a box drag stays off.
- Space falls back to the last known position.
- As built: Space goes to the newest shown caption that had a spot and keeps it after the line hides, so a caption without one (`Unit ready`, `Low power`, `Not enough credits`) leaves Space on the last known position; for the two attack captions it keeps the shipped pick between own and allied hits (user, 2026-11-21). Within one refresh the same priority rule picks the caption, so an own hit followed by an allied one in a single refresh now shows `Base under attack` (test AL7, which pinned the newer tick). Captions follow every trigger, not only the lines the voice cooldown lets through, as the attack captions already did.

## Tests

Layout test per state at 1280x720, 1280x800 and 1920x1080 (`test_hud.gd` pattern); the fog test; the flash dedupe rule; click-to-camera mapping round trip; one case per input rule above; every dot colour at least 3:1 against the ground.

## Decided for you

- Dots through canvas rect and primitive calls in one `_draw` (tied cheapest with the image variant in a cost probe, and it draws diamonds and discs directly).
- Dots redraw every 6 ticks (user, 2026-12-06, after the Deck check: redrawing every tick cost about a third of a 10 frames per second drop on the Steam Deck), Zero Hour's 5 Hz (`W3DRadar.cpp:64`, `:1397` @ `0a05454`); the view rectangle and the flash still redraw every frame. Image-based dots were measured and dropped: 20 to 30 % slower than the canvas path, since most of a redraw is the pass over the view, not the painting.
- The `hud_select` benchmark row caps draw calls at 30 against a baseline of 20 (`movement_benchmark.gd:19`): the minimap's calls are counted there, with one triangle array as the fallback if it goes over.
- Dot colours are the world's player colours (owned by the ally-bots lane; the minimap defines none), lifted toward white in 5 % steps only where a colour is under 3:1 on the minimap ground, as the layout reference does for panel edges (line 50); today's red and purple are 2.37 and 2.35 on `#2f352e`.
- The look joins the day's advisory War Room round, with the question how often a teammate's flash fires in 3v3.
- As built: the bottom-centre lines keep gate B's centre (`W / 2 - 12`) and lift over the moved panel, rather than re-centring between it and the slab, where a wide line would lift over the slab and meet the cell card. Ally discs are one textured rect each, so they batch; the flash ring is amber for own victims and the `ally` token for a teammate's, only for hits outside the view rectangle; unit dots 5 / 7 / 7 px as the mock-up, buildings 8 / 11 / 11 px, supply 4 px in `muted`.
- `hud_select` draw calls: the row's world has an own Headquarters, so the minimap draws online there and the row's max draw calls include it (BH2 checks it is online). Not yet measured: the gate's rendered rerun records the count against the cap of 30. Estimated from the draw code: about 9 (frame, ground texture, fog, supply, remembered, ally, own, enemy, view rectangle) plus one per live flash.
- A flash waits for a travelling shot's `impact`, as the sound director's base alert does; a unit the hit killed flashes from the view shown before the step.

## Out

Right-click orders on the minimap, radar-provider data (none exists; a simulation change), the stalled-site mark, culling (F25), see-your-economy, buildings in control groups (F73).
