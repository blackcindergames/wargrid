"""Diagnostic: census of all runs plus fps-vs-phase windows and plots. usage: census.py <runs dir> <out dir>"""
import os, re, sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load, pct
VB = 16.668e3
root, out = sys.argv[1], sys.argv[2]

def window_size(run_dir, key):
    p = os.path.join(run_dir, key + "-window.csv")
    if not os.path.exists(p): return "unlogged"
    rows = [l.split(",") for l in open(p).read().split("\n")[1:] if l and l.split(",")[1] == "1"]
    sizes = sorted({f"{r[2]}x{r[3]}" for r in rows})
    return "/".join(sizes) if sizes else "unlogged"

def windows(d, w=2.5):
    t0 = d["proc_us"][0]
    pre = d["pre_draw_us"][1:]; post = d["post_draw_us"][1:]; rs = (post - pre) / 1000
    ends = post[rs > 2.0]; ticks = d["phys_begin_us"][d["phys_calls"] > 0]
    res = []
    for i in range(int((d["proc_us"][-1] - t0) / (w * 1e6))):
        a, b = t0 + i * w * 1e6, t0 + (i + 1) * w * 1e6
        e = ends[(ends >= a) & (ends < b)]; tk = ticks[(ticks >= a) & (ticks < b)]
        if len(e) < 5 or len(tk) < 5: continue
        ref = np.angle(np.exp(2j * np.pi * e / VB).mean()) / (2 * np.pi) * VB
        ph = (np.angle(np.exp(2j * np.pi * (tk - ref) / VB).mean()) / (2 * np.pi) * VB / 1000) % (VB / 1000)
        res.append((ph, ((d["proc_us"] >= a) & (d["proc_us"] < b)).sum() / w))
    return res

lines = ["run\tlayout\targs\twindow\tfps\tall_p95\ttick_p95\tother_p95\ttickwork_p95\tphase_median"]
scatter = {}
for label in sorted(os.listdir(root)):
    rd = os.path.join(root, label)
    if not os.path.isdir(rd): continue
    log = open(os.path.join(rd, "run.log"), errors="replace").read()
    args = re.search(r"ARGS (.*)", log).group(1) if "ARGS" in log else ""
    for f in sorted(os.listdir(rd)):
        if "-frames.csv" not in f: continue
        key = f.split("-frames")[0]
        d = load(os.path.join(rd, f))
        if len(d.get("proc_us", [])) < 100: continue
        iv = np.diff(d["proc_us"]) / 1000; tick = np.diff(d["sample_ticks"]) > 0
        has = d["phys_calls"][1:] > 0
        work = np.where(has, (d["proc_us"][1:] - d["phys_begin_us"][1:]) / 1000, 0)[tick]
        ws = windows(d)
        win = window_size(rd, key)
        lines.append("\t".join([label, key, args, win, f"{len(iv) / ((d['proc_us'][-1] - d['proc_us'][0]) / 1e6):.0f}", f"{pct(iv, 95):.3f}",
                                f"{pct(iv[tick], 95):.3f}" if tick.any() else "-", f"{pct(iv[~tick], 95):.3f}", f"{pct(work, 95):.3f}" if tick.any() else "-",
                                f"{np.median([p for p, _ in ws]):.1f}" if ws else "-"]))
        plain = not label.startswith("t") and not any(x in args for x in ("diag-spin", "diag-gpu", "max-fps", "diag-vsync", "nosim", "noshow", "rendering-driver", "headless")) or "noshow-spin" in args
        if plain and key.startswith("ashfall"):
            env = "OmniWM off (1280x720)" if win == "1280x720" else ("OmniWM tiled (1892x1916)" if "1892" in win else "OmniWM, size unlogged")
            scatter.setdefault(env, []).extend(ws)
os.makedirs(out, exist_ok=True)
open(os.path.join(out, "census.tsv"), "w").write("\n".join(lines) + "\n")
fig, ax = plt.subplots(figsize=(9, 5))
for env, pts in scatter.items():
    if pts: ax.scatter([p for p, _ in pts], [f for _, f in pts], s=8, alpha=.6, label=env)
ax.set_xlabel("tick start relative to the vblank-locked present stall (ms, mod 16.67)"); ax.set_ylabel("frames per second (2.5 s window)")
ax.set_title("Ashfall, worker/inline/spin arms: throughput against tick-vs-vblank phase"); ax.legend(); ax.grid(alpha=.3)
fig.savefig(os.path.join(out, "fps_vs_phase.png"), dpi=110); plt.close(fig)
print("\n".join(lines))
