"""Diagnostic: frame pacing for capped or vsync runs. usage: pacing.py <frames.csv>..."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load, pct
print("run fps p50 p95 p99 max tick_p50 tick_p95 other_p95 over_1.5x_target_per_min tickwork_p95")
for p in sys.argv[1:]:
    d = load(p); t = d["proc_us"]; iv = np.diff(t) / 1000; secs = (t[-1] - t[0]) / 1e6
    tick = np.diff(d["sample_ticks"]) > 0; target = np.median(iv)
    has = d["phys_calls"][1:] > 0
    work = np.where(has, (t[1:] - d["phys_begin_us"][1:]) / 1000, 0)[tick]
    print(p.split("/runs/")[-1].split("/")[0], f"{len(iv)/secs:.1f} {pct(iv,50):.3f} {pct(iv,95):.3f} {pct(iv,99):.3f} {iv.max():.2f} {pct(iv[tick],50):.3f} {pct(iv[tick],95):.3f} {pct(iv[~tick],95):.3f} {(iv > 1.5*target).sum()/secs*60:.1f} {pct(work,95):.3f}")
