extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

@onready var panel: PanelContainer = $Center/Panel
@onready var title_label: Label = $Center/Panel/Margin/VBox/HeaderRow/Title
@onready var summary_label: Label = $Center/Panel/Margin/VBox/HeaderRow/SummaryLabel
@onready var rows_box: VBoxContainer = $Center/Panel/Margin/VBox/Scroll/Rows
@onready var close_btn: Button = $Center/Panel/Margin/VBox/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_display_label(title_label, 30, ParchmentTheme.WAX_GOLD, 6)
	ParchmentTheme.style_wax_button(close_btn)
	close_btn.pressed.connect(_on_close_pressed)

	var am := get_node_or_null("/root/AchievementManager")
	if am != null and am.has_signal("achievements_changed"):
		am.connect("achievements_changed", refresh)
	refresh()


func open_achievements() -> void:
	visible = true
	refresh()


func refresh() -> void:
	var am := get_node_or_null("/root/AchievementManager")
	if am == null:
		return

	var defs: Array = am.get("ACHIEVEMENTS")
	var unl_cnt: int = int(am.call("get_unlocked_count"))
	summary_label.text = "UNLOCKED: %d / %d" % [unl_cnt, defs.size()]

	for c in rows_box.get_children():
		c.queue_free()

	for def in defs:
		var aid := str(def["id"])
		var is_unl: bool = bool(am.call("is_unlocked", aid))
		var cur_p: int = int(am.call("get_progress", aid))
		var tgt: int = int(def["target"])

		var card := PanelContainer.new()
		var bg := Color(0.09, 0.19, 0.14, 0.96) if is_unl else ParchmentTheme.PARCHMENT_CARD
		var border := ParchmentTheme.WAX_GREEN if is_unl else ParchmentTheme.INK_BORDER
		card.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(bg, border, 0, 2))

		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_right", 14)
		m.add_theme_constant_override("margin_bottom", 10)
		card.add_child(m)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		m.add_child(hb)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var tl := Label.new()
		tl.text = "[%s] %s" % [str(def["category"]).to_upper(), str(def["title"]).to_upper()]
		tl.add_theme_font_override("font", ParchmentTheme.get_ui_font())
		tl.add_theme_font_size_override("font_size", 16)
		tl.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD if is_unl else ParchmentTheme.INK_DARK)
		vb.add_child(tl)

		var dl := Label.new()
		dl.text = "%s  —  Reward: %s" % [str(def["desc"]), str(def["reward_label"])]
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", ParchmentTheme.INK_MUTED)
		vb.add_child(dl)

		var st := Label.new()
		st.custom_minimum_size = Vector2(125, 0)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		st.add_theme_font_override("font", ParchmentTheme.get_ui_font())
		st.add_theme_font_size_override("font_size", 15)
		if is_unl:
			st.text = "UNLOCKED"
			st.add_theme_color_override("font_color", ParchmentTheme.WAX_GREEN)
		else:
			st.text = "%d / %d" % [cur_p, tgt]
			st.add_theme_color_override("font_color", ParchmentTheme.ACCENT_CYAN)
		hb.add_child(st)

		rows_box.add_child(card)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
