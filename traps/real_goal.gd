extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var starts_hidden: bool = false

var _completed: bool = false
var _revealed: bool = true

@onready var trigger_area: Area3D = $TriggerArea
@onready var trigger_col: CollisionShape3D = $TriggerArea/CollisionShape3D
@onready var visual: Node3D = $ArchVisual


func _ready() -> void:
	var brass_mat := CraftMaterials.make_metal_material(
		Color(0.96, 0.82, 0.24), Color(0.95, 0.72, 0.12), 0.32, Vector3(0.9, 0.9, 0.9), 0.86, 0.25
	)
	for n_name in ["LeftPillar", "RightPillar", "TopBeam"]:
		var m := visual.get_node_or_null(n_name) as MeshInstance3D
		if m != null:
			m.material_override = brass_mat
	trigger_area.body_entered.connect(_on_body_entered)
	set_goal_revealed(not starts_hidden)


func set_goal_revealed(revealed: bool) -> void:
	_revealed = revealed
	if not is_node_ready():
		return
	if visual != null:
		visual.visible = revealed
	if trigger_col != null:
		trigger_col.set_deferred("disabled", not revealed)
	if revealed and visual != null:
		visual.scale = Vector3(0.2, 0.2, 0.2)
		var tw := create_tween()
		tw.tween_property(visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_body_entered(body: Node3D) -> void:
	if _completed or not _revealed:
		return
	if not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return
	_completed = true
	player.is_level_complete = true
	player.velocity = Vector3.ZERO
	GameManager.play_sfx("victory", 0.02, 1.0)
	GameManager.complete_current_level()
