"""Diagnostic: per-window fps, long renders/s, short render mean, long-before-tick share. usage: windows.py <frames.csv> [window s]"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load
d = load(sys.argv[1]); w = float(sys.argv[2]) if len(sys.argv) > 2 else 5.0
t = d["proc_us"][1:]; rs = (d["post_draw_us"] - d["pre_draw_us"])[1:] / 1000; lg = rs > 2.0
tick = np.diff(d["sample_ticks"]) > 0
k = ((t - t[0]) / (w * 1e6)).astype(int)
out = []
for i in range(k.max()):
    s = k == i
    out.append(f"{len(t[s])/w:.0f}/{lg[s].sum()/w:.0f}/{rs[s & ~lg].mean():.2f}/{lg[s & tick].sum()/max(1,(s & tick).sum()):.1f}")
print(os.path.basename(os.path.dirname(sys.argv[1])), os.path.basename(sys.argv[1]).split("-frames")[0], " ".join(out))
