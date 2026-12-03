extends Control

signal finished

var _name_input: LineEdit
var _hair_btn: Button
var _glasses_btn: Button
var _headphones_btn: Button

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func open_editor() -> void:
	visible = true
	_name_input.text = GameManager.player_name
	_refresh_labels()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -360
	panel.offset_right = 360
	panel.offset_top = -270
	panel.offset_bottom = 270
	UITheme.style_panel(panel, 18)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "CHARACTER CUSTOMIZATION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#38bdf8"))
	title.add_theme_font_size_override("font_size", 24)
	vb.add_child(title)

	_name_input = LineEdit.new()
	_name_input.placeholder_text = "Enter Character Name"
	_name_input.custom_minimum_size = Vector2(0, 48)
	_name_input.text_changed.connect(func(txt: String) -> void: GameManager.player_name = txt if txt.strip_edges() != "" else "Alex Soul")
	vb.add_child(_name_input)

	_add_color_row(vb, "Skin Tone", ["#f2c9ac", "#e2a885", "#b97a57", "#7c4a32"], func(c: Color) -> void:
		GameManager.skin_color = c
		GameManager.stats_changed.emit()
	)
	_add_color_row(vb, "Hair Color", ["#1e293b", "#78350f", "#f59e0b", "#38bdf8"], func(c: Color) -> void:
		GameManager.hair_color = c
		GameManager.stats_changed.emit()
	)
	_add_color_row(vb, "Outfit Color", ["#2563eb", "#dc2626", "#10b981", "#7c3aed"], func(c: Color) -> void:
		GameManager.outfit_color = c
		GameManager.stats_changed.emit()
	)

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	vb.add_child(toggles)

	_hair_btn = Button.new()
	_hair_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hair_btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(_hair_btn, false)
	_hair_btn.pressed.connect(func() -> void:
		GameManager.hair_style = (GameManager.hair_style + 1) % 3
		GameManager.stats_changed.emit()
		_refresh_labels()
	)
	toggles.add_child(_hair_btn)

	_glasses_btn = Button.new()
	_glasses_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_glasses_btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(_glasses_btn, false)
	_glasses_btn.pressed.connect(func() -> void:
		GameManager.has_glasses = not GameManager.has_glasses
		GameManager.stats_changed.emit()
		_refresh_labels()
	)
	toggles.add_child(_glasses_btn)

	_headphones_btn = Button.new()
	_headphones_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_headphones_btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_button(_headphones_btn, false)
	_headphones_btn.pressed.connect(func() -> void:
		GameManager.has_headphones = not GameManager.has_headphones
		GameManager.stats_changed.emit()
		_refresh_labels()
	)
	toggles.add_child(_headphones_btn)

	var done := Button.new()
	done.text = "Done & Apply"
	done.custom_minimum_size = Vector2(0, 56)
	UITheme.style_button(done, true)
	done.pressed.connect(func() -> void:
		AudioManager.play_click()
		visible = false
		finished.emit()
	)
	vb.add_child(done)

func _add_color_row(parent: VBoxContainer, label_txt: String, hexes: Array, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size = Vector2(140, 44)
	row.add_child(l)
	for h in hexes:
		var b := Button.new()
		b.text = "Select"
		b.modulate = Color(h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(80, 44)
		var col := Color(h)
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			cb.call(col)
		)
		row.add_child(b)
	parent.add_child(row)

func _refresh_labels() -> void:
	_hair_btn.text = "Hair Style %d" % (GameManager.hair_style + 1)
	_glasses_btn.text = "Glasses: %s" % ("ON" if GameManager.has_glasses else "OFF")
	_headphones_btn.text = "Headphones: %s" % ("ON" if GameManager.has_headphones else "OFF")
