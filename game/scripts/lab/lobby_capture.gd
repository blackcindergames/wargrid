extends SceneTree

const Launcher = preload("res://scenes/launcher.tscn")
const LauncherScript = preload("res://scripts/launcher.gd")
const LauncherSettings = preload("res://scripts/launcher_settings.gd")
const AudioSettings = preload("res://scripts/presentation/audio_settings.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const OnlineDriver = preload("res://scripts/match/online_driver.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const Wire = preload("res://scripts/net/wire.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const LauncherTests = preload("res://tests/test_launcher.gd")
const OnlineTests = preload("res://tests/test_online_scene.gd")
const PlaytestSettings = preload("res://scripts/playtest/playtest_settings.gd")

const SETTLE_FRAMES: int = 3
const FRAME_CAP: int = 6000
# As p9-lobby.html draws them: Bot 1 China, Bot 2 Random, Bot 3 FRC; P2 picks China, P3 FRC, a guest's own dropdown China.
const BOTS: Array = ["china", LauncherSettings.RANDOM, "frc"]
const PICKS: Dictionary = {"map": "ashfall", "faction": "usa", "bots": BOTS}
const FRIEND_PICKS: Dictionary = {2: "china", 3: "frc"}
const GUEST_OWN: String = "china"
# Bot 2's Random already rolled by the host, as `_bot_rows` sends it.
const GUEST_BOTS: Array = [{"player": 4, "faction": "china"}, {"player": 5, "faction": "usa", "random": true}, {"player": 6, "faction": "frc"}]
# The mock-up's clock: "room closes in 2:41".
const CLOCK_LEFT_MSEC: int = 161_000
const CLOCK: String = "room closes in 2:41"
const ROWS: String = "Pages/Play/Body/Players"
const WORLD_TICK: int = 150

# A script error inside an awaited setup does not stop the run, so errors are collected and fail the shot.
class Errors extends Logger:
	var lines := PackedStringArray()
	var _lock := Mutex.new()
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING: return
		_lock.lock()
		lines.append("%s %s (%s:%d %s)" % [code, rationale, file, line, function])
		_lock.unlock()

var _errors := Errors.new()
var _tests := LauncherTests.new()
var _online := OnlineTests.new()
var _port: SubViewport
var _launcher: Node
var _clock: LauncherTests.FakeClock
var _run_settings: String = ""
var _frames: int = 0
var _failed: bool = false
var _problems: PackedStringArray = []

func shots() -> Array[Dictionary]:
	return [
		_shot("one", _host_room.bind(1, [], [], false), ["P1 · You", "P2 · Open", "Bot 3", "+ Add a second friend"], [CLOCK]),
		_shot("one-nohelper", _host_room.bind(1, [], [], false), ["P1 · You", "P2 · Open", "Bot 3", "+ Add a second friend"], [CLOCK, "This build"], false),
		_shot("two", _host_room.bind(2, [], [], false), ["P2 · Open", "P3 · Open", "Start match unlocks when P2 and P3 join"], [CLOCK]),
		_shot("wait", _host_room.bind(2, [2], [], false), ["P2 · Friend", "P3 · Open", "Start match unlocks when P3 joins"], [CLOCK]),
		_shot("waiting", _host_room.bind(2, [2], [], true), ["P2 · Friend", "P3 · Open", CLOCK], []),
		_shot("hover", _hover, ["P3 · Open", CLOCK], []),
		_shot("left", _host_room.bind(2, [2, 3], [2], true), ["P2 · Open", "P3 · Friend", CLOCK], []),
		_shot("after", _after.bind(3, [2], []), ["P2 · Friend", "Bot 4"], ["P3 · Open"]),
		_shot("after-p2", _after.bind(2, [2, 3], [2]), ["P3 · Friend", "Bot 4"], ["P2 · Open"]),
		_shot("host", _host_room.bind(2, [2, 3], [], false), ["P2 · Friend", "P3 · Friend", "Bot 3", "Free Resistance Coalition", LauncherScript.READY], [CLOCK]),
		_shot("host-nohelper", _host_room.bind(2, [2, 3], [], false), ["P2 · Friend", "P3 · Friend", "Bot 3", LauncherScript.READY], [CLOCK, "This build"], false),
		_shot("guest", _guest.bind(3, [1, 2, 3], false), ["P1 · Host", "P2 · Friend", "P3 · You", "China", LauncherScript.WAITING_FOR_HOST], [CLOCK]),
		_shot("gwait", _guest.bind(2, [1, 2], true), ["P1 · Host", "P2 · You", "P3 · Open", "Waiting for P3 to join", CLOCK], []),
		_shot("guest-after", _guest_after, ["P1 · Host", "P2 · You", "Bot 4", LauncherScript.BOT_MADE % "P3"], ["P3 · Open"]),
		_shot("skirmish", _skirmish, ["Bot 3"], []),
		_shot("match-start", _match_start, [OnlineTests.TRIO_START_LINE], []),
		_shot("match-stall", _match_stall, [OnlineTests.TRIO_STALL_LINE], []),
		_shot("result-rematch", _rematch, ["P1 pressed Play again · waiting for you and P3"], []),
		_shot("match-left", _match_left, ["P2 USA left the match"], []),
		_shot("result-left", _result_left, ["P3 left · Play again needs every player"], []),
		_shot("match-world", _world, [], []),
	]

static func _shot(stem: String, setup: Callable, expect: Array, absent: Array, helper: bool = true) -> Dictionary:
	return {stem = stem, setup = setup, expect = expect, absent = absent, helper = helper}

# The test helpers report through `runner.check`; a false one means the state was not reached.
func check(condition: bool, message: String) -> void:
	if not condition: _problems.append(message)

func _watch(cap: int) -> void:
	_frames += 1
	if _frames > cap: _fail("frame cap %d reached" % cap)

func _initialize() -> void:
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/lobby_capture.gd -- OUTPUT_DIR")
		quit(1)
		return
	# Scratch files for the whole run, as run_tests.gd sets them: the player's settings, sittings and reports stay untouched.
	var pid: int = OS.get_process_id()
	_run_settings = "user://lobby-capture-settings-%d.cfg" % pid
	AudioSettings.path = _run_settings
	PlaytestSession.dir = "user://lobby-capture-playtests-%d" % pid
	OnlineDriver.desync_dir = "user://lobby-capture-desync-%d" % pid
	OnlineDriver.latency_file = "user://lobby-capture-latency-%d.txt" % pid
	OS.add_logger(_errors)
	process_frame.connect(_watch.bind(FRAME_CAP))
	_run(args[0])

func _run(directory: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	var count: int = 0
	for shot: Dictionary in shots():
		for pair: Array in [BaseScene.HUD_SIZES[0], BaseScene.HUD_SIZES[2]]:
			var window: Vector2i = pair[0]
			var stem: String = "%s-%dx%d" % [shot.stem, window.x, window.y]
			var statics: Array = OnlineTests._statics()
			AudioSettings.path = _tests.scratch_for(stem)
			LauncherSettings.save_picks(PICKS)
			if not shot.helper: PlaytestSettings.save_enabled(false)
			_port =BaseScene.sized_port(self, window, pair[1])
			_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			# Popups draw inside the port, so an open row menu lands in the picture.
			_port.gui_embed_subwindows = true
			await (shot.setup as Callable).call()
			await _settle()
			var text: String = _visible_text(_port)
			for line: String in shot.expect:
				if not text.contains(line): check(false, "no '%s' on screen" % line)
			for line: String in shot.absent:
				if text.contains(line): check(false, "'%s' on screen" % line)
			_problems.append_array(_errors.lines)
			if not _problems.is_empty():
				_fail("%s: %s\n--- shown:\n%s" % [stem, "; ".join(_problems), text])
				return
			var image: Image = _port.get_texture().get_image()
			if LabCapture._blank(image):
				_fail("%s is blank" % stem)
				return
			var path: String = directory.path_join(stem + ".png")
			if image.save_png(path) != OK:
				_fail("cannot save %s" % path)
				return
			print("saved ", path)
			count += 1
			_end_shot(statics)
	_tests._restore(_run_settings)
	print("LOBBY CAPTURE DONE %d shots" % count)
	quit(0)

func _end_shot(statics: Array) -> void:
	if is_instance_valid(_launcher): _launcher.set("_transport", null)
	_launcher = null
	_port.free()
	_tests._restore(_run_settings)
	OnlineTests._restore_statics(statics)

func _settle() -> void:
	for i in SETTLE_FRAMES: await process_frame
	await RenderingServer.frame_post_draw

static func _visible_text(port: Node) -> String:
	var lines: PackedStringArray = []
	for node: Node in port.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or control.modulate.a <= 0.0: continue
		if control is Label: lines.append((control as Label).text)
		elif control is Button: lines.append((control as Button).text)
	return "\n".join(lines)

func _mount_launcher() -> void:
	_launcher = Launcher.instantiate()
	_port.add_child(_launcher)
	await process_frame

# Host game on Ashfall with three bots; `slots` friend slots, these seats joined and left, the clock at 2:41 when `late`.
func _host_room(slots: int, joined: Array, left: Array, late: bool) -> void:
	await _mount_launcher()
	_clock = LauncherTests.FakeClock.new()
	if slots == 2: _tests._trio_host(_launcher, "ashfall", BOTS, _clock)
	else:
		_launcher.set("_clock", _clock.now)
		_tests._lobby_host(_launcher, "ashfall")
	for seat: int in joined:
		_tests._joins(_launcher, seat)
		_launcher.call("_handle", Wire.encode({"type": "pick", "seat": seat, "pick": {"faction": FRIEND_PICKS[seat]}}))
	for seat: int in left: _tests._leaves(_launcher, seat)
	_tests._flush(_launcher, _clock)
	if late: _late()

# Moves the fake clock to 2:41 before the relay's expiry, then lets the launcher tick once.
func _late() -> void:
	_clock.usec = (int(_launcher.call("_room_deadline")) - CLOCK_LEFT_MSEC) * 1000
	_launcher.call("_process", 0.0)

func _open_menu(row: Control, wanted: Array[String]) -> void:
	var menu: MenuButton = _tests._menu(row)
	check(menu != null, "%s has a row menu" % row.get_parent().name)
	if menu == null: return
	# A row rebuilt this frame has no layout yet, and the popup would open at its unsorted origin.
	await _settle()
	menu.show_popup()
	await _settle()
	var popup: PopupMenu = menu.get_popup()
	var items: Array[String] = _tests._menu_items(menu)
	check(popup.visible and items == wanted, "the row menu opens with %s, got %s" % [wanted, items])
	var button: Rect2 = menu.get_global_rect()
	var shown := Rect2(Vector2(popup.position), Vector2(popup.size))
	check(absf(shown.end.x - button.end.x) < 1.0 and shown.position.y >= button.end.y - 0.5, "the popup opens under its button, right edges in line: button %s popup %s" % [button, shown])

func _hover() -> void:
	await _host_room(2, [2], [], true)
	var wanted: Array[String] = [LauncherScript.MAKE_BOT, LauncherScript.REMOVE_SLOT]
	await _open_menu(_tests._row(_launcher, 1, "Friend3"), wanted)

# Task 8: `seat`'s open slot made a bot from the clock's 2:41, then the bot's row menu open.
func _after(seat: int, joined: Array, left: Array) -> void:
	await _host_room(2, joined, left, true)
	check(_tests._menu_pick(_tests._row(_launcher, 1, "Friend%d" % seat), LauncherScript.MAKE_BOT), "P%d's slot offers Make it a bot" % seat)
	_tests._flush(_launcher, _clock)
	var wanted: Array[String] = [LauncherScript.REOPEN_SLOT % ("P%d" % seat)]
	var made: int = _launcher.call("_bot_number", seat)
	await _open_menu(_tests._row(_launcher, 1, "Bot%d" % made), wanted)

func _skirmish() -> void:
	await _mount_launcher()
	await _tests._settle(self, _launcher, "Play", "skirmish")
	var bot: Node = _launcher.get_node(ROWS).find_child("Bot1", true, false)
	check(bot != null, "Bot 1 is listed")
	if bot == null: return
	var wanted: Array[String] = [LauncherTests.MOVE_BOT, LauncherTests.REMOVE_BOT]
	await _open_menu(bot.get_node("Row"), wanted)

# A guest at `seat` welcomed into a capacity 3 room holding `present`; with `late`, a settings message starts the clock, which then reads 2:41.
func _guest(seat: int, present: Array, late: bool) -> void:
	await _mount_launcher()
	_clock = LauncherTests.FakeClock.new()
	_launcher.set("_clock", _clock.now)
	var settings: Dictionary = MatchSettings.for_map("ashfall", GUEST_BOTS)
	var players: Array = [{"player": 1, "faction": "usa"}]
	for other: int in present.slice(1): players.append({"player": other, "faction": GUEST_OWN if other == seat else FRIEND_PICKS[other]})
	settings["players"] = players
	_tests._join_with(_launcher, "ABC234")
	_launcher.set("_transport", LauncherTests.OpenTransport.new())
	_launcher.set("_hello_sent", true)
	_launcher.call("_handle", Wire.encode({"type": "welcome", "seat": seat, "match": "ABC234", "settings": settings, "capacity": 3, "seats": present}))
	_launcher.call("_set_own", GUEST_OWN)
	if not late: return
	_clock.usec += 1_000_000
	_launcher.call("_handle", Wire.encode({"type": "settings", "capacity": 3, "settings": settings}))
	_late()

# Guest P2 just after the host made P3's slot an ally bot: capacity 2, bot 3 on team 1.
func _guest_after() -> void:
	await _guest(2, [1, 2], false)
	var bots: Array = [{"player": 3, "faction": "usa", "random": true, "team": 1}]
	bots.append_array(GUEST_BOTS)
	var settings: Dictionary = MatchSettings.for_map("ashfall", bots)
	settings["players"] = [{"player": 1, "faction": "usa"}, {"player": 2, "faction": GUEST_OWN}]
	_clock.usec += 1_000_000
	_launcher.call("_handle", Wire.encode({"type": "settings", "capacity": 2, "settings": settings}))

func _match_start() -> void:
	var online: Dictionary = await _online._online_trio(self, 1, _port)
	_online._trio_packets(online.transport, 2, 40)
	_online._trio_packets(online.transport, 3, 40)
	_online._run_to(online.main, 6)

func _match_stall() -> void:
	var online: Dictionary = await _online._online_trio(self, 1, _port)
	_online._run(online.main, 12)

# As OnlineTests._trio_over(2), mounted in the port, then P1 presses Play again.
func _rematch() -> void:
	var online: Dictionary = await _online._online_trio(self, 2, _port)
	_online._trio_packets(online.transport, 1, OnlineTests.PEER_TICKS)
	_online._trio_packets(online.transport, 3, OnlineTests.PEER_TICKS)
	_online._run(online.main, 8)
	_online._end_trio(online.main)
	_online._again(online, 1)

# As the mid-match fixture of OnlineTests' leave-line test, seen by P1: P2 leaves at tick 40 and P1 plays on.
func _match_left() -> void:
	var online: Dictionary = await _online._online_trio(self, 1, _port)
	_online._trio_packets(online.transport, 2, 40)
	_online._trio_packets(online.transport, 3, 100)
	_online._run_to(online.main, 20)
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_online._run_to(online.main, 70)

# As its after-the-end fixture, seen by P1: P3's leave is stamped at the end, then the bots fall.
func _result_left() -> void:
	var online: Dictionary = await _online._online_trio(self, 1, _port)
	for peer: int in [2, 3]: _online._trio_packets(online.transport, peer, OnlineTests.PEER_TICKS)
	online.transport.frames.append(Wire.encode({"type": "left", "seat": 3, "after_tick": OnlineTests.PEER_TICKS}))
	_online._run(online.main, 8)
	_online._end_trio(online.main)

# The six owners side by side at the host's base at play zoom: the third human's and the third bot's colours beside the rest (staged, since the bots meet far later).
func _world() -> void:
	var online: Dictionary = await _online._online_trio(self, 1, _port)
	var main: Node = online.main
	_online._trio_packets(online.transport, 2, WORLD_TICK + 10)
	_online._trio_packets(online.transport, 3, WORLD_TICK + 10)
	_online._run_to(main, WORLD_TICK)
	var sim: RefCounted = main.get("driver").pump.live()
	var builder: Vector2 = _own_builder(sim.snapshot())
	var kinds: Dictionary = {1: "usa_tank", 2: "usa_tank", 3: "usa_tank", 4: "china_tank", 5: "frc_tank", 6: "usa_tank"}
	for owner: int in kinds:
		var placed: int = 0
		for step in 40:
			if placed == 3: break
			var at: Vector2 = builder + Vector2(-6.0 + 2.4 * (owner - 1), 3.0 + 1.5 * (step % 6)) + Vector2(0.5 * floori(step / 6.0), 0.0)
			if sim.spawn(owner, at, kinds[owner]) >= 0: placed += 1
		check(placed == 3, "three units of player %d placed, got %d" % [owner, placed])
	BaseScene.publish(main)

static func _own_builder(state: Dictionary) -> Vector2:
	for entity: Dictionary in state.entities:
		if entity.owner == 1: return Vector2(entity.position[0], entity.position[1])
	return Vector2.ZERO

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("lobby_capture: ", message)
	if is_instance_valid(_port): _port.free()
	_tests._restore(_run_settings)
	quit(1)
