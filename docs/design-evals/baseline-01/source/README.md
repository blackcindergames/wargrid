# Capture and visual sources

The four PNGs in [current](../current/) came from a muted Godot run of the game at `8dd3d257` on macOS. Their native layout and pixel dimensions are both 1280 × 720. The three target PNGs are full-frame composites. The lossless 2× WebPs render the editable overlay at double resolution over a pixel-doubled capture. They add no synthetic battlefield detail. The [viewer](../frames.html) uses the native images for same-pixel comparisons.

| Editable source | Export |
|---|---|
| [Proposed field mark and power-slab layer](field-and-strip.svg) | [Loss at 2×](../targets/02-loss-2x.webp) · [Replacement underway at 2×](../targets/03-building-2x.webp) |
| [Alternative structure-loss caption](caption-alternative.svg) | [Alternative at 2×](../targets/02-caption-alternative-2x.webp) |
| [Capture harness](capture.gd) | [Frame states and simulation values](../current/trace.json) |

The geometry, type, copy and spacing are editable in the SVGs. Overlay coordinates match the 1× capture. The bolt follows the [round 6 shape](../../../../docs/images/map-art/source/cand6-power.js), positioned relative to the photographed roof. The 237 px slab continuation and its copy are proposed layout values. The game supplied the numerical values. Both normal-power endpoints reuse the unaltered capture.

**Reproducing the capture.** Use a disposable export of the baseline's tracked `game/` directory, import its assets headlessly, then copy `capture.gd` into that disposable project as `eval_capture.gd`. The output directory must already exist and its path must be absolute. The harness supports a headless run for the state trace and the project's small-window, muted render for the PNGs. The regular game project requires no edits. With the working directory set to the disposable Godot project:

```sh
godot --headless --path . --import
godot --path . --windowed --resolution 1x1 --position 10000,10000 \
  --audio-driver Dummy --fixed-fps 30 --script res://eval_capture.gd -- "$capture_output"
```

The capture uses the existing skirmish, match HUD, viewport and test fixture helpers. The opening is staged rather than played from zero credits. The camera and army selection are held constant and the normal team fog is enabled. The harness suppresses autonomous bot decisions, fixes HUD time to simulation time after the startup hint, and issues the raid and replacement orders directly. The recorded firing clock is the battery's next eligible firing tick, not an impact count. HUD clocks in this run are unsuitable for measuring voice timing or rendering performance.

The rendered run exited successfully with the four frame records and `BROWNOUT CAPTURE COMPLETE`. Godot reported outstanding resources during shutdown after the captures were saved. The images and trace were checked independently. No audible mix, online match or frame-rate claim follows from this run.

**Re-exporting the targets.** From this directory run `python3 export.py` with `rsvg-convert`, ImageMagick and Public Sans available. This recomposites the saved captures without launching the game. [Native and 2× export source](export.py)
