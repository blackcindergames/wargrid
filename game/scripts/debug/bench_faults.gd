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
	var hold: Semaphore
	var entered := Semaphore.new()
	var hold_msec: int = HOLD_MSEC
	func _note_for(job: Job, slot: Slot) -> Note:
		if not error_text.is_empty() and (job.want_tick_hash or not error_in_query_only): push_error(error_text)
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

static func inject(driver: OfflineDriver, cause: String) -> void:
	if cause == "owner_thread":
		Engine.print_error_messages = false
		driver.pump._run_owned(SimPump.Job.new(), null)
		Engine.print_error_messages = true
		return
	driver.pump.stop()
	var sim: RefCounted = driver.pump.live()
	var pump: SimPump = DeadPump.new(sim) if cause == "dead_worker" else HookPump.new(sim)
	driver.pump = pump
	pump.start()
	# Set after start(): the held job must be a later one, not job zero.
	if pump is HookPump:
		if cause == "stall": pump.hold = Semaphore.new()
		else: pump.error_text = "fault probe: script_error"

# A release build has no PumpLogger, so a script error there leaves the pump healthy.
static func expected(cause: String) -> String:
	return "" if cause == "script_error" and not OS.is_debug_build() else REASONS[cause]

static func settled(cause: String, failure: String, since_msec: int) -> bool:
	return not failure.is_empty() or (expected(cause).is_empty() and since_msec >= SETTLE_MSEC)

static func passes(cause: String, failure: String) -> bool:
	var reason: String = expected(cause)
	return failure.is_empty() if reason.is_empty() else failure.begins_with(reason)

# Ends the probe's pump without leaving a worker behind, so the process ends by itself and not by the quit helper's kill.
static func release(pump: SimPump) -> void:
	if pump is HookPump and pump.hold != null: pump.hold.post()
	pump.stop()
	var end: int = Time.get_ticks_msec() + HOLD_MSEC + SimPump.WAIT_MSEC
	while pump._abandoned and not pump._worker_gone() and Time.get_ticks_msec() < end: OS.delay_usec(1000)
	SimPump._reap_abandoned()
