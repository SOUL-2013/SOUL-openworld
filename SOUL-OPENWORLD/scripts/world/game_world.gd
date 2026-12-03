extends Node3D

@onready var city_builder: Node3D = $CityBuilder
@onready var interior_manager: Node3D = $InteriorManager
@onready var day_night_manager: Node = $DayNightManager
@onready var weather_manager: Node3D = $WeatherManager
@onready var vehicle_manager: Node3D = $VehicleManager
@onready var npc_manager: Node3D = $NPCManager
@onready var player: CharacterBody3D = $Player
@onready var player_camera: Node3D = $PlayerCamera
@onready var touch_hud: Control = $UILayer/TouchHUD
@onready var smartphone: Control = $UILayer/SmartphoneUI
@onready var pause_menu: Control = $UILayer/PauseMenu
@onready var character_editor: Control = $UILayer/CharacterCreatorUI

var _current_zone: Dictionary = {}
var _active_vehicle: Node3D = null
var _dialogue_popup: PanelContainer
var _dialogue_label: Label

func _ready() -> void:
	AudioManager.start_world_audio()
	weather_manager.follow_target = player

	city_builder.interactable_entered.connect(_on_zone_entered)
	city_builder.interactable_exited.connect(_on_zone_exited)

	touch_hud.jump_pressed.connect(func() -> void: player.trigger_jump())
	touch_hud.interact_pressed.connect(_on_interact_pressed)
	touch_hud.vehicle_toggle_pressed.connect(_on_vehicle_toggle_pressed)
	touch_hud.camera_cycle_pressed.connect(func() -> void: player_camera.cycle_camera_distance())
	touch_hud.camera_swiped.connect(func(d: Vector2) -> void: player_camera.rotate_by_touch(d))
	touch_hud.open_phone_app.connect(_open_phone_app)
	touch_hud.pause_pressed.connect(_open_pause_menu)

	smartphone.closed.connect(func() -> void: touch_hud.visible = true)
	smartphone.open_character_editor.connect(func() -> void: character_editor.open_editor())
	smartphone.summon_vehicle_requested.connect(_on_summon_vehicle)
	smartphone.enter_property_requested.connect(_on_enter_property)

	pause_menu.resumed.connect(func() -> void: touch_hud.visible = true)
	pause_menu.open_phone_app.connect(_open_phone_app)
	pause_menu.open_character.connect(func() -> void: character_editor.open_editor())
	pause_menu.return_to_main_menu.connect(func() -> void:
		SaveManager.save_game()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)

	character_editor.finished.connect(func() -> void: touch_hud.visible = true)

	_build_dialogue_popup()

func _build_dialogue_popup() -> void:
	_dialogue_popup = PanelContainer.new()
	_dialogue_popup.visible = false
	_dialogue_popup.anchor_left = 0.5
	_dialogue_popup.anchor_right = 0.5
	_dialogue_popup.anchor_top = 1.0
	_dialogue_popup.anchor_bottom = 1.0
	_dialogue_popup.offset_left = -300
	_dialogue_popup.offset_right = 300
	_dialogue_popup.offset_top = -170
	_dialogue_popup.offset_bottom = -40
	UITheme.style_panel(_dialogue_popup, 14)
	$UILayer.add_child(_dialogue_popup)

	var vb := VBoxContainer.new()
	_dialogue_popup.add_child(vb)
	_dialogue_label = Label.new()
	_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_label.add_theme_font_size_override("font_size", 17)
	vb.add_child(_dialogue_label)

	var ok := Button.new()
	ok.text = "OK"
	ok.custom_minimum_size = Vector2(100, 42)
	UITheme.style_button(ok, true)
	ok.pressed.connect(func() -> void: _dialogue_popup.visible = false)
	vb.add_child(ok)

func _process(_delta: float) -> void:
	if _active_vehicle:
		var steer := 0.0
		if touch_hud.steer_left_held:
			steer -= 1.0
		if touch_hud.steer_right_held:
			steer += 1.0
		var throttle := 0.0
		if touch_hud.accel_held:
			throttle += 1.0
		if touch_hud.brake_held:
			throttle -= 1.0
		_active_vehicle.input_steer = steer
		_active_vehicle.input_throttle = throttle
		_active_vehicle.input_handbrake = touch_hud.handbrake_held
		touch_hud.speed_kmh = _active_vehicle.get_speed_kmh()
	else:
		player.set_touch_move(touch_hud.move_vector)
		player.is_running = touch_hud.run_held

func _on_zone_entered(info: Dictionary) -> void:
	_current_zone = info
	touch_hud.set_interact_prompt(info.get("label", "Interact"))

func _on_zone_exited(info: Dictionary) -> void:
	if _current_zone.get("id", "") == info.get("id", ""):
		_current_zone = {}
		touch_hud.set_interact_prompt("")

func _on_interact_pressed() -> void:
	AudioManager.play_click()
	player.trigger_interact_anim()

	# Priority 1: Check nearby NPC to talk
	var near_npc := npc_manager.find_nearest_npc(player.global_position, 3.6)
	if near_npc and _current_zone.is_empty():
		var msg: String = near_npc.call("talk")
		_dialogue_label.text = "%s: \"%s\"" % [near_npc.npc_data.get("name", "Citizen"), msg]
		_dialogue_popup.visible = true
		return

	if _current_zone.is_empty():
		if near_npc:
			var msg2: String = near_npc.call("talk")
			_dialogue_label.text = "%s: \"%s\"" % [near_npc.npc_data.get("name", "Citizen"), msg2]
			_dialogue_popup.visible = true
		else:
			GameManager.push_notification("Move near a building ring, vehicle, or NPC to interact.")
		return

	var z_type: String = _current_zone.get("type", "")
	var z_id: String = _current_zone.get("id", "")
	match z_type:
		"property":
			if z_id in GameManager.owned_properties:
				_on_enter_property(z_id)
			else:
				_open_phone_app("properties")
		"shop":
			touch_hud.visible = false
			smartphone.open_app("shopping", z_id)
		"showroom":
			touch_hud.visible = false
			smartphone.open_app("shopping", "vehicles")
		"job":
			GameManager.start_job_shift(z_id)

func _on_vehicle_toggle_pressed() -> void:
	AudioManager.play_click()
	if _active_vehicle:
		_active_vehicle.set_occupied(false)
		player.set_driving_state(false, _active_vehicle)
		player_camera.set_follow_target(player)
		weather_manager.follow_target = player
		_active_vehicle = null
		touch_hud.set_driving_mode(false)
	else:
		var near_v: Node3D = vehicle_manager.find_nearest_vehicle(player)
		if near_v:
			_active_vehicle = near_v
			_active_vehicle.set_occupied(true)
			player.set_driving_state(true, _active_vehicle)
			player_camera.set_follow_target(_active_vehicle)
			weather_manager.follow_target = _active_vehicle
			touch_hud.set_driving_mode(true)
		else:
			GameManager.push_notification("No vehicle nearby. Buy or summon one from Phone -> Garage!")

func _on_summon_vehicle(vehicle_id: String) -> void:
	vehicle_manager.summon_owned_vehicle(vehicle_id, player.global_position)

func _on_enter_property(prop_id: String) -> void:
	if _active_vehicle:
		_on_vehicle_toggle_pressed()
	interior_manager.enter_property(prop_id, player)

func _open_phone_app(app_name: String) -> void:
	touch_hud.visible = false
	smartphone.open_app(app_name)

func _open_pause_menu() -> void:
	touch_hud.visible = false
	pause_menu.visible = true
