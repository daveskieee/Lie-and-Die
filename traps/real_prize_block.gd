extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var coin_reward: int = 5

var _claimed: bool = false
var _block_mesh: MeshInstance3D
var _visual_pivot: Node3D
var _q_label: Label3D
var _mat_spent: StandardMaterial3D


func _ready() -> void:
	_build_block()


func _build_block() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var col := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(1.5, 1.5, 1.8)
	col.shape = bshape
	body.add_child(col)

	_visual_pivot = Node3D.new()
	body.add_child(_visual_pivot)

	var mat_gold := CraftMaterials.make_metal_material(
		Color(0.96, 0.76, 0.20), Color(0.95, 0.68, 0.10), 0.25, Vector3(0.9, 0.9, 0.9), 0.82, 0.30
	)
	_mat_spent = CraftMaterials.make_metal_material(
		Color(0.36, 0.30, 0.26), Color.BLACK, 0.0, Vector3(0.9, 0.9, 0.9), 0.55, 0.55
	)

	_block_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 1.5, 1.8)
	bm.material = mat_gold
	_block_mesh.mesh = bm
	_visual_pivot.add_child(_block_mesh)

	_q_label = Label3D.new()
	_q_label.text = "?"
	_q_label.font_size = 150
	_q_label.modulate = Color(0.12, 0.12, 0.16, 1.0)
	_q_label.position = Vector3(0.0, 0.0, 0.94)
	_visual_pivot.add_child(_q_label)

	var hit_below := Area3D.new()
	hit_below.position = Vector3(0.0, -0.9, 0.0)
	hit_below.collision_layer = 0
	hit_below.collision_mask = 2
	var hcol := CollisionShape3D.new()
	var hshape := BoxShape3D.new()
	hshape.size = Vector3(1.4, 0.35, 1.6)
	hcol.shape = hshape
	hit_below.add_child(hcol)
	hit_below.body_entered.connect(_on_hit_below)
	body.add_child(hit_below)


func _on_hit_below(body: Node3D) -> void:
	if _claimed or not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return
	if player.global_position.y < global_position.y - 0.15:
		_claim_prize()


func _claim_prize() -> void:
	_claimed = true
	_block_mesh.material_override = _mat_spent
	_q_label.text = "+%d" % coin_reward
	_q_label.modulate = Color(1.0, 0.86, 0.24, 1.0)
	GameManager.add_coins(coin_reward)
	GameManager.play_sfx("checkpoint", 0.06, 0.95)

	var tw := create_tween()
	tw.tween_property(_visual_pivot, "position:y", 0.38, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(_visual_pivot, "position:y", 0.0, 0.10).set_ease(Tween.EASE_IN)
