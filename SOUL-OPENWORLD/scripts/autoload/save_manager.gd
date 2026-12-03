extends Node

const SAVE_PATH := "user://soul_openworld_save.json"
const SETTINGS_PATH := "user://soul_settings.json"
const SAVE_VERSION := 1

func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> bool:
	var payload := {
		"version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game": GameManager.serialize(),
		"economy": EconomyManager.serialize(),
		"inventory": InventoryManager.serialize(),
		"missions": MissionManager.serialize()
	}
	var json_str := JSON.stringify(payload, "\t")
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_str)
	f.flush()
	return true

func load_game() -> bool:
	if not has_save_file():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	if not _validate_save(data):
		return false

	EconomyManager.deserialize(data.get("economy", {}))
	InventoryManager.deserialize(data.get("inventory", {}))
	MissionManager.deserialize(data.get("missions", {}))
	GameManager.deserialize(data.get("game", {}))
	return true

func delete_save() -> void:
	if has_save_file():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func _validate_save(data: Dictionary) -> bool:
	if int(data.get("version", 0)) < 1:
		return false
	if not (data.get("game", null) is Dictionary):
		return false
	if not (data.get("economy", null) is Dictionary):
		return false
	return true

func save_settings() -> bool:
	var settings := GameManager.serialize_settings()
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(settings, "\t"))
	return true

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		GameManager.deserialize_settings(parsed)
