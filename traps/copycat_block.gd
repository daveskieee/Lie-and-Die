extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var slam_distance: float = 3.2
@export var slam_trigger_x: float = 1.6
@export var slam_speed: float = 22.0
@export var reset_speed: float = 5.0

enum State { IDLE, FLIPPING, ARMED, SLAMMING, SLAMMED }

var _state: int = State.IDLE
var _base_pos: Vector3
var _player: Player
var _slam_wait: float = 0.0
var _flip_tween: Tween

@onready var block_body: StaticBody3D = $BlockBody
@onready var visual_pivot: Node3D = $BlockBody/VisualPivot
@onready var spikes_node: Node3D = $BlockBody/VisualPivot/Spikes
@onready var hit_below_area: Area3D = $BlockBody/HitBelowArea
@onready var hazard_area: Area3D = $BlockBody/HazardArea
@onready var block_mesh: MeshInstance3D = $BlockBody/VisualPivot/BlockMesh

var _mat_mystery: StandardMaterial3D
var _mat_angry: StandardMaterial3D


func _ready() -> void:
	add_to_group("traps")
	_base_pos = block_body.position

	_mat_mystery = CraftMaterials.make_metal_material(
		Color(0.96, 0.76, 0.20), Color(0.95, 0.68, 0.10), 0.25, Vector3(0.9, 0.9, 0.9), 0.82, 0.30
	)
	_mat_angry = CraftMaterials.make_metal_material(
		Color(0.32, 0.26, 0.34), Color(0.88, 0.14, 0.18), 0.35, Vector3(0.9, 0.9, 0.9), 0.80, 0.38
	)

	var spike_mat := CraftMaterials.make_metal_material(
		Color(0.95, 0.16, 0.18), Color(1.0, 0.15, 0.15), 0.70, Vector3(1.2, 1.2, 1.2), 0.82, 0.24
	)
	for sp in spikes_node.get_children():
		if sp is MeshInstance3D:
			(sp as MeshInstance3D).material_override = spike_mat

	# Hide legacy white CenterMark square so CopycatBlock is 100% visually identical to RealPrizeBlock!
	var legacy_mark := visual_pivot.get_node_or_null("CenterMark") as Node3D
	if legacy_mark != null:
		legacy_mark.visible = false

	# Bold '?' mark on front & angry LED eyes inside Spikes node
	if visual_pivot.get_node_or_null("QLabel") == null:
		var q := Label3D.new()
		q.name = "QLabel"
		q.text = "?"
		q.font_size = 150
		q.modulate = Color(0.12, 0.12, 0.16, 1.0)
		q.position = Vector3(0.0, 0.0, 0.94)
		visual_pivot.add_child(q)

		var angry_eye_mat := StandardMaterial3D.new()
		angry_eye_mat.albedo_color = Color(1.0, 0.22, 0.24)
		angry_eye_mat.emission_enabled = true
		angry_eye_mat.emission = Color(1.0, 0.16, 0.20)
		angry_eye_mat.emission_energy_multiplier = 2.4
		for x_off in [-0.28, 0.28]:
			var eye := MeshInstance3D.new()
			var em := BoxMesh.new()
			em.size = Vector3(0.24, 0.12, 0.08)
			em.material = angry_eye_mat
			eye.mesh = em
			eye.position = Vector3(x_off, 0.12, 0.94)
			eye.rotation_degrees.z = -18.0 if x_off < 0.0 else 18.0
			spikes_node.add_child(eye)

	hit_below_area.body_entered.connect(_on_hit_below)
	hazard_area.body_entered.connect(_on_hazard_entered)
	reset_trap()


func _on_hit_below(body: Node3D) -> void:
	if _state != State.IDLE:
		return
	if not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return
	# Trigger flip when hit from below (player moving upward or beneath block)
	if player.global_position.y < block_body.global_position.y - 0.15:
		_trigger_flip()


func _trigger_flip() -> void:
	_state = State.FLIPPING
	block_mesh.material_override = _mat_angry
	spikes_node.visible = true
	GameManager.play_sfx("trap_mutate", 0.06, 0.95)
	GameManager.notify_trap_mutated("copycat_block")
	GameManager.request_camera_shake(0.18, 0.12)

	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_flip_tween = create_tween()
	_flip_tween.tween_property(visual_pivot, "position:y", 0.35, 0.08).set_ease(Tween.EASE_OUT)
	_flip_tween.parallel().tween_property(visual_pivot, "rotation_degrees:z", 180.0, 0.18).set_trans(Tween.TRANS_BACK)
	_flip_tween.tween_property(visual_pivot, "position:y", 0.0, 0.08).set_ease(Tween.EASE_IN)
	_flip_tween.tween_callback(func():
		if _state == State.FLIPPING:
			visual_pivot.rotation_degrees.z = 0.0
			_state = State.ARMED
	)


func _on_hazard_entered(body: Node3D) -> void:
	if _state == State.IDLE:
		return
	if body is Player:
		(body as Player).die()


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead:
		return

	if _state == State.ARMED:
		var dx := absf(_player.global_position.x - block_body.global_position.x)
		var below := _player.global_position.y < block_body.global_position.y + 0.5
		if dx <= slam_trigger_x and below:
			_state = State.SLAMMING
			GameManager.play_sfx("trap_warn", 0.06, 0.85)
	elif _state == State.SLAMMING:
		var target_y := _base_pos.y - slam_distance
		block_body.position.y = move_toward(block_body.position.y, target_y, slam_speed * delta)
		if is_equal_approx(block_body.position.y, target_y):
			_state = State.SLAMMED
			_slam_wait = 0.75
			GameManager.play_sfx("slam", 0.06, 1.0)
			GameManager.request_camera_shake(0.42, 0.22)
	elif _state == State.SLAMMED:
		_slam_wait -= delta
		if _slam_wait <= 0.0:
			block_body.position.y = move_toward(block_body.position.y, _base_pos.y, reset_speed * delta)
			if is_equal_approx(block_body.position.y, _base_pos.y):
				_state = State.ARMED


func reset_trap() -> void:
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_state = State.IDLE
	_slam_wait = 0.0
	block_body.position = _base_pos
	visual_pivot.position = Vector3.ZERO
	visual_pivot.rotation_degrees = Vector3.ZERO
	spikes_node.visible = false
	block_mesh.material_override = _mat_mystery
