extends Node
## Versioned atomic save system with checksum verification and .bak corruption recovery.

const SAVE_VERSION: int = 1
const SAVE_PATH: String = "user://aetherblade_save.json"
const TMP_PATH: String = "user://aetherblade_save.json.tmp"
const BAK_PATH: String = "user://aetherblade_save.json.bak"

var active_save_path: String = SAVE_PATH
var active_tmp_path: String = TMP_PATH
var active_bak_path: String = BAK_PATH


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if GameState.is_in_game:
			save_game()


func _compute_checksum(payload_json: String) -> String:
	return payload_json.sha256_text()


func has_save() -> bool:
	return FileAccess.file_exists(active_save_path) or FileAccess.file_exists(active_bak_path)


func save_game(custom_path: String = "") -> bool:
	var target := custom_path if custom_path != "" else active_save_path
	var tmp := target + ".tmp"
	var bak := target + ".bak"

	var payload := GameState.to_save_dict()
	var payload_json := JSON.stringify(payload)
	var envelope := {
		"version": SAVE_VERSION,
		"checksum": _compute_checksum(payload_json),
		"saved_at": int(Time.get_unix_time_from_system()),
		"payload_json": payload_json
	}
	var raw := JSON.stringify(envelope)

	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: Could not open temp save file %s" % tmp)
		return false
	f.store_string(raw)
	f.flush()
	f.close()

	# Verify written temp file before swapping
	if not _validate_save_file(tmp).get("ok", false):
		push_error("SaveManager: Temp save verification failed")
		return false

	# Rotate previous good save to backup
	if FileAccess.file_exists(target):
		var old_bytes := FileAccess.get_file_as_bytes(target)
		var bf := FileAccess.open(bak, FileAccess.WRITE)
		if bf != null:
			bf.store_buffer(old_bytes)
			bf.flush()
			bf.close()

	# Replace target atomically (fallback copy if rename not allowed on platform)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(target))
	if err != OK:
		var wf := FileAccess.open(target, FileAccess.WRITE)
		if wf == null:
			return false
		wf.store_string(raw)
		wf.flush()
		wf.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))

	return true


func load_game(custom_path: String = "") -> Dictionary:
	var target := custom_path if custom_path != "" else active_save_path
	var bak := target + ".bak"

	var res := _validate_save_file(target)
	if bool(res.get("ok", false)):
		GameState.apply_save_dict(res["payload"] as Dictionary)
		return {"ok": true, "recovered_from_backup": false}

	# Attempt automatic recovery from backup
	var bak_res := _validate_save_file(bak)
	if bool(bak_res.get("ok", false)):
		GameState.apply_save_dict(bak_res["payload"] as Dictionary)
		save_game(target)
		return {"ok": true, "recovered_from_backup": true}

	return {"ok": false, "recovered_from_backup": false, "error": str(res.get("error", "missing_or_corrupt"))}


func delete_save(custom_path: String = "") -> void:
	var target := custom_path if custom_path != "" else active_save_path
	for p in [target, target + ".tmp", target + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _validate_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "not_found"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "open_failed"}
	var raw := f.get_as_text()
	f.close()
	if raw.is_empty():
		return {"ok": false, "error": "empty"}

	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "invalid_json"}
	var env := parsed as Dictionary
	var ver := int(env.get("version", -1))
	if ver < 1 or ver > SAVE_VERSION:
		return {"ok": false, "error": "bad_version"}

	var payload_json := str(env.get("payload_json", ""))
	var checksum := str(env.get("checksum", ""))
	if payload_json == "" or checksum == "" or _compute_checksum(payload_json) != checksum:
		return {"ok": false, "error": "checksum_mismatch"}

	var payload: Variant = JSON.parse_string(payload_json)
	if typeof(payload) != TYPE_DICTIONARY:
		return {"ok": false, "error": "bad_payload"}
	return {"ok": true, "payload": payload as Dictionary}
