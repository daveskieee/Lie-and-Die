extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")
const MeshKit := preload("res://visuals/mesh_kit.gd")

@export var wall_size: Vector3 = Vector3(1.2, 2.6, 2.0)
@export var start_z: float = -5.0
@export var trigger_distance_x: float = 2.6
@export var lunge_speed: float = 34.0
@export var push_force_x: float = -7.5
@export var lethal_crush: bool = false

var _triggered: bool = false
var _lunged_done: bool = false
var _player: Player

@onready var wall_body: StaticBody3D = $WallBody
@onready var wall_col: CollisionShape3D = $WallBody/CollisionShape3D
@onready var wall_mesh: MeshInstance3D = $WallBody/WallMesh
@onready var push_area: Area3D = $WallBody/PushArea
@onready var push_col: CollisionShape3D = $WallBody/PushArea/CollisionShape3D
@onready var shadow_mesh: MeshInstance3D = $WarningShadow


func _ready() -> void:
	add_to_group("traps")
	_apply_size()
	push_area.body_entered.connect(_on_push_entered)
	reset_trap()


func _apply_size() -> void:
	var bshape := BoxShape3D.new()
	bshape.size = wall_size
	wall_col.shape = bshape

	var pshape := BoxShape3D.new()
	pshape.size = wall_size + Vector3(0.3, 0.1, 0.3)
	push_col.shape = pshape

	var mat_body := CraftMaterials.make_metal_material(
		Color(0.94, 0.20, 0.44), Color(0.90, 0.14, 0.40), 0.55, Vector3(0.8, 0.8, 0.8), 0.72, 0.36
	)
	var mat_trim := CraftMaterials.make_stitch_trim_material(Color(0.18, 0.10, 0.16))
	var mat_rivet := CraftMaterials.make_metal_material(
		Color(1.0, 0.82, 0.22), Color(1.0, 0.76, 0.14), 0.25, Vector3(0.8, 0.8, 0.8), 0.85, 0.22
	)
	wall_mesh.visible = false
	MeshKit.build_modular_wall_assembly(wall_body, wall_size, mat_body, mat_trim, mat_rivet)

	var smesh := BoxMesh.new()
	smesh.size = Vector3(wall_size.x, 0.12, 2.2)
	var smat := CraftMaterials.make_felt_material(Color(1.0, 0.14, 0.38), Color(1.0, 0.12, 0.36), 0.75)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color.a = 0.62
	smesh.material = smat
	shadow_mesh.mesh = smesh
	shadow_mesh.position = Vector3(0.0, -wall_size.y * 0.5 + 0.08, 0.0)


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead:
		return

	if not _triggered:
		var dx := absf(_player.global_position.x - global_position.x)
		var dy := absf(_player.global_position.y - global_position.y)
		if dx <= trigger_distance_x and dy <= wall_size.y:
			_triggered = true
			wall_col.set_deferred("disabled", false)
			shadow_mesh.scale = Vector3(1.25, 1.0, 1.25)
			GameManager.play_sfx("trap_warn", 0.06, 0.9)
			GameManager.notify_trap_mutated("z_pop_wall")
	elif not _lunged_done:
		wall_body.position.z = move_toward(wall_body.position.z, 0.0, lunge_speed * delta)
		if is_equal_approx(wall_body.position.z, 0.0):
			_lunged_done = true
			GameManager.play_sfx("slam", 0.08, 0.95)
			GameManager.request_camera_shake(0.35, 0.2)


func _on_push_entered(body: Node3D) -> void:
	if not _triggered:
		return
	if body is Player:
		var player := body as Player
		if lethal_crush:
			player.die()
		else:
			var dir := -1.0 if player.global_position.x <= global_position.x else 1.0
			player.launch_impulse(Vector3(absf(push_force_x) * dir, 6.5, 0.0))


func reset_trap() -> void:
	_triggered = false
	_lunged_done = false
	wall_body.position = Vector3(0.0, 0.0, start_z)
	wall_col.set_deferred("disabled", true)
	shadow_mesh.scale = Vector3.ONE
