extends Area3D

## Glowing Key/Switch Pedestal for Boomerang Heist & Puzzle stages.
## Touching it unlocks the linked RealGoal (often hidden back at the start!).

signal activated

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var linked_goal_path: NodePath
@export var unlock_message: String = "EXIT UNLOCKED! RUN BACK TO THE START!"

var _triggered: bool = false
var _crystal: MeshInstance3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 0
	collision_mask = 2
	_build_visuals()
	body_entered.connect(_on_body_entered)
	reset_trap()


func _build_visuals() -> void:
	for c in get_children():
		c.queue_free()

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.5, 2.2, 1.8)
	col.shape = sh
	col.position = Vector3(0.0, 1.1, 0.0)
	add_child(col)

	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.45
	pm.bottom_radius = 0.62
	pm.height = 0.8
	pm.radial_segments = 8
	pm.material = CraftMaterials.make_metal_material(Color(0.20, 0.22, 0.30), Color.BLACK, 0.0)
	ped.mesh = pm
	ped.position = Vector3(0.0, 0.4, 0.0)
	add_child(ped)

	_crystal = MeshInstance3D.new()
	var cm := PrismMesh.new()
	cm.size = Vector3(0.75, 1.1, 0.75)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.24, 1.0, 0.68)
	cmat.emission_enabled = true
	cmat.emission = Color(0.20, 1.0, 0.64)
	cmat.emission_energy_multiplier = 2.4
	cm.material = cmat
	_crystal.mesh = cm
	_crystal.position = Vector3(0.0, 1.55, 0.0)
	add_child(_crystal)


func _process(delta: float) -> void:
	_time += delta
	if _crystal != null and _crystal.visible:
		_crystal.rotate_y(2.4 * delta)
		_crystal.position.y = 1.55 + sin(_time * 3.5) * 0.18


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not (body is Player):
		return
	var p := body as Player
	if p.is_dead:
		return
	_triggered = true
	if _crystal != null:
		_crystal.visible = false
	GameManager.play_sfx("checkpoint", 0.08, 1.15)
	GameManager.request_camera_shake(0.26, 0.18)
	if not linked_goal_path.is_empty():
		var goal := get_node_or_null(linked_goal_path)
		if goal != null and goal.has_method("set_goal_revealed"):
			goal.call("set_goal_revealed", true)
	activated.emit()


func reset_trap() -> void:
	_triggered = false
	if _crystal != null:
		_crystal.visible = true
	if not linked_goal_path.is_empty():
		var goal := get_node_or_null(linked_goal_path)
		if goal != null and goal.has_method("set_goal_revealed"):
			goal.call("set_goal_revealed", false)
