extends Node

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

var _confirm_reset: bool = false
var _launching: bool = false
var _selected_world: int = 1

@onready var title_diorama: Node3D = $TitleDiorama
@onready var menu_root: Control = $UILayer/MenuRoot
@onready var logo_box: HBoxContainer = $UILayer/MenuRoot/LogoBox
@onready var lie_label: Label = $UILayer/MenuRoot/LogoBox/LieLabel
@onready var amp_label: Label = $UILayer/MenuRoot/LogoBox/AmpLabel
@onready var die_label: Label = $UILayer/MenuRoot/LogoBox/DieLabel
@onready var tagline_label: Label = $UILayer/MenuRoot/TaglineLabel

@onready var play_button: Button = $UILayer/MenuRoot/Buttons/PlayButton
@onready var levels_button: Button = $UILayer/MenuRoot/Buttons/LevelSelectButton
@onready var shop_button: Button = $UILayer/MenuRoot/Buttons/ShopButton
@onready var rank_button: Button = $UILayer/MenuRoot/Buttons/RankButton
@onready var achievements_button: Button = $UILayer/MenuRoot/Buttons/AchievementsButton
@onready var journal_button: Button = $UILayer/MenuRoot/Buttons/JournalButton
@onready var settings_button: Button = $UILayer/MenuRoot/Buttons/SettingsButton
@onready var reset_button: Button = $UILayer/MenuRoot/Buttons/ResetButton
@onready var stats_bar: PanelContainer = $UILayer/StatsBar
@onready var stats_label: Label = $UILayer/StatsBar/Margin/StatsLabel

@onready var level_overlay: Control = $UILayer/LevelSelectOverlay
@onready var level_panel: PanelContainer = $UILayer/LevelSelectOverlay/Center/Panel
@onready var level_header: Label = $UILayer/LevelSelectOverlay/Center/Panel/Margin/VBox/Header
@onready var world_tabs: HBoxContainer = $UILayer/LevelSelectOverlay/Center/Panel/Margin/VBox/WorldTabs
@onready var level_grid: GridContainer = $UILayer/LevelSelectOverlay/Center/Panel/Margin/VBox/LevelGrid
@onready var warning_label: Label = $UILayer/LevelSelectOverlay/Center/Panel/Margin/VBox/WarningLabel
@onready var close_levels_btn: Button = $UILayer/LevelSelectOverlay/Center/Panel/Margin/VBox/CloseLevelsButton
@onready var transition_veil: ColorRect = $UILayer/TransitionVeil

@onready var journal_ui: Control = $UILayer/JournalUI
@onready var settings_menu: Control = $UILayer/SettingsMenu
@onready var shop_ui: Control = $UILayer/ShopUI
@onready var leaderboard_ui: Control = $UILayer/LeaderboardUI
@onready var achievements_ui: Control = $UILayer/AchievementsUI


func _ready() -> void:
	get_tree().paused = false
	_selected_world = clampi(((GameManager.unlocked_level - 1) / 10) + 1, 1, 10)

	ParchmentTheme.style_display_label(lie_label, 86, Color(0.98, 0.99, 1.0, 1.0), 10)
	ParchmentTheme.style_display_label(amp_label, 66, ParchmentTheme.WAX_RED, 9)
	ParchmentTheme.style_display_label(die_label, 86, ParchmentTheme.WAX_GOLD, 10)
	logo_box.rotation_degrees = -3.0

	tagline_label.add_theme_font_override("font", ParchmentTheme.get_ui_font())
	tagline_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 1.0))
	tagline_label.add_theme_constant_override("outline_size", 5)

	ParchmentTheme.style_display_label(level_header, 28, ParchmentTheme.WAX_GOLD, 6)
	level_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	stats_bar.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(Color(0.05, 0.06, 0.09, 0.88), ParchmentTheme.WAX_RED, 0, 2))
	stats_label.add_theme_font_override("font", ParchmentTheme.get_ui_font())

	ParchmentTheme.style_wax_button(play_button)
	ParchmentTheme.style_parchment_button(levels_button)
	ParchmentTheme.style_parchment_button(shop_button, Color(0.16, 0.14, 0.08, 0.96), ParchmentTheme.WAX_GOLD)
	ParchmentTheme.style_parchment_button(rank_button, Color(0.09, 0.16, 0.22, 0.96), ParchmentTheme.ACCENT_CYAN)
	ParchmentTheme.style_parchment_button(achievements_button, Color(0.10, 0.18, 0.14, 0.96), ParchmentTheme.WAX_GREEN)
	ParchmentTheme.style_parchment_button(journal_button)
	ParchmentTheme.style_parchment_button(settings_button)
	ParchmentTheme.style_parchment_button(reset_button, Color(0.16, 0.08, 0.11, 0.94), ParchmentTheme.WAX_RED)
	ParchmentTheme.style_wax_button(close_levels_btn)

	play_button.pressed.connect(_on_play_pressed)
	levels_button.pressed.connect(_on_open_levels)
	shop_button.pressed.connect(func(): shop_ui.open_shop())
	rank_button.pressed.connect(func(): leaderboard_ui.open_leaderboard())
	achievements_button.pressed.connect(func(): achievements_ui.open_achievements())
	close_levels_btn.pressed.connect(func(): level_overlay.visible = false)
	journal_button.pressed.connect(func(): journal_ui.open_journal(0))
	settings_button.pressed.connect(func(): settings_menu.open_settings())
	reset_button.pressed.connect(_on_reset_pressed)
	GameManager.coins_changed.connect(func(_c): _refresh_ui())

	level_overlay.visible = false
	_add_special_mode_buttons()
	_refresh_ui()


var _daily_btn: Button
var _gauntlet_btn: Button


func _add_special_mode_buttons() -> void:
	var btn_parent := play_button.get_parent()
	if btn_parent == null or btn_parent.get_node_or_null("ModesRow") != null:
		return
	var row := HBoxContainer.new()
	row.name = "ModesRow"
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN

	_daily_btn = Button.new()
	_daily_btn.custom_minimum_size = Vector2(196, 38)
	ParchmentTheme.style_parchment_button(_daily_btn, Color(0.14, 0.10, 0.22, 0.96), ParchmentTheme.ACCENT_CYAN)
	_daily_btn.pressed.connect(func(): GameManager.start_daily_challenge())
	row.add_child(_daily_btn)

	_gauntlet_btn = Button.new()
	_gauntlet_btn.custom_minimum_size = Vector2(194, 38)
	ParchmentTheme.style_parchment_button(_gauntlet_btn, Color(0.22, 0.08, 0.10, 0.96), ParchmentTheme.WAX_RED)
	_gauntlet_btn.pressed.connect(func(): GameManager.start_gauntlet())
	row.add_child(_gauntlet_btn)

	btn_parent.add_child(row)
	btn_parent.move_child(row, play_button.get_index() + 1)


func _refresh_ui() -> void:
	_confirm_reset = false
	reset_button.text = "RESET SAVE"

	var cur_info := GameManager.get_level_info(GameManager.unlocked_level)
	var verb := "CONTINUE" if GameManager.unlocked_level > 1 or GameManager.total_deaths > 0 else "PLAY"
	play_button.text = "%s  //  %s %s" % [verb, cur_info["code"], str(cur_info["name"]).to_upper()]

	var tier := GameManager.get_rank_tier(GameManager.calculate_rank_score())
	stats_label.text = "TIER: %s   //   COINS: %d   //   STAGES: %d/100   //   DEATHS: %d" % [
		tier, GameManager.coins, GameManager.unlocked_level, GameManager.total_deaths
	]
	if _daily_btn != null:
		var today := GameManager.get_today_date_key()
		if GameManager.daily_best_date == today and GameManager.daily_best_time >= 0.0:
			_daily_btn.text = "DAILY SEED (%s)" % GameManager.format_time(GameManager.daily_best_time)
		else:
			_daily_btn.text = "DAILY SEED CHALLENGE"
	if _gauntlet_btn != null:
		_gauntlet_btn.text = "GAUNTLET (BEST: %d)" % GameManager.best_gauntlet_streak

	_populate_world_tabs()
	_populate_world_grid()


func _populate_world_tabs() -> void:
	for c in world_tabs.get_children():
		c.queue_free()

	for w in range(1, 11):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72, 34)
		btn.text = "W%d" % w
		if w == _selected_world:
			ParchmentTheme.style_wax_button(btn)
		else:
			var w_unlocked := ((w - 1) * 10 + 1) <= GameManager.unlocked_level
			ParchmentTheme.style_parchment_button(
				btn,
				ParchmentTheme.PARCHMENT_CARD if w_unlocked else Color(0.08, 0.09, 0.12, 0.72),
				ParchmentTheme.WAX_GOLD if w_unlocked else Color(0.22, 0.24, 0.30, 0.6)
			)
		btn.pressed.connect(func():
			_selected_world = w
			_populate_world_tabs()
			_populate_world_grid()
		)
		world_tabs.add_child(btn)

	# Replay Challenge Modifier toggle right in the World Tab bar!
	var turbo_btn := Button.new()
	turbo_btn.custom_minimum_size = Vector2(158, 34)
	turbo_btn.text = "TURBO: ON (+50%)" if GameManager.turbo_challenge_enabled else "TURBO: OFF"
	if GameManager.turbo_challenge_enabled:
		ParchmentTheme.style_wax_button(turbo_btn)
	else:
		ParchmentTheme.style_parchment_button(turbo_btn, ParchmentTheme.PARCHMENT_CARD, ParchmentTheme.ACCENT_CYAN)
	turbo_btn.pressed.connect(func():
		GameManager.turbo_challenge_enabled = not GameManager.turbo_challenge_enabled
		GameManager.play_sfx("ui_click", 0.06, 0.9)
		_populate_world_tabs()
		_populate_world_grid()
	)
	world_tabs.add_child(turbo_btn)


func _populate_world_grid() -> void:
	var w_info: Dictionary = GameManager.WORLD_THEMES[clampi(_selected_world - 1, 0, 9)]
	level_header.text = "WORLD %d — %s (%s)" % [_selected_world, str(w_info["name"]).to_upper(), str(w_info["theme"])]
	warning_label.text = str(w_info["hazard_note"])

	for child in level_grid.get_children():
		child.queue_free()

	var start_lvl := (_selected_world - 1) * 10 + 1
	for i in range(10):
		var num := start_lvl + i
		var lvl := GameManager.get_level_info(num)
		var unlocked := num <= GameManager.unlocked_level
		var best := GameManager.get_best_deaths(num)

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 108)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.disabled = not unlocked
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_font_size_override("font_size", 13)

		var status_text := ""
		var best_t := GameManager.get_best_time(num)
		var medal := GameManager.get_medal_for_time(num, best_t)
		if not unlocked:
			status_text = "[ LOCKED ]"
		elif best >= 0:
			var time_str := GameManager.format_time(best_t) if best_t >= 0.0 else "--:--.--"
			var tags: Array[String] = []
			if not medal.is_empty():
				tags.append(medal)
			if best == 0:
				tags.append("0D")
			if bool(GameManager.turbo_clears.get(num, false)):
				tags.append("TURBO")
			var badge_line := ("[" + "·".join(tags) + "]") if not tags.is_empty() else "CLEARED"
			status_text = "%s | %dD\n%s" % [time_str, best, badge_line]
		else:
			status_text = "OPEN"

		btn.text = "%s %s\n%s" % [lvl["code"], str(lvl["name"]).to_upper(), status_text]

		if not unlocked:
			ParchmentTheme.style_parchment_button(btn, Color(0.08, 0.09, 0.13, 0.78), Color(0.22, 0.24, 0.30, 0.7))
		elif best >= 0:
			ParchmentTheme.style_parchment_button(btn, Color(0.08, 0.18, 0.15, 0.96), ParchmentTheme.WAX_GREEN)
		else:
			ParchmentTheme.style_parchment_button(btn, ParchmentTheme.PARCHMENT_CARD, ParchmentTheme.WAX_GOLD)

		if unlocked:
			btn.pressed.connect(_on_level_selected.bind(num))
			btn.mouse_entered.connect(func():
				warning_label.text = "%s %s — %s" % [lvl["code"], lvl["name"], str(lvl.get("hazard_note", ""))]
			)
		else:
			btn.mouse_entered.connect(func():
				warning_label.text = "%s IS LOCKED. CLEAR STAGE %d FIRST." % [lvl["code"], num - 1]
			)

		level_grid.add_child(btn)


func _launch_level_with_transition(level_num: int) -> void:
	if _launching:
		return
	_launching = true
	level_overlay.visible = false
	journal_ui.visible = false
	settings_menu.visible = false
	shop_ui.visible = false
	leaderboard_ui.visible = false
	achievements_ui.visible = false

	var ui_tw := create_tween().set_parallel(true)
	ui_tw.tween_property(menu_root, "modulate:a", 0.0, 0.25)
	ui_tw.tween_property(stats_bar, "modulate:a", 0.0, 0.25)
	transition_veil.visible = true
	transition_veil.modulate.a = 0.0
	ui_tw.tween_property(transition_veil, "modulate:a", 1.0, 0.40).set_ease(Tween.EASE_IN)

	if title_diorama != null and title_diorama.has_method("play_entry_transition"):
		title_diorama.play_entry_transition(func(): GameManager.start_level(level_num))
	else:
		GameManager.start_level(level_num)


func _on_play_pressed() -> void:
	_launch_level_with_transition(GameManager.unlocked_level)


func _on_open_levels() -> void:
	_selected_world = clampi(((GameManager.unlocked_level - 1) / 10) + 1, 1, 10)
	_refresh_ui()
	level_overlay.visible = true


func _on_level_selected(level_num: int) -> void:
	_launch_level_with_transition(level_num)


func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		reset_button.text = "CONFIRM RESET?"
		return
	GameManager.reset_save()
	_refresh_ui()
