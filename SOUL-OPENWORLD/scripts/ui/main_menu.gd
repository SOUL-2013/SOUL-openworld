extends Control

const CharacterCreatorScript = preload("res://scripts/ui/character_creator_ui.gd")

var _continue_btn: Button
var _sub_panel: PanelContainer
var _sub_title: Label
var _sub_body: VBoxContainer
var _char_editor: Control

func _ready() -> void:
	AudioManager.stop_world_audio()
	_build_menu()

func _build_menu() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#070b14")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 560)
	UITheme.style_panel(card, 20)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := Label.new()
	title.text = "SOUL OPENWORLD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#38bdf8"))
	title.add_theme_font_size_override("font_size", 36)
	vb.add_child(title)

	var tagline := Label.new()
	tagline.text = "CREATE YOUR LIFE. EXPLORE YOUR WORLD. BUILD YOUR LEGACY."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.add_theme_color_override("font_color", Color("#94a3b8"))
	tagline.add_theme_font_size_override("font_size", 13)
	vb.add_child(tagline)

	var new_btn := _add_btn(vb, "New Game", true)
	new_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameManager.reset_new_game(false)
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)

	_continue_btn = _add_btn(vb, "Continue", true)
	_continue_btn.disabled = not SaveManager.has_save_file()
	_continue_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		if SaveManager.load_game():
			get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)

	var char_btn := _add_btn(vb, "Character", false)
	char_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_char_editor.call("open_editor")
	)

	var set_btn := _add_btn(vb, "Settings", false)
	set_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_open_settings_modal()
	)

	var cred_btn := _add_btn(vb, "Credits", false)
	cred_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_open_credits_modal()
	)

	var exit_btn := _add_btn(vb, "Exit", false)
	exit_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().quit()
	)

	var footer := Label.new()
	footer.text = "100% OFFLINE ANDROID EDITION  •  SOUL CITY"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("#64748b"))
	footer.add_theme_font_size_override("font_size", 12)
	vb.add_child(footer)

	_build_sub_modal()

	_char_editor = Control.new()
	_char_editor.set_script(CharacterCreatorScript)
	add_child(_char_editor)

func _add_btn(parent: VBoxContainer, txt: String, accent: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 54)
	UITheme.style_button(b, accent)
	parent.add_child(b)
	return b

func _build_sub_modal() -> void:
	_sub_panel = PanelContainer.new()
	_sub_panel.visible = false
	_sub_panel.anchor_left = 0.5
	_sub_panel.anchor_right = 0.5
	_sub_panel.anchor_top = 0.5
	_sub_panel.anchor_bottom = 0.5
	_sub_panel.offset_left = -300
	_sub_panel.offset_right = 300
	_sub_panel.offset_top = -220
	_sub_panel.offset_bottom = 220
	UITheme.style_panel(_sub_panel, 18)
	add_child(_sub_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_sub_panel.add_child(vb)

	_sub_title = Label.new()
	_sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_title.add_theme_color_override("font_color", Color("#38bdf8"))
	_sub_title.add_theme_font_size_override("font_size", 22)
	vb.add_child(_sub_title)

	_sub_body = VBoxContainer.new()
	_sub_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_sub_body)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 50)
	UITheme.style_button(close, true)
	close.pressed.connect(func() -> void: _sub_panel.visible = false)
	vb.add_child(close)

func _open_settings_modal() -> void:
	_sub_panel.visible = true
	_sub_title.text = "SETTINGS"
	for c in _sub_body.get_children():
		c.queue_free()

	var q_row := HBoxContainer.new()
	var ql := Label.new()
	ql.text = "Graphics (%s): " % GameManager.graphics_quality
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_row.add_child(ql)
	for tier in ["LOW", "MEDIUM", "HIGH"]:
		var tb := Button.new()
		tb.text = tier
		tb.custom_minimum_size = Vector2(92, 46)
		UITheme.style_button(tb, GameManager.graphics_quality == tier)
		var t: String = tier
		tb.pressed.connect(func() -> void:
			GameManager.set_graphics_quality(t)
			_open_settings_modal()
		)
		q_row.add_child(tb)
	_sub_body.add_child(q_row)

	var m_lbl := Label.new()
	m_lbl.text = "Music Volume: %d%%" % int(AudioManager.music_volume * 100)
	_sub_body.add_child(m_lbl)
	var ms := HSlider.new()
	ms.min_value = 0.0
	ms.max_value = 1.0
	ms.step = 0.05
	ms.value = AudioManager.music_volume
	ms.value_changed.connect(func(v: float) -> void:
		AudioManager.set_volumes(v, AudioManager.sfx_volume)
		SaveManager.save_settings()
		m_lbl.text = "Music Volume: %d%%" % int(v * 100)
	)
	_sub_body.add_child(ms)

	var s_lbl := Label.new()
	s_lbl.text = "SFX Volume: %d%%" % int(AudioManager.sfx_volume * 100)
	_sub_body.add_child(s_lbl)
	var ss := HSlider.new()
	ss.min_value = 0.0
	ss.max_value = 1.0
	ss.step = 0.05
	ss.value = AudioManager.sfx_volume
	ss.value_changed.connect(func(v: float) -> void:
		AudioManager.set_volumes(AudioManager.music_volume, v)
		SaveManager.save_settings()
		s_lbl.text = "SFX Volume: %d%%" % int(v * 100)
	)
	_sub_body.add_child(ss)

func _open_credits_modal() -> void:
	_sub_panel.visible = true
	_sub_title.text = "CREDITS"
	for c in _sub_body.get_children():
		c.queue_free()
	var l := Label.new()
	l.text = "SOUL OPENWORLD\n\nOffline 3D Open-World Life Simulation for Android.\nBuilt with Godot 4 (Compatibility Renderer).\n\n100% Local Storage • Zero Internet Required.\n\nCREATE YOUR LIFE. EXPLORE YOUR WORLD. BUILD YOUR LEGACY."
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_body.add_child(l)
