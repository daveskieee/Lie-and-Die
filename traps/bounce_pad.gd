extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var bounce_velocity: float = 20.5
@export var horizontal_boost: float = 0.0
@export var pad_color: Color = Color(0.20, 0.96, 0.52)

var _cap_node: Node3D
var _coil_node: Node3D
var _recoil: float = 0.0
var _cooldown: float = 0.0


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 0
	collision_mask = 2
	_build_visuals()
	body_entered.connect(_on_body_entered)


func _build_visuals() -> void:
	for c in get_children():
		c.queue_free()

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.75, 0.65, 1.8)
	col.shape = sh
	col.position = Vector3(0.0, 0.35, 0.0)
	add_child(col)

	var base_mat := CraftMaterials.make_metal_material(Color(0.18, 0.20, 0.26), Color.BLACK, 0.0, Vector3(1, 1, 1), 0.82, 0.32)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.72
	bm.bottom_radius = 0.86
	bm.height = 0.18
	bm.radial_segments = 10
	bm.material = base_mat
	base.mesh = bm
	base.position = Vector3(0.0, 0.09, 0.0)
	add_child(base)

	_coil_node = Node3D.new()
	_coil_node.position = Vector3(0.0, 0.16, 0.0)
	add_child(_coil_node)

	var coil_mat := CraftMaterials.make_metal_material(Color(0.82, 0.86, 0.92), Color.BLACK, 0.0, Vector3(1, 1, 1), 0.9, 0.2)
	for r in range(3):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.34
		tm.outer_radius = 0.46
		tm.rings = 10
		tm.ring_segments = 6
		tm.material = coil_mat
		ring.mesh = tm
		ring.position = Vector3(0.0, 0.07 + float(r) * 0.11, 0.0)
		_coil_node.add_child(ring)

	_cap_node = Node3D.new()
	_cap_node.position = Vector3(0.0, 0.48, 0.0)
	add_child(_cap_node)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = pad_color
	cap_mat.emission_enabled = true
	cap_mat.emission = pad_color
	cap_mat.emission_energy_multiplier = 1.65
	cap_mat.roughness = 0.22

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.82
	cm.bottom_radius = 0.76
	cm.height = 0.16
	cm.radial_segments = 12
	cm.material = cap_mat
	cap.mesh = cm
	_cap_node.add_child(cap)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - delta * 5.2)
		var stretch := 1.0 + sin(_recoil * PI * 2.0) * 0.45 * _recoil
		if _coil_node != null:
			_coil_node.scale.y = maxf(0.45, stretch)
		if _cap_node != null:
			_cap_node.position.y = 0.48 + (stretch - 1.0) * 0.38
	else:
		if _coil_node != null:
			_coil_node.scale.y = 1.0
		if _cap_node != null:
			_cap_node.position.y = 0.48


func _on_body_entered(body: Node3D) -> void:
	if _cooldown > 0.0:
		return
	if body is Player:
		var p := body as Player
		if p.is_dead or p.is_level_complete:
			return
		_cooldown = 0.18
		_recoil = 1.0
		var grav_sign := -1.0 if p.gravity_inverted else 1.0
		p.launch_impulse(Vector3(horizontal_boost if absf(horizontal_boost) > 0.1 else p.velocity.x, bounce_velocity * grav_sign, 0.0))
		p.restore_double_jump()
		GameManager.play_sfx("jump", 0.18, 1.15)
		GameManager.request_camera_shake(0.18, 0.12)


func reset_trap() -> void:
	_recoil = 0.0
	_cooldown = 0.0
