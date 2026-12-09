extends Node

const BenchLoads = preload("res://scripts/debug/bench_loads.gd")
const OfflineDriver = preload("res://scripts/match/offline_driver.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const ScreenScene = preload("res://scenes/match_bench_screen.tscn")
const TimingStats = preload("res://scripts/debug/timing_stats.gd")
const BenchFaults = preload("res://scripts/debug/bench_faults.gd")
const GraphicsSettings = preload("res://scripts/presentation/graphics_settings.gd")
const AudioSettings = preload("res://scripts/presentation/audio_settings.gd")
const AUTO_PROFILE: String = "user://match_bench_auto.cfg"
const KEYS: Dictionary = {"driver": "driver", "load": "load", "deadline-s": "deadline", "deadline": "deadline", "quality": "quality", "physics_cap": "physics_cap", "physics-cap": "physics_cap", "smooth": "smooth", "online_cadence": "online_cadence", "online-cadence": "online_cadence", "holds": "holds", "fault": "fault", "trace": "trace", "sound": "sound"}
const FAST_FORWARD_TICKS_PER_FRAME: int = 30
const IDLE_FRAMES: int = 91
const DIGEST_EVERY: int = 300
const ONLINE_DIGEST_EVERY: int = 30
const ARMS: Array[String] = ["inline", "worker"]
const FAULT_AT_MSEC: int = 2000
const FAULT_LIMIT_MSEC: int = 30000

# Test seams: params and the feature check, instead of the command line and OS.
var test_pairs := PackedStringArray()
var has_feature: Callable = OS.has_feature
var _terminal: bool = false
var _quality: String = "high"
var _smooth: bool = true
var _cadence: bool = false
var _holds := Vector2i.ZERO
var _trace: String = "off"
var _sound_off: bool = false
var _lines: PackedStringArray = []
var _screen: Node

func _ready() -> void:
	var params: Dictionary = _params()
	var arms: PackedStringArray = str(params.driver).split(",")
	var loads: PackedStringArray = str(params.load).split(",")
	var build: String = _build()
	_emit("WORKER BENCH engine=%s os=%s export=%s load=%s arms=%s build=%s window=%d+%d path=simpump" % [Engine.get_version_info().string, OS.get_name(), "threads" if OS.has_feature("threads") else "nothreads", ",".join(loads), ",".join(arms), build, BenchLoads.WARMUP, BenchLoads.WINDOW])
	for load_name: String in loads:
		if not BenchLoads.LOADS.has(load_name): return _finish("WORKER BENCH FAILED unknown load " + load_name, 1)
	for arm: String in arms:
		if not ARMS.has(arm): return _finish("WORKER BENCH FAILED driver must be inline or worker, not " + arm, 1)
		if arm == "worker" and not OS.has_feature("threads"): return _finish("WORKER BENCH FAILED the worker arm needs a build with threads", 1)
	for switch: String in ["smooth", "online_cadence", "sound"]:
		if not ["on", "off"].has(str(params[switch])): return _finish("WORKER BENCH FAILED %s must be on or off, not %s" % [switch, params[switch]], 1)
	if not ["off", "pace"].has(str(params.trace)): return _finish("WORKER BENCH FAILED trace must be off or pace, not " + str(params.trace), 1)
	if not str(params.fault).is_empty():
		await _probe(str(params.fault), arms, loads, float(params.deadline))
		return
	_quality = str(params.quality)
	if not ["high", "low", "auto"].has(_quality): return _finish("WORKER BENCH FAILED quality must be high, low or auto, not " + _quality, 1)
	# A bench-only settings file, so auto starts from a fresh profile and never touches a player's settings.
	if _quality == "auto": AudioSettings.path = AUTO_PROFILE
	var cap: String = str(params.physics_cap)
	if not cap.is_empty():
		if not cap.is_valid_int() or int(cap) < 1: return _finish("WORKER BENCH FAILED physics_cap must be a whole number of at least 1, not " + cap, 1)
		Engine.max_physics_steps_per_frame = int(cap)
	var hold: PackedStringArray = str(params.holds).split(",")
	if str(params.holds) != "off":
		if hold.size() != 2 or not hold[0].is_valid_int() or not hold[1].is_valid_int() or int(hold[0]) < 1 or int(hold[1]) < 1: return _finish("WORKER BENCH FAILED holds must be off or <count>,<ms>, not " + str(params.holds), 1)
		_holds = Vector2i(int(hold[0]), int(hold[1]))
	_smooth = params.smooth == "on"
	_cadence = params.online_cadence == "on"
	_trace = str(params.trace)
	_sound_off = params.sound == "off"
	# Headless has no vsync; the cap keeps the frame loop from spinning, so the line's frames_per_s is the observed cadence.
	if DisplayServer.get_name() == "headless": Engine.max_fps = 60
	_emit("WORKER BENCH CONFIG quality=%s smooth=%s online_cadence=%s holds=%s max_fps=%d max_physics_steps_per_frame=%d%s%s" % [_quality, params.smooth, params.online_cadence, params.holds, Engine.max_fps, Engine.max_physics_steps_per_frame, "" if not cap.is_empty() else " (untouched)", _probe_note()])
	_start_deadline(float(params.deadline))
	var idle_ms: float = await _idle_frame_ms()
	if _terminal: return
	var run: int = 0
	for load_name: String in loads:
		for arm: String in arms:
			run += 1
			var failure: String = await _run(load_name, arm, run, build, idle_ms)
			if _terminal: return
			if not failure.is_empty(): return _finish("WORKER BENCH FAILED " + failure, 1)
	_finish("WORKER BENCH DONE", 0)

func _run(load_name: String, arm: String, run: int, build: String, idle_ms: float) -> String:
	var pick: Dictionary = {"quality": GraphicsSettings.LOW if _quality == "low" else GraphicsSettings.HIGH, "p95_ms": null}
	if _quality == "auto":
		pick = await _auto_pick(load_name, arm)
		if _terminal: return ""
		if pick.has("failed"): return str(pick.failed)
	var live: RefCounted = await _started_sim(load_name)
	if _terminal: return ""
	var start: int = BenchLoads.start_tick(load_name)
	var driver := OfflineDriver.new(1)
	driver.bots = BenchLoads.bots(load_name)
	driver.digest_every = ONLINE_DIGEST_EVERY if _cadence else DIGEST_EVERY
	var screen: Node = ScreenScene.instantiate()
	screen.driver = driver
	screen.bench_sim = live
	live = null
	screen.arm = arm
	screen.load_name = load_name
	screen.run_index = run
	screen.build_id = build
	screen.start_tick = start
	screen.smooth = _smooth
	screen.quality_param = _quality
	screen.quality = pick.quality
	screen.auto_pick_p95 = pick.p95_ms
	screen.online_cadence = _cadence
	screen.holds = _holds
	screen.trace = _trace
	screen.sound_off = _sound_off
	SimPump.force_mode_for_test(arm)
	add_child(screen)
	SimPump.force_mode_for_test("")
	_screen = screen
	if driver.sim_mode() != arm: return "the pump runs %s, not %s" % [driver.sim_mode(), arm]
	_emit("QUALITY run=%d param=%s used=%s smooth_setting=%s interpolating=%s auto_pick_p95_ms=%s max_physics_steps_per_frame=%d" % [run, _quality, "high" if pick.quality == GraphicsSettings.HIGH else "low", screen._view._smooth, screen._view._interpolating(), pick.p95_ms, Engine.max_physics_steps_per_frame])
	var result: Dictionary = await screen.finished
	_report(screen.digests, result, run, idle_ms)
	screen.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return str(result.failed)

func _start_deadline(seconds: float) -> void:
	get_tree().create_timer(seconds).timeout.connect(func() -> void: _finish("WORKER BENCH TIMEOUT", 3))

func _started_sim(load_name: String) -> RefCounted:
	var live: RefCounted = BenchLoads.create(load_name)
	var start: int = BenchLoads.start_tick(load_name)
	while live.tick() < start:
		BenchLoads.advance(load_name, live)
		if live.tick() % FAST_FORWARD_TICKS_PER_FRAME == 0:
			await get_tree().process_frame
			if _terminal: return null
	return live

# One fault on a worker run, injected FAULT_AT_MSEC in; the probe line is the result, so no WORKER RUN or DIGEST lines follow.
func _probe(cause: String, arms: PackedStringArray, loads: PackedStringArray, deadline: float) -> void:
	if not (has_feature.call("wargrid_match_bench") or has_feature.call("editor")): return _finish("WORKER BENCH FAILED fault probes need the bench build", 1)
	if not BenchFaults.CAUSES.has(cause): return _finish("WORKER BENCH FAILED unknown fault " + cause, 1)
	if arms != PackedStringArray(["worker"]) or loads.size() != 1: return _finish("WORKER BENCH FAILED a fault probe needs driver=worker and one load", 1)
	_start_deadline(deadline)
	var live: RefCounted = await _started_sim(loads[0])
	if _terminal: return
	var driver := OfflineDriver.new(1)
	driver.bots = BenchLoads.bots(loads[0])
	SimPump.force_mode_for_test("worker")
	driver.adopt(live)
	var began: int = Time.get_ticks_msec()
	var injected: int = -1
	var swapped: bool = false
	while Time.get_ticks_msec() - began < FAULT_LIMIT_MSEC:
		await get_tree().physics_frame
		if _terminal: return _end_probe(driver)
		if injected < 0 and Time.get_ticks_msec() - began >= FAULT_AT_MSEC:
			if not swapped:
				BenchFaults.swap(driver, cause)
				SimPump.force_mode_for_test("")
				swapped = true
			if driver.pump.mode() != "worker": break
			# The worker start handshake takes frames; arm only once the worker owns the simulation.
			if driver.pump._worker_owns():
				BenchFaults.arm(driver, cause)
				# After arming: the pump swap's stop and start and the handshake are not detection time.
				injected = Time.get_ticks_msec()
		if not (swapped and injected < 0): driver.step() # drain() alone polls the swapped pump's start, or a dead thread is joined before it is armed
		driver.drain()
		if injected >= 0 and BenchFaults.settled(cause, driver.failure(), Time.get_ticks_msec() - injected): break
	var ms: int = Time.get_ticks_msec() - injected if injected >= 0 else 0
	_end_probe(driver)
	var passed: bool = injected >= 0 and BenchFaults.passes(cause, driver.pump)
	_emit("FAULT PROBE %s %d %s" % [cause, ms, "pass" if passed else "fail"])
	_finish("WORKER BENCH DONE", 0)

# So no worker outlives the probe, whether it ended or the deadline fired.
func _end_probe(driver: OfflineDriver) -> void:
	BenchFaults.release(driver.pump)
	SimPump.force_mode_for_test("")

# The game's own pick on a fresh profile at the load's first tick (a fresh player's match start), before the fast-forward.
func _auto_pick(load_name: String, arm: String) -> Dictionary:
	if AudioSettings.path != AUTO_PROFILE: return {"failed": "auto pick would delete a real settings file: " + AudioSettings.path}
	DirAccess.remove_absolute(AudioSettings.path)
	if GraphicsSettings.load_quality() != -1: return {"failed": "auto profile not fresh: " + AudioSettings.path}
	var driver := OfflineDriver.new(1)
	driver.bots = BenchLoads.bots(load_name)
	var screen: Node = ScreenScene.instantiate()
	screen.driver = driver
	screen.bench_sim = BenchLoads.create(load_name)
	screen.load_name = load_name
	screen.pick_only = true
	SimPump.force_mode_for_test(arm)
	add_child(screen)
	SimPump.force_mode_for_test("")
	_screen = screen
	var pick: Dictionary = await screen.finished
	screen.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if _terminal: return pick
	_emit("AUTO PICK load=%s quality=%s p95_ms=%.3f threshold_ms=%.1f decided_at_tick=%d started_by_game=%s stored=%d headless=%s" % [load_name, "high" if pick.quality == GraphicsSettings.HIGH else "low", pick.p95_ms, GraphicsSettings.AUTO_LOW_P95_MS, pick.tick, pick.started_by_game, GraphicsSettings.load_quality(), DisplayServer.get_name() == "headless"])
	if GraphicsSettings.load_quality() != pick.quality: return {"failed": "auto pick did not store its choice"}
	return pick

func _report(digests: PackedStringArray, result: Dictionary, run: int, idle_ms: float) -> void:
	_emit("RUN %d arm=%s" % [run, result.arm])
	var first: int = result.start_tick - result.start_tick % DIGEST_EVERY
	for entry: String in digests:
		var tick: int = int(entry.split(" ")[0])
		if tick >= first and tick <= result.end_tick: _emit("DIGEST tick=%s %s" % Array(entry.split(" ")))
	var row: Dictionary = result.duplicate()
	row.erase("trace_lines")
	_emit("WORKER RUN " + JSON.stringify(row.merged({"smooth_param": "on" if _smooth else "off", "refresh_hz": DisplayServer.screen_get_refresh_rate(), "idle_frame_ms": idle_ms})))
	for line: String in result.get("trace_lines", PackedStringArray()): _emit(line)

# Named in the config line only when a diagnostic key is set, so a verdict page's line stays as it was.
func _probe_note() -> String:
	if _trace == "off" and not _sound_off: return ""
	return ("" if _trace == "off" else " trace=" + _trace) + (" sound=off" if _sound_off else "") + " audio=" + _audio_state()

# A suspended context makes sound on and off look alike, so the page names it.
func _audio_state() -> String:
	var state: String = AudioServer.get_driver_name()
	if not OS.has_feature("web"): return state
	return state + "/" + str(JavaScriptBridge.eval("(() => { try { return GodotAudio.ctx.state; } catch (e) { return 'no-context'; } })()"))

# Median frame interval with nothing loaded.
func _idle_frame_ms() -> float:
	var intervals := PackedFloat64Array()
	var last: int = Time.get_ticks_usec()
	for i: int in IDLE_FRAMES:
		await get_tree().process_frame
		if _terminal: return 0.0
		var now: int = Time.get_ticks_usec()
		if i > 0: intervals.append((now - last) / 1000.0)
		last = now
	return TimingStats.summary(intervals).p50

func _params() -> Dictionary:
	if not test_pairs.is_empty(): return parse_pairs(test_pairs)
	if OS.has_feature("web"): return parse_pairs(str(JavaScriptBridge.eval("location.search")).trim_prefix("?").split("&"))
	var args := PackedStringArray()
	for arg: String in OS.get_cmdline_user_args(): args.append(arg.trim_prefix("--"))
	return parse_pairs(args)

static func parse_pairs(pairs: PackedStringArray) -> Dictionary:
	var params: Dictionary = {"driver": "worker" if OS.has_feature("threads") else "inline", "load": "team", "deadline": 3000, "quality": "high", "physics_cap": "", "smooth": "on", "online_cadence": "off", "holds": "off", "fault": "", "trace": "off", "sound": "on"}
	for pair: String in pairs:
		var parts: PackedStringArray = pair.split("=", true, 1)
		if parts.size() < 2: continue
		var key: String = KEYS.get(parts[0], "")
		if not key.is_empty(): params[key] = parts[1]
	return params

func _build() -> String:
	return FileAccess.get_file_as_string("res://build_commit.txt").strip_edges() if FileAccess.file_exists("res://build_commit.txt") else "none"

func _emit(line: String) -> void:
	print(line)
	_lines.append(line)

func _finish(line: String, code: int) -> void:
	if _terminal: return
	_terminal = true
	_emit(line)
	if not OS.has_feature("web"): return SimPump.finish_quit(get_tree(), code)
	_post_result()
	if is_instance_valid(_screen): _screen.queue_free()

# The page stays open: quitting would race the POST. The screen is freed after it so a stuck worker stops burning the Deck.
func _post_result() -> void:
	var http := HTTPRequest.new()
	add_child(http)
	var body: String = "\n".join(_lines) + "\ncross_origin_isolated=" + str(JavaScriptBridge.eval("crossOriginIsolated")) + "\nUA " + str(JavaScriptBridge.eval("navigator.userAgent")) + "\n"
	http.request(str(JavaScriptBridge.eval("location.origin")) + "/result", ["Content-Type: text/plain"], HTTPClient.METHOD_POST, body)
