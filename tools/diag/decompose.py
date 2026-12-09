"""Diagnostic: where each second goes, per run. usage: decompose.py <frames.csv>... (threshold 2 ms for a long render)"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load
print("run fps long_per_s long_mean_ms short_rspan_mean_ms rspan_ms_per_s phys_ms_per_s flush_ms_per_s rest_ms_per_s tick_after_long_share long_phase_ms")
for p in sys.argv[1:]:
    d = load(p)
    t = d["proc_us"]; secs = (t[-1] - t[0]) / 1e6
    rs = (d["post_draw_us"] - d["pre_draw_us"])[1:] / 1000
    has = d["phys_calls"][1:] > 0
    phys = np.where(has, (d["phys_end_us"] - d["phys_begin_us"])[1:] / 1000, 0)
    flush = np.where(has, (t[1:] - d["phys_end_us"][1:]) / 1000, 0)
    iv = np.diff(t) / 1000
    rest = iv - rs - phys - flush
    lg = rs > 2.0
    tick = np.diff(d["sample_ticks"]) > 0
    # Phase of long renders within the 33.3 ms tick period, measured from the last physics begin.
    pb = np.where(d["phys_calls"] > 0, d["phys_begin_us"], 0); last = np.maximum.accumulate(pb)[:-1]
    ph = ((d["pre_draw_us"][1:] - last) / 1000)[lg]
    hist, _ = np.histogram(ph, bins=np.arange(0, 35, 2.5))
    peak = np.argsort(hist)[-2:] * 2.5
    name = p.split("/runs/")[-1]
    print(name, f"{len(iv)/secs:.0f} {lg.sum()/secs:.1f} {rs[lg].mean():.2f} {rs[~lg].mean():.3f} {rs.sum()/secs:.0f} {phys.sum()/secs:.0f} {flush.sum()/secs:.1f} {rest.sum()/secs:.1f} {lg[tick].mean():.2f} {sorted(peak.tolist())}")
