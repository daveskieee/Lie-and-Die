extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var delay_seconds: float = 1.2
@export var activation_x: float = -9999.0

var _history: Array[Dictionary] = []
var _elapsed: float = 0.0
var _active: bool = false
var _ghost_spawned: bool = false
var _player: Player

@onready var ghost_area: Area3D = $GhostArea
@onready var ghost_col: CollisionShape3D = $GhostArea/CollisionShape3D


func _ready() -> void:
	add_to_group("traps")
	var body_mesh := ghost_area.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh != null:
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.10, 0.05, 0.18, 0.86)
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.emission_enabled = true
		gmat.emission = Color(0.55, 0.14, 0.92)
		gmat.emission_energy_multiplier = 0.85
		body_mesh.material_override = gmat
		# Add dark ceramic-bot square head silhouette to match Trix
		var ghost_head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.66, 0.58, 0.70)
		hm.material = gmat
		ghost_head.mesh = hm
		ghost_head.position = Vector3(0.0, 1.12, 0.0)
		ghost_area.add_child(ghost_head)
	ghost_area.body_entered.connect(_on_ghost_entered)
	reset_trap()


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Player
		else:
			return

	if _player.is_dead or _player.is_level_complete:
		return

	if not _active:
		if _player.has_moved_since_spawn and _player.global_position.x >= activation_x:
			_active = true
		else:
			return

	_elapsed += delta
	_history.append({
		"t": _elapsed,
		"pos": _player.global_position
	})

	var target_t := _elapsed - delay_seconds
	if target_t >= 0.0 and not _history.is_empty():
		while _history.size() > 1 and _history[1]["t"] <= target_t:
			_history.pop_front()
		if not _ghost_spawned:
			_ghost_spawned = true
			ghost_area.visible = true
			ghost_col.set_deferred("disabled", false)
			GameManager.play_sfx("trap_warn", 0.08, 0.85)
			GameManager.notify_trap_mutated("shadow_mimic")
		ghost_area.global_position = _history[0]["pos"]


func _on_ghost_entered(body: Node3D) -> void:
	if not _ghost_spawned:
		return
	if body is Player:
		(body as Player).die()


func reset_trap() -> void:
	_history.clear()
	_elapsed = 0.0
	_active = false
	_ghost_spawned = false
	ghost_area.visible = false
	ghost_col.set_deferred("disabled", true)
	ghost_area.position = Vector3(0, -50, 0)
