# P13 More maps: one page

Day run 2026-12-05, lane 2 of six on one integration branch; scope approved by the owner (user, 2026-12-05). Package row: [packages](../../packages.md) P13.

## Owner decisions this page builds on (user, 2026-12-05)

- P13 ships Defcon 6 as "Flashpoint" and Tournament Island as "Breakwater", bare: no decoration, no biome. Alpine Assault is not in it; decoration and biomes become their own later package.
- Water is drawn flat on every map, Dry Wells and Broken Crown included. The builder picks a default colour; an advisory War Room round lets the owner change it. The round shows an aircraft over water: the default sits at about 2:1 against the owner side colour.
- Flashpoint is a 3v3 map with the shipped "teammates start side by side" rule. The run first measures over 50 seeds which teams `StartSpots.assign` produces on the six-start ring (the first seat is random, `start_spots.gd:27-31`) and pins a test to what that shows; a team split across the ring is reported, not shipped.

## What the player will notice

Two new maps in the lobby, Flashpoint (6 starts) and Breakwater (4 starts, an island). Water lies flat instead of standing up as cliffs.

## Observations that would refute it

- A start that cannot reach a supply source or another start (lint test).
- A bot seat that never attacks on a new map (bot lab rows; earlier trial runs ended on both maps with no idle seat).

## First playable slice

- Convert both maps with `tools/zh_map/` under their Wargrid names and register them (`PLAY_MAPS`). `NOTICE.md` gets EA's copyright line, the pointer to EA's additional terms, the source revision and the conversion date. IP rider (`docs/packages.md:123`): `test_credits.gd` checks EA's release sentence word for word and the conversion date in `NOTICE.md` and in the two new map files. The three shipped map files keep their `notice` strings, since editing them changes their hashes (`match_settings.gd:20-22`); that limit of the rider is reported to the owner.
- `more-maps.md` rows, the zh_map tests' tables.
- A map lint test over every play map: starts and sources connected, unique seat ids, no footprint overlap.
- Bot lab groups for the new maps.
- The start-team test for Flashpoint (decision above).

### Water

Presentation has no water data today: the published view map is `{size, blocked_cells}` (`simulation.gd:918-941`), cliffs, water and footprints mixed. The match screen loads the map's static cells once and hands the water cells to the terrain view with the map, not through the static `MatchScreen.map_path`, which is stale in tests that adopt a simulation. `view_state` and the simulation stay unchanged. Water goes into the ground item that is baked once (`terrain_view.gd` `_draw_ground`, and into `_ground_key`) and leaves the cliff bands that redraw on every placement. A 1 px shore line runs along land-water edges. One `Palette` water colour, which the map preview also uses. The three shipped map files are not re-converted.

## Out

Roads, rocks, trees, bridges, biomes, Alpine Assault, buildable shore, tech buildings. Not fixed, recorded as a finding at integration: a crate dropped where an aircraft dies over water cannot be reached (`salvage.gd:17-23`; Dry Wells has it today, Breakwater makes it likelier).
