extends Node3D

## Viral Rage-Bait Trap: "RUNAWAY CHECKPOINT"!
## Looks like a cozy checkpoint flag, but scoots away on tiny mechanical legs twice
## when Trix approaches before finally letting Trix tag it!

@export var scoot_distance: float = 3.8
@export var max_scoots: int = 2

var _home_pos: Vector3 = Vector3.ZERO
var _scoots_done: int = 0
var _scooting: bool = false
var _tagged: bool = false
var _player: Player = null
var _flag_mat: StandardMaterial3D
var _legs_node: Node3D
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("traps")
	_home_pos = position
	_build_visuals()


func _build_visuals() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.75, 0.78, 0.84)
	pole_mat.metallic = 0.65
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.08
	pm.height = 2.6
	pm.material = pole_mat
	pole.mesh = pm
	pole.position = Vector3(0.0, 1.3, 0.0)
	add_child(pole)

	_flag_mat = StandardMaterial3D.new()
	_flag_mat.albedo_color = Color(1.0, 0.80, 0.18)
	_flag_mat.emission_enabled = true
	_flag_mat.emission = Color(1.0, 0.75, 0.14)
	_flag_mat.emission_energy_multiplier = 0.8
	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.1, 0.62, 0.08)
	fm.material = _flag_mat
	flag.mesh = fm
	flag.position = Vector3(0.55, 2.25, 0.0)
	add_child(flag)

	_legs_node = Node3D.new()
	_legs_node.visible = false
	for lx in [-0.22, 0.22]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.14, 0.42, 0.16)
		lm.material = pole_mat
		leg.mesh = lm
		leg.position = Vector3(lx, 0.21, 0.0)
		_legs_node.add_child(leg)
	add_child(_legs_node)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.4, 2.6, 1.8)
	cs.shape = bx
	cs.position = Vector3(0.0, 1.3, 0.0)
	area.add_child(cs)
	area.body_entered.connect(_on_body_entered)
	add_child(area)


func _physics_process(delta: float) -> void:
	_anim_t += delta
	if _legs_node != null and _legs_node.visible:
		_legs_node.rotation_degrees.z = sin(_anim_t * 28.0) * 18.0
	if _tagged or _scooting or _scoots_done >= max_scoots:
		return
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			_player = ps[0] as Player
		else:
			return
	if _player.is_dead:
		return
	var dist := Vector2(_player.global_position.x - global_position.x, _player.global_position.y - global_position.y).length()
	if dist < 2.8:
		_scoot_away()


func _scoot_away() -> void:
	_scooting = true
	_scoots_done += 1
	if _legs_node != null:
		_legs_node.visible = true
	var dir := 1.0 if (_player == null or _player.global_position.x <= global_position.x) else -1.0
	GameManager.play_sfx("trap_mutate", 0.10, 0.9)
	GameManager.vibrate(20)
	GameManager.trap_mutated.emit("fake_checkpoint", "NOT SO FAST! CATCH THE CHECKPOINT!")
	var tw := create_tween()
	tw.tween_property(self, "position:x", position.x + dir * scoot_distance, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_scooting = false
		if _legs_node != null:
			_legs_node.visible = false
	)


func _on_body_entered(body: Node3D) -> void:
	if _tagged or _scooting or not (body is Player):
		return
	var p := body as Player
	if p.is_dead:
		return
	_tagged = true
	p.set_checkpoint(Vector3(global_position.x, global_position.y + 0.6, 0.0))
	if _flag_mat != null:
		_flag_mat.albedo_color = Color(0.24, 0.98, 0.56)
		_flag_mat.emission = Color(0.24, 0.98, 0.56)
		_flag_mat.emission_energy_multiplier = 1.6
	GameManager.play_sfx("checkpoint", 0.05, 1.0)


func reset_trap() -> void:
	if _tagged:
		return
	_scoots_done = 0
	_scooting = false
	position = _home_pos
	if _legs_node != null:
		_legs_node.visible = false
