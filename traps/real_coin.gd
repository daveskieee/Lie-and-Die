extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var coin_value: int = 1

var _collected: bool = false
var _visual: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_build_visual()
	body_entered.connect(_on_body_entered)


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	col.shape = sphere
	add_child(col)

	_visual = Node3D.new()
	add_child(_visual)

	var mat := CraftMaterials.make_metal_material(
		Color(1.0, 0.84, 0.18), Color(1.0, 0.76, 0.10), 0.50, Vector3(1.2, 1.2, 1.2), 0.85, 0.22
	)
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.38
	cyl.bottom_radius = 0.38
	cyl.height = 0.14
	cyl.material = mat
	mesh.mesh = cyl
	mesh.rotation_degrees.x = 90.0
	_visual.add_child(mesh)


func _process(delta: float) -> void:
	if not _collected and _visual != null:
		_visual.rotate_y(3.0 * delta)


func _on_body_entered(body: Node3D) -> void:
	if _collected or not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return
	_collected = true
	GameManager.add_coins(coin_value)
	GameManager.play_sfx("note", 0.12, 0.85)
	if _visual != null:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_visual, "position:y", 1.1, 0.22).set_ease(Tween.EASE_OUT)
		tw.tween_property(_visual, "scale", Vector3(0.05, 0.05, 0.05), 0.22)
		tw.chain().tween_callback(func(): visible = false)
