extends Node

signal stats_changed
signal district_changed(district_name: String)
signal graphics_changed(quality: String)
signal controls_changed
signal weather_changed(weather_name: String)
signal time_changed(day: int, hour: int, minute: int)
signal notification_pushed(text: String)
signal achievement_unlocked(title: String)
signal active_job_changed

enum GraphicsQuality { LOW, MEDIUM, HIGH }

# Character customization
var player_name: String = "Alex Soul"
var skin_color: Color = Color("#e2a885")
var hair_style: int = 0
var hair_color: Color = Color("#1e293b")
var outfit_color: Color = Color("#2563eb")
var has_glasses: bool = false
var has_headphones: bool = false

# Player vitals & world state
var health: float = 100.0
var energy: float = 100.0
var player_position: Vector3 = Vector3(-42.0, 1.1, -24.0)
var current_district: String = "Residential"
var home_spawn_position: Vector3 = Vector3(-42.0, 1.1, -24.0)

# Ownership & progression
var owned_vehicles: Array = [] # Array of { "id": String, "color": String }
var active_vehicle_id: String = ""
var owned_properties: Array = [] # Array of property_id
var property_furniture: Dictionary = {} # property_id -> Array of { "item_id": String, "pos": [x, y, z] }
var job_levels: Dictionary = {} # job_id -> int
var current_job_id: String = ""
var active_shift_job_id: String = ""
var shift_target_pos: Vector3 = Vector3.ZERO
var shift_step: int = 0

# Achievements & stats
var unlocked_achievements: Array = []
var messages: Array = []
var walk_meter_accum: float = 0.0
var drive_meter_accum: float = 0.0
var npcs_talked: Array = []

# Time & Weather (local offline clock)
var game_day: int = 1
var game_minutes: float = 8.0 * 60.0 # Starts at 08:00 AM
var current_weather: String = "Sunny" # Sunny, Cloudy, Rain
var _weather_timer: float = 0.0

# Graphics & Mobile Settings
var graphics_quality: String = "LOW" # Default LOW for 3GB RAM optimization
var camera_sensitivity: float = 1.0
var hud_scale: float = 1.0
var joystick_side_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	SaveManager.load_settings()
	reset_new_game(false)

func reset_new_game(reset_character: bool = true) -> void:
	if reset_character:
		player_name = "Alex Soul"
		skin_color = Color("#e2a885")
		hair_style = 0
		hair_color = Color("#1e293b")
		outfit_color = Color("#2563eb")
		has_glasses = false
		has_headphones = false
	health = 100.0
	energy = 100.0
	player_position = Vector3(-42.0, 1.1, -24.0)
	home_spawn_position = Vector3(-42.0, 1.1, -24.0)
	current_district = "Residential"
	owned_vehicles.clear()
	active_vehicle_id = ""
	owned_properties.clear()
	property_furniture.clear()
	job_levels.clear()
	current_job_id = ""
	active_shift_job_id = ""
	unlocked_achievements.clear()
	npcs_talked.clear()
	walk_meter_accum = 0.0
	drive_meter_accum = 0.0
	game_day = 1
	game_minutes = 8.0 * 60.0
	current_weather = "Sunny"
	messages = GameData.default_messages.duplicate(true)

	EconomyManager.reset()
	InventoryManager.reset()
	MissionManager.reset()
	stats_changed.emit()

func advance_time(delta_seconds: float) -> void:
	# 1 real second = 2 in-game minutes (12-minute full day cycle)
	var prev_min := int(game_minutes)
	game_minutes += delta_seconds * 2.0
	if game_minutes >= 1440.0:
		game_minutes -= 1440.0
		game_day += 1
		_on_new_in_game_day()
	if int(game_minutes) != prev_min:
		time_changed.emit(game_day, get_hour(), get_minute())

	_weather_timer += delta_seconds
	if _weather_timer >= 90.0:
		_weather_timer = 0.0
		_cycle_weather()

func _on_new_in_game_day() -> void:
	MissionManager.on_new_day(game_day)
	# Charge rent for rented properties
	for pid in owned_properties:
		var p := GameData.get_property_by_id(pid)
		if p.get("is_rental", false):
			var rent: int = int(p.get("rent_per_day", 150))
			if EconomyManager.spend_money(rent, "Daily Rent: " + p.get("name", ""), get_day_time_label()):
				push_notification("Paid %d SC daily rent." % rent)
			else:
				push_notification("Low funds for rent! Complete a job shift.")

func _cycle_weather() -> void:
	var options := ["Sunny", "Sunny", "Cloudy", "Rain"]
	var next_w: String = options[randi() % options.size()]
	if next_w != current_weather:
		current_weather = next_w
		AudioManager.set_rain_active(current_weather == "Rain")
		weather_changed.emit(current_weather)
		push_notification("Weather changed to " + current_weather)

func set_weather(w: String) -> void:
	current_weather = w
	AudioManager.set_rain_active(current_weather == "Rain")
	weather_changed.emit(current_weather)

func get_hour() -> int:
	return int(game_minutes / 60.0) % 24

func get_minute() -> int:
	return int(game_minutes) % 60

func get_time_period() -> String:
	var h := get_hour()
	if h >= 6 and h < 12:
		return "Morning"
	elif h >= 12 and h < 17:
		return "Afternoon"
	elif h >= 17 and h < 21:
		return "Evening"
	return "Night"

func get_day_time_label() -> String:
	return "Day %d %02d:%02d" % [game_day, get_hour(), get_minute()]

func update_district_from_position(pos: Vector3) -> void:
	var new_d := "Shopping"
	if pos.x < -22.0:
		new_d = "Residential"
	elif pos.x > 22.0:
		new_d = "Downtown"
	if new_d != current_district:
		current_district = new_d
		district_changed.emit(current_district)
		MissionManager.record_event("visit_district", current_district, 1)
		push_notification("Entered " + current_district + " District")

func modify_vitals(delta_health: float, delta_energy: float) -> void:
	health = clampf(health + delta_health, 0.0, 100.0)
	energy = clampf(energy + delta_energy, 0.0, 100.0)
	stats_changed.emit()

func rest_at_home() -> void:
	health = 100.0
	energy = 100.0
	game_minutes += 360.0 # Advance 6 hours
	if game_minutes >= 1440.0:
		game_minutes -= 1440.0
		game_day += 1
		_on_new_in_game_day()
	stats_changed.emit()
	time_changed.emit(game_day, get_hour(), get_minute())
	push_notification("Rested at home. Health & Energy restored!")

func buy_item(item_id: String) -> bool:
	var item := GameData.get_item_by_id(item_id)
	if item.is_empty():
		return false
	var price := int(item.get("price", 0))
	if not EconomyManager.spend_money(price, "Bought " + item.get("name", ""), get_day_time_label()):
		push_notification("Not enough Soul Coins!")
		return false
	InventoryManager.add_item(item_id, 1)
	var cat: String = item.get("category", "")
	if cat == "clothing":
		outfit_color = Color(item.get("color", "#2563eb"))
	elif item_id == "elec_headphones":
		has_headphones = true
	MissionManager.record_event("buy_category", cat, 1)
	AudioManager.play_chime()
	push_notification("Purchased " + item.get("name", ""))
	stats_changed.emit()
	return true

func use_item(item_id: String) -> bool:
	var item := GameData.get_item_by_id(item_id)
	if item.is_empty() or not InventoryManager.has_item(item_id):
		return false
	var cat: String = item.get("category", "")
	if cat == "food":
		InventoryManager.remove_item(item_id, 1)
		modify_vitals(float(item.get("health_restore", 0)), float(item.get("energy_restore", 0)))
		AudioManager.play_chime()
		push_notification("Consumed " + item.get("name", ""))
		return true
	elif cat == "clothing":
		outfit_color = Color(item.get("color", "#2563eb"))
		stats_changed.emit()
		push_notification("Equipped " + item.get("name", ""))
		return true
	elif item_id == "elec_headphones":
		has_headphones = not has_headphones
		stats_changed.emit()
		return true
	return false

func buy_vehicle(vehicle_id: String) -> bool:
	var v := GameData.get_vehicle_by_id(vehicle_id)
	if v.is_empty():
		return false
	for owned in owned_vehicles:
		if owned.get("id", "") == vehicle_id:
			push_notification("You already own this vehicle!")
			return false
	var price := int(v.get("price", 0))
	if not EconomyManager.spend_money(price, "Vehicle: " + v.get("name", ""), get_day_time_label()):
		push_notification("Insufficient Soul Coins for vehicle!")
		return false
	owned_vehicles.append({"id": vehicle_id, "color": v.get("default_color", "#38bdf8")})
	active_vehicle_id = vehicle_id
	MissionManager.record_event("own_vehicle", "any", 1)
	unlock_achievement("First Wheels")
	AudioManager.play_chime()
	push_notification("Bought " + v.get("name", "") + "! Check Garage.")
	return true

func customize_vehicle_color(vehicle_id: String, hex_color: String) -> void:
	for owned in owned_vehicles:
		if owned.get("id", "") == vehicle_id:
			owned["color"] = hex_color
			push_notification("Vehicle paint updated!")
			return

func acquire_property(prop_id: String) -> bool:
	if prop_id in owned_properties:
		return false
	var p := GameData.get_property_by_id(prop_id)
	if p.is_empty():
		return false
	var cost: int = int(p.get("rent_per_day", 150)) if p.get("is_rental", false) else int(p.get("purchase_price", 0))
	var label := "Rent: " if p.get("is_rental", false) else "Property: "
	if not EconomyManager.spend_money(cost, label + p.get("name", ""), get_day_time_label()):
		push_notification("Not enough Soul Coins for this property!")
		return false
	owned_properties.append(prop_id)
	property_furniture[prop_id] = []
	var door_arr: Array = p.get("door_position", [-42.0, 0.0, -34.0])
	home_spawn_position = Vector3(float(door_arr[0]), 1.1, float(door_arr[2]) + 3.0)
	MissionManager.record_event("own_property", prop_id, 1)
	unlock_achievement("Soul City Homeowner")
	AudioManager.play_chime()
	push_notification("Acquired " + p.get("name", "") + "!")
	return true

func place_furniture_in_property(prop_id: String, item_id: String) -> bool:
	if not (prop_id in owned_properties):
		return false
	if not InventoryManager.has_item(item_id):
		return false
	var list: Array = property_furniture.get(prop_id, [])
	var prop := GameData.get_property_by_id(prop_id)
	if list.size() >= int(prop.get("max_furniture", 10)):
		push_notification("Property furniture limit reached!")
		return false
	InventoryManager.remove_item(item_id, 1)
	var idx := list.size()
	var pos := [-3.5 + float(idx % 4) * 2.3, 0.0, -2.5 + float(idx / 4) * 2.5]
	list.append({"item_id": item_id, "pos": pos})
	property_furniture[prop_id] = list
	push_notification("Placed furniture inside property!")
	return true

func start_job_shift(job_id: String) -> bool:
	var job := GameData.get_job_by_id(job_id)
	if job.is_empty():
		return false
	var cost := float(job.get("energy_cost", 20))
	if energy < cost:
		push_notification("Too tired! Eat food or rest at home.")
		return false
	current_job_id = job_id
	active_shift_job_id = job_id
	shift_step = 0
	var pos_arr: Array = job.get("position", [0.0, 0.0, 0.0])
	var t_type: String = job.get("task_type", "")
	if t_type == "waypoint_delivery":
		shift_target_pos = Vector3(-44.0, 0.0, -20.0)
	elif t_type == "waypoint_taxi":
		shift_target_pos = Vector3(-48.0, 0.0, 12.0)
	elif t_type == "property_tour":
		shift_target_pos = Vector3(50.0, 0.0, -20.0)
	else:
		shift_target_pos = Vector3(float(pos_arr[0]), 0.0, float(pos_arr[2]))
	active_job_changed.emit()
	push_notification("Shift started: " + job.get("title", "") + ". Follow the blue job beacon!")
	return true

func complete_active_shift() -> void:
	if active_shift_job_id == "":
		return
	var job := GameData.get_job_by_id(active_shift_job_id)
	var lvl := int(job_levels.get(active_shift_job_id, 1))
	var base_pay := int(job.get("base_salary", 200))
	var bonus := 1.0 + float(lvl - 1) * 0.2
	if active_shift_job_id == "job_office" and InventoryManager.has_item("elec_laptop"):
		bonus += 0.15
	var payout := int(round(float(base_pay) * bonus))
	modify_vitals(0.0, -float(job.get("energy_cost", 20)))
	EconomyManager.add_money(payout, "Salary: " + job.get("title", ""), get_day_time_label())
	job_levels[active_shift_job_id] = mini(lvl + 1, 10)
	MissionManager.record_event("complete_shift", "any", 1)
	if active_shift_job_id in ["job_delivery", "job_taxi"]:
		MissionManager.record_event("complete_shift", "driving_job", 1)
	unlock_achievement("Hard Worker")
	AudioManager.play_chime()
	push_notification("Shift complete! Earned %d SC (Career Lv %d)" % [payout, job_levels[active_shift_job_id]])
	active_shift_job_id = ""
	active_job_changed.emit()

func record_movement_distance(meters: float, is_driving: bool) -> void:
	if is_driving:
		drive_meter_accum += meters
		if drive_meter_accum >= 25.0:
			var whole := int(drive_meter_accum)
			drive_meter_accum -= float(whole)
			MissionManager.record_event("drive_distance", "any", whole)
	else:
		walk_meter_accum += meters
		if walk_meter_accum >= 20.0:
			var whole := int(walk_meter_accum)
			walk_meter_accum -= float(whole)
			MissionManager.record_event("walk_distance", "any", whole)

func record_npc_talk(npc_id: String) -> void:
	if not (npc_id in npcs_talked):
		npcs_talked.append(npc_id)
		MissionManager.record_event("talk_npc", "any", 1)

func unlock_achievement(title: String) -> void:
	if not (title in unlocked_achievements):
		unlocked_achievements.append(title)
		achievement_unlocked.emit(title)

func set_graphics_quality(q: String) -> void:
	graphics_quality = q
	graphics_changed.emit(q)
	SaveManager.save_settings()

func push_notification(text: String) -> void:
	notification_pushed.emit(text)

func serialize() -> Dictionary:
	return {
		"player_name": player_name,
		"skin_color": skin_color.to_html(false),
		"hair_style": hair_style,
		"hair_color": hair_color.to_html(false),
		"outfit_color": outfit_color.to_html(false),
		"has_glasses": has_glasses,
		"has_headphones": has_headphones,
		"health": health,
		"energy": energy,
		"player_position": [player_position.x, player_position.y, player_position.z],
		"home_spawn_position": [home_spawn_position.x, home_spawn_position.y, home_spawn_position.z],
		"current_district": current_district,
		"owned_vehicles": owned_vehicles.duplicate(true),
		"active_vehicle_id": active_vehicle_id,
		"owned_properties": owned_properties.duplicate(),
		"property_furniture": property_furniture.duplicate(true),
		"job_levels": job_levels.duplicate(true),
		"current_job_id": current_job_id,
		"unlocked_achievements": unlocked_achievements.duplicate(),
		"npcs_talked": npcs_talked.duplicate(),
		"game_day": game_day,
		"game_minutes": game_minutes,
		"current_weather": current_weather
	}

func deserialize(data: Dictionary) -> void:
	player_name = str(data.get("player_name", "Alex Soul"))
	skin_color = Color(str(data.get("skin_color", "e2a885")))
	hair_style = int(data.get("hair_style", 0))
	hair_color = Color(str(data.get("hair_color", "1e293b")))
	outfit_color = Color(str(data.get("outfit_color", "2563eb")))
	has_glasses = bool(data.get("has_glasses", false))
	has_headphones = bool(data.get("has_headphones", false))
	health = float(data.get("health", 100.0))
	energy = float(data.get("energy", 100.0))
	var pp: Array = data.get("player_position", [-42.0, 1.1, -24.0])
	if pp.size() == 3:
		player_position = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
	var hs: Array = data.get("home_spawn_position", [-42.0, 1.1, -24.0])
	if hs.size() == 3:
		home_spawn_position = Vector3(float(hs[0]), float(hs[1]), float(hs[2]))
	current_district = str(data.get("current_district", "Residential"))
	owned_vehicles = data.get("owned_vehicles", []).duplicate(true)
	active_vehicle_id = str(data.get("active_vehicle_id", ""))
	owned_properties = data.get("owned_properties", []).duplicate()
	property_furniture = data.get("property_furniture", {}).duplicate(true)
	job_levels = data.get("job_levels", {}).duplicate(true)
	current_job_id = str(data.get("current_job_id", ""))
	unlocked_achievements = data.get("unlocked_achievements", []).duplicate()
	npcs_talked = data.get("npcs_talked", []).duplicate()
	game_day = int(data.get("game_day", 1))
	game_minutes = float(data.get("game_minutes", 480.0))
	set_weather(str(data.get("current_weather", "Sunny")))
	stats_changed.emit()

func serialize_settings() -> Dictionary:
	return {
		"graphics_quality": graphics_quality,
		"camera_sensitivity": camera_sensitivity,
		"hud_scale": hud_scale,
		"music_volume": AudioManager.music_volume,
		"sfx_volume": AudioManager.sfx_volume
	}

func deserialize_settings(data: Dictionary) -> void:
	graphics_quality = str(data.get("graphics_quality", "LOW"))
	camera_sensitivity = float(data.get("camera_sensitivity", 1.0))
	hud_scale = float(data.get("hud_scale", 1.0))
	AudioManager.set_volumes(
		float(data.get("music_volume", 0.7)),
		float(data.get("sfx_volume", 0.85))
	)
