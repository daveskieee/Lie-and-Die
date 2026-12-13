extends Node3D

## Viral Rage-Bait Trap: "LIAR'S SEESAW PLANK"!
## Handcrafted wooden bridge on a brass pivot that tilts violently under Trix's weight
## if you hesitate on one side. Cleanly levels out in reset_trap().

@export var plank_length: float = 5.4
@export var max_tilt_deg: float = 36.0
@export var tilt_speed: float = 42.0

var _tilt_deg: float = 0.0
var _plank_body: StaticBody3D
var _player: Player = null


func _ready() -> void:
	add_to_group("traps")
	_build_visuals()


func _build_visuals() -> void:
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.95, 0.74, 0.22)
	brass.metallic = 0.8
	brass.roughness = 0.25

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.26
	hm.bottom_radius = 0.26
	hm.height = 2.3
	hm.material = brass
	hub.mesh = hm
	hub.rotation_degrees.x = 90.0
	add_child(hub)

	_plank_body = StaticBody3D.new()
	_plank_body.collision_layer = 1
	_plank_body.collision_mask = 0
	add_child(_plank_body)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(plank_length, 0.36, 2.2)
	cs.shape = bx
	_plank_body.add_child(cs)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.72, 0.48, 0.26)
	wood.roughness = 0.78
	var pm := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(plank_length, 0.36, 2.2)
	pbm.material = wood
	pm.mesh = pbm
	_plank_body.add_child(pm)


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			_player = ps[0] as Player
	var target_tilt := 0.0
	if _player != null and not _player.is_dead:
		var dx := _player.global_position.x - global_position.x
		var dy := _player.global_position.y - global_position.y
		if absf(dx) <= plank_length * 0.52 and dy >= -0.3 and dy <= 1.8:
			target_tilt = clampf(-dx / (plank_length * 0.45), -1.0, 1.0) * max_tilt_deg
	_tilt_deg = move_toward(_tilt_deg, target_tilt, tilt_speed * delta)
	if _plank_body != null:
		_plank_body.rotation_degrees.z = _tilt_deg


func reset_trap() -> void:
	_tilt_deg = 0.0
	if _plank_body != null:
		_plank_body.rotation_degrees.z = 0.0
