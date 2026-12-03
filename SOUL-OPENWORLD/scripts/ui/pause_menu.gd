extends Control

signal resumed
signal open_phone_app(app_name: String)
signal open_character
signal return_to_main_menu

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -270
	panel.offset_bottom = 270
	UITheme.style_panel(panel, 18)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#38bdf8"))
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)

	var buttons := [
		["Resume", "resume", true],
		["Map", "map", false],
		["Inventory", "inventory", false],
		["Missions", "missions", false],
		["Character", "character", false],
		["Save Game", "save", true],
		["Settings", "settings", false],
		["Main Menu", "main_menu", false]
	]
	for item in buttons:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(0, 50)
		UITheme.style_button(b, item[2])
		var act: String = item[1]
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			_handle_action(act)
		)
		vb.add_child(b)

func _handle_action(act: String) -> void:
	visible = false
	match act:
		"resume":
			resumed.emit()
		"save":
			if SaveManager.save_game():
				GameManager.push_notification("Game Saved Offline!")
			resumed.emit()
		"character":
			open_character.emit()
		"main_menu":
			return_to_main_menu.emit()
		_:
			open_phone_app.emit(act)
