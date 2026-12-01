extends RefCounted

# Fault probes for the match bench: the pump fakes of tests/pump_faults.gd, one cause injected into a running worker pump.

const SimPump = preload("res://scripts/match/sim_pump.gd")
const OfflineDriver = preload("res://scripts/match/offline_driver.gd")
const CAUSES: Array[String] = ["owner_thread", "stall", "dead_worker", "script_error"]
const HOLD_MSEC: int = 12000 # a held job is finite, so an abandoned worker ends before the process does
const SETTLE_MSEC: int = 2000
const REASONS: Dictionary = {"owner_thread": "owner thread", "stall": "stall: job at tick", "dead_worker": "dead thread", "script_error": "fault"}

# Inside the worker's job window, before the simulation steps: pushes an error (only in a query, if asked) and holds the job.
class HookPump extends "res://scripts/match/sim_pump.gd":
	var error_text: String = ""
	var error_in_query_only: bool = false
	var error_once: bool = false
	var pushed: int = 0
	var hold: Semaphore
	var entered := Semaphore.new()
	var hold_msec: int = HOLD_MSEC
	func _note_for(job: Job, slot: Slot) -> Note:
		if not error_text.is_empty() and (job.want_tick_hash or not error_in_query_only):
			push_error(error_text)
			pushed += 1
			# Main's writes to error_text come before the first post() that wakes the worker, so clearing it here is race-free.
			if error_once: error_text = ""
		if hold != null:
			entered.post()
			var end: int = Time.get_ticks_msec() + hold_msec
			while not hold.try_wait() and Time.get_ticks_msec() < end: OS.delay_usec(1000)
		return super(job, slot)

# A worker thread that returns at once, with a job still unpublished.
class DeadPump extends "res://scripts/match/sim_pump.gd":
	func _run_worker() -> void:
		_worker_id = OS.get_thread_caller_id()
		_started.post()

# Puts the cause's pump in place and starts it; arm() makes it fault once it runs.
static func swap(driver: OfflineDriver, cause: String) -> void:
	if cause == "owner_thread": return
	driver.pump.stop()
	var sim: RefCounted = driver.pump.live()
	driver.pump = DeadPump.new(sim) if cause == "dead_worker" else HookPump.new(sim)
	driver.pump.start()

# True once the pump's worker owns the simulation; on the Web the start handshake takes frames.
static func ready(pump: SimPump) -> bool:
	return pump.mode() == "worker" and pump._worker_owns()

# After the handshake: the held job must be a later one, not job zero.
static func arm(driver: OfflineDriver, cause: String) -> void:
	if cause == "owner_thread":
		Engine.print_error_messages = false
		driver.pump._run_owned(SimPump.Job.new(), null)
		Engine.print_error_messages = true
	elif cause == "stall": driver.pump.hold = Semaphore.new()
	elif cause == "script_error":
		driver.pump.error_once = true
		driver.pump.error_text = "fault probe: script_error"

# A release build has no PumpLogger, so a script error there leaves the pump healthy.
static func expected(cause: String) -> String:
	return "" if cause == "script_error" and not OS.is_debug_build() else REASONS[cause]

static func settled(cause: String, failure: String, since_msec: int) -> bool:
	return not failure.is_empty() or (expected(cause).is_empty() and since_msec >= SETTLE_MSEC)

# Read after release(): the worker that wrote pushed has been joined.
static func passes(cause: String, pump: SimPump) -> bool:
	if pump.mode() != "worker": return false
	if cause == "script_error" and (not pump is HookPump or pump.pushed == 0): return false
	var reason: String = expected(cause)
	return pump.failure().is_empty() if reason.is_empty() else pump.failure().begins_with(reason)

# Ends the probe's pump without leaving a worker behind, so the process ends by itself and not by the quit helper's kill.
static func release(pump: SimPump) -> void:
	if pump is HookPump and pump.hold != null: pump.hold.post()
	pump.stop()
	var end: int = Time.get_ticks_msec() + HOLD_MSEC + SimPump.WAIT_MSEC
	while pump._abandoned and pump._thread != null and not pump._worker_gone() and Time.get_ticks_msec() < end: OS.delay_usec(1000)
	SimPump._reap_abandoned()
