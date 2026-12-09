"""Diagnostic: plots from frame-probe dumps. usage: plots.py <runs dir> <out dir> <label prefix>..."""
import os, sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load

root, out = sys.argv[1], sys.argv[2]
prefixes = sys.argv[3:]
os.makedirs(out, exist_ok=True)
runs = []
for label in sorted(os.listdir(root)):
    if prefixes and not any(label.startswith(p) for p in prefixes): continue
    d = os.path.join(root, label)
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if "-frames.csv" in f:
            runs.append((label + "/" + f.split("-frames")[0], load(os.path.join(d, f))))

def windows(t, secs=1.0):
    t0 = t[0]; edges = np.arange(t0, t[-1], secs * 1e6)
    counts, _ = np.histogram(t, edges)
    return (edges[:-1] - t0) / 1e6, counts / secs

fig, ax = plt.subplots(figsize=(11, 5))
for name, d in runs:
    x, fps = windows(d["proc_us"])
    ax.plot(x, fps, lw=0.8, label=name)
ax.set_xlabel("seconds into sample window"); ax.set_ylabel("frames per second (1 s windows)")
ax.legend(fontsize=6, ncol=3); ax.grid(alpha=.3)
fig.savefig(os.path.join(out, "fps_timeseries.png"), dpi=110); plt.close(fig)

n = len(runs)
fig, axes = plt.subplots(n, 1, figsize=(10, 1.6 * n + 1), sharex=True, squeeze=False)
bins = np.logspace(np.log10(0.3), np.log10(15), 120)
for ax, (name, d) in zip(axes[:, 0], runs):
    iv = np.diff(d["proc_us"]) / 1000; tick = np.diff(d["sample_ticks"]) > 0
    ax.hist(iv[~tick], bins=bins, alpha=.6, label="other", log=True)
    ax.hist(iv[tick], bins=bins, alpha=.8, label="tick", log=True)
    ax.set_xscale("log"); ax.set_title(name, fontsize=7, loc="left"); ax.tick_params(labelsize=6)
axes[0, 0].legend(fontsize=6); axes[-1, 0].set_xlabel("frame interval ms (log)")
fig.tight_layout(); fig.savefig(os.path.join(out, "interval_hist.png"), dpi=110); plt.close(fig)
print("plots", len(runs), "->", out)
