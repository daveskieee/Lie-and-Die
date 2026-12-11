extends StaticBody3D

## Jump-Toggle Platform: Swaps between SOLID and GHOST every time the player jumps!

const MeshKit := preload("res://visuals/mesh_kit.gd")

@export var block_size: Vector3 = Vector3(4.2, 0.65, 2.4)
@export var starts_solid: bool = true
@export var solid_color: Color = Color(0.18, 0.86, 1.0)
@export var alt_color: Color = Color(1.0, 0.26, 0.42)

var _is_solid: bool = true
var _col: CollisionShape3D
var _mesh_inst: MeshInstance3D
var _mat_solid: StandardMaterial3D
var _mat_ghost: StandardMaterial3D
var _connected: bool = false


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 1
	collision_mask = 0
	_build_visuals()
	_apply_state(starts_solid)
	call_deferred("_connect_player")


func _connect_player() -> void:
	if _connected:
		return
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Player
		if p != null and not p.jumped.is_connected(_on_player_jumped):
			p.jumped.connect(_on_player_jumped)
			_connected = true


func _build_visuals() -> void:
	for c in get_children():
		c.queue_free()

	_col = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = block_size
	_col.shape = sh
	add_child(_col)

	var col_tint := solid_color if starts_solid else alt_color

	_mat_solid = StandardMaterial3D.new()
	_mat_solid.albedo_color = col_tint
	_mat_solid.roughness = 0.25
	_mat_solid.metallic = 0.2
	_mat_solid.emission_enabled = true
	_mat_solid.emission = col_tint
	_mat_solid.emission_energy_multiplier = 0.85

	_mat_ghost = StandardMaterial3D.new()
	_mat_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ghost.albedo_color = Color(col_tint.r, col_tint.g, col_tint.b, 0.18)
	_mat_ghost.roughness = 0.4
	_mat_ghost.emission_enabled = true
	_mat_ghost.emission = col_tint
	_mat_ghost.emission_energy_multiplier = 0.15

	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.mesh = MeshKit.make_beveled_box_mesh(block_size, 0.10)
	add_child(_mesh_inst)


func _on_player_jumped(_pos: Vector3) -> void:
	_apply_state(not _is_solid)


func _apply_state(solid: bool) -> void:
	_is_solid = solid
	if _col != null:
		_col.set_deferred("disabled", not solid)
	if _mesh_inst != null:
		_mesh_inst.material_override = _mat_solid if solid else _mat_ghost
		_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if solid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func reset_trap() -> void:
	_apply_state(starts_solid)
