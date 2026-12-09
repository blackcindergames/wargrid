"""Diagnostic: per-window fps against the tick's phase on the vblank grid. usage: phase.py <window s> <frames.csv>..."""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load
VB = 16.668e3
w = float(sys.argv[1])
for p in sys.argv[2:]:
    d = load(p)
    t0 = d["proc_us"][0]
    pre = d["pre_draw_us"][1:]; post = d["post_draw_us"][1:]; rs = (post - pre) / 1000
    ends = post[rs > 2.0]
    ticks = d["phys_begin_us"][d["phys_calls"] > 0]
    if len(ticks) < 10 or len(ends) < 10: continue
    out = []
    for i in range(int((d["proc_us"][-1] - t0) / (w * 1e6))):
        a, b = t0 + i * w * 1e6, t0 + (i + 1) * w * 1e6
        e = ends[(ends >= a) & (ends < b)]; tk = ticks[(ticks >= a) & (ticks < b)]
        frames = ((d["proc_us"] >= a) & (d["proc_us"] < b)).sum() / w
        # Vblank reference from the circular mean of long-render ends in this window.
        ref = np.angle(np.exp(2j * np.pi * e / VB).mean()) / (2 * np.pi) * VB
        ph = np.angle(np.exp(2j * np.pi * (tk - ref) / VB).mean()) / (2 * np.pi) * VB / 1000 % (VB / 1000)
        out.append(f"{frames:.0f}@{ph:.1f}")
    print(p.split("/runs/")[-1], " ".join(out))
