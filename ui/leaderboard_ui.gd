extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")
const LeaderboardScript := preload("res://autoload/leaderboard_manager.gd")

var _lb_mgr: Node

@onready var panel: PanelContainer = $Center/Panel
@onready var title_label: Label = $Center/Panel/Margin/VBox/Title
@onready var my_rank_label: Label = $Center/Panel/Margin/VBox/MyRankLabel
@onready var name_input: LineEdit = $Center/Panel/Margin/VBox/ProfileRow/NameInput
@onready var url_input: LineEdit = $Center/Panel/Margin/VBox/ProfileRow/UrlInput
@onready var sync_btn: Button = $Center/Panel/Margin/VBox/ProfileRow/SyncButton
@onready var status_label: Label = $Center/Panel/Margin/VBox/StatusLabel
@onready var list_box: VBoxContainer = $Center/Panel/Margin/VBox/Scroll/Rows
@onready var close_btn: Button = $Center/Panel/Margin/VBox/CloseButton


func _get_lb() -> Node:
	if _lb_mgr != null and is_instance_valid(_lb_mgr):
		return _lb_mgr
	_lb_mgr = get_node_or_null("/root/LeaderboardManager")
	if _lb_mgr == null:
		_lb_mgr = LeaderboardScript.new()
		_lb_mgr.name = "LeaderboardManager"
		get_tree().root.add_child.call_deferred(_lb_mgr)
	return _lb_mgr


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_display_label(title_label, 30, ParchmentTheme.WAX_GOLD, 6)
	ParchmentTheme.style_parchment_button(sync_btn)
	ParchmentTheme.style_wax_button(close_btn)

	sync_btn.pressed.connect(_on_sync_pressed)
	close_btn.pressed.connect(_on_close_pressed)
	var lb := _get_lb()
	if lb != null and lb.has_signal("leaderboard_updated"):
		lb.connect("leaderboard_updated", _on_board_updated)


func open_leaderboard() -> void:
	name_input.text = GameManager.player_name
	url_input.text = GameManager.leaderboard_url
	visible = true
	var lb := _get_lb()
	if lb != null and lb.has_method("sync_and_fetch"):
		lb.call("sync_and_fetch")


func _on_sync_pressed() -> void:
	var n := name_input.text.strip_edges()
	GameManager.player_name = n if not n.is_empty() else "Courier"
	if GameManager.leaderboard_url.is_empty():
		GameManager.leaderboard_url = GameManager.DEFAULT_LEADERBOARD_URL
	GameManager.save_progress()
	var lb := _get_lb()
	if lb != null and lb.has_method("sync_and_fetch"):
		lb.call("sync_and_fetch")


func _on_board_updated(entries: Array, status_msg: String) -> void:
	status_label.text = status_msg
	var sc := GameManager.calculate_rank_score()
	var tier := GameManager.get_rank_tier(sc)
	var my_pos := 0
	for i in range(entries.size()):
		if bool(entries[i].get("is_self", false)):
			my_pos = i + 1
			break
	var avg_t := GameManager.get_average_best_time()
	var speed_str := GameManager.format_time(avg_t) if avg_t >= 0.0 else "--:--.--"
	my_rank_label.text = "YOUR RANK: #%s  |  TIER: %s  |  SCORE: %d  |  STAGES: %d/100  |  AVG: %s" % [
		str(my_pos) if my_pos > 0 else "--", tier, sc, GameManager.get_stages_cleared_count(), speed_str
	]

	for c in list_box.get_children():
		c.queue_free()

	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var is_me := bool(e.get("is_self", false))
		var row := PanelContainer.new()
		var bg := Color(0.20, 0.17, 0.08, 0.96) if is_me else ParchmentTheme.PARCHMENT_CARD
		var border := ParchmentTheme.WAX_GOLD if is_me else ParchmentTheme.INK_BORDER
		row.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(bg, border, 0, 2))

		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_theme_constant_override("margin_top", 8)
		m.add_theme_constant_override("margin_right", 14)
		m.add_theme_constant_override("margin_bottom", 8)
		row.add_child(m)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		m.add_child(hb)

		var rank_l := Label.new()
		rank_l.custom_minimum_size = Vector2(46, 0)
		rank_l.text = "#%d" % (i + 1)
		rank_l.add_theme_font_override("font", ParchmentTheme.get_display_font())
		rank_l.add_theme_font_size_override("font_size", 18)
		rank_l.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD if i < 3 else ParchmentTheme.INK_DARK)
		hb.add_child(rank_l)

		var name_l := Label.new()
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.text = "%s%s" % [str(e.get("name", "Player")), "  (YOU)" if is_me else ""]
		name_l.add_theme_font_override("font", ParchmentTheme.get_ui_font())
		name_l.add_theme_font_size_override("font_size", 16)
		name_l.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD if is_me else ParchmentTheme.INK_DARK)
		hb.add_child(name_l)

		var tier_l := Label.new()
		tier_l.custom_minimum_size = Vector2(120, 0)
		tier_l.text = str(e.get("tier", "BRONZE"))
		tier_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier_l.add_theme_color_override("font_color", ParchmentTheme.ACCENT_CYAN)
		hb.add_child(tier_l)

		var st_l := Label.new()
		st_l.custom_minimum_size = Vector2(110, 0)
		st_l.text = "%d/100 Stg" % int(e.get("stages", 0))
		st_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		st_l.add_theme_color_override("font_color", ParchmentTheme.INK_MUTED)
		hb.add_child(st_l)

		var sc_l := Label.new()
		sc_l.custom_minimum_size = Vector2(105, 0)
		sc_l.text = "%d PTS" % int(e.get("score", 0))
		sc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sc_l.add_theme_font_override("font", ParchmentTheme.get_ui_font())
		sc_l.add_theme_color_override("font_color", ParchmentTheme.WAX_GREEN)
		hb.add_child(sc_l)

		list_box.add_child(row)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
