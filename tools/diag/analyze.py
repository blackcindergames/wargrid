"""Diagnostic (ashfall-modes investigation): summarise frame-probe dumps. usage: analyze.py <run dir>..."""
import csv, gzip, json, os, sys
import numpy as np

def load(path):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt") as f:
        rows = list(csv.DictReader(f))
    return {k: np.array([float(r[k]) for r in rows]) for k in rows[0] if k != "tag"} if rows else {}

def pct(a, q):
    return float(np.percentile(a, q, method="inverted_cdf")) if len(a) else float("nan")

def frames_summary(d):
    t = d["proc_us"]
    iv = np.diff(t) / 1000.0
    ticks = np.diff(d["sample_ticks"])
    tick = ticks > 0
    after = np.concatenate([[False], tick[:-1]])
    other = ~tick
    phys = (d["phys_end_us"] - d["phys_begin_us"])[1:] / 1000.0
    # pre/post in row i belong to the render that ran after row i-1's _process.
    render = (d["post_draw_us"] - d["pre_draw_us"])[1:] / 1000.0
    proc_to_pre = (d["pre_draw_us"][1:] - t[:-1]) / 1000.0
    start_next = np.where(d["phys_calls"][1:] > 0, d["phys_begin_us"][1:], t[1:])
    post_to_next = (start_next - d["post_draw_us"][1:]) / 1000.0
    flush = np.where(d["phys_calls"][1:] > 0, (t[1:] - d["phys_end_us"][1:]) / 1000.0, 0.0)
    s = {
        "frames": int(len(iv)), "seconds": float((t[-1] - t[0]) / 1e6), "fps": float(len(iv) / ((t[-1] - t[0]) / 1e6)),
        "tick_frames": int(tick.sum()), "ticks": int(d["sample_ticks"][-1] - d["sample_ticks"][0]),
        "multi_tick_frames": int((ticks > 1).sum()),
    }
    for name, sel in (("all", np.ones_like(tick)), ("tick", tick), ("other", other), ("post_tick", after & other)):
        a = iv[sel]
        s[name] = {"n": int(len(a)), "mean": float(a.mean()) if len(a) else 0, "p50": pct(a, 50), "p95": pct(a, 95), "p99": pct(a, 99), "p999": pct(a, 99.9), "max": float(a.max()) if len(a) else 0}
    for name, a in (("render_span", render), ("proc_to_pre", proc_to_pre), ("post_to_next", post_to_next)):
        s[name] = {}
        for cls, sel in (("tick", tick), ("other", other), ("post_tick", after & other)):
            s[name][cls] = {"p50": pct(a[sel], 50), "p95": pct(a[sel], 95), "mean": float(a[sel].mean()) if sel.any() else 0}
    s["phys_ms_tick"] = {"p50": pct(phys[tick], 50), "p95": pct(phys[tick], 95)}
    s["flush_ms_tick"] = {"p50": pct(flush[tick], 50), "p95": pct(flush[tick], 95)}
    s["draw_ms_tick"] = {"p50": pct(d["draw_us"][1:][tick] / 1000, 50), "p95": pct(d["draw_us"][1:][tick] / 1000, 95)}
    s["render_cpu_ms"] = {"p50": pct(d["render_cpu_ms"], 50), "p95": pct(d["render_cpu_ms"], 95)}
    s["render_gpu_ms"] = {"p50": pct(d["render_gpu_ms"], 50), "p95": pct(d["render_gpu_ms"], 95)}
    return s

def jobs_summary(path):
    if not os.path.exists(path) and os.path.exists(path + ".gz"): path += ".gz"
    if not os.path.exists(path) or os.path.getsize(path) < 60: return {}
    d = load(path)
    if not d: return {}
    out = {}
    for name, a in (("wake_ms", d["began_us"] - d["posted_us"]), ("job_ms", d["ended_us"] - d["began_us"]),
                    ("publish_ms", d["published_us"] - d["ended_us"]), ("post_to_publish_ms", d["published_us"] - d["posted_us"]),
                    ("post_to_drain_ms", d["drained_us"] - d["posted_us"])):
        a = a / 1000.0
        out[name] = {"p50": pct(a, 50), "p95": pct(a, 95), "max": float(a.max())}
    return out

def run_summary(run_dir):
    res = {}
    for f in sorted(os.listdir(run_dir)):
        if f.endswith("-frames.csv") or f.endswith("-frames.csv.gz"):
            key = f.split("-frames")[0]
            s = frames_summary(load(os.path.join(run_dir, f)))
            s["jobs"] = jobs_summary(os.path.join(run_dir, key + "-jobs.csv"))
            res[key] = s
    return res

if __name__ == "__main__":
    for r in sys.argv[1:]:
        print(r, json.dumps(run_summary(r), indent=1))
