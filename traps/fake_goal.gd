extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

signal real_exit_unlocked

@export_enum("SpearLaunch", "VictoryBannerDrop") var goal_mode: int = 0
@export var trigger_distance: float = 3.2
@export var spear_speed: float = 20.0
@export var banner_drop_speed: float = 24.0
@export var linked_real_goal_path: NodePath

var _triggered: bool = false
var _banner_landed: bool = false
var _banner_telegraph: float = 0.0
var _spear_dir: float = -1.0
var _spear_unlock_timer: float = 0.0
var _spear_unlocked: bool = false
var _player: Player

@onready var spear_node: Area3D = $SpearHazard
@onready var spear_col: CollisionShape3D = $SpearHazard/CollisionShape3D
@onready var banner_node: Area3D = $VictoryBannerBlock
@onready var banner_col: CollisionShape3D = $VictoryBannerBlock/CollisionShape3D
@onready var banner_solid_col: CollisionShape3D = $VictoryBannerBlock/SolidBody/CollisionShape3D
@onready var arch_visual: Node3D = $ArchVisual


func _ready() -> void:
	add_to_group("traps")
	_apply_craft_visuals()
	spear_node.body_entered.connect(_on_hazard_entered)
	banner_node.body_entered.connect(_on_banner_entered)
	reset_trap()


func _apply_craft_visuals() -> void:
	var brass_mat := CraftMaterials.make_metal_material(
		Color(0.96, 0.80, 0.22), Color(0.92, 0.70, 0.12), 0.28, Vector3(0.9, 0.9, 0.9), 0.85, 0.26
	)
	for n_name in ["LeftPillar", "RightPillar", "TopBeam"]:
		var m := arch_visual.get_node_or_null(n_name) as MeshInstance3D
		if m != null:
			m.material_override = brass_mat

	var banner_mesh := banner_node.get_node_or_null("BannerMesh") as MeshInstance3D
	if banner_mesh != null:
		banner_mesh.material_override = CraftMaterials.make_cardboard_material(Color(0.92, 0.20, 0.18), Vector3(0.7, 0.7, 0.7))


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead:
		return

	if not _triggered:
		var dx := absf(_player.global_position.x - global_position.x)
		var dy := absf(_player.global_position.y - global_position.y)
		if goal_mode == 1:
			# Never let a high jump skip the boss trigger and leave the real exit hidden
			if _player.global_position.x >= global_position.x - trigger_distance and dy <= 9.0:
				_trigger()
		elif dx <= trigger_distance and dy <= 3.5:
			_trigger()
	else:
		if goal_mode == 0:
			# Spear shoots directly toward whichever side the player approached from!
			spear_node.position.x += _spear_dir * spear_speed * delta
			if absf(spear_node.position.x) > 28.0:
				spear_node.visible = false
				spear_col.set_deferred("disabled", true)
			if not _spear_unlocked:
				_spear_unlock_timer -= delta
				if _spear_unlock_timer <= 0.0:
					_spear_unlocked = true
					_unlock_linked_goal()
		elif goal_mode == 1 and not _banner_landed:
			if _banner_telegraph > 0.0:
				_banner_telegraph -= delta
				banner_node.position.x = randf_range(-0.14, 0.14)
				return
			banner_node.position.x = 0.0
			banner_node.position.y = move_toward(banner_node.position.y, 1.1, banner_drop_speed * delta)
			if is_equal_approx(banner_node.position.y, 1.1):
				_banner_landed = true
				banner_col.set_deferred("disabled", true)
				banner_solid_col.set_deferred("disabled", false)
				GameManager.play_sfx("slam", 0.04, 1.0)
				GameManager.request_camera_shake(0.55, 0.32)
				_unlock_linked_goal()


func _trigger() -> void:
	_triggered = true
	GameManager.notify_trap_mutated("fake_goal")
	if goal_mode == 0:
		_spear_dir = 1.0 if (_player != null and _player.global_position.x > global_position.x) else -1.0
		spear_node.scale.x = -_spear_dir
		spear_node.visible = true
		spear_col.set_deferred("disabled", false)
		_spear_unlock_timer = 0.55
		_spear_unlocked = false
		var portal := arch_visual.get_node_or_null("PortalGlow") as Node3D
		if portal != null:
			portal.visible = false
		var lbl := arch_visual.get_node_or_null("GoalLabel") as Label3D
		if lbl != null:
			lbl.text = "NOPE!"
			lbl.modulate = Color(1.0, 0.25, 0.25, 1.0)
		GameManager.play_sfx("trap_mutate", 0.05, 0.95)
		GameManager.request_camera_shake(0.25, 0.16)
	else:
		arch_visual.visible = false
		banner_node.visible = true
		banner_col.set_deferred("disabled", false)
		_banner_telegraph = 0.42
		GameManager.play_sfx("trap_warn", 0.05, 1.0)
		GameManager.fake_victory_banner_triggered.emit(true)
		GameManager.request_camera_shake(0.2, 0.15)


func _unlock_linked_goal() -> void:
	real_exit_unlocked.emit()
	if not linked_real_goal_path.is_empty():
		var real_goal := get_node_or_null(linked_real_goal_path)
		if real_goal != null and real_goal.has_method("set_goal_revealed"):
			real_goal.set_goal_revealed(true)


func _on_hazard_entered(body: Node3D) -> void:
	if _triggered and body is Player:
		(body as Player).die()


func _on_banner_entered(body: Node3D) -> void:
	if _triggered and not _banner_landed and body is Player:
		(body as Player).die()


func reset_trap() -> void:
	_triggered = false
	_banner_landed = false
	_banner_telegraph = 0.0
	_spear_unlock_timer = 0.0
	_spear_unlocked = false
	arch_visual.visible = true
	var portal := arch_visual.get_node_or_null("PortalGlow") as Node3D
	if portal != null:
		portal.visible = true
	var lbl := arch_visual.get_node_or_null("GoalLabel") as Label3D
	if lbl != null:
		lbl.text = "EXIT"
		lbl.modulate = Color(0.3, 1.0, 0.55, 1.0)

	spear_node.visible = false
	spear_node.position = Vector3(0.0, 1.1, 0.0)
	spear_node.scale.x = 1.0
	spear_col.set_deferred("disabled", true)

	banner_node.visible = false
	banner_node.position = Vector3(0.0, 9.5, 0.0)
	banner_col.set_deferred("disabled", true)
	banner_solid_col.set_deferred("disabled", true)

	GameManager.fake_victory_banner_triggered.emit(false)
	if not linked_real_goal_path.is_empty():
		var real_goal := get_node_or_null(linked_real_goal_path)
		if real_goal != null and real_goal.has_method("set_goal_revealed"):
			real_goal.set_goal_revealed(false)
