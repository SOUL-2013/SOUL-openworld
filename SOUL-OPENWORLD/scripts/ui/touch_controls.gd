extends Control

signal jump_pressed
signal interact_pressed
signal vehicle_toggle_pressed
signal camera_cycle_pressed
signal open_phone_app(app_name: String)
signal pause_pressed
signal camera_swiped(delta_xy: Vector2)

# State updated by GameWorld
var is_driving_mode: bool = false
var speed_kmh: int = 0
var interact_prompt: String = ""

# Touch Joystick state
var _joy_touch_index: int = -1
var _joy_center: Vector2 = Vector2(140, 560)
var _joy_knob: Vector2 = Vector2(140, 560)
var _joy_radius: float = 68.0
var move_vector: Vector2 = Vector2.ZERO

# Camera Swipe state
var _cam_touch_index: int = -1
var _last_cam_pos: Vector2 = Vector2.ZERO

# Driving touch states
var steer_left_held: bool = false
var steer_right_held: bool = false
var accel_held: bool = false
var brake_held: bool = false
var handbrake_held: bool = false
var run_held: bool = false

# UI nodes
var _coins_label: Label
var _vitals_label: Label
var _clock_label: Label
var _mission_label: Label
var _toast_label: Label
var _toast_timer: float = 0.0
var _interact_btn: Button
var _vehicle_btn: Button
var _run_btn: Button
var _on_foot_group: Control
var _driving_group: Control
var _speed_label: Label
var _minimap: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_hud()
	_connect_signals()
	_refresh_all()

func _connect_signals() -> void:
	EconomyManager.balance_changed.connect(func(_b: int) -> void: _refresh_all())
	GameManager.stats_changed.connect(_refresh_all)
	GameManager.time_changed.connect(func(_d: int, _h: int, _m: int) -> void: _refresh_clock())
	GameManager.district_changed.connect(func(_dn: String) -> void: _refresh_clock())
	GameManager.weather_changed.connect(func(_w: String) -> void: _refresh_clock())
	MissionManager.missions_updated.connect(_refresh_mission)
	GameManager.notification_pushed.connect(show_toast)

func _build_hud() -> void:
	# Top-Left Status Panel (Coins, Health, Energy, Time)
	var top_left := PanelContainer.new()
	top_left.position = Vector2(18, 14)
	top_left.custom_minimum_size = Vector2(360, 88)
	UITheme.style_panel(top_left, 12)
	add_child(top_left)

	var tl_vbox := VBoxContainer.new()
	top_left.add_child(tl_vbox)

	_coins_label = Label.new()
	_coins_label.add_theme_color_override("font_color", Color("#38bdf8"))
	_coins_label.add_theme_font_size_override("font_size", 20)
	tl_vbox.add_child(_coins_label)

	_vitals_label = Label.new()
	_vitals_label.add_theme_color_override("font_color", Color("#e2e8f0"))
	_vitals_label.add_theme_font_size_override("font_size", 15)
	tl_vbox.add_child(_vitals_label)

	_clock_label = Label.new()
	_clock_label.add_theme_color_override("font_color", Color("#94a3b8"))
	_clock_label.add_theme_font_size_override("font_size", 14)
	tl_vbox.add_child(_clock_label)

	# Top-Center Active Mission Banner
	var mission_panel := PanelContainer.new()
	mission_panel.anchor_left = 0.5
	mission_panel.anchor_right = 0.5
	mission_panel.offset_left = -220
	mission_panel.offset_right = 220
	mission_panel.offset_top = 14
	mission_panel.offset_bottom = 78
	UITheme.style_panel(mission_panel, 12)
	add_child(mission_panel)

	_mission_label = Label.new()
	_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mission_label.add_theme_color_override("font_color", Color("#f1f5f9"))
	_mission_label.add_theme_font_size_override("font_size", 14)
	mission_panel.add_child(_mission_label)

	# Top-Right Utility Bar + Minimap
	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -430
	top_right.offset_right = -18
	top_right.offset_top = 14
	top_right.offset_bottom = 72
	top_right.add_theme_constant_override("separation", 8)
	add_child(top_right)

	for pair in [["Map", "map"], ["Bag", "inventory"], ["Phone", "home"], ["Missions", "missions"], ["Pause", "pause"]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(76, 54)
		UITheme.style_button(b, pair[1] == "home")
		var action_key: String = pair[1]
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			if action_key == "pause":
				pause_pressed.emit()
			else:
				open_phone_app.emit(action_key)
		)
		top_right.add_child(b)

	# Minimap widget (Top-Right below utility buttons)
	var mini_panel := PanelContainer.new()
	mini_panel.anchor_left = 1.0
	mini_panel.anchor_right = 1.0
	mini_panel.offset_left = -168
	mini_panel.offset_right = -18
	mini_panel.offset_top = 82
	mini_panel.offset_bottom = 222
	UITheme.style_panel(mini_panel, 10)
	add_child(mini_panel)

	_minimap = MinimapControl.new()
	_minimap.custom_minimum_size = Vector2(130, 120)
	mini_panel.add_child(_minimap)

	# Center Toast Notification
	_toast_label = Label.new()
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.offset_left = -260
	_toast_label.offset_right = 260
	_toast_label.offset_top = 88
	_toast_label.offset_bottom = 122
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_color_override("font_color", Color("#38bdf8"))
	_toast_label.add_theme_font_size_override("font_size", 17)
	_toast_label.visible = false
	add_child(_toast_label)

	# ON-FOOT RIGHT TOUCH BUTTONS
	_on_foot_group = Control.new()
	_on_foot_group.set_anchors_preset(Control.PRESET_FULL_RECT)
	_on_foot_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_on_foot_group)

	var jump_btn := _make_action_btn("JUMP", Vector2(-120, -130), Vector2(96, 96), true)
	jump_btn.pressed.connect(func() -> void: jump_pressed.emit())
	_on_foot_group.add_child(jump_btn)

	_run_btn = _make_action_btn("RUN", Vector2(-230, -110), Vector2(88, 76), false)
	_run_btn.toggle_mode = true
	_run_btn.toggled.connect(func(on: bool) -> void: run_held = on)
	_on_foot_group.add_child(_run_btn)

	_interact_btn = _make_action_btn("INTERACT", Vector2(-235, -210), Vector2(195, 64), true)
	_interact_btn.pressed.connect(func() -> void: interact_pressed.emit())
	_on_foot_group.add_child(_interact_btn)

	_vehicle_btn = _make_action_btn("DRIVE", Vector2(-120, -290), Vector2(96, 66), false)
	_vehicle_btn.pressed.connect(func() -> void: vehicle_toggle_pressed.emit())
	_on_foot_group.add_child(_vehicle_btn)

	var cam_btn := _make_action_btn("CAM", Vector2(-230, -290), Vector2(88, 66), false)
	cam_btn.pressed.connect(func() -> void: camera_cycle_pressed.emit())
	_on_foot_group.add_child(cam_btn)

	# DRIVING TOUCH CONTROLS
	_driving_group = Control.new()
	_driving_group.set_anchors_preset(Control.PRESET_FULL_RECT)
	_driving_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_driving_group.visible = false
	add_child(_driving_group)

	var left_btn := _make_hold_btn("< LEFT", Vector2(40, -140), Vector2(120, 100), true)
	left_btn.anchor_left = 0.0
	left_btn.anchor_right = 0.0
	left_btn.button_down.connect(func() -> void: steer_left_held = true)
	left_btn.button_up.connect(func() -> void: steer_left_held = false)
	_driving_group.add_child(left_btn)

	var right_btn := _make_hold_btn("RIGHT >", Vector2(175, -140), Vector2(120, 100), true)
	right_btn.anchor_left = 0.0
	right_btn.anchor_right = 0.0
	right_btn.button_down.connect(func() -> void: steer_right_held = true)
	right_btn.button_up.connect(func() -> void: steer_right_held = false)
	_driving_group.add_child(right_btn)

	var gas_btn := _make_action_btn("GAS", Vector2(-130, -160), Vector2(106, 125), true)
	gas_btn.button_down.connect(func() -> void: accel_held = true)
	gas_btn.button_up.connect(func() -> void: accel_held = false)
	_driving_group.add_child(gas_btn)

	var brk_btn := _make_action_btn("BRAKE", Vector2(-250, -135), Vector2(104, 96), false)
	brk_btn.button_down.connect(func() -> void: brake_held = true)
	brk_btn.button_up.connect(func() -> void: brake_held = false)
	_driving_group.add_child(brk_btn)

	var hbrk_btn := _make_action_btn("DRIFT", Vector2(-250, -230), Vector2(104, 72), false)
	hbrk_btn.button_down.connect(func() -> void: handbrake_held = true)
	hbrk_btn.button_up.connect(func() -> void: handbrake_held = false)
	_driving_group.add_child(hbrk_btn)

	var exit_btn := _make_action_btn("EXIT CAR", Vector2(-130, -265), Vector2(106, 66), false)
	exit_btn.pressed.connect(func() -> void: vehicle_toggle_pressed.emit())
	_driving_group.add_child(exit_btn)

	var dcam_btn := _make_action_btn("CAM", Vector2(-130, -340), Vector2(106, 56), false)
	dcam_btn.pressed.connect(func() -> void: camera_cycle_pressed.emit())
	_driving_group.add_child(dcam_btn)

	_speed_label = Label.new()
	_speed_label.anchor_left = 0.5
	_speed_label.anchor_right = 0.5
	_speed_label.anchor_top = 1.0
	_speed_label.anchor_bottom = 1.0
	_speed_label.offset_left = -90
	_speed_label.offset_right = 90
	_speed_label.offset_top = -70
	_speed_label.offset_bottom = -20
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.add_theme_color_override("font_color", Color("#38bdf8"))
	_speed_label.add_theme_font_size_override("font_size", 26)
	_driving_group.add_child(_speed_label)

func _make_action_btn(txt: String, offset_br: Vector2, sz: Vector2, accent: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset_br.x
	b.offset_top = offset_br.y
	b.offset_right = offset_br.x + sz.x
	b.offset_bottom = offset_br.y + sz.y
	UITheme.style_button(b, accent)
	return b

func _make_hold_btn(txt: String, offset_bl: Vector2, sz: Vector2, accent: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset_bl.x
	b.offset_top = offset_bl.y
	b.offset_right = offset_bl.x + sz.x
	b.offset_bottom = offset_bl.y + sz.y
	UITheme.style_button(b, accent)
	return b

func set_driving_mode(driving: bool) -> void:
	is_driving_mode = driving
	_on_foot_group.visible = not driving
	_driving_group.visible = driving
	if driving:
		move_vector = Vector2.ZERO
		_joy_touch_index = -1
	else:
		steer_left_held = false
		steer_right_held = false
		accel_held = false
		brake_held = false
		handbrake_held = false
	queue_redraw()

func set_interact_prompt(prompt: String) -> void:
	interact_prompt = prompt
	if prompt == "":
		_interact_btn.text = "INTERACT"
		_interact_btn.modulate = Color(0.75, 0.82, 0.9, 0.75)
	else:
		_interact_btn.text = prompt
		_interact_btn.modulate = Color.WHITE

func show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_timer = 3.2

func _refresh_all() -> void:
	_coins_label.text = "SOUL COINS: %d SC" % EconomyManager.soul_coins
	_vitals_label.text = "HP: %d%%   |   ENERGY: %d%%" % [int(GameManager.health), int(GameManager.energy)]
	_refresh_clock()
	_refresh_mission()

func _refresh_clock() -> void:
	_clock_label.text = "%s  •  %s  •  %s" % [GameManager.get_day_time_label(), GameManager.current_district, GameManager.current_weather]

func _refresh_mission() -> void:
	var m := MissionManager.get_primary_mission()
	if m.is_empty():
		_mission_label.text = "Free Roam: Explore Soul City!"
	else:
		_mission_label.text = "%s (%d/%d)\n%s" % [m.get("title", ""), int(m.get("progress", 0)), int(m.get("required_count", 1)), m.get("description", "")]

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
	if is_driving_mode and _speed_label:
		_speed_label.text = "%d KM/H" % speed_kmh
	if _minimap:
		_minimap.queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var view_size := get_viewport_rect().size
	_joy_center = Vector2(135.0, view_size.y - 135.0)

	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if not is_driving_mode and t.position.x < view_size.x * 0.42 and t.position.y > view_size.y * 0.45 and _joy_touch_index == -1:
				_joy_touch_index = t.index
				_update_joystick(t.position)
			elif t.position.x >= view_size.x * 0.38 and t.position.y > 90.0 and _cam_touch_index == -1:
				_cam_touch_index = t.index
				_last_cam_pos = t.position
		else:
			if t.index == _joy_touch_index:
				_joy_touch_index = -1
				move_vector = Vector2.ZERO
				_joy_knob = _joy_center
				queue_redraw()
			if t.index == _cam_touch_index:
				_cam_touch_index = -1

	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_touch_index and not is_driving_mode:
			_update_joystick(d.position)
		elif d.index == _cam_touch_index:
			camera_swiped.emit(d.position - _last_cam_pos)
			_last_cam_pos = d.position

func _update_joystick(touch_pos: Vector2) -> void:
	var delta := touch_pos - _joy_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	_joy_knob = _joy_center + delta
	move_vector = Vector2(delta.x / _joy_radius, delta.y / _joy_radius)
	queue_redraw()

func _draw() -> void:
	if is_driving_mode:
		return
	var view_size := get_viewport_rect().size
	var base_c := Vector2(135.0, view_size.y - 135.0)
	if _joy_touch_index == -1:
		_joy_knob = base_c
	draw_circle(base_c, _joy_radius, Color(0.08, 0.14, 0.24, 0.55))
	draw_arc(base_c, _joy_radius, 0.0, TAU, 36, Color(0.22, 0.74, 0.97, 0.75), 2.5)
	draw_circle(_joy_knob, 28.0, Color(0.22, 0.74, 0.97, 0.85))

class MinimapControl extends Control:
	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.09, 0.15, 0.95))
		# Roads cross
		draw_line(Vector2(0, s.y * 0.5), Vector2(s.x, s.y * 0.5), Color(0.3, 0.36, 0.45), 6.0)
		draw_line(Vector2(s.x * 0.25, 0), Vector2(s.x * 0.25, s.y), Color(0.3, 0.36, 0.45), 4.0)
		draw_line(Vector2(s.x * 0.5, 0), Vector2(s.x * 0.5, s.y), Color(0.3, 0.36, 0.45), 4.0)
		draw_line(Vector2(s.x * 0.75, 0), Vector2(s.x * 0.75, s.y), Color(0.3, 0.36, 0.45), 4.0)

		# Job beacon if active
		if GameManager.active_shift_job_id != "":
			var jpos := _world_to_mini(GameManager.shift_target_pos, s)
			draw_circle(jpos, 5.0, Color("#facc15"))

		# Player dot
		var ppos := _world_to_mini(GameManager.player_position, s)
		draw_circle(ppos, 5.0, Color("#38bdf8"))

	func _world_to_mini(wp: Vector3, s: Vector2) -> Vector2:
		var nx := clampf((wp.x + 85.0) / 170.0, 0.05, 0.95)
		var nz := clampf((wp.z + 60.0) / 120.0, 0.05, 0.95)
		return Vector2(nx * s.x, nz * s.y)
