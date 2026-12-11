extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

const PRESETS := ["LOW", "MEDIUM", "HIGH"]
const SHADOW_LABELS := ["OFF", "MEDIUM", "HIGH"]
const EFFECTS_LABELS := ["LOW", "MEDIUM", "HIGH"]
const FPS_OPTIONS := [30, 60, 120]

@onready var panel: PanelContainer = $Center/SettingsPanel
@onready var gpu_label: Label = $Center/SettingsPanel/Margin/VBox/GpuLabel
@onready var preset_btn: Button = $Center/SettingsPanel/Margin/VBox/GraphicsPresetRow/PresetButton
@onready var auto_btn: Button = $Center/SettingsPanel/Margin/VBox/GraphicsPresetRow/AutoDetectButton
@onready var res_slider: HSlider = $Center/SettingsPanel/Margin/VBox/ResRow/ResSlider
@onready var res_val: Label = $Center/SettingsPanel/Margin/VBox/ResRow/ResValue
@onready var shadow_btn: Button = $Center/SettingsPanel/Margin/VBox/GraphicsTogglesRow/ShadowButton
@onready var effects_btn: Button = $Center/SettingsPanel/Margin/VBox/GraphicsTogglesRow/EffectsButton
@onready var fps_btn: Button = $Center/SettingsPanel/Margin/VBox/GraphicsTogglesRow/FpsButton

@onready var shake_slider: HSlider = $Center/SettingsPanel/Margin/VBox/ShakeRow/ShakeSlider
@onready var shake_val: Label = $Center/SettingsPanel/Margin/VBox/ShakeRow/ShakeValue
@onready var master_slider: HSlider = $Center/SettingsPanel/Margin/VBox/MasterRow/MasterSlider
@onready var master_val: Label = $Center/SettingsPanel/Margin/VBox/MasterRow/MasterValue
@onready var sfx_slider: HSlider = $Center/SettingsPanel/Margin/VBox/SfxRow/SfxSlider
@onready var sfx_val: Label = $Center/SettingsPanel/Margin/VBox/SfxRow/SfxValue
@onready var fullscreen_button: Button = $Center/SettingsPanel/Margin/VBox/ActionRow/FullscreenToggle
@onready var voice_button: Button = $Center/SettingsPanel/Margin/VBox/ActionRow/VoiceToggle
@onready var customize_touch_btn: Button = $Center/SettingsPanel/Margin/VBox/ActionRow/CustomizeTouchButton
@onready var close_button: Button = $Center/SettingsPanel/Margin/VBox/CloseButton
@onready var touch_editor: Control = $TouchLayoutEditor
var _contrast_btn: Button
var _music_slider: HSlider
var _music_val: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	for b in [preset_btn, auto_btn, shadow_btn, effects_btn, fps_btn, fullscreen_button, voice_button, customize_touch_btn]:
		ParchmentTheme.style_parchment_button(b)
	ParchmentTheme.style_wax_button(close_button)

	preset_btn.pressed.connect(_on_cycle_preset)
	auto_btn.pressed.connect(_on_auto_detect)
	res_slider.value_changed.connect(_on_res_changed)
	shadow_btn.pressed.connect(_on_cycle_shadows)
	effects_btn.pressed.connect(_on_cycle_effects)
	fps_btn.pressed.connect(_on_cycle_fps)

	shake_slider.value_changed.connect(_on_any_changed)
	master_slider.value_changed.connect(_on_any_changed)
	sfx_slider.value_changed.connect(_on_any_changed)
	fullscreen_button.pressed.connect(_on_fullscreen_toggled)
	voice_button.pressed.connect(_on_voice_toggled)
	customize_touch_btn.pressed.connect(_on_customize_touch_pressed)
	close_button.pressed.connect(_on_close_pressed)

	var action_row := fullscreen_button.get_parent() as HBoxContainer
	if action_row != null and action_row.get_node_or_null("ContrastToggle") == null:
		_contrast_btn = Button.new()
		_contrast_btn.name = "ContrastToggle"
		ParchmentTheme.style_parchment_button(_contrast_btn)
		_contrast_btn.pressed.connect(_on_contrast_toggled)
		action_row.add_child(_contrast_btn)

	var vbox := master_slider.get_parent().get_parent() as VBoxContainer
	if vbox != null and vbox.get_node_or_null("MusicRow") == null:
		var mrow := HBoxContainer.new()
		mrow.name = "MusicRow"
		mrow.add_theme_constant_override("separation", 12)
		var mlbl := Label.new()
		mlbl.custom_minimum_size = Vector2(150, 0)
		mlbl.text = "Music Volume"
		mlbl.add_theme_font_size_override("font_size", 15)
		mlbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 1.0))
		mrow.add_child(mlbl)
		_music_slider = HSlider.new()
		_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_music_slider.min_value = 0.0
		_music_slider.max_value = 100.0
		_music_slider.step = 5.0
		_music_slider.value_changed.connect(_on_music_changed)
		mrow.add_child(_music_slider)
		_music_val = Label.new()
		_music_val.custom_minimum_size = Vector2(54, 0)
		_music_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_music_val.add_theme_color_override("font_color", Color(1.0, 0.80, 0.22, 1.0))
		mrow.add_child(_music_val)
		vbox.add_child(mrow)
		vbox.move_child(mrow, master_slider.get_parent().get_index() + 1)

	sync_from_manager()


func open_settings() -> void:
	sync_from_manager()
	visible = true


func sync_from_manager() -> void:
	res_slider.set_value_no_signal(GameManager.render_scale * 100.0)
	shake_slider.set_value_no_signal(GameManager.screen_shake_scale * 100.0)
	master_slider.set_value_no_signal(GameManager.master_volume * 100.0)
	if _music_slider != null:
		_music_slider.set_value_no_signal(GameManager.music_volume * 100.0)
	sfx_slider.set_value_no_signal(GameManager.sfx_volume * 100.0)
	_update_labels()


func _update_labels() -> void:
	gpu_label.text = "Chipset / GPU: %s  (Recommended: %s)" % [GameManager.detected_gpu_name, GameManager.recommended_preset]
	preset_btn.text = "Preset: %s" % GameManager.graphics_preset
	res_val.text = "%d%%" % int(round(res_slider.value))
	shadow_btn.text = "Shadows: %s" % SHADOW_LABELS[clampi(GameManager.shadow_quality, 0, 2)]
	effects_btn.text = "Effects: %s" % EFFECTS_LABELS[clampi(GameManager.effects_quality, 0, 2)]
	fps_btn.text = "FPS: %d" % GameManager.target_fps
	shake_val.text = "%d%%" % int(round(shake_slider.value))
	master_val.text = "%d%%" % int(round(master_slider.value))
	if _music_val != null and _music_slider != null:
		_music_val.text = "%d%%" % int(round(_music_slider.value))
	sfx_val.text = "%d%%" % int(round(sfx_slider.value))
	fullscreen_button.text = "Fullscreen: ON" if GameManager.fullscreen else "Fullscreen: OFF"
	voice_button.text = "Voice Taunts: ON" if GameManager.voice_taunts_enabled else "Voice Taunts: OFF"
	if _contrast_btn != null:
		_contrast_btn.text = "Hazard & Platform Contrast: ON" if GameManager.high_contrast_hazards else "Hazard & Platform Contrast: OFF"


func _on_music_changed(_val: float) -> void:
	if _music_slider == null:
		return
	GameManager.music_volume = clampf(_music_slider.value / 100.0, 0.0, 1.0)
	GameManager.apply_settings()
	GameManager.save_progress()
	_update_labels()


func _on_contrast_toggled() -> void:
	GameManager.high_contrast_hazards = not GameManager.high_contrast_hazards
	GameManager.save_progress()
	GameManager.settings_changed.emit()
	_update_labels()


func _on_cycle_preset() -> void:
	var idx := PRESETS.find(GameManager.graphics_preset)
	var next_preset: String = PRESETS[(idx + 1) % PRESETS.size()]
	GameManager.apply_graphics_preset(next_preset, true)
	sync_from_manager()


func _on_auto_detect() -> void:
	GameManager.apply_graphics_preset(GameManager.recommended_preset, true)
	sync_from_manager()


func _on_res_changed(_val: float) -> void:
	GameManager.set_custom_graphics(res_slider.value / 100.0, GameManager.shadow_quality, GameManager.effects_quality, GameManager.target_fps)
	_update_labels()


func _on_cycle_shadows() -> void:
	var next_s := (GameManager.shadow_quality + 1) % 3
	GameManager.set_custom_graphics(GameManager.render_scale, next_s, GameManager.effects_quality, GameManager.target_fps)
	_update_labels()


func _on_cycle_effects() -> void:
	var next_e := (GameManager.effects_quality + 1) % 3
	GameManager.set_custom_graphics(GameManager.render_scale, GameManager.shadow_quality, next_e, GameManager.target_fps)
	_update_labels()


func _on_cycle_fps() -> void:
	var idx := FPS_OPTIONS.find(GameManager.target_fps)
	var next_fps: int = FPS_OPTIONS[(idx + 1) % FPS_OPTIONS.size()]
	GameManager.set_custom_graphics(GameManager.render_scale, GameManager.shadow_quality, GameManager.effects_quality, next_fps)
	_update_labels()


func _on_customize_touch_pressed() -> void:
	touch_editor.open_editor()


func _on_any_changed(_val: float) -> void:
	_update_labels()
	GameManager.set_settings(
		shake_slider.value / 100.0,
		master_slider.value / 100.0,
		sfx_slider.value / 100.0,
		GameManager.fullscreen
	)


func _on_voice_toggled() -> void:
	GameManager.voice_taunts_enabled = not GameManager.voice_taunts_enabled
	GameManager.save_progress()
	_update_labels()
	if GameManager.voice_taunts_enabled:
		GameManager.play_voice_clip("voice_test", true)
	else:
		GameManager.stop_voice()


func _on_fullscreen_toggled() -> void:
	GameManager.set_settings(
		shake_slider.value / 100.0,
		master_slider.value / 100.0,
		sfx_slider.value / 100.0,
		not GameManager.fullscreen
	)
	_update_labels()


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
