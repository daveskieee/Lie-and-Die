extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export_enum("SpikeBurst", "SpringLaunch") var trap_mode: int = 0
@export var launch_velocity: Vector3 = Vector3(-16.0, 12.0, 0.0)

var _triggered: bool = false
var _spike_tween: Tween

@onready var trigger_area: Area3D = $TriggerArea
@onready var flag_mesh: MeshInstance3D = $FlagMesh
@onready var spikes_root: Node3D = $Spikes
@onready var spike_area: Area3D = $Spikes/SpikeHazardArea
@onready var spike_col: CollisionShape3D = $Spikes/SpikeHazardArea/CollisionShape3D

var _mat_idle: StandardMaterial3D
var _mat_evil: StandardMaterial3D


func _ready() -> void:
	add_to_group("traps")
	_mat_idle = CraftMaterials.make_fabric_material(Color(0.96, 0.82, 0.22), Vector3(1.4, 1.4, 1.4))
	_mat_idle.emission_enabled = true
	_mat_idle.emission = Color(0.95, 0.78, 0.15)
	_mat_idle.emission_energy_multiplier = 0.25

	_mat_evil = CraftMaterials.make_fabric_material(Color(1.0, 0.14, 0.16), Vector3(1.4, 1.4, 1.4))
	_mat_evil.emission_enabled = true
	_mat_evil.emission = Color(1.0, 0.12, 0.12)
	_mat_evil.emission_energy_multiplier = 0.95

	var brass_mat := CraftMaterials.make_metal_material(Color(0.86, 0.78, 0.62), Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.84, 0.28)
	var pole := get_node_or_null("PoleMesh") as MeshInstance3D
	var base := get_node_or_null("BaseMesh") as MeshInstance3D
	if pole != null:
		pole.material_override = brass_mat
	if base != null:
		base.material_override = brass_mat

	trigger_area.body_entered.connect(_on_trigger_entered)
	spike_area.body_entered.connect(_on_spike_entered)
	reset_trap()


func _on_trigger_entered(body: Node3D) -> void:
	if _triggered or not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return

	_triggered = true
	flag_mesh.material_override = _mat_evil
	GameManager.notify_trap_mutated("fake_checkpoint")
	GameManager.request_camera_shake(0.32, 0.18)

	if trap_mode == 0:
		# Spike Burst!
		GameManager.play_sfx("trap_mutate", 0.05, 0.95)
		spikes_root.visible = true
		spikes_root.scale = Vector3(1.0, 0.1, 1.0)
		spike_col.set_deferred("disabled", false)
		if _spike_tween != null and _spike_tween.is_valid():
			_spike_tween.kill()
		_spike_tween = create_tween()
		_spike_tween.tween_property(spikes_root, "scale", Vector3.ONE, 0.08).set_trans(Tween.TRANS_BACK)
		player.die()
	else:
		# Backward Spring Launch!
		GameManager.play_sfx("spring", 0.06, 0.95)
		player.launch_impulse(launch_velocity)


func _on_spike_entered(body: Node3D) -> void:
	if _triggered and trap_mode == 0 and body is Player:
		(body as Player).die()


func reset_trap() -> void:
	if _spike_tween != null and _spike_tween.is_valid():
		_spike_tween.kill()
	_triggered = false
	flag_mesh.material_override = _mat_idle
	spikes_root.visible = false
	spikes_root.scale = Vector3.ONE
	spike_col.set_deferred("disabled", true)
