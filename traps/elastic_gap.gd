extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var ledge_width: float = 4.0
@export var slide_offset_x: float = 4.0
@export var slide_speed: float = 18.0
@export var trigger_distance: float = 5.5
@export var ledge_color: Color = Color(0.45, 0.56, 0.32)

var _triggered: bool = false
var _retry_count: int = 0
var _player: Player
var _connected_player: bool = false

@onready var ledge_body: StaticBody3D = $LedgeBody
@onready var col_shape: CollisionShape3D = $LedgeBody/CollisionShape3D
@onready var ledge_mesh: MeshInstance3D = $LedgeBody/LedgeMesh


func _ready() -> void:
	add_to_group("traps")
	_apply_dimensions()
	reset_trap()


func _apply_dimensions() -> void:
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(ledge_width, 1.0, 2.6)
	col_shape.shape = box_shape

	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(ledge_width, 1.0, 2.6)
	box_mesh.material = CraftMaterials.make_cardboard_material(ledge_color)
	ledge_mesh.mesh = box_mesh

	if ledge_body.get_node_or_null("StitchTrim") == null:
		var trim := MeshInstance3D.new()
		trim.name = "StitchTrim"
		var tmesh := BoxMesh.new()
		tmesh.size = Vector3(ledge_width + 0.06, 0.14, 0.12)
		tmesh.material = CraftMaterials.make_stitch_trim_material(ledge_color.darkened(0.45))
		trim.mesh = tmesh
		trim.position = Vector3(0.0, 0.34, 1.32)
		ledge_body.add_child(trim)

		var rivet_mat := CraftMaterials.make_metal_material(Color(0.9, 0.72, 0.28), Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.85, 0.26)
		var rmesh := CylinderMesh.new()
		rmesh.top_radius = 0.08
		rmesh.bottom_radius = 0.08
		rmesh.height = 0.08
		rmesh.material = rivet_mat
		for side in [-1.0, 1.0]:
			var pin := MeshInstance3D.new()
			pin.mesh = rmesh
			pin.rotation_degrees.x = 90.0
			pin.position = Vector3(side * (ledge_width * 0.5 - 0.35), 0.12, 1.32)
			ledge_body.add_child(pin)


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
			if not _connected_player:
				_player.jumped.connect(_on_player_jumped)
				_connected_player = true
		else:
			return

	if not _player.is_dead and not _triggered:
		# On retry, if the player tries to walk straight onto the ledge without jumping, snap it open!
		if _retry_count >= 1:
			var dx := absf(_player.global_position.x - ledge_body.global_position.x)
			var dy := absf(_player.global_position.y - ledge_body.global_position.y)
			if dx <= ledge_width * 0.5 + 0.8 and dy <= 2.0:
				_trigger_slide()

	if _triggered:
		ledge_body.position.x = move_toward(ledge_body.position.x, slide_offset_x, slide_speed * delta)


func _on_player_jumped(pos: Vector3) -> void:
	if _triggered:
		return
	# Slide 4 units backward (away from player) mid-jump when player jumps toward this ledge
	var dx := ledge_body.global_position.x - pos.x
	var dy := absf(ledge_body.global_position.y - pos.y)
	if dx > -1.0 and dx <= trigger_distance and dy <= 3.5:
		_trigger_slide()


func _trigger_slide() -> void:
	if _triggered:
		return
	_triggered = true
	GameManager.play_sfx("trap_mutate", 0.08, 0.88)
	GameManager.notify_trap_mutated("elastic_gap")
	GameManager.request_camera_shake(0.2, 0.14)


func reset_trap() -> void:
	if _triggered:
		_retry_count += 1
	_triggered = false
	ledge_body.position = Vector3.ZERO
