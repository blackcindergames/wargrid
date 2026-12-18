extends SceneTree

const ROOT := "res://scripts/simulation"
const FILE := "res://rules_fingerprint.txt"

static func _collect(dir: String, paths: PackedStringArray) -> bool:
	var folder := DirAccess.open(dir)
	if folder == null: return false
	for name: String in folder.get_files():
		if name.ends_with(".gd"): paths.append(dir.path_join(name))
	for child: String in folder.get_directories():
		if not _collect(dir.path_join(child), paths): return false
	return true

static func _hash(paths: PackedStringArray) -> String:
	if paths.is_empty(): return ""
	paths.sort()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(JSON.stringify(Engine.get_version_info()).to_utf8_buffer())
	for path: String in paths:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null: return ""
		var source: String = file.get_as_text()
		if source.is_empty() and file.get_length() > 0: return ""
		source = source.replace("\r", "")
		ctx.update(("%s:%d:" % [path, source.length()]).to_utf8_buffer())
		if not source.is_empty(): ctx.update(source.to_utf8_buffer())
	return ctx.finish().hex_encode()

static func value() -> String:
	if OS.has_feature("editor"):
		var paths := PackedStringArray()
		return _hash(paths) if _collect(ROOT, paths) else ""
	var file := FileAccess.open(FILE, FileAccess.READ)
	if file == null: return ""
	return _packed(file.get_as_text().strip_edges())

static func _packed(hex: String) -> String:
	if hex.length() != 64 or hex == "0".repeat(64): return ""
	for digit: String in hex:
		if digit not in "0123456789abcdef": return ""
	return hex

func _initialize() -> void:
	var hex: String = value()
	if hex.is_empty():
		quit(1)
		return
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_line(hex)
	file.flush()
	quit(0 if file.get_error() == OK else 1)
