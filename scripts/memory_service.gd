extends Node
## A-owned durable memory storage and UI adapter. World state stays with its owners.

const SAVE_VERSION := 1
const DEFAULT_STORAGE_ROOT := "user://memory"
const SLOT_IDS: Array[int] = [0, 1, 2, 3, 4, 5, -1]
const GAME_BUILD := "1"

var storage_root: String = DEFAULT_STORAGE_ROOT
var _host: Node
var _manual_preview: Image

func set_memory_preview(image: Image) -> void:
	_manual_preview = image

func configure_host(host: Node) -> void:
	_host = host

func list_memory_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	var files := _storage_files()
	for slot_id: int in SLOT_IDS:
		var result := _read_slot(slot_id, files)
		var slot: Dictionary = {"slot_id": slot_id, "status": result.status}
		if result.status == "VALID":
			slot.merge(result.document.metadata, true)
			if result.document.metadata.has("preview_file"):
				slot["preview_path"] = storage_root.path_join(str(result.document.metadata.preview_file))
			slot["recovered_from_backup"] = bool(result.get("recovered_from_backup", false))
		elif result.status not in ["EMPTY"]:
			slot["error"] = result.get("error", "记忆暂时无法读取")
		slots.append(slot)
	return slots

func can_save_memory() -> Dictionary:
	if not is_instance_valid(_host):
		return {"allowed": false, "reason": "完整存档服务尚未就绪"}
	if not _host.has_method("can_save_memory"):
		return {"allowed": false, "reason": "完整存档服务尚未就绪"}
	return _host.can_save_memory()

func save_memory(slot_id: int) -> Dictionary:
	if slot_id not in range(6):
		return _failure("自动记忆只由系统写入")
	return _save_slot(slot_id, false)

func save_automatic_memory() -> Dictionary:
	return _save_slot(-1, true)

func _save_slot(slot_id: int, automatic: bool) -> Dictionary:
	if slot_id not in SLOT_IDS or (slot_id == -1) != automatic:
		return _failure("自动记忆只由系统写入")
	var permission := can_save_memory()
	if not permission.allowed:
		return _failure(str(permission.reason))
	if not is_instance_valid(_host) or not _host.has_method("capture_memory_document_state"):
		return _failure("完整存档服务尚未就绪")
	var state: Variant = _host.capture_memory_document_state()
	if not state is Dictionary:
		return _save_validation_failure("capture_memory_document_state returned " + type_string(typeof(state)))
	if not _host.has_method("validate_memory_document_state"):
		return _save_validation_failure("host lacks validate_memory_document_state")
	if not _host.validate_memory_document_state(state):
		return _save_validation_failure(_host.get_memory_validation_diagnostic() if _host.has_method("get_memory_validation_diagnostic") else "host rejected state; see MEMORY_VALIDATION log")
	var now := Time.get_unix_time_from_system()
	var document := {
		"schema_version": SAVE_VERSION,
		"game_build": GAME_BUILD,
		"slot_id": slot_id,
		"saved_at_unix": int(now),
		"metadata": _make_metadata(state, int(now)),
		"state": state,
	}
	var preview: Image = _manual_preview if not automatic else null
	if preview == null and DisplayServer.get_name() != "headless" and not preload("res://scenes/ui/memory_ui.gd").is_open():
		preview = get_viewport().get_texture().get_image()
	if not _commit_document(slot_id, document, preview):
		return {"ok": false, "error": "记忆写入失败，请稍后重试", "diagnostic": memory_validation_error}
	return {"ok": true, "error": ""}

func load_memory(slot_id: int) -> Dictionary:
	if slot_id not in SLOT_IDS:
		return _failure("记忆暂时无法读取")
	var result := _read_slot(slot_id, _storage_files())
	if result.status != "VALID":
		return _failure(str(result.get("error", "记忆暂时无法读取")))
	if not is_instance_valid(_host) or not _host.has_method("restore_memory_document"):
		return _failure("完整存档服务尚未就绪")
	# The host validates every owner payload before any modal, scene, timer or data changes.
	var restored: bool = _host.restore_memory_document(result.document)
	return {"ok": restored, "error": "" if restored else "记忆暂时无法读取", "recovered_from_backup": bool(result.get("recovered_from_backup", false))}

func _make_metadata(state: Dictionary, saved_at_unix: int) -> Dictionary:
	var floor_number := int(state.get("game", {}).get("current_floor", 0))
	var task_id := str(state.get("game", {}).get("current_task_id", "NONE"))
	var task_name: String = preload("res://scripts/task_definitions.gd").get_definition(task_id).get("name", "")
	var play_seconds := int(round(float(state.get("game", {}).get("play_time_seconds", 0.0))))
	var hours := play_seconds / 3600
	var minutes := (play_seconds % 3600) / 60
	return {
		"saved_at": Time.get_datetime_string_from_unix_time(saved_at_unix, false),
		"saved_at_unix": saved_at_unix,
		"location": "%dF" % floor_number,
		"task_name": task_name,
		"play_time": "%02d:%02d" % [hours, minutes],
		"play_time_seconds": float(play_seconds),
		"has_friend": bool(state.get("game", {}).get("has_friend", false)),
	}

func _commit_document(slot_id: int, document: Dictionary, preview: Image = null) -> bool:
	if not _valid_storage_root():
		return _memory_validation_reject("storage_root must stay inside user:// without parent traversal: " + storage_root)
	if not _validate_document(slot_id, document):
		return false
	var directory_error := _ensure_storage_directory()
	if directory_error != OK:
		return _memory_validation_reject("storage directory creation failed: " + error_string(directory_error))
	var prefix := _slot_filename(slot_id) + ".gen_"
	var generation := int(Time.get_unix_time_from_system() * 1000000.0)
	for filename: String in _storage_files():
		if _is_generation_file(filename, prefix):
			# Keep commits ordered even after a clock correction.
			var previous_generation := int(filename.substr(prefix.length(), 20))
			generation = maxi(generation, previous_generation + 1)
			break
	var nonce := Crypto.new().generate_random_bytes(16).hex_encode()
	if nonce.length() != 32:
		return _memory_validation_reject("generation nonce: expected 16 random bytes")
	var target := storage_root.path_join("%s%020d_%s.json" % [prefix, generation, nonce])
	var temporary := target + ".tmp"
	var preview_path := ""
	if preview != null and not preview.is_empty():
		var thumbnail := preview.duplicate() as Image
		var ratio := minf(480.0 / thumbnail.get_width(),270.0 / thumbnail.get_height())
		thumbnail.resize(maxi(1,roundi(thumbnail.get_width()*ratio)),maxi(1,roundi(thumbnail.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
		preview_path = target.trim_suffix(".json") + ".png"
		var preview_temp := preview_path + ".tmp"
		if thumbnail.save_png(preview_temp) != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(preview_temp),ProjectSettings.globalize_path(preview_path)) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(preview_temp))
			return _memory_validation_reject("preview commit failed; existing save generations retained")
		document.metadata["preview_file"] = preview_path.get_file()
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		if not preview_path.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path(preview_path))
		return _memory_validation_reject("temporary save open failed: " + error_string(FileAccess.get_open_error()))
	file.store_string(JSON.stringify(document, "\t"))
	file.flush()
	var write_ok := file.get_error() == OK
	file.close()
	var candidate := _parse_document(temporary)
	if write_ok and candidate.ok and _validate_document(slot_id, candidate.document):
		# Commit to a new name. Windows removes the destination before replacing it,
		# so existing generations and legacy saves must remain untouched.
		if not FileAccess.file_exists(target) and DirAccess.rename_absolute(
			ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(target)
		) == OK:
			return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	if not preview_path.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path(preview_path))
	return _memory_validation_reject("generation commit failed; write_ok=%s, parse_ok=%s; previous generations retained" % [write_ok, candidate.ok])

func _storage_files() -> PackedStringArray:
	if not _valid_storage_root():
		return []
	var directory := DirAccess.open(ProjectSettings.globalize_path(storage_root))
	if directory == null:
		return []
	var files := directory.get_files()
	files.sort()
	files.reverse()
	return files

func _is_generation_file(filename: String, prefix: String) -> bool:
	if not filename.begins_with(prefix) or not filename.ends_with(".json"):
		return false
	var parts := filename.trim_prefix(prefix).trim_suffix(".json").split("_")
	return parts.size() == 2 and parts[0].length() == 20 and parts[0].begins_with("0") \
		and parts[0] < "09223372036854775807" and parts[0].is_valid_int() \
		and parts[1].length() == 32 and parts[1].is_valid_hex_number()

func _read_slot(slot_id: int, files: PackedStringArray) -> Dictionary:
	if not _valid_storage_root():
		return {"status": "CORRUPT", "error": "记忆暂时无法读取"}
	var legacy_name := _slot_filename(slot_id)
	var generation_prefix := legacy_name + ".gen_"
	var legacy_backup_prefix := legacy_name + ".bak_"
	var candidates: Array[String] = []
	for filename: String in files:
		if _is_generation_file(filename, generation_prefix):
			candidates.append(filename)
	if files.has(legacy_name):
		candidates.append(legacy_name)
	for filename: String in files:
		if filename.begins_with(legacy_backup_prefix):
			candidates.append(filename)

	var first_error := {}
	for filename: String in candidates:
		var candidate := _parse_document(storage_root.path_join(filename))
		if candidate.ok and _validate_document(slot_id, candidate.document):
			return {
				"status": "VALID",
				"document": candidate.document,
				"recovered_from_backup": not first_error.is_empty() or filename.begins_with(legacy_backup_prefix),
			}
		if first_error.is_empty():
			first_error = {"status": "CORRUPT", "error": "记忆暂时无法读取"} if candidate.ok \
				else {"status": candidate.status, "error": candidate.error}
	return {"status": "EMPTY"} if first_error.is_empty() else first_error

func _parse_document(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "status": "CORRUPT", "error": "记忆暂时无法读取"}
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	var parsed: Variant = parser.data if parse_error == OK else null
	if not parsed is Dictionary:
		return {"ok": false, "status": "CORRUPT", "error": "记忆暂时无法读取"}
	if parsed.get("schema_version") != SAVE_VERSION or parsed.get("game_build") != GAME_BUILD:
		return {"ok": false, "status": "INCOMPATIBLE", "error": "此版本无法读取这段记忆"}
	return {"ok": true, "status": "VALID", "document": parsed}

func _validate_document(slot_id: int, document: Dictionary) -> bool:
	if document.get("schema_version") != SAVE_VERSION or document.get("game_build") != GAME_BUILD:
		return _memory_validation_reject("scripts/memory_service.gd: if document.get(\"schema_version\") != SAVE_VERSION or document.get(\"game_build\") != GAME_BUILD:")
	if document.get("slot_id") != slot_id or not _is_integral_number(document.get("saved_at_unix")):
		return _memory_validation_reject("scripts/memory_service.gd: if document.get(\"slot_id\") != slot_id or not _is_integral_number(document.get(\"saved_at_unix\")):")
	if not document.get("metadata") is Dictionary or not document.get("state") is Dictionary:
		return _memory_validation_reject("scripts/memory_service.gd: if not document.get(\"metadata\") is Dictionary or not document.get(\"state\") is Dictionary:")
	var metadata: Dictionary = document.metadata
	if metadata.has("preview_file"):
		var preview: Variant = metadata.preview_file
		if not preview is String or not preview.is_valid_filename() or preview.get_file() != preview or not preview.begins_with(_slot_filename(slot_id)+".gen_") or not preview.ends_with(".png"):
			return _memory_validation_reject("preview_file must be a relative generation PNG filename")
	if not metadata.has_all(["saved_at", "location", "task_name", "play_time", "play_time_seconds", "has_friend"]):
		return _memory_validation_reject("scripts/memory_service.gd: if not metadata.has_all([\"saved_at\", \"location\", \"task_name\", \"play_time\", \"play_time_seconds\", \"has_friend\"]):")
	if not metadata.saved_at is String or not metadata.location is String or not metadata.task_name is String or not metadata.play_time is String:
		return _memory_validation_reject("scripts/memory_service.gd: if not metadata.saved_at is String or not metadata.location is String or not metadata.task_name is String or not metadata.play_time is String:")
	if not metadata.play_time_seconds is float or not metadata.has_friend is bool:
		return _memory_validation_reject("scripts/memory_service.gd: if not metadata.play_time_seconds is float or not metadata.has_friend is bool:")
	if is_instance_valid(_host) and _host.has_method("validate_memory_document_state"):
		return _host.validate_memory_document_state(document.state)
	return _memory_validation_reject("scripts/memory_service.gd: host validation callback unavailable")

func _ensure_storage_directory() -> Error:
	if not _valid_storage_root():
		return ERR_INVALID_PARAMETER
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(storage_root))

func _valid_storage_root() -> bool:
	if not storage_root.begins_with("user://"):
		return false
	for segment: String in storage_root.trim_prefix("user://").split("/"):
		if segment == "..": return false
	return true

func _slot_filename(slot_id: int) -> String:
	return "automatic.json" if slot_id == -1 else "manual_%d.json" % slot_id

func _failure(reason: String) -> Dictionary:
	return {"ok": false, "error": reason}

func _is_integral_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))

static var memory_validation_error := ""
static func _memory_validation_reject(reason: String) -> bool:
	memory_validation_error = reason
	push_warning("MEMORY_VALIDATION: " + reason)
	return false

func _save_validation_failure(reason: String) -> Dictionary:
	push_warning("MEMORY_SAVE_REJECTED: " + reason)
	return {"ok":false,"error":"记忆数据暂时无法保存","diagnostic":reason}
