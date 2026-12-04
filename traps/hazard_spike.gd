extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var spike_count: int = 3
@export var spike_spacing: float = 0.65
@export var upside_down: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_build_spikes()
	body_entered.connect(_on_body_entered)


func _build_spikes() -> void:
	for c in get_children():
		c.queue_free()

	var mat := CraftMaterials.make_metal_material(
		Color(0.95, 0.16, 0.18), Color(1.0, 0.15, 0.14), 0.65, Vector3(1.2, 1.2, 1.2), 0.82, 0.25
	)

	var total_w := float(spike_count) * spike_spacing
	var start_x := -total_w * 0.5 + spike_spacing * 0.5

	for i in range(spike_count):
		var m := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(spike_spacing * 0.9, 0.75, 0.65)
		prism.material = mat
		m.mesh = prism
		m.position = Vector3(start_x + float(i) * spike_spacing, -0.375 if upside_down else 0.375, 0.0)
		if upside_down:
			m.rotation_degrees.z = 180.0
		add_child(m)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(total_w * 0.88, 0.65, 1.4)
	col.shape = shape
	col.position = Vector3(0.0, -0.35 if upside_down else 0.35, 0.0)
	add_child(col)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).die()
