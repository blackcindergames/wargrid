extends RefCounted

const AudioSettings = preload("res://scripts/presentation/audio_settings.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const SECTION := "simulation"
# Not the old `worker` key, so a value a bench or test build saved never carries into the release.
const KEY := "second_core"
const HINT := "Smoother big battles. Takes effect from the next match."
const ENV_REASON := "Set by WARGRID_SIM_THREAD this session"
const FAILED_REASON := "Off: did not start this session"
const STOPPED_REASON := "Off: stopped this session"

# Tests stand in for a build: "web", "desktop" or "none"; empty follows the build.
static var platform_in_tests: String = ""

static func platform() -> String:
	if not platform_in_tests.is_empty(): return platform_in_tests
	return platform_of(OS.has_feature("threads"), OS.has_feature("web"), DisplayServer.get_name())

# Headless tests, benchmarks and tools keep the pump's own switch, so CI and the suites stay inline.
static func platform_of(threads: bool, web: bool, display: String) -> String:
	if not threads: return "none"
	if web: return "web"
	return "none" if display == "headless" else "desktop"

static func available() -> bool:
	return platform() != "none"

static func load_worker() -> bool:
	var config := ConfigFile.new()
	if config.load(AudioSettings.path) != OK: return true
	var value: Variant = config.get_value(SECTION, KEY, true)
	return value if value is bool else true

static func save_worker(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(AudioSettings.path)
	config.set_value(SECTION, KEY, on)
	config.save(AudioSettings.path)

# A set WARGRID_SIM_THREAD wins on desktop, so a runner keeps the mode it asked for.
static func _env_wins() -> bool:
	return platform() == "desktop" and not OS.get_environment("WARGRID_SIM_THREAD").is_empty()

# The next pump's request: the stored bool where the row exists, otherwise null for the pump's own switch.
static func request() -> Variant:
	if not available() or _env_wins(): return null
	return load_worker()

# Why the row cannot change the next match, or empty when it can.
static func locked_reason() -> String:
	if SimPump.latched(): return FAILED_REASON if SimPump.latched_at_start() else STOPPED_REASON
	if _env_wins(): return ENV_REASON
	return ""

# One log line per pump mode, so a match log shows whether the worker ran and why not.
static func mode_line(mode: String, requested: Variant) -> String:
	if mode == "worker": return "SIM PUMP worker"
	if mode == "inline-fallback": return "SIM PUMP inline-fallback: the worker %s this session" % ("did not start" if SimPump.latched_at_start() else "stopped")
	if requested == false: return "SIM PUMP inline: the Settings row is off"
	var env_on: bool = OS.get_environment("WARGRID_SIM_THREAD") == "1"
	if requested == true or (_env_wins() and env_on): return "SIM PUMP inline: forced for a test"
	if _env_wins(): return "SIM PUMP inline: WARGRID_SIM_THREAD is not 1"
	return "SIM PUMP inline: no worker on this build (headless or no threads)"

# What the next match really gets, so the row never says on for a worker that will not run.
static func shown() -> bool:
	if SimPump.latched(): return false
	if _env_wins(): return SimPump.worker_wanted()
	return load_worker()
