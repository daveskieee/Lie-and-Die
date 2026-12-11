extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var plank_count: int = 5
@export var plank_width: float = 1.6
@export var plank_gap: float = 0.15
@export var trigger_distance: float = 2.0
@export var retract_z: float = -4.0
@export var shake_time: float = 0.24
@export var plank_color: Color = Color(0.62, 0.42, 0.22)

var _planks: Array[Dictionary] = []
var _player: Player


func _ready() -> void:
	add_to_group("traps")
	_build_planks()
	reset_trap()


func _build_planks() -> void:
	for child in get_children():
		child.queue_free()
	_planks.clear()

	var mat := CraftMaterials.make_cardboard_material(plank_color, Vector3(0.85, 0.85, 0.85))
	var trim_mat := CraftMaterials.make_stitch_trim_material(plank_color.darkened(0.45))
	var rivet_mat := CraftMaterials.make_metal_material(Color(0.88, 0.70, 0.26), Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.85, 0.26)
	var rivet_mesh := CylinderMesh.new()
	rivet_mesh.top_radius = 0.07
	rivet_mesh.bottom_radius = 0.07
	rivet_mesh.height = 0.06
	rivet_mesh.material = rivet_mat

	var step := plank_width + plank_gap
	var start_x := -0.5 * float(plank_count - 1) * step

	for i in range(plank_count):
		var body := StaticBody3D.new()
		body.name = "Plank_%d" % i
		body.collision_layer = 1
		body.collision_mask = 0
		var base_pos := Vector3(start_x + float(i) * step, 0.0, 0.0)
		body.position = base_pos

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(plank_width, 0.45, 2.0)
		col.shape = shape
		body.add_child(col)

		var mesh_inst := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(plank_width, 0.45, 2.0)
		box.material = mat
		mesh_inst.mesh = box
		body.add_child(mesh_inst)

		var stripe := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(plank_width * 0.92, 0.12, 2.06)
		sbox.material = trim_mat
		stripe.mesh = sbox
		stripe.position = Vector3(0.0, -0.13, 0.0)
		body.add_child(stripe)

		for side in [-1.0, 1.0]:
			var pin := MeshInstance3D.new()
			pin.mesh = rivet_mesh
			pin.rotation_degrees.x = 90.0
			pin.position = Vector3(side * (plank_width * 0.34), 0.05, 1.02)
			body.add_child(pin)

		add_child(body)
		_planks.append({
			"body": body,
			"col": col,
			"base_pos": base_pos,
			"state": 0, # 0=idle, 1=shaking, 2=retracted
			"timer": 0.0
		})


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead:
		return

	var p_pos := _player.global_position

	for p in _planks:
		var body: StaticBody3D = p["body"]
		var state: int = p["state"]

		if state == 0:
			var dx := absf(p_pos.x - body.global_position.x)
			var dy := absf(p_pos.y - body.global_position.y)
			if dx <= trigger_distance and dy <= 3.0:
				p["state"] = 1
				p["timer"] = shake_time
				GameManager.play_sfx("trap_warn", 0.10, 0.72)
				GameManager.notify_trap_mutated("shy_bridge")
		elif state == 1:
			p["timer"] -= delta
			var bp: Vector3 = p["base_pos"]
			body.position = bp + Vector3(randf_range(-0.08, 0.08), randf_range(-0.06, 0.06), 0.0)
			if p["timer"] <= 0.0:
				p["state"] = 2
				var col: CollisionShape3D = p["col"]
				col.set_deferred("disabled", true)
		elif state == 2:
			var bp: Vector3 = p["base_pos"]
			body.position.x = bp.x
			body.position.y = bp.y
			body.position.z = move_toward(body.position.z, retract_z, 26.0 * delta)


func reset_trap() -> void:
	for p in _planks:
		p["state"] = 0
		p["timer"] = 0.0
		var body: StaticBody3D = p["body"]
		var col: CollisionShape3D = p["col"]
		body.position = p["base_pos"]
		col.set_deferred("disabled", false)
