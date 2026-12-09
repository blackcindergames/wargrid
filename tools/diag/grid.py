"""Diagnostic: do long renders sit on the vblank grid or the tick grid? usage: grid.py <frames.csv> <t0 s> <t1 s>"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load
d = load(sys.argv[1]); a, b = float(sys.argv[2]), float(sys.argv[3])
t0 = d["proc_us"][0]
pre = d["pre_draw_us"][1:]; post = d["post_draw_us"][1:]; rs = (post - pre) / 1000
sel = ((pre - t0) / 1e6 >= a) & ((pre - t0) / 1e6 < b)
lg = sel & (rs > 2.0)
ends = post[lg]
# Fit the period of long-render ends (presentation wake-up) around 16.667 ms.
best = None
for per in np.linspace(16.60, 16.73, 261):
    ph = np.angle(np.exp(2j * np.pi * ends / (per * 1000)).mean())
    r = abs(np.exp(2j * np.pi * ends / (per * 1000)).mean())
    if best is None or r > best[1]: best = (per, r)
ticks = d["phys_begin_us"][d["phys_calls"] > 0]
tk = ticks[((ticks - t0) / 1e6 >= a) & ((ticks - t0) / 1e6 < b)]
tper = np.median(np.diff(tk)) / 1000
rv = abs(np.exp(2j * np.pi * ends / (best[0] * 1000)).mean())
rt = abs(np.exp(2j * np.pi * ends / (tper * 1000)).mean())
print(f"window {a}-{b}s long={lg.sum()} best_period={best[0]:.4f}ms R_vblank={rv:.3f} tick_period={tper:.4f}ms R_tick={rt:.3f} long/s={lg.sum()/(b-a):.1f}")
