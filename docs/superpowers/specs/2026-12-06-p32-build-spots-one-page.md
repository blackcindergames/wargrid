# P32 Build spots that say why: one page

Workshop package WP4a (placement marks), next in the owner's workshop queue after P31 (user, 2026-12-05; row P32 in [packages](../../packages.md)). Input: the owner's match 1 ("placement grid too fat and unclear"; private `owner-match1-feedback.md`), the owner's workshop answers (private `workshop-decisions.md`, Placement (WP4)), the placement engine sweep (private `placement-sweep.md`) and the 2026-12-06 riders from the RTS research sweep (private). Branches from P31's slice (`wp5-selection-brackets` at `f5a2797b`, owner match passed 2026-12-06) because both change `world_view.gd` and `map_marks.gd`; rebased onto `main` after P31 merges.

## What the player will notice

While placing a building, the ghost shows one thin outline around the footprint and no grid of cells. On a refused spot only the cells that are actually blocked get the strong mark (today's cross); the open cells stay quiet, so the player sees which way to nudge the building. A cause that is not about single cells (site in fog, builder cannot reach it, missing prerequisite) still marks the whole footprint. The HUD refusal line names the reason while hovering, in player words, before any click and without a sound; a click on a refused spot still refuses with its sound as today. Being short of credits never makes the ghost look refused; the click still refuses as today. Too close to a supply pile draws the pile's clearance band; placing a defence shows its range ring.

## Observations that would refute it

- On partly blocked spots the owner still cannot tell which way to move the ghost (the marks read as one red block, or the quiet cells look valid when the spot is refused).
- The hover reason flickers or lags while sweeping the ghost across ground, or covers something the player needs.
- The thin outline vanishes on sand or dark ground at zoom 0.5, so the footprint size is lost.
- A spot shown with no blocked cell is refused on click for a per-cell cause (the query and the order disagree).

Existing data first: `main`'s `game/scripts/lab/marks_capture.gd` (`e597dbe9`) has a placement scene (`set_build_preview`); P31's rewrite dropped it, so the slice's capture script brings it back, and the baseline is that script run on an archive of `f5a2797b`.

## How Zero Hour does it

Placement sweep (private, Zero Hour at `0a05454`): the ghost is tinted red as a whole and each blocking object gets a bib under it (`BuildAssistant.cpp:737, 748, 762, 869-894`; `InGameUI.cpp:1471-1502`), so it marks blockers, not cells; no text on hover, a sound and a cause-keyed message after the click (`PlaceEventTranslator.cpp:128-136`); money is refused at the build button before any ghost appears (`ControlBarCommandProcessing.cpp:250-254`). Per-cell marks are therefore close to the reference; the hover reason departs from it and is the owner's pick (user, 2026-12-05, after 0 A.D.).

## First playable slice

1. **Blocked-cell query (simulation, read only).** `Construction.preview` (`game/scripts/simulation/construction.gd:68`) keeps its checks, their order and its `ok`/`error` strings, so orders, refusal texts and traces do not change. The answer of `Simulation.preview_build` (`simulation.gd:1238`) gains two fields: `blocked`, the footprint cells that fail a per-cell check, each `[x, y, cause]` with cause one of `ground` (not walkable or off the map), `unit` (a ground unit stands there), `heading` (a unit's destination cell), `edge` (inside `Registry.BUILD_EDGE_MARGIN`), `supply` (within the kind's `supply_clearance` of a source); and `site_error`, the first refusal ignoring credits (empty when the site is fine). The per-cell checks and `footprint_error` (`construction.gd:30-40`) share one per-cell predicate so they cannot drift. `blocked` is empty for whole-footprint causes. `unit` and `heading` need the split that `_unavailable_cells` (`simulation.gd:428`) merges today. Failing test first in `game/tests/test_construction.gd` through `preview_build` only ([sim interface](../../reference/sim-interface.md)): for one footprint per cause, `blocked` names exactly the blocked cells; `site_error` is empty iff `blocked` is empty and no whole-footprint cause applies; with credits short and a free site, `error` stays "Insufficient credits" and `site_error` is empty. Every existing construction test passes unchanged. The sim-interface entry for `preview_build` documents the two fields.
2. **Ghost marks (presentation).** `WorldView.set_build_preview` (`world_view.gd:819`) takes the blocked cells; `_ink_placement` (`:650`) draws one thin outline of the whole footprint (no per-cell outline), the strong cross only on blocked cells, and the cross on every cell for a whole-footprint cause. The ghost's refused look follows `site_error`, never credits (`orders.gd` `show_preview` and `_update_preview`, `:645-661`). White as today; colours wait for P36.
3. **Reason on hover (HUD).** While placing, the refusal line shows the player wording of `site_error` for the hovered spot with no sound, stays while the spot is refused and clears when it is fine or placement ends; a click keeps today's refusal with its sound. The wording table lives in `game/scripts/match/hud_model.gd` beside the existing refusal texts and is the placement part of the table P2.3a2 will extend. Starting words: ground "The ground there is blocked"; edge "Too close to the map edge"; supply "Too close to a supply pile"; unit "Your unit is in the way" (any owned unit) or "A unit is in the way"; heading "A unit is heading there"; fog keeps `Construction.NOT_SEEN`; no approach "Your builder can't reach that spot"; prerequisite keeps today's text. Headless layout test in `game/tests/test_hud.gd`: the hover line fits at 1280x720 and 1280x800 with the longest wording, and plays no sound.
4. **Supply clearance band.** When `site_error` is the supply cause, the sources within clearance of the footprint draw their clearance band (the cells within `supply_clearance` of the source footprint) as a thin outline, from definitions data in presentation.
5. **Defence range ring.** While placing a defence kind, a thin ring of its weapon range around the ghost's centre, from definitions data only (`game/scripts/simulation/definitions/shared.gd`; decided 2026-11-15, design answers). Marks on a place draw under the pieces (user, 2026-11-15).
6. **Captures** (`marks_capture.gd`, offscreen in the Linux container, 1280x800 and 2x): free spot; partly blocked by a building, by cliffs or water, by an own standing unit, by a unit heading there; map edge; supply band; defence with ring; credits short on a free spot; fog; sand and dark ground; zoom 0.5/1/2. Baseline from `f5a2797b`, slice from the branch tip.
7. **Focus card** `p32-build-spots` for the owner's short match (first entry in `game/data/playtest/focus.json` and in `SHIPPED` of `game/tests/test_playtest.gd`).

## Out

Mark colours (P36 after the blocking `mark-colours` round), refusal wording beyond placement (P2.3a2), the range ring when hovering an existing defence (later, 2026-11-15), refusing at the build button for credits (Zero Hour's way; today's click refusal stays), sounds (the placement tick is in P34's listening round), the guide chapter, benchmark and Deck rows (package gate).

## Decided for you

- Branch from P31's slice, rebase after P31 merges.
- `blocked` and `site_error` are new answer fields; `ok`, `error` and the order path stay byte for byte, so no trace re-pin is expected; a moved trace or digest is a stop, not a re-pin.
- Starting words above; the unit split as "Your unit" for owned units, "A unit" otherwise.
- Hover line silent, click unchanged.
- Captures in the container, as P31's.
