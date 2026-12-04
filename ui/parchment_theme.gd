extends RefCounted

## Original "Lie & Die" Neo-Arcade / Brutalist Comic UI theme.
## Zero rounded Canva boxes: sharp 0px corners, hard solid ink shadows, heavy display typography.

const PARCHMENT_BG := Color(0.06, 0.07, 0.10, 0.94)
const PARCHMENT_CARD := Color(0.11, 0.12, 0.17, 0.95)
const PARCHMENT_DARK := Color(0.04, 0.05, 0.07, 0.96)
const INK_DARK := Color(0.98, 0.98, 1.0, 1.0)
const INK_MUTED := Color(0.74, 0.78, 0.86, 1.0)
const INK_BORDER := Color(0.98, 0.98, 1.0, 0.18)
const WAX_RED := Color(0.94, 0.16, 0.24, 1.0)
const WAX_RED_HOVER := Color(1.0, 0.24, 0.30, 1.0)
const WAX_GOLD := Color(1.0, 0.82, 0.12, 1.0)
const WAX_GREEN := Color(0.14, 0.86, 0.52, 1.0)
const ACCENT_CYAN := Color(0.16, 0.90, 0.98, 1.0)

static var _display_font: Font
static var _ui_font: Font


static func get_display_font() -> Font:
	if _display_font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Impact", "Arial Black", "Segoe UI Black", "Bahnschrift", "sans-serif"])
		sf.font_weight = 900
		sf.oversampling = 2.0
		_display_font = sf
	return _display_font


static func get_ui_font() -> Font:
	if _ui_font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial", "sans-serif"])
		sf.font_weight = 700
		sf.oversampling = 2.0
		_ui_font = sf
	return _ui_font


static func style_display_label(lbl: Label, size: int, color: Color, outline_px: int = 8) -> void:
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 5)
	lbl.add_theme_constant_override("shadow_offset_y", 5)


static func make_parchment_panel(bg: Color = PARCHMENT_BG, border: Color = WAX_GOLD, _radius: int = 0, border_w: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = border_w + 3
	s.border_width_top = border_w
	s.border_width_right = border_w
	s.border_width_bottom = border_w
	s.border_color = border
	s.corner_radius_top_left = 0
	s.corner_radius_top_right = 0
	s.corner_radius_bottom_right = 0
	s.corner_radius_bottom_left = 0
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	s.shadow_size = 0
	s.shadow_offset = Vector2(7, 7)
	return s


static func style_wax_button(btn: Button, bg: Color = WAX_RED, text_col: Color = Color(1.0, 1.0, 1.0, 1.0)) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_width_left = 8
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = WAX_GOLD
	normal.skew = Vector2(0.14, 0.0)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.92)
	normal.shadow_size = 0
	normal.shadow_offset = Vector2(6, 6)
	normal.content_margin_left = 20
	normal.content_margin_right = 20

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = WAX_GOLD
	hover.border_color = Color(0.04, 0.05, 0.08, 1.0)
	hover.shadow_offset = Vector2(9, 7)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.18)
	pressed.shadow_offset = Vector2(2, 2)

	btn.add_theme_font_override("font", get_display_font())
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color(0.04, 0.05, 0.08, 1.0))
	btn.add_theme_color_override("font_pressed_color", text_col)
	attach_hover_tween(btn)


static func style_parchment_button(btn: Button, bg: Color = PARCHMENT_CARD, border: Color = WAX_GOLD) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_width_left = 6
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = border
	normal.skew = Vector2(0.12, 0.0)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	normal.shadow_size = 0
	normal.shadow_offset = Vector2(5, 5)
	normal.content_margin_left = 18
	normal.content_margin_right = 18

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.98, 0.98, 1.0, 1.0)
	hover.border_color = WAX_RED
	hover.border_width_left = 10
	hover.shadow_offset = Vector2(8, 6)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.15)
	pressed.shadow_offset = Vector2(2, 2)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.08, 0.09, 0.12, 0.72)
	disabled.border_color = Color(0.22, 0.24, 0.30, 0.6)
	disabled.shadow_offset = Vector2(2, 2)

	btn.add_theme_font_override("font", get_ui_font())
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", INK_DARK)
	btn.add_theme_color_override("font_hover_color", Color(0.04, 0.05, 0.08, 1.0))
	btn.add_theme_color_override("font_pressed_color", INK_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.56, 0.65))
	attach_hover_tween(btn)


static func attach_hover_tween(btn: Button) -> void:
	if btn.has_meta("_hover_tween_attached"):
		return
	btn.set_meta("_hover_tween_attached", true)
	btn.mouse_entered.connect(func():
		if btn.disabled:
			return
		GameManager.play_sfx("ui_hover", 0.08, 0.7)
		btn.pivot_offset = Vector2(0.0, btn.size.y * 0.5)
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.05, 1.03), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = Vector2(0.0, btn.size.y * 0.5)
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.09).set_ease(Tween.EASE_OUT)
	)
	btn.button_down.connect(func():
		if btn.disabled:
			return
		GameManager.play_sfx("ui_click", 0.05, 0.85)
		btn.pivot_offset = Vector2(0.0, btn.size.y * 0.5)
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(0.97, 0.97), 0.05)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = Vector2(0.0, btn.size.y * 0.5)
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
