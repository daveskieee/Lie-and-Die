extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var starts_hidden: bool = false
@export var runaway_positions: Array = []
@export var runaway_trigger_dist: float = 2.8

var _completed: bool = false
var _revealed: bool = true
var _initial_pos: Vector3 = Vector3.ZERO
var _dodge_index: int = 0
var _dodge_cooldown: float = 0.0
var _dodge_tween: Tween
var _reveal_tween: Tween
var _player: Player

@onready var trigger_area: Area3D = $TriggerArea
@onready var trigger_col: CollisionShape3D = $TriggerArea/CollisionShape3D
@onready var visual: Node3D = $ArchVisual


func _ready() -> void:
	add_to_group("traps")
	_initial_pos = position
	var brass_mat := CraftMaterials.make_metal_material(
		Color(0.96, 0.82, 0.24), Color(0.95, 0.72, 0.12), 0.32, Vector3(0.9, 0.9, 0.9), 0.86, 0.25
	)
	for n_name in ["LeftPillar", "RightPillar", "TopBeam"]:
		var m := visual.get_node_or_null(n_name) as MeshInstance3D
		if m != null:
			m.material_override = brass_mat
	trigger_area.body_entered.connect(_on_body_entered)
	set_goal_revealed(not starts_hidden)


func _physics_process(delta: float) -> void:
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _completed or not _revealed or runaway_positions.is_empty() or _dodge_index >= runaway_positions.size():
		return
	if _dodge_cooldown > 0.0:
		return

	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead or _player.is_level_complete:
		return

	var dist := _player.global_position.distance_to(global_position + Vector3(0.0, 1.2, 0.0))
	if dist <= runaway_trigger_dist:
		var next_pos: Vector3 = runaway_positions[_dodge_index] as Vector3
		_dodge_index += 1
		_dodge_cooldown = 0.45
		GameManager.play_sfx("trap_warn", 0.15, 1.05)
		GameManager.request_camera_shake(0.22, 0.15)
		if _dodge_tween != null and _dodge_tween.is_valid():
			_dodge_tween.kill()
		_dodge_tween = create_tween()
		_dodge_tween.tween_property(self, "position", next_pos, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_goal_revealed(revealed: bool) -> void:
	_revealed = revealed
	if not is_node_ready():
		return
	if visual != null:
		visual.visible = revealed
	if trigger_col != null:
		trigger_col.set_deferred("disabled", not revealed)
	if revealed and visual != null:
		if _reveal_tween != null and _reveal_tween.is_valid():
			_reveal_tween.kill()
		visual.scale = Vector3(0.2, 0.2, 0.2)
		_reveal_tween = create_tween()
		_reveal_tween.tween_property(visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func reset_trap() -> void:
	if _completed:
		return
	if _dodge_tween != null and _dodge_tween.is_valid():
		_dodge_tween.kill()
	if _reveal_tween != null and _reveal_tween.is_valid():
		_reveal_tween.kill()
	_dodge_index = 0
	_dodge_cooldown = 0.0
	position = _initial_pos
	if visual != null:
		visual.scale = Vector3.ONE
	set_goal_revealed(not starts_hidden)


func _on_body_entered(body: Node3D) -> void:
	if _completed or not _revealed:
		return
	if not runaway_positions.is_empty() and _dodge_index < runaway_positions.size():
		return
	if not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return
	_completed = true
	player.is_level_complete = true
	player.velocity = Vector3.ZERO
	GameManager.play_sfx("victory", 0.02, 1.0)
	GameManager.complete_current_level()
