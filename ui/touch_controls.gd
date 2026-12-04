extends Control

## Multi-touch mobile controls for Android & iOS with saved custom positions, scale, and opacity.

const BASE_SIZES := {
	"left": Vector2(116, 116),
	"right": Vector2(116, 116),
	"jump": Vector2(132, 132),
	"retry": Vector2(84, 84),
}

@onready var left_btn: TouchScreenButton = $LeftTouch
@onready var right_btn: TouchScreenButton = $RightTouch
@onready var jump_btn: TouchScreenButton = $JumpTouch
@onready var retry_btn: TouchScreenButton = $RetryTouch


func _ready() -> void:
	_build_button_textures()
	GameManager.touch_layout_changed.connect(apply_layout)
	get_viewport().size_changed.connect(apply_layout)
	apply_layout()
	_refresh_visibility()


func _refresh_visibility() -> void:
	visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


func set_controls_enabled(enabled: bool) -> void:
	if not (DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")):
		visible = false
		return
	visible = enabled


func apply_layout() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280.0, 720.0)

	var s := GameManager.touch_scale
	var op := GameManager.touch_opacity
	modulate = Color(1.0, 1.0, 1.0, op)

	var buttons := {
		"left": left_btn,
		"right": right_btn,
		"jump": jump_btn,
		"retry": retry_btn,
	}

	for key in buttons.keys():
		var btn: TouchScreenButton = buttons[key]
		if btn == null:
			continue
		btn.scale = Vector2(s, s)
		var norm: Vector2 = GameManager.touch_offsets.get(key, GameManager.DEFAULT_TOUCH_OFFSETS[key])
		var sz: Vector2 = BASE_SIZES[key] * s
		var center := Vector2(norm.x * vp.x, norm.y * vp.y)
		center.x = clampf(center.x, sz.x * 0.5 + 12.0, vp.x - sz.x * 0.5 - 12.0)
		center.y = clampf(center.y, sz.y * 0.5 + 64.0, vp.y - sz.y * 0.5 - 12.0)
		btn.position = center - sz * 0.5


static func make_button_tex(w: int, h: int, bg: Color, border: Color, symbol: String) -> ImageTexture:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(bg)

	for y in range(h):
		for x in range(w):
			if x < 4 or x >= w - 4 or y < 4 or y >= h - 4:
				img.set_pixel(x, y, border)

	var fg := Color(0.98, 0.98, 1.0, 0.96)
	var cx := w / 2
	var cy := h / 2
	if symbol == "left":
		for dy in range(-22, 23):
			var span := 22 - absi(dy)
			for dx in range(-span, 8):
				var px := cx + dx - 4
				var py := cy + dy
				if px >= 6 and px < w - 6 and py >= 6 and py < h - 6:
					img.set_pixel(px, py, fg)
	elif symbol == "right":
		for dy in range(-22, 23):
			var span := 22 - absi(dy)
			for dx in range(-8, span):
				var px := cx + dx + 4
				var py := cy + dy
				if px >= 6 and px < w - 6 and py >= 6 and py < h - 6:
					img.set_pixel(px, py, fg)
	elif symbol == "jump":
		for dy in range(-24, 20):
			var span := (dy + 24) / 2 + 4
			if dy > 4:
				span = 10
			for dx in range(-span, span + 1):
				var px := cx + dx
				var py := cy + dy
				if px >= 6 and px < w - 6 and py >= 6 and py < h - 6:
					img.set_pixel(px, py, fg)
	elif symbol == "retry":
		for y in range(cy - 16, cy + 17):
			for x in range(cx - 16, cx + 17):
				var dist := Vector2(float(x - cx), float(y - cy)).length()
				if dist >= 10.0 and dist <= 16.0 and not (x > cx and y < cy):
					img.set_pixel(x, y, fg)

	return ImageTexture.create_from_image(img)


func _build_button_textures() -> void:
	var bg_dark := Color(0.08, 0.09, 0.14, 0.76)
	var bg_dark_p := Color(0.20, 0.22, 0.30, 0.92)
	var bg_red := Color(0.92, 0.18, 0.26, 0.82)
	var bg_red_p := Color(1.0, 0.80, 0.16, 0.94)
	var gold := Color(1.0, 0.80, 0.16, 0.95)

	left_btn.texture_normal = make_button_tex(116, 116, bg_dark, gold, "left")
	left_btn.texture_pressed = make_button_tex(116, 116, bg_dark_p, Color.WHITE, "left")

	right_btn.texture_normal = make_button_tex(116, 116, bg_dark, gold, "right")
	right_btn.texture_pressed = make_button_tex(116, 116, bg_dark_p, Color.WHITE, "right")

	jump_btn.texture_normal = make_button_tex(132, 132, bg_red, gold, "jump")
	jump_btn.texture_pressed = make_button_tex(132, 132, bg_red_p, Color.WHITE, "jump")

	retry_btn.texture_normal = make_button_tex(84, 84, bg_dark, Color(0.95, 0.3, 0.35, 0.92), "retry")
	retry_btn.texture_pressed = make_button_tex(84, 84, bg_dark_p, Color.WHITE, "retry")
