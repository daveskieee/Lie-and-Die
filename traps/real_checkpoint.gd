extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

var _activated: bool = false

@onready var trigger_area: Area3D = $TriggerArea
@onready var flag_mesh: MeshInstance3D = $FlagMesh

var _mat_idle: StandardMaterial3D
var _mat_active: StandardMaterial3D


func _ready() -> void:
	_mat_idle = CraftMaterials.make_fabric_material(Color(0.96, 0.82, 0.22), Vector3(1.4, 1.4, 1.4))
	_mat_idle.emission_enabled = true
	_mat_idle.emission = Color(0.95, 0.78, 0.15)
	_mat_idle.emission_energy_multiplier = 0.25

	_mat_active = CraftMaterials.make_fabric_material(Color(0.20, 0.95, 0.45), Vector3(1.4, 1.4, 1.4))
	_mat_active.emission_enabled = true
	_mat_active.emission = Color(0.16, 1.0, 0.48)
	_mat_active.emission_energy_multiplier = 0.95

	var brass_mat := CraftMaterials.make_metal_material(Color(0.86, 0.78, 0.62), Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.84, 0.28)
	var pole := get_node_or_null("PoleMesh") as MeshInstance3D
	var base := get_node_or_null("BaseMesh") as MeshInstance3D
	if pole != null:
		pole.material_override = brass_mat
	if base != null:
		base.material_override = brass_mat

	flag_mesh.material_override = _mat_idle
	trigger_area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _activated or not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return
	_activated = true
	flag_mesh.material_override = _mat_active
	player.set_checkpoint(global_position + Vector3(0.0, 0.6, 0.0))
	GameManager.play_sfx("checkpoint", 0.04, 0.95)
	var tw := create_tween()
	tw.tween_property(flag_mesh, "scale", Vector3(1.25, 1.25, 1.25), 0.1).set_trans(Tween.TRANS_BACK)
	tw.tween_property(flag_mesh, "scale", Vector3.ONE, 0.12)
