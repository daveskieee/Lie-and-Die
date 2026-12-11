extends Node3D

## Hidden Fake-Wall Secret Coin Stash!
## Appears as a subtly shimmering craft panel; touching it peels away the false wall
## and awards a one-time bonus coin stash saved in user://save_data.cfg.

@export var secret_id: String = "secret_1"
@export var bonus_coins: int = 35

var _claimed: bool = false
var _fake_wall: MeshInstance3D
var _stash_pivot: Node3D
var _wall_mat: StandardMaterial3D
var _anim_t: float = 0.0


func _ready() -> void:
	_claimed = GameManager.is_secret_found(secret_id)
	_build_visuals()
	var area := Area3D.new()
	area.name = "SecretTrigger"
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.2, 2.2, 2.0)
	cs.shape = shape
	area.add_child(cs)
	area.body_entered.connect(_on_body_entered)
	add_child(area)
	if _claimed:
		if _fake_wall != null:
			_fake_wall.visible = false
		if _stash_pivot != null:
			_stash_pivot.visible = false


func _build_visuals() -> void:
	# Subtly shimmering false-wall craft panel in front of the alcove
	_fake_wall = MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(1.9, 1.9, 0.35)
	_wall_mat = StandardMaterial3D.new()
	_wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wall_mat.albedo_color = Color(0.76, 0.62, 0.36, 0.92)
	_wall_mat.roughness = 0.72
	_wall_mat.emission_enabled = true
	_wall_mat.emission = Color(1.0, 0.84, 0.24)
	_wall_mat.emission_energy_multiplier = 0.28
	wm.material = _wall_mat
	_fake_wall.mesh = wm
	_fake_wall.position = Vector3(0.0, 0.0, 0.65)
	add_child(_fake_wall)

	# Hidden golden coin stash behind the false wall
	_stash_pivot = Node3D.new()
	add_child(_stash_pivot)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.86, 0.20)
	gmat.metallic = 0.88
	gmat.roughness = 0.18
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.80, 0.16)
	gmat.emission_energy_multiplier = 1.4
	for offset in [Vector3(-0.35, -0.15, 0.0), Vector3(0.0, 0.12, 0.0), Vector3(0.35, -0.15, 0.0)]:
		var coin := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.28
		cm.bottom_radius = 0.28
		cm.height = 0.09
		cm.radial_segments = 14
		cm.material = gmat
		coin.mesh = cm
		coin.rotation_degrees.x = 90.0
		coin.position = offset
		_stash_pivot.add_child(coin)


func _process(delta: float) -> void:
	if _claimed:
		return
	_anim_t += delta
	if _stash_pivot != null:
		_stash_pivot.rotate_y(2.4 * delta)
		_stash_pivot.position.y = sin(_anim_t * 3.0) * 0.10
	if _wall_mat != null:
		_wall_mat.emission_energy_multiplier = 0.18 + 0.18 * (0.5 + 0.5 * sin(_anim_t * 4.2))


func _on_body_entered(body: Node3D) -> void:
	if _claimed or not body.is_in_group("player"):
		return
	_claimed = true
	GameManager.claim_secret_stash(secret_id, bonus_coins)
	if _fake_wall != null and _wall_mat != null:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_wall_mat, "albedo_color:a", 0.0, 0.35)
		tw.tween_property(_stash_pivot, "scale", Vector3(1.5, 1.5, 1.5), 0.25)
		tw.chain().tween_callback(func():
			if is_instance_valid(_fake_wall):
				_fake_wall.visible = false
			if is_instance_valid(_stash_pivot):
				_stash_pivot.visible = false
		)
