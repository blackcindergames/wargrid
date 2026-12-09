# P35 gate-size captures

The orders captures at every `BaseScene.HUD_SIZES` window ([`test_base_scene.gd`](../../../game/tests/test_base_scene.gd)), for the P35 gate's "Captures at the gate sizes" (user, 2026-12-09). The images are not committed; `--size` makes them again:

```
container run --rm -v <tree>:/w -v <out>:/out wargrid-capture:4.8-rc2 bash -c 'Xvfb :99 -screen 0 3840x2160x24 >/dev/null 2>&1 & sleep 1; cd /w && DISPLAY=:99 timeout 900 godot --path game --audio-driver Dummy --rendering-driver opengl3 --script res://scripts/lab/orders_capture.gd -- /out/<size> --size=<size>'
```

| `--size` (window) | Logical size |
|---|---|
| `1280x720` | 1280 x 720 |
| `1280x800` | 1280 x 800 |
| `1920x1080` | 1280 x 720 |
| `3440x1440` | 1720 x 720 |

Each size writes 16 PNGs at the window size and ends with `ORDERS CAPTURE DONE 16 shots` and exit 0 (2026-12-09): `move-sand|grey-0ms|150ms-z1|z063.png` and `quiet-sand|grey-dest-off|on-z1|z063.png`. The `1280x800` set matches the default run's 1x shots pixel for pixel; the committed captures of the same names in this folder are its `-2x` images.
