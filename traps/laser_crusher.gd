extends Node3D

## Viral Rage-Bait Trap: "LASER-TRACKING CRUSHER"!
## Ceiling-mounted brass crusher that tracks Trix's X-position with a red telegraph beam
## before slamming straight down and retracting cleanly.

@export var drop_distance: float = 5.4
@export var track_range_x: float = 4.2

var _state: int = 0 # 0=idle, 1=telegraph, 2=slamming, 3=retracting
var _timer: float = 0.0
var _home_pos: Vector3 = Vector3.ZERO
var _crusher_node: Node3D
var _laser_beam: MeshInstance3D
var _kill_col: CollisionShape3D
var _player: Player = null


func _ready() -> void:
	add_to_group("traps")
	_home_pos = position
	_build_visuals()
	reset_trap()


func _build_visuals() -> void:
	_crusher_node = Node3D.new()
	add_child(_crusher_node)

	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.24, 0.26, 0.34)
	iron.metallic = 0.72
	iron.roughness = 0.32
	var block := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 1.4, 2.0)
	bm.material = iron
	block.mesh = bm
	_crusher_node.add_child(block)

	var spike_mat := StandardMaterial3D.new()
	spike_mat.albedo_color = Color(0.96, 0.18, 0.24)
	spike_mat.emission_enabled = true
	spike_mat.emission = Color(0.96, 0.18, 0.24)
	spike_mat.emission_energy_multiplier = 1.2
	for sx in [-0.55, 0.0, 0.55]:
		var sp := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.36, 0.45, 0.36)
		pm.material = spike_mat
		sp.mesh = pm
		sp.position = Vector3(sx, -0.92, 0.0)
		sp.rotation_degrees.z = 180.0
		_crusher_node.add_child(sp)

	_laser_beam = MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.04
	lm.bottom_radius = 0.04
	lm.height = drop_distance
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.16, 0.22, 0.8)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.12, 0.18)
	lmat.emission_energy_multiplier = 2.4
	lm.material = lmat
	_laser_beam.mesh = lm
	_laser_beam.position = Vector3(0.0, -drop_distance * 0.5 - 0.7, 0.0)
	_laser_beam.visible = false
	_crusher_node.add_child(_laser_beam)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	_kill_col = CollisionShape3D.new()
	var ksh := BoxShape3D.new()
	ksh.size = Vector3(1.6, 1.5, 1.8)
	_kill_col.shape = ksh
	_kill_col.position = Vector3(0.0, -0.25, 0.0)
	area.add_child(_kill_col)
	area.body_entered.connect(_on_kill_entered)
	_crusher_node.add_child(area)


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			_player = ps[0] as Player
		else:
			return

	if _state == 0:
		if not _player.is_dead and absf(_player.global_position.x - global_position.x) <= track_range_x:
			_state = 1
			_timer = 0.55
			_laser_beam.visible = true
			GameManager.play_sfx("trap_warn", 0.08, 0.85)
	elif _state == 1:
		# Track player X slightly during telegraph
		var target_x := clampf(_player.global_position.x, _home_pos.x - 1.6, _home_pos.x + 1.6)
		position.x = move_toward(position.x, target_x, 3.8 * delta)
		_timer -= delta
		if _timer <= 0.0:
			_state = 2
			_laser_beam.visible = false
			GameManager.play_sfx("slam", 0.06, 0.95)
			GameManager.notify_trap_mutated("copycat_block")
	elif _state == 2:
		_crusher_node.position.y = move_toward(_crusher_node.position.y, -drop_distance, 24.0 * delta)
		if _crusher_node.position.y <= -drop_distance + 0.05:
			_state = 3
			_timer = 0.45
			GameManager.request_camera_shake(0.28, 0.16)
	elif _state == 3:
		_timer -= delta
		if _timer <= 0.0:
			_crusher_node.position.y = move_toward(_crusher_node.position.y, 0.0, 5.5 * delta)
			if _crusher_node.position.y >= -0.05:
				_crusher_node.position.y = 0.0
				_state = 0


func _on_kill_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).die("copycat_block")


func reset_trap() -> void:
	_state = 0
	_timer = 0.0
	position = _home_pos
	if _crusher_node != null:
		_crusher_node.position = Vector3.ZERO
	if _laser_beam != null:
		_laser_beam.visible = false
