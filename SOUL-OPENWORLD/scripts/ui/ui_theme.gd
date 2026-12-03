class_name UITheme
extends RefCounted

static func make_panel_style(bg: Color = Color(0.06, 0.09, 0.16, 0.92), border: Color = Color(0.22, 0.74, 0.97, 0.35), radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(14)
	return s

static func make_button_style(bg: Color = Color(0.10, 0.16, 0.28, 0.95), border: Color = Color(0.22, 0.74, 0.97, 0.55), radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	return s

static func style_button(btn: Button, accent: bool = false) -> void:
	var bg := Color(0.06, 0.42, 0.68, 0.95) if accent else Color(0.10, 0.15, 0.26, 0.92)
	var border := Color(0.35, 0.82, 1.0, 0.9) if accent else Color(0.22, 0.74, 0.97, 0.45)
	btn.add_theme_stylebox_override("normal", make_button_style(bg, border, 12))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.12), border, 12))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.15), Color.WHITE, 12))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.08, 0.10, 0.15, 0.5), Color(0.2, 0.25, 0.3, 0.3), 12))
	btn.add_theme_color_override("font_color", Color("#f8fafc"))
	btn.add_theme_font_size_override("font_size", 18)

static func style_panel(panel: PanelContainer, radius: int = 14) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(Color(0.05, 0.08, 0.15, 0.94), Color(0.22, 0.74, 0.97, 0.38), radius))
