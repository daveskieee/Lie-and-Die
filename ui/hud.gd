class_name GameHUD
extends CanvasLayer

const ParchmentTheme := preload("res://ui/parchment_theme.gd")
const FakeUIBait := preload("res://ui/fake_ui_bait.gd")
const InputPrompts := preload("res://ui/input_prompts.gd")

var _taunt_tween: Tween
var _note_tween: Tween
var _last_quip_msec: int = 0
var _current_level_num: int = 1
var _is_complete_open: bool = false
var _timer_started: bool = false
var _using_gamepad: bool = false
var _skip_troll_step: int = 0
var _skip_troll_btn: Button
var _bait_fired_this_stage: bool = false
var split_label: Label
var _death_flash: ColorRect

@onready var top_bar: PanelContainer = $TopBar
@onready var level_label: Label = $TopBar/Margin/HBox/LevelLabel
@onready var timer_label: Label = $TopBar/Margin/HBox/TimerLabel
@onready var helmet_label: Label = $TopBar/Margin/HBox/HelmetLabel
@onready var coins_label: Label = $TopBar/Margin/HBox/CoinsLabel
@onready var deaths_label: Label = $TopBar/Margin/HBox/DeathsLabel
@onready var best_label: Label = $TopBar/Margin/HBox/BestLabel
@onready var journal_top_btn: Button = $TopBar/Margin/HBox/JournalTopButton
@onready var pause_button: Button = $TopBar/Margin/HBox/PauseButton

@onready var taunt_panel: PanelContainer = $TauntPanel
@onready var taunt_label: Label = $TauntPanel/Margin/TauntLabel

@onready var note_toast: PanelContainer = $NoteToast
@onready var note_toast_label: Label = $NoteToast/Margin/NoteToastLabel

@onready var fake_banner: PanelContainer = $FakeVictoryOverlay
@onready var fake_banner_label: Label = $FakeVictoryOverlay/Margin/FakeVictoryLabel

@onready var pause_overlay: ColorRect = $PauseOverlay
@onready var pause_panel: PanelContainer = $PauseOverlay/Center/Panel
@onready var resume_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/ResumeButton
@onready var pause_journal_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/JournalButton
@onready var pause_settings_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/SettingsButton
@onready var restart_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/RestartButton
@onready var menu_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/MenuButton

@onready var complete_overlay: ColorRect = $CompleteOverlay
@onready var complete_panel: PanelContainer = $CompleteOverlay/Center/Panel
@onready var complete_title: Label = $CompleteOverlay/Center/Panel/Margin/VBox/TitleLabel
@onready var complete_stats: Label = $CompleteOverlay/Center/Panel/Margin/VBox/StatsLabel
@onready var campaign_breakdown: Label = $CompleteOverlay/Center/Panel/Margin/VBox/BreakdownLabel
@onready var next_level_button: Button = $CompleteOverlay/Center/Panel/Margin/VBox/Buttons/NextLevelButton
@onready var complete_menu_button: Button = $CompleteOverlay/Center/Panel/Margin/VBox/Buttons/MenuButton

@onready var journal_ui: Control = $JournalUI
@onready var settings_menu: Control = $SettingsMenu
@onready var touch_controls: Control = $TouchControls
@onready var controls_hint: Label = $ControlsHint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	taunt_panel.visible = false
	note_toast.visible = false
	fake_banner.visible = false
	pause_overlay.visible = false
	complete_overlay.visible = false
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"):
		controls_hint.visible = false

	_apply_parchment_theme()

	journal_top_btn.pressed.connect(_open_journal_direct)
	pause_button.pressed.connect(_toggle_pause)
	resume_button.pressed.connect(_on_resume_pressed)
	pause_journal_button.pressed.connect(_on_pause_journal_pressed)
	pause_settings_button.pressed.connect(_on_pause_settings_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	next_level_button.pressed.connect(_on_next_level_pressed)
	complete_menu_button.pressed.connect(_on_menu_pressed)

	journal_ui.closed.connect(_on_submodal_closed)
	settings_menu.closed.connect(_on_submodal_closed)

	GameManager.deaths_changed.connect(_on_deaths_changed)
	GameManager.coins_changed.connect(func(_c): _refresh_death_labels())
	GameManager.helmet_changed.connect(_on_helmet_changed)
	GameManager.player_died.connect(_on_player_died)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.fake_victory_banner_triggered.connect(_on_fake_victory_banner)
	GameManager.fake_ui_bait_triggered.connect(_on_fake_ui_bait)
	GameManager.note_discovered.connect(_on_note_discovered)
	GameManager.trap_mutated.connect(_on_trap_mutated)

	_add_troll_skip_button()
	var top_hbox := timer_label.get_parent() as HBoxContainer
	if top_hbox != null and top_hbox.get_node_or_null("SplitLabel") == null:
		split_label = Label.new()
		split_label.name = "SplitLabel"
		split_label.add_theme_font_size_override("font_size", 15)
		split_label.text = ""
		split_label.visible = false
		top_hbox.add_child(split_label)
		top_hbox.move_child(split_label, timer_label.get_index() + 1)

	_death_flash = ColorRect.new()
	_death_flash.name = "DeathFlash"
	_death_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_flash.color = Color(0.95, 0.10, 0.16, 0.0)
	add_child(_death_flash)
	setup_level(GameManager.current_level)
	_on_helmet_changed(GameManager.helmet_active_this_run, GameManager.safety_helmets)


func _add_troll_skip_button() -> void:
	var vbox := pause_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null or vbox.get_node_or_null("TrollSkipButton") != null:
		return
	_skip_troll_btn = Button.new()
	_skip_troll_btn.name = "TrollSkipButton"
	_skip_troll_btn.custom_minimum_size = Vector2(0, 38)
	_skip_troll_btn.text = FakeUIBait.SKIP_TROLL_STEPS[0]
	ParchmentTheme.style_parchment_button(_skip_troll_btn, Color(0.18, 0.14, 0.08, 0.94), ParchmentTheme.WAX_GOLD)
	_skip_troll_btn.pressed.connect(_on_troll_skip_pressed)
	vbox.add_child(_skip_troll_btn)
	vbox.move_child(_skip_troll_btn, maxi(0, vbox.get_child_count() - 2))


func _on_troll_skip_pressed() -> void:
	_skip_troll_step = (_skip_troll_step + 1) % FakeUIBait.SKIP_TROLL_STEPS.size()
	if _skip_troll_btn != null:
		_skip_troll_btn.text = FakeUIBait.SKIP_TROLL_STEPS[_skip_troll_step]
	GameManager.play_sfx("trap_warn", 0.10, 0.85)


func _input(event: InputEvent) -> void:
	if InputPrompts.is_gamepad_event(event) and not _using_gamepad:
		_using_gamepad = true
		controls_hint.text = InputPrompts.get_hint_text(true)
	elif InputPrompts.is_keyboard_event(event) and _using_gamepad:
		_using_gamepad = false
		controls_hint.text = InputPrompts.get_hint_text(false)
	if event.is_action_pressed("pause"):
		_toggle_pause()
	elif event.is_action_pressed("journal") and not _is_complete_open and not pause_overlay.visible:
		_open_journal_direct()


func _on_fake_ui_bait(title: String, subtitle: String) -> void:
	note_toast_label.text = "%s\n%s" % [title, subtitle]
	note_toast.visible = true
	note_toast.modulate = Color(1, 1, 1, 1)
	if _note_tween != null and _note_tween.is_valid():
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_interval(2.2)
	_note_tween.tween_property(note_toast, "modulate:a", 0.0, 0.35)
	_note_tween.tween_callback(func(): note_toast.visible = false)


func _process(delta: float) -> void:
	if get_tree().paused or _is_complete_open:
		return
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Player
		if p != null:
			if p.has_moved_since_spawn:
				_timer_started = true
			if _timer_started and not p.is_level_complete:
				GameManager.current_run_time += delta
				if not _bait_fired_this_stage and _current_level_num >= 2 and GameManager.current_run_time >= 5.5 and GameManager.level_deaths == 0:
					_bait_fired_this_stage = true
					FakeUIBait.fire_random_bait(_current_level_num * 13)
	if timer_label != null:
		timer_label.text = GameManager.format_time(GameManager.current_run_time)
	if split_label != null:
		var pb := GameManager.get_best_time(_current_level_num)
		if pb > 0.0 and _timer_started:
			var diff := GameManager.current_run_time - pb
			split_label.visible = true
			split_label.text = ("%+.2fs" % diff)
			split_label.add_theme_color_override("font_color", Color(0.28, 1.0, 0.56) if diff <= 0.0 else Color(1.0, 0.34, 0.38))
		else:
			split_label.visible = false


func _on_helmet_changed(active: bool, _stock: int) -> void:
	if helmet_label != null:
		helmet_label.visible = active
		helmet_label.text = "[HELMET READY]" if active else ""


func _apply_parchment_theme() -> void:
	var bar_style := ParchmentTheme.make_parchment_panel(Color(0.08, 0.09, 0.13, 0.90), ParchmentTheme.WAX_GOLD, 0, 0)
	bar_style.border_width_bottom = 2
	top_bar.add_theme_stylebox_override("panel", bar_style)

	taunt_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_BG, ParchmentTheme.WAX_RED, 10, 3))
	note_toast.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_CARD, ParchmentTheme.WAX_GOLD, 10, 2))
	pause_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	complete_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())

	ParchmentTheme.style_parchment_button(journal_top_btn)
	ParchmentTheme.style_wax_button(pause_button)
	ParchmentTheme.style_wax_button(resume_button)
	ParchmentTheme.style_parchment_button(pause_journal_button)
	ParchmentTheme.style_parchment_button(pause_settings_button)
	ParchmentTheme.style_parchment_button(restart_button)
	ParchmentTheme.style_parchment_button(menu_button)
	ParchmentTheme.style_wax_button(next_level_button)
	ParchmentTheme.style_parchment_button(complete_menu_button)


func setup_level(level_num: int) -> void:
	_current_level_num = level_num
	_timer_started = false
	_bait_fired_this_stage = false
	_skip_troll_step = 0
	if _skip_troll_btn != null:
		_skip_troll_btn.text = FakeUIBait.SKIP_TROLL_STEPS[0]
	var info := GameManager.get_level_info(level_num)
	if GameManager.gauntlet_mode:
		level_label.text = "GAUNTLET #%d  [LIVES: %d]  —  %s" % [GameManager.gauntlet_streak + 1, GameManager.gauntlet_lives, info["name"]]
	elif GameManager.daily_mode:
		level_label.text = "DAILY SEED %s  —  %s" % [GameManager.get_today_date_key(), info["name"]]
	else:
		level_label.text = "%s %s — %s" % [info["code"], info["name"], info["theme"]]
	if timer_label != null:
		timer_label.text = GameManager.format_time(GameManager.current_run_time)
	if split_label != null:
		var pb := GameManager.get_best_time(_current_level_num)
		if pb > 0.0 and _timer_started:
			var diff := GameManager.current_run_time - pb
			split_label.visible = true
			split_label.text = ("%+.2fs" % diff)
			split_label.add_theme_color_override("font_color", Color(0.28, 1.0, 0.56) if diff <= 0.0 else Color(1.0, 0.34, 0.38))
		else:
			split_label.visible = false
	_refresh_death_labels()


func set_stage_twist(stage_title: String, twist_badge: String) -> void:
	var info := GameManager.get_level_info(_current_level_num)
	level_label.text = "%s %s  [%s]" % [info["code"], stage_title, twist_badge]


func set_survival_countdown(stage_title: String, seconds_left: float, unlocked: bool) -> void:
	var info := GameManager.get_level_info(_current_level_num)
	if unlocked:
		level_label.text = "%s %s  [EXIT UNLOCKED!]" % [info["code"], stage_title]
	else:
		level_label.text = "%s %s  [SURVIVE: %.1fs]" % [info["code"], stage_title, maxf(0.0, seconds_left)]


func _refresh_death_labels() -> void:
	coins_label.text = "Coins: %d" % GameManager.coins
	deaths_label.text = "Deaths: %d" % GameManager.level_deaths
	var best := GameManager.get_best_deaths(_current_level_num)
	best_label.text = "Best: %s" % (str(best) if best >= 0 else "--")


func _unhandled_input(event: InputEvent) -> void:
	if _is_complete_open:
		return
	if event.is_action_pressed("open_journal"):
		if journal_ui.visible:
			journal_ui.visible = false
			_on_submodal_closed()
		else:
			_open_journal_direct()
	elif event.is_action_pressed("ui_cancel"):
		if journal_ui.visible:
			journal_ui.visible = false
			_on_submodal_closed()
		elif settings_menu.visible:
			settings_menu.visible = false
			_on_submodal_closed()
		else:
			_toggle_pause()


func _open_journal_direct() -> void:
	if _is_complete_open:
		return
	get_tree().paused = true
	Engine.time_scale = 1.0
	settings_menu.visible = false
	journal_ui.open_journal(1)


func _on_pause_journal_pressed() -> void:
	pause_overlay.visible = false
	journal_ui.open_journal(0)


func _on_pause_settings_pressed() -> void:
	pause_overlay.visible = false
	settings_menu.open_settings()


func _on_submodal_closed() -> void:
	if _is_complete_open:
		return
	if not pause_overlay.visible:
		get_tree().paused = false
		Engine.time_scale = 1.22 if GameManager.turbo_challenge_enabled else 1.0


func _toggle_pause() -> void:
	if _is_complete_open:
		return
	var will_pause := not get_tree().paused
	get_tree().paused = will_pause
	Engine.time_scale = 1.0 if will_pause else (1.22 if GameManager.turbo_challenge_enabled else 1.0)
	pause_overlay.visible = will_pause
	if touch_controls != null and touch_controls.has_method("set_controls_enabled"):
		touch_controls.set_controls_enabled(not will_pause)


func _on_resume_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.22 if GameManager.turbo_challenge_enabled else 1.0
	pause_overlay.visible = false
	if touch_controls != null and touch_controls.has_method("set_controls_enabled"):
		touch_controls.set_controls_enabled(true)


func _on_restart_pressed() -> void:
	get_tree().paused = false
	GameManager.start_level(_current_level_num)


func _on_menu_pressed() -> void:
	get_tree().paused = false
	GameManager.go_to_main_menu()


func _on_next_level_pressed() -> void:
	get_tree().paused = false
	if GameManager.gauntlet_mode:
		GameManager.advance_gauntlet()
	elif GameManager.daily_mode:
		GameManager.go_to_main_menu()
	elif _current_level_num < GameManager.TOTAL_LEVELS:
		GameManager.start_level(_current_level_num + 1)
	else:
		GameManager.go_to_main_menu()


func _on_deaths_changed(_lvl_deaths: int, _tot_deaths: int) -> void:
	_refresh_death_labels()


func _on_note_discovered(_note_id: String, title: String) -> void:
	note_toast_label.text = "Journal Updated: %s  (Press Tab)" % title
	note_toast.visible = true
	note_toast.modulate = Color(1, 1, 1, 1)
	if _note_tween != null and _note_tween.is_valid():
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_interval(2.6)
	_note_tween.tween_property(note_toast, "modulate:a", 0.0, 0.4)
	_note_tween.tween_callback(func(): note_toast.visible = false)


func _on_trap_mutated(_trap_type: String, quip: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_quip_msec < 1200:
		return
	if taunt_panel.visible:
		return
	_last_quip_msec = now
	note_toast_label.text = "Architect: \"%s\"" % quip
	note_toast.visible = true
	note_toast.modulate = Color(1, 1, 1, 1)
	if _note_tween != null and _note_tween.is_valid():
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_interval(1.35)
	_note_tween.tween_property(note_toast, "modulate:a", 0.0, 0.3)
	_note_tween.tween_callback(func(): note_toast.visible = false)


func _on_player_died(taunt: String) -> void:
	if _death_flash != null:
		_death_flash.color.a = 0.32
		var ftw := create_tween()
		ftw.tween_property(_death_flash, "color:a", 0.0, 0.24)
	taunt_label.text = taunt
	taunt_panel.visible = true
	taunt_panel.modulate = Color(1, 1, 1, 1)
	taunt_panel.scale = Vector2(0.85, 0.85)
	taunt_panel.pivot_offset = taunt_panel.size * 0.5

	if _taunt_tween != null and _taunt_tween.is_valid():
		_taunt_tween.kill()
	_taunt_tween = create_tween()
	_taunt_tween.tween_property(taunt_panel, "scale", Vector2(1.04, 1.04), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_taunt_tween.tween_property(taunt_panel, "scale", Vector2.ONE, 0.08)
	_taunt_tween.tween_interval(1.5)
	_taunt_tween.tween_property(taunt_panel, "modulate:a", 0.0, 0.35)
	_taunt_tween.tween_callback(func(): taunt_panel.visible = false)


func _on_fake_victory_banner(active: bool) -> void:
	if not active:
		fake_banner.visible = false
		return
	fake_banner.visible = true
	fake_banner_label.text = "VICTORY! ...WAIT, LOOK UP!"
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(func(): fake_banner.visible = false)


func _on_level_completed(level_num: int, deaths: int, best_deaths: int, is_campaign_end: bool) -> void:
	_is_complete_open = true
	pause_overlay.visible = false
	journal_ui.visible = false
	settings_menu.visible = false
	complete_overlay.visible = true
	_refresh_death_labels()

	var info := GameManager.get_level_info(level_num)
	var clear_str := GameManager.format_time(GameManager.last_clear_time)
	var best_t := GameManager.get_best_time(level_num)
	var best_str := GameManager.format_time(best_t) if best_t >= 0.0 else clear_str
	var medal := GameManager.last_clear_medal
	var medal_str := medal if not medal.is_empty() else "CLEARED"
	var top_arr := GameManager.get_top_times(level_num)
	var top_strs: Array[String] = []
	for ti in range(top_arr.size()):
		top_strs.append("#%d %s" % [ti + 1, GameManager.format_time(float(top_arr[ti]))])
	var top_line := "Top 3: " + "  |  ".join(top_strs) if not top_strs.is_empty() else ""

	var score := GameManager.calculate_rank_score()
	var tier := GameManager.get_rank_tier(score)
	var nemesis := GameManager.get_nemesis_trap()
	var nemesis_line := "Nemesis Trap: %s (%d deaths)" % [str(nemesis["label"]), int(nemesis["count"])] if int(nemesis["count"]) > 0 else "Nemesis Trap: None yet!"
	var badges: Array[String] = []
	if deaths == 0:
		badges.append("NO-HIT")
	if GameManager.turbo_challenge_enabled:
		badges.append("TURBO")
	var badge_str := ("  [" + " · ".join(badges) + "]") if not badges.is_empty() else ""

	if is_campaign_end:
		complete_title.text = "WORKSHOP CONQUERED!"
		var rank := _get_campaign_rank(GameManager.total_deaths)
		complete_stats.text = "Time: %s [%s]%s  |  +%d Coins\nDeaths: %d (Campaign: %d)  |  Rank: %s (%d PTS)\n%s  |  %s" % [
			clear_str, medal_str, badge_str, GameManager.last_clear_coins_earned,
			deaths, GameManager.total_deaths, tier, score, rank, nemesis_line
		]
		var lines: Array[String] = []
		for lvl in GameManager.LEVELS:
			var n: int = int(lvl["num"])
			var b := GameManager.get_best_deaths(n)
			var b_str := str(b) if b >= 0 else "--"
			var bt := GameManager.get_best_time(n)
			var bt_str := GameManager.format_time(bt) if bt >= 0.0 else "--:--.--"
			lines.append("%s %s: Best %s deaths | %s" % [lvl["code"], lvl["name"], b_str, bt_str])
		campaign_breakdown.text = "\n".join(lines)
		campaign_breakdown.visible = true
		next_level_button.visible = false
	else:
		complete_title.text = "%s %s STAMPED!" % [info["code"], info["name"]]
		complete_stats.text = "Time: %s  [%s MEDAL]%s  |  +%d Coins\nBest Time: %s  |  Deaths: %d (Best: %d)  |  %s (%d PTS)\n%s  |  %s" % [
			clear_str, medal_str, badge_str, GameManager.last_clear_coins_earned,
			best_str, deaths, best_deaths, tier, score, top_line, nemesis_line
		]
		campaign_breakdown.visible = false
		next_level_button.visible = true


func _get_campaign_rank(total: int) -> String:
	if total == 0:
		return "UNTOUCHED MASTER COURIER (0 Deaths!)"
	elif total <= 15:
		return "CLOCKWORK LEGEND"
	elif total <= 40:
		return "SKEPTICAL VETERAN"
	elif total <= 80:
		return "CERTIFIED RAGE-BAIT SURVIVOR"
	else:
		return "INDOMITABLE STITCHED HERO"
