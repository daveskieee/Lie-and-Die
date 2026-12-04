extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var belt_length: float = 8.0
@export var belt_speed: float = 5.5
@export var initial_direction: float = 1.0

var _direction: float = 1.0
var _reversed: bool = false
var _player_on_belt: bool = false
var _player: Player
var _connected_player: bool = false
var _stripes: Array[MeshInstance3D] = []
var _stripe_mat_fwd: StandardMaterial3D
var _stripe_mat_rev: StandardMaterial3D

@onready var belt_body: StaticBody3D = $BeltBody
@onready var belt_col: CollisionShape3D = $BeltBody/CollisionShape3D
@onready var belt_mesh: MeshInstance3D = $BeltBody/BeltMesh
@onready var detect_area: Area3D = $BeltBody/DetectArea
@onready var detect_col: CollisionShape3D = $BeltBody/DetectArea/CollisionShape3D
@onready var stripes_root: Node3D = $BeltBody/Stripes


func _ready() -> void:
	add_to_group("traps")
	_build_visuals()
	detect_area.body_entered.connect(_on_body_entered)
	detect_area.body_exited.connect(_on_body_exited)
	reset_trap()


func _build_visuals() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(belt_length, 0.8, 2.4)
	belt_col.shape = shape

	var dshape := BoxShape3D.new()
	dshape.size = Vector3(belt_length + 0.2, 0.6, 2.4)
	detect_col.shape = dshape
	detect_area.position = Vector3(0.0, 0.55, 0.0)

	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(belt_length, 0.8, 2.4)
	bmesh.material = CraftMaterials.make_metal_material(Color(0.24, 0.26, 0.30), Color.BLACK, 0.0, Vector3(0.8, 0.8, 0.8), 0.78, 0.38)
	belt_mesh.mesh = bmesh

	# Brass conveyor end rollers (visual accent only)
	var roller_mat := CraftMaterials.make_metal_material(Color(0.88, 0.68, 0.26), Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.86, 0.26)
	var roller_mesh := CylinderMesh.new()
	roller_mesh.top_radius = 0.38
	roller_mesh.bottom_radius = 0.38
	roller_mesh.height = 2.48
	roller_mesh.material = roller_mat
	for side in [-1.0, 1.0]:
		var roller := MeshInstance3D.new()
		roller.mesh = roller_mesh
		roller.rotation_degrees.x = 90.0
		roller.position = Vector3(side * (belt_length * 0.5), 0.0, 0.0)
		belt_body.add_child(roller)

	_stripe_mat_fwd = CraftMaterials.make_felt_material(Color(0.22, 0.90, 0.44), Color(0.16, 0.85, 0.40), 0.65)
	_stripe_mat_rev = CraftMaterials.make_felt_material(Color(1.0, 0.28, 0.16), Color(1.0, 0.22, 0.12), 0.90)

	for c in stripes_root.get_children():
		c.queue_free()
	_stripes.clear()

	var count := maxi(3, int(belt_length / 1.2))
	for i in range(count):
		var s := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.32, 0.08, 2.1)
		s.mesh = sm
		s.material_override = _stripe_mat_fwd
		var x := -belt_length * 0.5 + (float(i) + 0.5) * (belt_length / float(count))
		s.position = Vector3(x, 0.42, 0.0)
		stripes_root.add_child(s)
		_stripes.append(s)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player = body as Player
		_player_on_belt = true
		if not _connected_player:
			_player.jumped.connect(_on_player_jumped)
			_connected_player = true


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		_player_on_belt = false


func _on_player_jumped(pos: Vector3) -> void:
	if _reversed:
		return
	var dx := absf(pos.x - global_position.x)
	var dy := absf(pos.y - global_position.y)
	if _player_on_belt or (dx <= belt_length * 0.55 and dy <= 2.5):
		_reversed = true
		_direction = -initial_direction
		for s in _stripes:
			s.material_override = _stripe_mat_rev
		# Mid-air momentum troll push (recoverable with air control + double jump!)
		if _player != null and is_instance_valid(_player):
			_player.launch_impulse(Vector3(_direction * belt_speed * 0.72, _player.velocity.y, 0.0))
		GameManager.play_sfx("trap_mutate", 0.06, 0.9)
		GameManager.notify_trap_mutated("reverse_conveyor")
		GameManager.request_camera_shake(0.18, 0.12)


func _physics_process(delta: float) -> void:
	if _player_on_belt and _player != null and is_instance_valid(_player) and not _player.is_dead:
		_player.conveyor_velocity_x = _direction * belt_speed

	var half_len := belt_length * 0.5
	for s in _stripes:
		s.position.x += _direction * belt_speed * delta
		if s.position.x > half_len:
			s.position.x -= belt_length
		elif s.position.x < -half_len:
			s.position.x += belt_length


func reset_trap() -> void:
	_direction = initial_direction
	_reversed = false
	_player_on_belt = false
	for s in _stripes:
		s.material_override = _stripe_mat_fwd
