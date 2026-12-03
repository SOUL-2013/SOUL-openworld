extends Node

var missions: Array = []
var vehicles: Array = []
var properties: Array = []
var items: Array = []
var jobs: Array = []
var npcs: Array = []
var default_messages: Array = []

func _ready() -> void:
	missions = _load_json_array("res://data/missions.json", "missions")
	vehicles = _load_json_array("res://data/vehicles.json", "vehicles")
	properties = _load_json_array("res://data/properties.json", "properties")
	items = _load_json_array("res://data/items.json", "items")
	jobs = _load_json_array("res://data/jobs.json", "jobs")
	var npc_root: Dictionary = _load_json_dict("res://data/npcs.json")
	npcs = npc_root.get("npcs", [])
	default_messages = npc_root.get("messages", [])

func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("GameData missing file: " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}

func _load_json_array(path: String, key: String) -> Array:
	var d := _load_json_dict(path)
	var arr: Variant = d.get(key, [])
	if arr is Array:
		return arr
	return []

func get_vehicle_by_id(vehicle_id: String) -> Dictionary:
	for v in vehicles:
		if v.get("id", "") == vehicle_id:
			return v
	return {}

func get_property_by_id(prop_id: String) -> Dictionary:
	for p in properties:
		if p.get("id", "") == prop_id:
			return p
	return {}

func get_item_by_id(item_id: String) -> Dictionary:
	for i in items:
		if i.get("id", "") == item_id:
			return i
	return {}

func get_job_by_id(job_id: String) -> Dictionary:
	for j in jobs:
		if j.get("id", "") == job_id:
			return j
	return {}

func get_mission_by_id(mission_id: String) -> Dictionary:
	for m in missions:
		if m.get("id", "") == mission_id:
			return m
	return {}
