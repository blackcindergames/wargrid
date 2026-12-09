"""Diagnostic: spacing and phase of long render spans. usage: longframes.py <frames.csv> [threshold ms]"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load
d = load(sys.argv[1]); thr = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
t = d["proc_us"]; rs = (d["post_draw_us"] - d["pre_draw_us"])[1:] / 1000; pre = d["pre_draw_us"][1:]
tick = np.diff(d["sample_ticks"]) > 0
longi = np.where(rs > thr)[0]
print("frames", len(rs), "long", len(longi), f"share {len(longi)/len(rs):.3f}")
gaps = np.diff(pre[longi]) / 1000
h, e = np.histogram(gaps, bins=[0, 2, 5, 8, 12, 15, 16, 16.5, 17, 17.5, 18, 25, 33, 34, 50, 1000])
print("gap between long renders (ms):", list(zip(e[:-1].tolist(), h.tolist())))
# Phase of each render relative to the last physics begin.
pb = d["phys_begin_us"]; last = np.maximum.accumulate(np.where(d["phys_calls"] > 0, pb, 0))[:-1]
phase = (pre - last) / 1000
for lo, hi in [(0, 1), (1, 3), (3, 8), (8, 16), (16, 25), (25, 34)]:
    sel = (phase >= lo) & (phase < hi)
    print(f"phase {lo}-{hi} ms after tick: renders {sel.sum()} long share {(rs[sel] > thr).mean():.3f} p50 {np.median(rs[sel]):.3f}")
# Render span just before a tick frame (row with tick) vs others.
print("render before tick frame: p50", np.median(rs[tick]), "long share", (rs[tick] > thr).mean())
