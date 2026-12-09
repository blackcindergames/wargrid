extends Node
# Diagnostic only (ashfall-modes investigation): per-frame timestamps around the benchmark's physics, process and render.

var bench: Node
var out_dir: String = ""
var _phys_begin: int = 0
var _phys_end: int = 0
var _phys_calls: int = 0
var _pre: int = 0
var _post: int = 0
const COLS: int = 11
# Flat, COLS values per frame, so a frame costs one append and no formatting.
var _rows := PackedFloat64Array()
var _jobs := PackedStringArray()
var _windows := PackedStringArray()
var _next_window: int = 0
var _was_sampling: bool = false
var _run: int = 0
var _layout: String = ""
var _after: Node

class After extends Node:
	var probe: Node
	func _physics_process(_delta: float) -> void:
		probe.physics_end()

func _ready() -> void:
	process_physics_priority = -1000
	process_priority = -1000
	_after = After.new()
	_after.probe = self
	_after.process_physics_priority = 1000
	add_child(_after)
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _post = Time.get_ticks_usec())

func _physics_process(_delta: float) -> void:
	_phys_calls += 1
	if _phys_calls == 1: _phys_begin = Time.get_ticks_usec()

func physics_end() -> void:
	_phys_end = Time.get_ticks_usec()
	var pump: Object = bench.get("_pump")
	if pump == null: return
	if not pump.get("trace_jobs"): pump.set("trace_jobs", true)
	if not _sampling(): return
	for row: Dictionary in pump.call("last_drain").rows:
		_jobs.append("%d,%d,%d,%d,%d,%s" % [row.get("posted", 0), row.began, row.ended, row.published, _phys_end, row.tag])
	pump.call("last_drain").rows.clear()

func _sampling() -> bool:
	return int(bench.get("_sample_started")) > 0 and not bool(bench.get("_sampling_done"))

func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var sampling: bool = _sampling()
	if now >= _next_window:
		_next_window = now + 500000
		_windows.append(_window_row(now, sampling))
	if sampling:
		_layout = str(bench.call("_layout_name"))
		var view: Object = bench.get("_view")
		var vp: RID = get_viewport().get_viewport_rid()
		_rows.append_array([now, _phys_calls, _phys_begin if _phys_calls > 0 else 0, _phys_end if _phys_calls > 0 else 0,
			int(view.get("draw_usec")), _pre, _post, int(bench.get("_sample_ticks")),
			RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), Engine.get_frames_drawn()])
	elif _was_sampling: _write()
	_was_sampling = sampling
	_phys_calls = 0

# OmniWM may move or retile the window after it opens, so the drawable size is sampled, not taken from the start line.
func _window_row(now: int, sampling: bool) -> String:
	var size: Vector2i = DisplayServer.window_get_size()
	var pos: Vector2i = DisplayServer.window_get_position()
	var visible: Vector2 = get_viewport().get_visible_rect().size
	var root: Window = get_tree().root
	var screen: int = DisplayServer.window_get_current_screen()
	var area := Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen))
	var on: Rect2i = area.intersection(Rect2i(pos, size))
	return "%d,%d,%d,%d,%d,%d,%.1f,%.1f,%.2f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.3f,%d" % [now, int(sampling), size.x, size.y, pos.x, pos.y, visible.x, visible.y,
		DisplayServer.screen_get_scale(screen), screen, DisplayServer.window_get_mode(), int(root.has_focus()), root.content_scale_size.x, root.content_scale_size.y,
		area.position.x, area.position.y, area.size.x, area.size.y, float(on.get_area()) / maxf(1.0, size.x * size.y), int(DisplayServer.window_can_draw())]

func _write() -> void:
	var base: String = "%s/%s-%d" % [out_dir, _layout, _run]
	_run += 1
	var f := FileAccess.open(base + "-frames.csv", FileAccess.WRITE)
	if f == null:
		push_error("frame_probe: cannot write " + base)
		return
	f.store_line("proc_us,phys_calls,phys_begin_us,phys_end_us,draw_us,pre_draw_us,post_draw_us,sample_ticks,render_cpu_ms,render_gpu_ms,frames_drawn")
	var lines := PackedStringArray()
	for i in range(0, _rows.size(), COLS):
		lines.append("%d,%d,%d,%d,%d,%d,%d,%d,%.4f,%.4f,%d" % Array(_rows.slice(i, i + COLS)))
	f.store_string("\n".join(lines) + "\n")
	f.close()
	var j := FileAccess.open(base + "-jobs.csv", FileAccess.WRITE)
	if j != null:
		j.store_line("posted_us,began_us,ended_us,published_us,drained_us,tag")
		j.store_string("\n".join(_jobs) + "\n")
		j.close()
	var w := FileAccess.open(base + "-window.csv", FileAccess.WRITE)
	if w != null:
		w.store_line("t_us,sampling,win_w,win_h,win_x,win_y,visible_w,visible_h,screen_scale,screen,mode,focused,content_w,content_h,screen_x,screen_y,screen_w,screen_h,onscreen_fraction,can_draw")
		w.store_string("\n".join(_windows) + "\n")
		w.close()
	_windows.clear()
	print("FRAME_PROBE wrote ", base, " frames=", _rows.size() / float(COLS), " jobs=", _jobs.size())
	_rows.clear()
	_jobs.clear()
