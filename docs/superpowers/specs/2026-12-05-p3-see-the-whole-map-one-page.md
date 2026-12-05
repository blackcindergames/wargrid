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

  Both at once shows `Headquarters lost`, the one power cannot fix. FRC has no power, so only the second row applies to it. The wording gets a player-experience pass before the build.
- Input rules: a right-click on the slab is consumed and never orders the ground under it; a left-click while placement or attack-move is armed moves the camera and keeps the mode; edge scroll keeps working over the minimap as over every panel ([design answers](../../reference/design-answers-2026-11-08.md) line 113, test ES1) and pauses only while a minimap drag is held; an offline minimap moves nothing but still swallows the mouse, so no click falls through to the ground (Zero Hour `ControlBarCallback.cpp:74-75`); the view rectangle and the flash redraw every frame whatever the dot cadence.

## After the slice is green (same lane)

- A caption for every announcer line in the top-left alert feed. A caption replaces another only at equal or higher `Announcer.PRIORITY`; the Space chip shows only on captions with a position. The word table gets the player-experience pass before the build:

  | Line (`announcer.gd`) | `PRIORITY` | Caption | Space chip: where Space goes |
  |---|---|---|---|
  | `victory` | 9 | Victory | none |
  | `defeat` | 9 | Defeat | none |
  | `building_lost` | 8 | Building lost | where it fell |
  | `base_under_attack` | 7 | Base under attack | the hit building (`last_attack`) |
  | `allied_base_under_attack` | 6 | Allied base under attack | the hit building |
  | `ping` | 5 | Teammate ping | the pinged spot |
  | `insufficient_funds` | 3 | Not enough credits | none |
  | `low_power` | 2 | Low power | none |
  | `construction_complete` | 1 | Building ready | the new building |
  | `unit_ready` | 1 | Unit ready | none |

  The two attack captions keep their shipped words and their refresh on every hit. Positions follow Zero Hour's radar events (CnC_Generals_Zero_Hour @ 0a05454: attack `Radar.cpp:1334`, construction `DozerAIUpdate.cpp:644`, beacon `BeaconClientUpdate.cpp:180`); it has none for a finished unit, and a busy factory would keep stealing Space from a base fight. `building_lost` gets one although Zero Hour has none, because it outranks and so replaces the attack caption that had the chip.
- Arrow-key pan during a box drag: today `pan_camera` returns while selecting (`match_screen.gd:486-488`); only the arrow path changes, edge scroll during a box drag stays off.
- Space falls back to the last known position.

## Tests

Layout test per state at 1280x720, 1280x800 and 1920x1080 (`test_hud.gd` pattern); the fog test; the flash dedupe rule; click-to-camera mapping round trip; one case per input rule above; every dot colour at least 3:1 against the ground.

## Decided for you

- Dots through canvas rect and primitive calls in one `_draw` (tied cheapest with the image variant in a cost probe, and it draws diamonds and discs directly).
- Redraw cadence a constant, starting at every presented tick; the Deck check decides 1 or 6.
- The `hud_select` benchmark row caps draw calls at 30 against a baseline of 20 (`movement_benchmark.gd:19`): the minimap's calls are counted there, with one triangle array as the fallback if it goes over.
- Dot colours are the world's player colours (owned by the ally-bots lane; the minimap defines none), lifted toward white in 5 % steps only where a colour is under 3:1 on the minimap ground, as the layout reference does for panel edges (line 50); today's red and purple are 2.37 and 2.35 on `#2f352e`.
- The look joins the day's advisory War Room round, with the question how often a teammate's flash fires in 3v3.

## Out

Right-click orders on the minimap, radar-provider data (none exists; a simulation change), the stalled-site mark, culling (F25), see-your-economy, buildings in control groups (F73).
