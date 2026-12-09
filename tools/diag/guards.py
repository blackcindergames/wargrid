"""Diagnostic: candidate guard metrics per run. usage: guards.py <run dir>..."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import load, pct
cols = "run fps all_p50 all_p95 all_p99 all_p999 tick_p95 other_p95 tickwork_p95 tickwork_max cpuframe_p99 cpuframe_p999 rcpu_p95 job_p95 job_max dispatch_p95 deadline_miss ticks_per_s"
print(cols)
for r in sys.argv[1:]:
    f = [x for x in os.listdir(r) if "-frames.csv" in x]
    if not f: continue
    d = load(os.path.join(r, f[0]))
    t = d["proc_us"]; iv = np.diff(t) / 1000; secs = (t[-1] - t[0]) / 1e6
    tick = np.diff(d["sample_ticks"]) > 0
    rs = (d["post_draw_us"] - d["pre_draw_us"])[1:] / 1000
    has = d["phys_calls"][1:] > 0
    # Main-thread work in a tick frame: physics callbacks plus the deferred draw flush, up to _process.
    work = np.where(has, (t[1:] - d["phys_begin_us"][1:]) / 1000, 0)[tick]
    cpu = iv - rs + d["render_cpu_ms"][1:]
    jp = os.path.join(r, f[0].replace("frames", "jobs"))
    j = load(jp) if os.path.getsize(jp) > 60 else {}
    if j:
        job = (j["ended_us"] - j["began_us"]) / 1000; disp = (j["published_us"] - j["posted_us"]) / 1000
        miss = int((disp > 1000 / 30).sum())
    else:
        job = disp = np.array([np.nan]); miss = -1
    vals = [len(iv) / secs, pct(iv, 50), pct(iv, 95), pct(iv, 99), pct(iv, 99.9), pct(iv[tick], 95), pct(iv[~tick], 95),
            pct(work, 95), work.max(), pct(cpu, 99), pct(cpu, 99.9), pct(d["render_cpu_ms"], 95), pct(job, 95), np.nanmax(job), pct(disp, 95), miss,
            (d["sample_ticks"][-1] - d["sample_ticks"][0]) / secs]
    print(os.path.basename(r), " ".join(f"{v:.3f}" if isinstance(v, float) else str(v) for v in vals))
