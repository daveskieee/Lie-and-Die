extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var zone_size: Vector3 = Vector3(12.0, 9.0, 3.0)
@export var invert_on_enter: bool = true

@onready var col_shape: CollisionShape3D = $CollisionShape3D
@onready var field_mesh: MeshInstance3D = $FieldMesh


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 0
	collision_mask = 2
	_apply_size()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _apply_size() -> void:
	var shape := BoxShape3D.new()
	shape.size = zone_size
	col_shape.shape = shape

	var mesh := BoxMesh.new()
	mesh.size = zone_size
	var mat := CraftMaterials.make_crystal_material(Color(0.58, 0.26, 1.0, 0.20), 0.55, Vector3(0.45, 0.45, 0.45))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	field_mesh.mesh = mesh


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).set_gravity_inverted(invert_on_enter)
		GameManager.play_sfx("gravity", 0.05, 0.85)
		GameManager.notify_trap_mutated("gravity_zone")


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		var player := body as Player
		if not player.is_dead:
			player.set_gravity_inverted(not invert_on_enter)


func reset_trap() -> void:
	pass
