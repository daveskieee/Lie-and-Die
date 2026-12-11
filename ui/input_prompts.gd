extends RefCounted

## Gamepad binding setup & Keyboard/Gamepad dynamic control prompt switcher.

const KEYBOARD_HINT := "A/D or Arrows: Move  |  Space/W/Up: Jump & Double Jump  |  R: Retry  |  Tab: Journal  |  Esc: Pause"
const GAMEPAD_HINT := "Left Stick / D-Pad: Move  |  A: Jump & Double Jump  |  Y: Retry  |  X: Journal  |  Start: Pause"


static func ensure_gamepad_bindings() -> void:
	_add_joy_btn("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)

	_add_joy_btn("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)

	_add_joy_btn("jump", JOY_BUTTON_A)
	_add_joy_btn("jump", JOY_BUTTON_B)

	_add_joy_btn("restart", JOY_BUTTON_Y)
	_add_joy_btn("restart", JOY_BUTTON_BACK)

	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
	_add_joy_btn("pause", JOY_BUTTON_START)

	if not InputMap.has_action("journal"):
		InputMap.add_action("journal")
	_add_joy_btn("journal", JOY_BUTTON_X)


static func is_gamepad_event(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return true
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > 0.35
	return false


static func is_keyboard_event(event: InputEvent) -> bool:
	return event is InputEventKey


static func get_hint_text(using_gamepad: bool) -> String:
	return GAMEPAD_HINT if using_gamepad else KEYBOARD_HINT


static func _add_joy_btn(action: String, btn: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn:
			return
	var jb := InputEventJoypadButton.new()
	jb.button_index = btn
	InputMap.action_add_event(action, jb)


static func _add_joy_axis(action: String, axis: JoyAxis, axis_val: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion:
			var jm := ev as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == signf(axis_val):
				return
	var j := InputEventJoypadMotion.new()
	j.axis = axis
	j.axis_value = axis_val
	InputMap.action_add_event(action, j)
