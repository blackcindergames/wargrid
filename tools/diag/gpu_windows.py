"""Diagnostic: per-second GPU activity from a Metal System Trace export. usage: gpu_windows.py <metal-gpu-intervals.tsv>"""
import csv, sys, collections
rows = list(csv.DictReader(open(sys.argv[1]), delimiter="\t"))
w = collections.defaultdict(lambda: collections.Counter())
for r in rows:
    s = int(r["start"]); d = int(r["duration"]); sec = s // 1_000_000_000
    who = "godot" if "godot" in r["process"] else ("other" if r["process"] == "" else r["process"][:12])
    w[sec][who + "_" + r["channel-name"][:4] + "_ms"] += d / 1e6
    if who == "godot" and r["channel-name"].startswith("Frag"): w[sec]["godot_frag_n"] += 1
keys = sorted({k for c in w.values() for k in c})
print("sec " + " ".join(keys))
for sec in sorted(w):
    print(sec, " ".join(f"{w[sec][k]:.0f}" for k in keys))
