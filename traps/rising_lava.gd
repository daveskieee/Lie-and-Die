extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")
const MeshKit := preload("res://visuals/mesh_kit.gd")

@export var width: float = 120.0
@export var start_y: float = -5.5
@export var max_y: float = 12.0
@export var rise_speed: float = 0.65

var _player: Player
var _rising: bool = false

@onready var col_shape: CollisionShape3D = $CollisionShape3D
@onready var lava_mesh: MeshInstance3D = $LavaMesh


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 0
	collision_mask = 2
	_apply_size()
	body_entered.connect(_on_body_entered)
	reset_trap()


func _apply_size() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 3.0, 6.0)
	col_shape.shape = shape

	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 3.0, 6.0)
	mesh.subdivide_width = 32
	mesh.subdivide_depth = 4
	mesh.material = MeshKit.make_lava_material()
	lava_mesh.mesh = mesh


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead or _player.is_level_complete:
		return

	if not _rising and _player.has_moved_since_spawn:
		_rising = true

	if _rising:
		position.y = move_toward(position.y, max_y, rise_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).die()


func reset_trap() -> void:
	_rising = false
	position.y = start_y
