extends Control

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

var _intro_done: bool = false
var _transitioning: bool = false

@onready var logo_holder: Control = $CenterSplash/SplashVBox/LogoHolder
@onready var lie_lbl: Label = $CenterSplash/SplashVBox/LogoHolder/LieLabel
@onready var amp_lbl: Label = $CenterSplash/SplashVBox/LogoHolder/AmpLabel
@onready var die_lbl: Label = $CenterSplash/SplashVBox/LogoHolder/DieLabel
@onready var tagline_lbl: Label = $CenterSplash/SplashVBox/TaglineLabel
@onready var skip_lbl: Label = $SkipHint

@onready var reg_center: CenterContainer = $RegistrationCenter
@onready var reg_panel: PanelContainer = $RegistrationCenter/RegPanel
@onready var reg_title: Label = $RegistrationCenter/RegPanel/Margin/VBox/Title
@onready var name_input: LineEdit = $RegistrationCenter/RegPanel/Margin/VBox/NameRow/NameInput
@onready var age_input: SpinBox = $RegistrationCenter/RegPanel/Margin/VBox/AgeRow/AgeSpin
@onready var err_label: Label = $RegistrationCenter/RegPanel/Margin/VBox/ErrorLabel
@onready var enter_btn: Button = $RegistrationCenter/RegPanel/Margin/VBox/EnterButton
@onready var veil: ColorRect = $Veil


func _ready() -> void:
	get_tree().paused = false
	ParchmentTheme.style_display_label(lie_lbl, 96, Color(0.98, 0.99, 1.0, 1.0), 10)
	ParchmentTheme.style_display_label(amp_lbl, 74, ParchmentTheme.WAX_RED, 9)
	ParchmentTheme.style_display_label(die_lbl, 96, ParchmentTheme.WAX_GOLD, 10)
	ParchmentTheme.style_display_label(reg_title, 30, ParchmentTheme.WAX_GOLD, 6)

	tagline_lbl.add_theme_font_override("font", ParchmentTheme.get_ui_font())
	reg_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_wax_button(enter_btn)

	enter_btn.pressed.connect(_on_enter_pressed)
	name_input.text_submitted.connect(func(_t): _on_enter_pressed())

	reg_center.visible = false
	err_label.visible = false
	veil.visible = false

	_play_splash_animation()


func _play_splash_animation() -> void:
	lie_lbl.modulate.a = 0.0
	amp_lbl.modulate.a = 0.0
	die_lbl.modulate.a = 0.0
	tagline_lbl.modulate.a = 0.0

	# Wait 1 frame so HBoxContainer finishes layout and all sizes/pivots are exact
	await get_tree().process_frame
	if not is_inside_tree() or _intro_done:
		return

	for lbl in [lie_lbl, amp_lbl, die_lbl, tagline_lbl]:
		lbl.pivot_offset = lbl.size * 0.5
	logo_holder.pivot_offset = logo_holder.size * 0.5
	logo_holder.rotation_degrees = -3.0

	lie_lbl.scale = Vector2(2.6, 2.6)
	amp_lbl.scale = Vector2(2.8, 2.8)
	die_lbl.scale = Vector2(2.6, 2.6)
	tagline_lbl.scale = Vector2(0.82, 0.82)

	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_callback(func(): GameManager.play_sfx("slam", 0.04, 0.85))
	tw.tween_property(lie_lbl, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(lie_lbl, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_callback(func(): GameManager.play_sfx("trap_mutate", 0.05, 0.8))
	tw.tween_property(amp_lbl, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(amp_lbl, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_callback(func(): GameManager.play_sfx("slam", 0.04, 0.95))
	tw.tween_property(die_lbl, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(die_lbl, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_callback(func(): GameManager.play_sfx("checkpoint", 0.03, 0.85))
	tw.tween_property(tagline_lbl, "modulate:a", 1.0, 0.30)
	tw.parallel().tween_property(tagline_lbl, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.85)
	tw.tween_callback(_on_splash_finished)


func _unhandled_input(event: InputEvent) -> void:
	if _intro_done or _transitioning:
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		_on_splash_finished()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_on_splash_finished()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_on_splash_finished()


func _on_splash_finished() -> void:
	if _intro_done:
		return
	_intro_done = true
	skip_lbl.visible = false

	if GameManager.profile_registered:
		_go_to_menu()
	else:
		_show_registration()


func _show_registration() -> void:
	$CenterSplash.visible = false
	reg_center.visible = true
	reg_panel.modulate.a = 0.0
	reg_panel.scale = Vector2(0.90, 0.90)
	reg_panel.pivot_offset = reg_panel.size * 0.5
	if GameManager.player_name != "Courier" and not GameManager.player_name.is_empty():
		name_input.text = GameManager.player_name
	if GameManager.player_age >= 5:
		age_input.value = GameManager.player_age

	var tw := create_tween().set_parallel(true)
	tw.tween_property(reg_panel, "modulate:a", 1.0, 0.24)
	tw.tween_property(reg_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	name_input.grab_focus()


func _on_enter_pressed() -> void:
	var p_name := name_input.text.strip_edges()
	var p_age := int(age_input.value)
	if p_name.length() < 2:
		err_label.text = "Please enter a name (at least 2 characters)."
		err_label.visible = true
		GameManager.play_sfx("trap_warn", 0.05, 0.8)
		return
	if p_age < 5 or p_age > 99:
		err_label.text = "Please enter a valid age (5 - 99)."
		err_label.visible = true
		GameManager.play_sfx("trap_warn", 0.05, 0.8)
		return

	err_label.visible = false
	GameManager.player_name = p_name
	GameManager.player_age = p_age
	GameManager.profile_registered = true
	GameManager.save_progress()

	var lb := get_node_or_null("/root/LeaderboardManager")
	if lb != null and lb.has_method("sync_and_fetch"):
		lb.call("sync_and_fetch")

	GameManager.play_sfx("victory", 0.02, 0.85)
	_go_to_menu()


func _go_to_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	veil.visible = true
	veil.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(veil, "modulate:a", 1.0, 0.28)
	tw.tween_callback(func(): GameManager.go_to_main_menu())
