"""Diagnostic: one line per run/layout from frame-probe dumps. usage: table.py <runs dir> [label prefix]"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from analyze import run_summary

def load_line(run_dir):
    try:
        txt = open(os.path.join(run_dir, "run.log")).read()
    except OSError:
        return ""
    m = re.search(r"LOAD_BEFORE \{ ([\d.]+)", txt)
    return m.group(1) if m else ""

root = sys.argv[1]
prefix = sys.argv[2] if len(sys.argv) > 2 else ""
cache = {}
print("label layout load fps all_p50 all_p95 all_p99 tick_p50 tick_p95 other_p50 other_p95 postt_p50 rspan_other_p50 rspan_tick_p50 rspan_post_p50 phys_p50 flush_p50 rcpu_p50 job_p50 job_p95")
for label in sorted(os.listdir(root)):
    if not label.startswith(prefix): continue
    d = os.path.join(root, label)
    if not os.path.isdir(d): continue
    js = os.path.join(d, "summary.json")
    if os.path.exists(js):
        s = json.load(open(js))
    else:
        try:
            s = run_summary(d)
        except Exception as e:
            print(label, "ERR", e); continue
        if s: json.dump(s, open(js, "w"))
    for layout, v in s.items():
        j = v.get("jobs", {})
        print(label, layout, load_line(d), f'{v["fps"]:.0f}', v["all"]["p50"], v["all"]["p95"], v["all"]["p99"], v["tick"]["p50"], v["tick"]["p95"],
              v["other"]["p50"], v["other"]["p95"], v["post_tick"]["p50"],
              v["render_span"]["other"]["p50"], v["render_span"]["tick"]["p50"], v["render_span"]["post_tick"]["p50"],
              v["phys_ms_tick"]["p50"], v["flush_ms_tick"]["p50"], v["render_cpu_ms"]["p50"],
              j.get("job_ms", {}).get("p50", "-"), j.get("job_ms", {}).get("p95", "-"))
