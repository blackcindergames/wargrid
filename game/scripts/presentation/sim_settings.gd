extends RefCounted

const AudioSettings = preload("res://scripts/presentation/audio_settings.gd")
const SECTION := "simulation"

# Tests stand in for a build: "web", "desktop" or "none"; empty follows the build.
static var platform_in_tests: String = ""

static func platform() -> String:
	if not platform_in_tests.is_empty(): return platform_in_tests
	if not OS.has_feature("threads"): return "none"
	if OS.has_feature("web"): return "web"
	# Release zips and the headless tools stay off the parked desktop worker (G4, user 2026-12-02).
	return "desktop" if OS.has_feature("wargrid_worker_row") else "none"

static func available() -> bool:
	return platform() != "none"

static func load_worker() -> bool:
	# Desktop stays off until its own go decision.
	var fallback: bool = platform() == "web"
	var config := ConfigFile.new()
	if config.load(AudioSettings.path) != OK: return fallback
	var value: Variant = config.get_value(SECTION, "worker", fallback)
	return value if value is bool else fallback

static func save_worker(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(AudioSettings.path)
	config.set_value(SECTION, "worker", on)
	config.save(AudioSettings.path)

# The next pump's request: the stored bool where the row exists, otherwise null for the pump's own switch.
# A set WARGRID_SIM_THREAD wins on desktop, so a tagged build keeps the mode its runner asked for.
static func request() -> Variant:
	if not available() or (platform() == "desktop" and not OS.get_environment("WARGRID_SIM_THREAD").is_empty()): return null
	return load_worker()
