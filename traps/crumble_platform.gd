extends StaticBody3D

## Crumble Platform: Shakes and collapses shortly after Trix steps on it, then reforms on respawn.

const MeshKit := preload("res://visuals/mesh_kit.gd")
const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var block_size: Vector3 = Vector3(4.0, 0.75, 2.5)
@export var shake_duration: float = 0.42
@export var block_color: Color = Color(0.82, 0.44, 0.24)

var _state: int = 0 # 0=idle, 1=shaking, 2=fallen
var _timer: float = 0.0
var _origin: Vector3 = Vector3.ZERO
var _fall_vel: float = 0.0
var _col: CollisionShape3D
var _mesh_inst: MeshInstance3D
var _sensor: Area3D


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 1
	collision_mask = 0
	_origin = position
	_build_visuals()
	reset_trap()


func _build_visuals() -> void:
	for c in get_children():
		c.queue_free()

	_col = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = block_size
	_col.shape = sh
	add_child(_col)

	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.mesh = MeshKit.make_beveled_box_mesh(block_size, 0.12)
	_mesh_inst.material_override = CraftMaterials.make_cardboard_material(block_color)
	add_child(_mesh_inst)

	# Glowing crack stripe along top so observant players can read it
	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(block_size.x * 0.82, 0.08, block_size.z + 0.04)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.65, 0.18)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.55, 0.12)
	smat.emission_energy_multiplier = 1.1
	sm.material = smat
	stripe.mesh = sm
	stripe.position = Vector3(0.0, block_size.y * 0.5 - 0.05, 0.0)
	add_child(stripe)

	_sensor = Area3D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	var scol := CollisionShape3D.new()
	var ssh := BoxShape3D.new()
	ssh.size = Vector3(block_size.x * 0.96, 0.55, block_size.z)
	scol.shape = ssh
	scol.position = Vector3(0.0, block_size.y * 0.5 + 0.22, 0.0)
	_sensor.add_child(scol)
	_sensor.body_entered.connect(_on_body_entered)
	add_child(_sensor)


func _on_body_entered(body: Node3D) -> void:
	if _state == 0 and body is Player:
		var p := body as Player
		if p.is_dead:
			return
		_state = 1
		_timer = shake_duration
		GameManager.play_sfx("trap_warn", 0.12, 0.85)


func _physics_process(delta: float) -> void:
	if _state == 1:
		_timer -= delta
		position = _origin + Vector3(randf_range(-0.10, 0.10), randf_range(-0.07, 0.07), 0.0)
		if _timer <= 0.0:
			_state = 2
			_fall_vel = 0.0
			if _col != null:
				_col.set_deferred("disabled", true)
	elif _state == 2:
		_fall_vel += 28.0 * delta
		position.y -= _fall_vel * delta
		if position.y < _origin.y - 18.0:
			visible = false


func reset_trap() -> void:
	_state = 0
	_timer = 0.0
	_fall_vel = 0.0
	position = _origin
	visible = true
	if _col != null:
		_col.set_deferred("disabled", false)
