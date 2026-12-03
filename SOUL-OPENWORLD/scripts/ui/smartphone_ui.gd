extends Control

signal closed
signal open_character_editor
signal summon_vehicle_requested(vehicle_id: String)
signal enter_property_requested(prop_id: String)

var _content_box: VBoxContainer
var _header_label: Label
var _current_app: String = "home"
var _shop_filter: String = "all"

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_shell()

func _build_shell() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -460
	frame.offset_right = 460
	frame.offset_top = -310
	frame.offset_bottom = 310
	UITheme.style_panel(frame, 24)
	add_child(frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	frame.add_child(root_vbox)

	# Phone Status / Header Bar
	var top_bar := HBoxContainer.new()
	root_vbox.add_child(top_bar)

	var home_btn := Button.new()
	home_btn.text = "< Apps"
	home_btn.custom_minimum_size = Vector2(96, 46)
	UITheme.style_button(home_btn, false)
	home_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_app("home")
	)
	top_bar.add_child(home_btn)

	_header_label = Label.new()
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_color_override("font_color", Color("#38bdf8"))
	_header_label.add_theme_font_size_override("font_size", 22)
	top_bar.add_child(_header_label)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(96, 46)
	UITheme.style_button(close_btn, true)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		visible = false
		closed.emit()
	)
	top_bar.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)

func open_app(app_name: String, extra_filter: String = "all") -> void:
	_current_app = app_name
	_shop_filter = extra_filter
	visible = true
	for c in _content_box.get_children():
		c.queue_free()

	match app_name:
		"home":
			_render_home_grid()
		"map":
			_render_map()
		"contacts":
			_render_contacts()
		"messages":
			_render_messages()
		"banking":
			_render_banking()
		"jobs":
			_render_jobs()
		"properties":
			_render_properties()
		"garage":
			_render_garage()
		"shopping":
			_render_shopping()
		"missions":
			_render_missions()
		"profile":
			_render_profile()
		"achievements":
			_render_achievements()
		"settings":
			_render_settings()
		"inventory":
			_render_inventory()

func _render_home_grid() -> void:
	_header_label.text = "SOUL PHONE  •  OFFLINE  •  %s" % GameManager.get_day_time_label()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_box.add_child(grid)

	var apps := [
		["City Map", "map"], ["Contacts", "contacts"], ["Messages", "messages"], ["Banking", "banking"],
		["Jobs", "jobs"], ["Properties", "properties"], ["Garage", "garage"], ["Shopping", "shopping"],
		["Missions", "missions"], ["Profile", "profile"], ["Achievements", "achievements"], ["Settings", "settings"]
	]
	for pair in apps:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(205, 86)
		UITheme.style_button(b, pair[1] in ["map", "jobs", "shopping"])
		var target: String = pair[1]
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			open_app(target)
		)
		grid.add_child(b)

func _render_map() -> void:
	_header_label.text = "SOUL CITY OFFLINE MAP"
	var map_canvas := FullOfflineMap.new()
	map_canvas.custom_minimum_size = Vector2(840, 400)
	_content_box.add_child(map_canvas)
	_add_info_label("Districts: West = Residential  |  Center = Shopping  |  East = Downtown\nBlue = You  |  Gold = Active Job Beacon  |  Green = Shops  |  Cyan = Properties")

func _render_contacts() -> void:
	_header_label.text = "CONTACTS"
	for npc in GameData.npcs:
		_add_card(
			"%s (%s)" % [npc.get("name", ""), npc.get("role", "")],
			"District: %s" % npc.get("district", ""),
			"Message",
			func() -> void:
				var lines: Array = npc.get("dialogues", ["Hello!"])
				GameManager.push_notification("%s: %s" % [npc.get("name", ""), str(lines[0])])
		)

func _render_messages() -> void:
	_header_label.text = "MESSAGES (OFFLINE INBOX)"
	for msg in GameManager.messages:
		_add_info_label("[%s] %s\n%s" % [msg.get("sender", ""), msg.get("subject", ""), msg.get("body", "")])

func _render_banking() -> void:
	_header_label.text = "SOUL BANK  •  BALANCE: %d SC" % EconomyManager.soul_coins
	_add_info_label("Total Earned: %d SC   |   Total Spent: %d SC" % [EconomyManager.total_earned, EconomyManager.total_spent])
	for tx in EconomyManager.transactions:
		var sign_txt := "+" if tx.get("type", "") == "income" else "-"
		_add_info_label("%s%d SC  —  %s (%s)" % [sign_txt, int(tx.get("amount", 0)), tx.get("reason", ""), tx.get("time", "")])

func _render_jobs() -> void:
	_header_label.text = "CAREERS & JOBS"
	for job in GameData.jobs:
		var jid: String = job.get("id", "")
		var lvl := int(GameManager.job_levels.get(jid, 1))
		var pay := int(round(float(job.get("base_salary", 200)) * (1.0 + float(lvl - 1) * 0.2)))
		_add_card(
			"%s (Lv %d) — %d SC" % [job.get("title", ""), lvl, pay],
			"%s District • %s" % [job.get("district", ""), job.get("description", "")],
			"Start Shift",
			func() -> void:
				if GameManager.start_job_shift(jid):
					visible = false
					closed.emit()
		)

func _render_properties() -> void:
	_header_label.text = "REAL ESTATE & PROPERTIES"
	for prop in GameData.properties:
		var pid: String = prop.get("id", "")
		var owned := pid in GameManager.owned_properties
		var price_txt := ("Rent %d SC/day" % int(prop.get("rent_per_day", 150))) if prop.get("is_rental", false) else ("%d SC" % int(prop.get("purchase_price", 0)))
		var btn_txt := "Enter Home" if owned else ("Rent" if prop.get("is_rental", false) else "Buy")
		_add_card(
			"%s (%s)" % [prop.get("name", ""), "OWNED" if owned else price_txt],
			"%s District • %s" % [prop.get("district", ""), prop.get("description", "")],
			btn_txt,
			func() -> void:
				if owned:
					visible = false
					closed.emit()
					enter_property_requested.emit(pid)
				else:
					if GameManager.acquire_property(pid):
						open_app("properties")
		)

func _render_garage() -> void:
	_header_label.text = "VEHICLE GARAGE"
	if GameManager.owned_vehicles.is_empty():
		_add_info_label("Your garage is empty. Visit the Vehicle Showroom in Shopping app to buy a scooter or car!")
		return
	for owned in GameManager.owned_vehicles:
		var vid: String = owned.get("id", "")
		var v := GameData.get_vehicle_by_id(vid)
		var row := _add_card(
			"%s (%s)" % [v.get("name", ""), v.get("type", "")],
			"Top Speed: %d | Paint: %s" % [int(v.get("top_speed", 20) * 3.6), owned.get("color", "")],
			"Summon",
			func() -> void:
				visible = false
				closed.emit()
				summon_vehicle_requested.emit(vid)
		)
		var color_bar := HBoxContainer.new()
		for hex in ["#38bdf8", "#ef4444", "#10b981", "#f59e0b", "#1e293b", "#f8fafc"]:
			var cb := Button.new()
			cb.text = "Paint"
			cb.modulate = Color(hex)
			cb.custom_minimum_size = Vector2(74, 40)
			var chosen: String = hex
			cb.pressed.connect(func() -> void:
				GameManager.customize_vehicle_color(vid, chosen)
				open_app("garage")
			)
			color_bar.add_child(cb)
		row.add_child(color_bar)

func _render_shopping() -> void:
	_header_label.text = "SOUL CITY SHOPS  •  %d SC" % EconomyManager.soul_coins
	var tabs := HBoxContainer.new()
	for pair in [["All", "all"], ["Clothes", "Clothing Store"], ["Food", "Cafe & Restaurant"], ["Market", "Supermarket"], ["Tech", "Electronics Shop"], ["Furniture", "Furniture Store"], ["Vehicles", "vehicles"]]:
		var tb := Button.new()
		tb.text = pair[0]
		tb.custom_minimum_size = Vector2(105, 44)
		UITheme.style_button(tb, _shop_filter == pair[1])
		var f: String = pair[1]
		tb.pressed.connect(func() -> void: open_app("shopping", f))
		tabs.add_child(tb)
	_content_box.add_child(tabs)

	if _shop_filter == "vehicles":
		for v in GameData.vehicles:
			var vid: String = v.get("id", "")
			_add_card(
				"%s (%s) — %d SC" % [v.get("name", ""), v.get("type", ""), int(v.get("price", 0))],
				v.get("description", ""),
				"Buy Vehicle",
				func() -> void:
					if GameManager.buy_vehicle(vid):
						open_app("garage")
			)
		return

	for item in GameData.items:
		if _shop_filter != "all" and item.get("shop", "") != _shop_filter:
			continue
		var iid: String = item.get("id", "")
		_add_card(
			"%s — %d SC" % [item.get("name", ""), int(item.get("price", 0))],
			"%s • %s" % [item.get("shop", ""), item.get("description", "")],
			"Buy",
			func() -> void:
				GameManager.buy_item(iid)
				open_app("shopping", _shop_filter)
		)

func _render_inventory() -> void:
	_header_label.text = "INVENTORY & FURNITURE"
	var items := InventoryManager.get_items_by_category("")
	if items.is_empty():
		_add_info_label("Your bag is empty. Visit shops to buy food, clothes, electronics, or furniture.")
		return
	for item in items:
		var iid: String = item.get("id", "")
		var cat: String = item.get("category", "")
		var btn_label := "Place Home" if cat == "furniture" else ("Eat" if cat == "food" else "Equip")
		_add_card(
			"%s (x%d)" % [item.get("name", ""), int(item.get("quantity", 1))],
			item.get("description", ""),
			btn_label,
			func() -> void:
				if cat == "furniture":
					if GameManager.owned_properties.is_empty():
						GameManager.push_notification("Rent or buy a property first!")
					else:
						GameManager.place_furniture_in_property(GameManager.owned_properties[0], iid)
				else:
					GameManager.use_item(iid)
				open_app("inventory")
		)

func _render_missions() -> void:
	_header_label.text = "MISSIONS & STORYLINE"
	for m in MissionManager.get_all_missions_with_state():
		var status := "COMPLETED" if m.get("completed", false) else ("ACTIVE" if m.get("active", false) else "LOCKED")
		_add_info_label("[%s • %s] %s (%d/%d) — Reward: %d SC\n%s" % [
			m.get("category", ""), status, m.get("title", ""),
			int(m.get("progress", 0)), int(m.get("required_count", 1)),
			int(m.get("reward_coins", 0)), m.get("description", "")
		])

func _render_profile() -> void:
	_header_label.text = "PLAYER PROFILE"
	_add_info_label("Name: %s\nDistrict: %s\nHealth: %d%%  |  Energy: %d%%\nOwned Vehicles: %d  |  Owned Properties: %d" % [
		GameManager.player_name, GameManager.current_district, int(GameManager.health), int(GameManager.energy),
		GameManager.owned_vehicles.size(), GameManager.owned_properties.size()
	])
	var edit_btn := Button.new()
	edit_btn.text = "Customize Character Appearance"
	edit_btn.custom_minimum_size = Vector2(280, 56)
	UITheme.style_button(edit_btn, true)
	edit_btn.pressed.connect(func() -> void:
		visible = false
		open_character_editor.emit()
	)
	_content_box.add_child(edit_btn)

func _render_achievements() -> void:
	_header_label.text = "ACHIEVEMENTS"
	var all_ach := ["First Wheels", "Soul City Homeowner", "Hard Worker"]
	for a in all_ach:
		var unlocked := a in GameManager.unlocked_achievements
		_add_info_label("%s  —  %s" % [a, "UNLOCKED" if unlocked else "Locked"])

func _render_settings() -> void:
	_header_label.text = "MOBILE PERFORMANCE & SETTINGS"
	var q_row := HBoxContainer.new()
	var q_lbl := Label.new()
	q_lbl.text = "Graphics Quality (%s): " % GameManager.graphics_quality
	q_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_row.add_child(q_lbl)
	for tier in ["LOW", "MEDIUM", "HIGH"]:
		var b := Button.new()
		b.text = tier
		b.custom_minimum_size = Vector2(100, 48)
		UITheme.style_button(b, GameManager.graphics_quality == tier)
		var t: String = tier
		b.pressed.connect(func() -> void:
			GameManager.set_graphics_quality(t)
			open_app("settings")
		)
		q_row.add_child(b)
	_content_box.add_child(q_row)

	var w_row := HBoxContainer.new()
	var w_lbl := Label.new()
	w_lbl.text = "Weather (%s): " % GameManager.current_weather
	w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_row.add_child(w_lbl)
	for w in ["Sunny", "Cloudy", "Rain"]:
		var wb := Button.new()
		wb.text = w
		wb.custom_minimum_size = Vector2(100, 48)
		UITheme.style_button(wb, GameManager.current_weather == w)
		var wn: String = w
		wb.pressed.connect(func() -> void:
			GameManager.set_weather(wn)
			open_app("settings")
		)
		w_row.add_child(wb)
	_content_box.add_child(w_row)

	_add_slider_row("Camera Sensitivity", 0.4, 2.0, GameManager.camera_sensitivity, func(val: float) -> void:
		GameManager.camera_sensitivity = val
		SaveManager.save_settings()
	)
	_add_slider_row("Music Volume", 0.0, 1.0, AudioManager.music_volume, func(val: float) -> void:
		AudioManager.set_volumes(val, AudioManager.sfx_volume)
		SaveManager.save_settings()
	)
	_add_slider_row("SFX Volume", 0.0, 1.0, AudioManager.sfx_volume, func(val: float) -> void:
		AudioManager.set_volumes(AudioManager.music_volume, val)
		SaveManager.save_settings()
	)

func _add_slider_row(title: String, min_v: float, max_v: float, current: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = "%s: %.2f" % [title, current]
	l.custom_minimum_size = Vector2(240, 40)
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.05
	sl.value = current
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(260, 40)
	sl.value_changed.connect(func(v: float) -> void:
		l.text = "%s: %.2f" % [title, v]
		on_change.call(v)
	)
	row.add_child(sl)
	_content_box.add_child(row)

func _add_card(title: String, sub: String, btn_text: String, on_click: Callable) -> VBoxContainer:
	var panel := PanelContainer.new()
	UITheme.style_panel(panel, 12)
	var wrapper := VBoxContainer.new()
	panel.add_child(wrapper)

	var h := HBoxContainer.new()
	wrapper.add_child(h)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := Label.new()
	t.text = title
	t.add_theme_color_override("font_color", Color("#f8fafc"))
	t.add_theme_font_size_override("font_size", 18)
	vb.add_child(t)
	var s := Label.new()
	s.text = sub
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_color_override("font_color", Color("#94a3b8"))
	s.add_theme_font_size_override("font_size", 14)
	vb.add_child(s)
	h.add_child(vb)

	var b := Button.new()
	b.text = btn_text
	b.custom_minimum_size = Vector2(130, 52)
	UITheme.style_button(b, true)
	b.pressed.connect(func() -> void:
		AudioManager.play_click()
		on_click.call()
	)
	h.add_child(b)
	_content_box.add_child(panel)
	return wrapper

func _add_info_label(text: String) -> void:
	var panel := PanelContainer.new()
	UITheme.style_panel(panel, 10)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color("#e2e8f0"))
	l.add_theme_font_size_override("font_size", 15)
	panel.add_child(l)
	_content_box.add_child(panel)

class FullOfflineMap extends Control:
	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.08, 0.14, 1.0))
		# District zones
		draw_rect(Rect2(Vector2(0, 0), Vector2(s.x * 0.34, s.y)), Color(0.10, 0.16, 0.28, 0.45))
		draw_rect(Rect2(Vector2(s.x * 0.34, 0), Vector2(s.x * 0.32, s.y)), Color(0.08, 0.20, 0.32, 0.45))
		draw_rect(Rect2(Vector2(s.x * 0.66, 0), Vector2(s.x * 0.34, s.y)), Color(0.12, 0.14, 0.24, 0.45))
		# Roads
		draw_line(Vector2(0, s.y * 0.5), Vector2(s.x, s.y * 0.5), Color(0.28, 0.35, 0.45), 14.0)
		draw_line(Vector2(s.x * 0.28, 0), Vector2(s.x * 0.28, s.y), Color(0.28, 0.35, 0.45), 10.0)
		draw_line(Vector2(s.x * 0.50, 0), Vector2(s.x * 0.50, s.y), Color(0.28, 0.35, 0.45), 10.0)
		draw_line(Vector2(s.x * 0.72, 0), Vector2(s.x * 0.72, s.y), Color(0.28, 0.35, 0.45), 10.0)

		# Properties (Cyan)
		for p in GameData.properties:
			var dp: Array = p.get("door_position", [0, 0, 0])
			draw_circle(_w2m(Vector3(float(dp[0]), 0, float(dp[2])), s), 7.0, Color("#22d3ee"))
		# Jobs (Indigo)
		for j in GameData.jobs:
			var jp: Array = j.get("position", [0, 0, 0])
			draw_circle(_w2m(Vector3(float(jp[0]), 0, float(jp[2])), s), 6.0, Color("#818cf8"))
		# Active Job Beacon (Gold)
		if GameManager.active_shift_job_id != "":
			draw_circle(_w2m(GameManager.shift_target_pos, s), 9.0, Color("#facc15"))
		# Player (Bright Blue)
		draw_circle(_w2m(GameManager.player_position, s), 9.0, Color("#38bdf8"))

	func _w2m(wp: Vector3, s: Vector2) -> Vector2:
		return Vector2(clampf((wp.x + 85.0) / 170.0, 0.04, 0.96) * s.x, clampf((wp.z + 60.0) / 120.0, 0.04, 0.96) * s.y)
