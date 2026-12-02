extends RefCounted

const TimingStats = preload("res://scripts/debug/timing_stats.gd")
const COLUMNS: Array[String] = ["idx", "t_ms", "interval_ms", "cpu_ms", "script_ms", "render_ms", "steps", "posted", "shown", "notes", "refusals", "depth", "shots", "deaths", "sounds", "mem_mb", "job_ms"]
const BEFORE: int = 20
const AFTER: int = 10
const AROUND: int = 3
const MAX_LONG_GROUPS: int = 60
const CPU_GAP_MS: float = 16.5

var rows: Array[Array] = []
var refresh_from := PackedInt64Array()
var refresh_to := PackedInt64Array()
# Window sums.
var step_usec: int = 0
var draw_usec: int = 0
var script_sum: float = 0.0
# This frame's scratch, read and reset by the row.
var script_ms: float = 0.0
var render_ms: float = 0.0
var cpu_ms: float = 0.0
var steps_now: int = 0
var sounds_now: int = 0
# Running totals at the last row, so a row holds the frame's own share.
var refusals_seen: int = 0
var shots_seen: int = 0
var deaths_seen: int = 0

func clear() -> void:
	rows.clear()
	refresh_from.clear()
	refresh_to.clear()
	step_usec = 0
	draw_usec = 0
	script_sum = 0.0
	script_ms = 0.0
	render_ms = 0.0
	cpu_ms = 0.0
	steps_now = 0
	sounds_now = 0
	refusals_seen = 0
	shots_seen = 0
	deaths_seen = 0

func take_frame(script: float, render: float, cpu: float) -> void:
	script_ms = script
	render_ms = render
	cpu_ms = cpu
	script_sum += script

func next_frame(refusals: int, shots: int, deaths: int) -> void:
	script_ms = 0.0
	render_ms = 0.0
	cpu_ms = 0.0
	steps_now = 0
	sounds_now = 0
	refusals_seen = refusals
	shots_seen = shots
	deaths_seen = deaths

# The slowest stretch of at least span usec: its first and last sample index and its ticks per second.
static func pace_window(usec: PackedInt64Array, ticks: PackedInt64Array, span: int) -> Dictionary:
	var best: Dictionary = {"i": -1, "j": -1, "tps": 0.0}
	var lowest: float = INF
	var j: int = 0
	for i: int in usec.size():
		while j < usec.size() and usec[j] - usec[i] < span: j += 1
		if j == usec.size(): break
		var tps: float = (ticks[j] - ticks[i]) * 1000000.0 / (usec[j] - usec[i])
		if tps < lowest:
			lowest = tps
			best = {"i": i, "j": j, "tps": tps}
	return best

# Frames j-BEFORE..j+AFTER around the worst window's end, and AROUND frames either side of each long frame, ascending.
static func frames_to_show(count: int, worst_end: int, long_at: PackedInt32Array) -> PackedInt32Array:
	var keep: Dictionary = {}
	if worst_end >= 0:
		for k: int in range(maxi(0, worst_end - BEFORE), mini(count, worst_end + AFTER + 1)): keep[k] = true
	for n: int in mini(long_at.size(), MAX_LONG_GROUPS):
		for k: int in range(maxi(0, long_at[n] - AROUND), mini(count, long_at[n] + AROUND + 1)): keep[k] = true
	var shown := PackedInt32Array()
	for k: int in keep: shown.append(k)
	shown.sort()
	return shown

# Jobs in start order, refreshes in start order and not overlapping each other (one main thread); a job overlaps a refresh when their open intervals meet.
static func overlap_split(jobs: Array[Dictionary], from: PackedInt64Array, to: PackedInt64Array) -> Dictionary:
	var hit := PackedFloat64Array()
	var apart := PackedFloat64Array()
	var r: int = 0
	for job: Dictionary in jobs:
		while r < to.size() and to[r] <= job.began: r += 1
		var overlapped: bool = r < from.size() and from[r] < job.ended
		(hit if overlapped else apart).append((job.ended - job.began) / 1000.0)
	var total: int = hit.size() + apart.size()
	return {"jobs": total, "overlap_share": float(hit.size()) / total if total > 0 else 0.0, "refreshes": from.size(), "overlapped": TimingStats.summary(hit), "clear": TimingStats.summary(apart)}

# Post, begin and drain gaps of the rows that carry a post stamp.
static func stamp_gaps(jobs: Array[Dictionary]) -> Dictionary:
	var to_begin := PackedFloat64Array()
	var to_drain := PackedFloat64Array()
	for job: Dictionary in jobs:
		if job.posted <= 0: continue
		to_begin.append((job.began - job.posted) / 1000.0)
		to_drain.append((job.drained - job.posted) / 1000.0)
	return {"post_to_begin_ms": TimingStats.summary(to_begin), "post_to_drain_ms": TimingStats.summary(to_drain)}

static func count_at_least(samples: PackedFloat64Array, limit: float) -> int:
	var count: int = 0
	for sample: float in samples:
		if sample >= limit: count += 1
	return count

# How many samples sit at or above TimingStats' p95.
static func p95_count(n: int) -> int:
	return n - ceili(0.95 * n) + 1 if n > 0 else 0

static func round_ms(value: float) -> float:
	return snappedf(value, 0.01)
