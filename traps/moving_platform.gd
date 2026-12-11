extends AnimatableBody3D

const MeshKit := preload("res://visuals/mesh_kit.gd")
const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var platform_size: Vector3 = Vector3(3.6, 0.55, 2.4)
@export var move_offset: Vector3 = Vector3(4.5, 0.0, 0.0)
@export var move_speed: float = 1.65
@export var start_phase: float = 0.0
@export var accent_color: Color = Color(0.22, 0.88, 1.0)

var _origin: Vector3 = Vector3.ZERO
var _time: float = 0.0


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	_origin = position
	_build_visuals()
	reset_trap()


func _build_visuals() -> void:
	for c in get_children():
		c.queue_free()

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = platform_size
	col.shape = sh
	add_child(col)

	var body := MeshInstance3D.new()
	body.mesh = MeshKit.make_beveled_box_mesh(platform_size, 0.12)
	body.material_override = CraftMaterials.make_metal_material(
		Color(0.24, 0.28, 0.36), accent_color, 0.18, Vector3(0.8, 0.8, 0.8), 0.78, 0.28
	)
	add_child(body)

	# Glowing top guide rails & underside hover thrusters
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = accent_color
	glow_mat.emission_enabled = true
	glow_mat.emission = accent_color
	glow_mat.emission_energy_multiplier = 2.0

	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(platform_size.x * 0.86, 0.08, platform_size.z + 0.06)
	rm.material = glow_mat
	rail.mesh = rm
	rail.position = Vector3(0.0, platform_size.y * 0.5 - 0.06, 0.0)
	add_child(rail)

	for side in [-1.0, 1.0]:
		var thruster := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.36
		tm.bottom_radius = 0.16
		tm.height = 0.28
		tm.radial_segments = 8
		tm.material = glow_mat
		thruster.mesh = tm
		thruster.position = Vector3(side * (platform_size.x * 0.32), -platform_size.y * 0.5 - 0.12, 0.0)
		add_child(thruster)


func _physics_process(delta: float) -> void:
	_time += delta
	var t := 0.5 - 0.5 * cos(_time * move_speed + start_phase)
	position = _origin + move_offset * t


func reset_trap() -> void:
	_time = 0.0
	var t := 0.5 - 0.5 * cos(start_phase)
	position = _origin + move_offset * t
