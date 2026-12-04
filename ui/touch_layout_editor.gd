extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")
const TouchControlsScript := preload("res://ui/touch_controls.gd")

const BASE_SIZES := {
	"left": Vector2(116, 116),
	"right": Vector2(116, 116),
	"jump": Vector2(132, 132),
	"retry": Vector2(84, 84),
}

var _draft_scale: float = 1.0
var _draft_opacity: float = 0.88
var _draft_offsets: Dictionary = {}
var _dragging_key: String = ""
var _drag_offset: Vector2 = Vector2.ZERO
var _handles: Dictionary = {} # key -> TextureRect

@onready var top_panel: PanelContainer = $TopBar
@onready var size_slider: HSlider = $TopBar/Margin/HBox/SizeSlider
@onready var size_label: Label = $TopBar/Margin/HBox/SizeValue
@onready var opacity_slider: HSlider = $TopBar/Margin/HBox/OpacitySlider
@onready var opacity_label: Label = $TopBar/Margin/HBox/OpacityValue
@onready var reset_btn: Button = $TopBar/Margin/HBox/ResetButton
@onready var save_btn: Button = $TopBar/Margin/HBox/SaveButton
@onready var preview_layer: Control = $PreviewLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	top_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_parchment_button(reset_btn)
	ParchmentTheme.style_wax_button(save_btn)

	size_slider.value_changed.connect(_on_sliders_changed)
	opacity_slider.value_changed.connect(_on_sliders_changed)
	reset_btn.pressed.connect(_on_reset_pressed)
	save_btn.pressed.connect(_on_save_pressed)
	get_viewport().size_changed.connect(_refresh_handles)

	_build_handles()


func open_editor() -> void:
	_draft_scale = GameManager.touch_scale
	_draft_opacity = GameManager.touch_opacity
	_draft_offsets = GameManager.touch_offsets.duplicate(true)
	size_slider.set_value_no_signal(_draft_scale * 100.0)
	opacity_slider.set_value_no_signal(_draft_opacity * 100.0)
	_dragging_key = ""
	visible = true
	_refresh_handles()


func _build_handles() -> void:
	var bg_dark := Color(0.08, 0.09, 0.14, 0.80)
	var bg_red := Color(0.92, 0.18, 0.26, 0.86)
	var gold := Color(1.0, 0.80, 0.16, 0.98)

	var specs := {
		"left": {"bg": bg_dark, "border": gold, "label": "LEFT"},
		"right": {"bg": bg_dark, "border": gold, "label": "RIGHT"},
		"jump": {"bg": bg_red, "border": gold, "label": "JUMP"},
		"retry": {"bg": bg_dark, "border": Color(0.95, 0.3, 0.35, 0.95), "label": "RETRY"},
	}

	for key in specs.keys():
		var sz: Vector2 = BASE_SIZES[key]
		var tr := TextureRect.new()
		tr.name = "Handle_%s" % key
		tr.texture = TouchControlsScript.make_button_tex(int(sz.x), int(sz.y), specs[key]["bg"], specs[key]["border"], key)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_STOP
		tr.gui_input.connect(_on_handle_gui_input.bind(key))

		var tag := Label.new()
		tag.text = specs[key]["label"]
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_override("font", ParchmentTheme.get_ui_font())
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD)
		tag.position = Vector2(0.0, -22.0)
		tag.size = Vector2(sz.x, 20.0)
		tr.add_child(tag)

		preview_layer.add_child(tr)
		_handles[key] = tr


func _refresh_handles() -> void:
	size_label.text = "%d%%" % int(round(_draft_scale * 100.0))
	opacity_label.text = "%d%%" % int(round(_draft_opacity * 100.0))

	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280.0, 720.0)

	for key in _handles.keys():
		var tr: TextureRect = _handles[key]
		var sz: Vector2 = BASE_SIZES[key] * _draft_scale
		tr.size = sz
		tr.modulate = Color(1.0, 1.0, 1.0, _draft_opacity)
		var norm: Vector2 = _draft_offsets.get(key, GameManager.DEFAULT_TOUCH_OFFSETS[key])
		var center := Vector2(norm.x * vp.x, norm.y * vp.y)
		center.x = clampf(center.x, sz.x * 0.5 + 12.0, vp.x - sz.x * 0.5 - 12.0)
		center.y = clampf(center.y, sz.y * 0.5 + 88.0, vp.y - sz.y * 0.5 - 12.0)
		tr.position = center - sz * 0.5
		if tr.get_child_count() > 0:
			var tag := tr.get_child(0) as Label
			if tag != null:
				tag.size.x = sz.x


func _on_handle_gui_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging_key = key
				var tr: TextureRect = _handles[key]
				_drag_offset = tr.position - get_viewport().get_mouse_position()
			elif _dragging_key == key:
				_dragging_key = ""
	elif event is InputEventMouseMotion and _dragging_key == key:
		_move_handle_to(key, get_viewport().get_mouse_position() + _drag_offset)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_dragging_key = key
			var tr: TextureRect = _handles[key]
			_drag_offset = tr.position - st.position
		elif _dragging_key == key:
			_dragging_key = ""
	elif event is InputEventScreenDrag and _dragging_key == key:
		var sd := event as InputEventScreenDrag
		_move_handle_to(key, sd.position + _drag_offset)


func _move_handle_to(key: String, top_left: Vector2) -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var tr: TextureRect = _handles[key]
	var sz := tr.size
	var center := top_left + sz * 0.5
	center.x = clampf(center.x, sz.x * 0.5 + 12.0, vp.x - sz.x * 0.5 - 12.0)
	center.y = clampf(center.y, sz.y * 0.5 + 88.0, vp.y - sz.y * 0.5 - 12.0)
	tr.position = center - sz * 0.5
	_draft_offsets[key] = Vector2(center.x / vp.x, center.y / vp.y)


func _on_sliders_changed(_val: float) -> void:
	_draft_scale = size_slider.value / 100.0
	_draft_opacity = opacity_slider.value / 100.0
	_refresh_handles()


func _on_reset_pressed() -> void:
	_draft_scale = 1.0
	_draft_opacity = 0.88
	_draft_offsets = GameManager.DEFAULT_TOUCH_OFFSETS.duplicate(true)
	size_slider.set_value_no_signal(100.0)
	opacity_slider.set_value_no_signal(88.0)
	_refresh_handles()


func _on_save_pressed() -> void:
	GameManager.set_touch_settings(_draft_scale, _draft_opacity, _draft_offsets)
	visible = false
	closed.emit()
