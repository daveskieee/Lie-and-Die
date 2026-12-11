class_name GameCamera
extends Camera3D

@export var target_path: NodePath
@export var follow_speed_x: float = 8.0
@export var follow_speed_y: float = 4.5
@export var y_offset: float = 3.2
@export var camera_z: float = 14.0
@export var pitch_deg: float = -6.0
@export var min_x: float = -4.0
@export var max_x: float = 200.0
@export var min_y: float = -4.0
@export var max_y: float = 20.0

var target: Node3D
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.25
var _target_tilt_deg: float = 0.0
var _base_position: Vector3 = Vector3(0, 3.2, 14.0)
var _lookahead_x: float = 2.0
var _lookahead_y: float = 0.0
var _dynamic_z: float = 14.0


func _ready() -> void:
	projection = Camera3D.PROJECTION_PERSPECTIVE
	fov = 50.0
	rotation_degrees.x = pitch_deg
	if not target_path.is_empty():
		target = get_node_or_null(target_path)
	if target == null:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			target = players[0]
	if target != null:
		_base_position = Vector3(
			clampf(target.global_position.x + 2.0, min_x, max_x),
			clampf(target.global_position.y + y_offset, min_y, max_y),
			camera_z
		)
		global_position = _base_position
	GameManager.camera_shake_requested.connect(_on_camera_shake_requested)


func set_target(node: Node3D) -> void:
	target = node
	if target != null:
		_base_position = Vector3(
			clampf(target.global_position.x + 2.0, min_x, max_x),
			clampf(target.global_position.y + y_offset, min_y, max_y),
			camera_z
		)
		global_position = _base_position


func set_gravity_tilt(inverted: bool) -> void:
	_target_tilt_deg = 5.0 if inverted else 0.0


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if intensity >= _shake_intensity or _shake_timer <= 0.0:
		_shake_intensity = intensity
		_shake_duration = maxf(0.05, duration)
		_shake_timer = _shake_duration


func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		var target_look := 2.4
		var target_look_y := 0.0
		var target_z := camera_z
		if target.has_method("get_facing_dir"):
			var fdir: float = target.get_facing_dir()
			target_look = 2.6 if fdir >= 0.0 else -1.6
		if target is CharacterBody3D:
			var vel := (target as CharacterBody3D).velocity
			var speed_zoom := clampf(absf(vel.x) * 0.09 + maxf(0.0, absf(vel.y) - 6.0) * 0.10, 0.0, 2.0)
			target_z = camera_z + speed_zoom
			if vel.y < -6.5:
				target_look_y = clampf((vel.y + 6.5) * 0.22, -2.8, 0.0)
			elif vel.y > 7.0:
				target_look_y = clampf((vel.y - 7.0) * 0.12, 0.0, 1.4)

		_lookahead_x = lerpf(_lookahead_x, target_look, minf(1.0, 3.8 * delta))
		_lookahead_y = lerpf(_lookahead_y, target_look_y, minf(1.0, 4.2 * delta))
		_dynamic_z = lerpf(_dynamic_z, target_z, minf(1.0, 3.2 * delta))

		var desired_x := clampf(target.global_position.x + _lookahead_x, min_x, max_x)
		var desired_y := clampf(target.global_position.y + y_offset + _lookahead_y, min_y, max_y)
		_base_position.x = lerpf(_base_position.x, desired_x, minf(1.0, follow_speed_x * delta))
		_base_position.y = lerpf(_base_position.y, desired_y, minf(1.0, follow_speed_y * delta))
		_base_position.z = _dynamic_z

	var shake_offset := Vector3.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var decay := _shake_timer / _shake_duration
		var amp := _shake_intensity * decay
		shake_offset = Vector3(
			randf_range(-amp, amp),
			randf_range(-amp, amp),
			0.0
		)

	global_position = _base_position + shake_offset
	rotation_degrees.x = pitch_deg
	rotation_degrees.z = lerpf(rotation_degrees.z, _target_tilt_deg, minf(1.0, 6.0 * delta))
