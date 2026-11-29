# Zoom levels

Raised by the owner (user, 2026-11-25, inbox): of today's three zoom steps only the furthest is useful, and the right set may depend on window size versus fullscreen. Answered by the decision below (user, 2026-11-29).

## Findings (short, cited)
- Wargrid: three fixed steps, `game/scripts/match/match_screen.gd:17` `ZOOMS = [0.5, 1.0, 2.0]`, changed from the wheel (`orders.gd:440`) and pinch (`mouse_pan.gd:63`); the detail level is keyed on zoom (`graphics_settings.gd:34`). P3 already plans steps eased over 150 ms toward the cursor ([packages](../packages.md)). **source**
- Zero Hour default: continuous camera height between a minimum and a maximum, about 0.52x to 1.34x of the default height (retail `GameData.ini` `CameraHeight`, `MinCameraHeight`, `MaxCameraHeight`, via `tools/zh_ini.py`). **source**
- OpenRA: continuous zoom between `MinZoom` and `MaxZoom` (`OpenRA.Game/Graphics/Viewport.cs:92-105`), with the default preset picked by window height (`WorldViewportSizes.cs:17-24`). **source**
- 0 A.D.: continuous keys, stepped wheel, limits `zoom.min`/`zoom.max` (`default.cfg:272-275`, `:656-659`). **source**
- Wargrid at 1080p: the `canvas_items` stretch at a 1280×720 base (`game/project.godot`) shows the same view at every window size; with a 64 px tile (`game/scripts/presentation/isometric.gd:3-4`) the steps 0.5, 1.0 and 2.0 show about 40, 20 and 10 cells across (inferred: one world unit taken as one cell). Default 1.0 (`match_screen.gd:768`). **source**, cell counts **inferred**
- Zero Hour values: `CameraHeight` 232, `MinCameraHeight` 120, `MaxCameraHeight` 310, pitch 37.5 (retail `gamedata.ini:118-122`), FOV 50° (`View.cpp:77`), wheel notch ±10 height (`View.cpp:128-136`, `LookAtXlat.cpp:357-372`), eased by `CameraAdjustSpeed` 0.3; about 18 / 35 / 47 cells across at closest / default / farthest (**inferred**, ±30 %, FOV axis unchecked). `EnforceMaxCameraHeight No` (`gamedata.ini:125`). **source**
- OpenRA @ b70cab2b43: at 1080p the default `Medium` preset (`WorldViewportSizes.cs:18-20`, `Settings.cs:252`) gives zoom 1.5 to 3, about 53 to 27 cells across with the 24 px RA cell (**inferred**); a key toggles between closest and farthest (`Viewport.cs:118-124`); observers may zoom out further (`ObserverShroudSelectorLogic.cs:187`). **source**
- Warzone 2100 @ eb99ed08d: continuous camera distance, default 2600, 1600 to 5000, replays 7000 (`display.h:237-242`); wheel in steps of 500 (`keybind.h:31-33`), eased (`display.cpp:210-255`). **source**
- Beyond All Reason @ 73c96bc85f (RecoilEngine 09b138b13b): continuous, multiplicative wheel with a 0.25 s ease toward the cursor (`SpringController.cpp:198-224`); zooms out to the whole map (Spring `maxDist` 1.333 × the longest map side, `SpringController.cpp:49`) and has a separate overview camera (`CameraHandler.h:29`). **source**
- StarCraft II: no zoom-out beyond the default while playing; replays and observers zoom out with Z. Forum posts only, no Blizzard source (us.forums.blizzard.com/en/sc2/t/is-there-a-way-to-zoom-out-during-play/19541). **inferred**

## Decision (user, 2026-11-29)

Placed as package P24 A camera like Zero Hour ([packages](../packages.md#day-lane)) after this comparison: farthest view about 45 cells across, the same for every player and screen, no full-map view in a match; default about 35, closest about 18; small eased wheel steps; the owner names the main problem as the missing in-between levels between the farthest step and the next one (user, 2026-11-29). The owner first wanted to drop the farthest step for fairness; the comparison showed it is about Zero Hour's normal view, while today's default and closest steps are closer than any engine checked. Fog brightness and sight ranges were judged at zoom 1.0 and are rechecked at the new default.
