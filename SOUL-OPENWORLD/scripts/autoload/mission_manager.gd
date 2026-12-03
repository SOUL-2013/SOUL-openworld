extends Node

signal missions_updated
signal mission_completed(mission: Dictionary)

# mission_id -> { "progress": int, "completed": bool, "active": bool }
var mission_states: Dictionary = {}
var last_daily_reset_day: int = 1

func reset() -> void:
	mission_states.clear()
	last_daily_reset_day = 1
	for m in GameData.missions:
		var mid: String = m.get("id", "")
		var start_active := (mid == "story_01_explore") or (m.get("category", "") != "Main")
		mission_states[mid] = {
			"progress": 0,
			"completed": false,
			"active": start_active
		}
	missions_updated.emit()

func on_new_day(day_number: int) -> void:
	if day_number <= last_daily_reset_day:
		return
	last_daily_reset_day = day_number
	for m in GameData.missions:
		if m.get("is_daily", false):
			var mid: String = m.get("id", "")
			mission_states[mid] = {
				"progress": 0,
				"completed": false,
				"active": true
			}
	missions_updated.emit()

func record_event(event_type: String, target: String = "any", amount: int = 1) -> void:
	var changed := false
	for m in GameData.missions:
		var mid: String = m.get("id", "")
		if not mission_states.has(mid):
			continue
		var st: Dictionary = mission_states[mid]
		if st.get("completed", false) or not st.get("active", false):
			continue
		if m.get("objective_type", "") != event_type:
			continue
		var req_target: String = str(m.get("target", "any"))
		if req_target != "any" and req_target != target and event_type != "earn_total":
			continue

		var req_count: int = int(m.get("required_count", 1))
		if event_type in ["earn_total"]:
			st["progress"] = maxi(int(st.get("progress", 0)), amount)
		else:
			st["progress"] = int(st.get("progress", 0)) + amount

		if int(st["progress"]) >= req_count:
			st["progress"] = req_count
			st["completed"] = true
			_grant_reward(m)
		mission_states[mid] = st
		changed = true

	if changed:
		missions_updated.emit()

func _grant_reward(mission: Dictionary) -> void:
	var reward: int = int(mission.get("reward_coins", 0))
	if reward > 0:
		EconomyManager.add_money(reward, "Mission: " + mission.get("title", ""), GameManager.get_day_time_label())
	var next_id: String = mission.get("unlocks", "")
	if next_id != "" and mission_states.has(next_id):
		mission_states[next_id]["active"] = true
	AudioManager.play_chime()
	mission_completed.emit(mission)

func get_active_missions() -> Array:
	var list: Array = []
	for m in GameData.missions:
		var mid: String = m.get("id", "")
		var st: Dictionary = mission_states.get(mid, {})
		if st.get("active", false) and not st.get("completed", false):
			var merged := m.duplicate()
			merged["progress"] = st.get("progress", 0)
			merged["completed"] = false
			list.append(merged)
	return list

func get_all_missions_with_state() -> Array:
	var list: Array = []
	for m in GameData.missions:
		var mid: String = m.get("id", "")
		var st: Dictionary = mission_states.get(mid, {"progress": 0, "completed": false, "active": false})
		var merged := m.duplicate()
		merged["progress"] = st.get("progress", 0)
		merged["completed"] = st.get("completed", false)
		merged["active"] = st.get("active", false)
		list.append(merged)
	return list

func get_primary_mission() -> Dictionary:
	var active := get_active_missions()
	for m in active:
		if m.get("category", "") == "Main":
			return m
	return active[0] if active.size() > 0 else {}

func serialize() -> Dictionary:
	return {
		"mission_states": mission_states.duplicate(true),
		"last_daily_reset_day": last_daily_reset_day
	}

func deserialize(data: Dictionary) -> void:
	var raw: Variant = data.get("mission_states", {})
	if raw is Dictionary and not raw.is_empty():
		mission_states = raw.duplicate(true)
	else:
		reset()
	last_daily_reset_day = int(data.get("last_daily_reset_day", 1))
	missions_updated.emit()
