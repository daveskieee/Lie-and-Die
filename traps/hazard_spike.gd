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

	var mat_blade := CraftMaterials.make_metal_material(
		Color(0.86, 0.88, 0.94), Color(1.0, 0.16, 0.14), 0.35, Vector3(1.2, 1.2, 1.2), 0.90, 0.18
	)
	var mat_tip := StandardMaterial3D.new()
	mat_tip.albedo_color = Color(1.0, 0.18, 0.18)
	mat_tip.emission_enabled = true
	mat_tip.emission = Color(1.0, 0.15, 0.12)
	mat_tip.emission_energy_multiplier = 1.6
	var mat_base := CraftMaterials.make_metal_material(
		Color(0.16, 0.17, 0.22), Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.78, 0.35
	)

	var total_w := float(spike_count) * spike_spacing
	var start_x := -total_w * 0.5 + spike_spacing * 0.5
	var dir_y := -1.0 if upside_down else 1.0

	# Heavy bolted steel hazard baseplate
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(total_w + 0.16, 0.14, 0.92)
	bm.material = mat_base
	base.mesh = bm
	base.position = Vector3(0.0, 0.07 * dir_y, 0.0)
	add_child(base)

	for i in range(spike_count):
		var sx := start_x + float(i) * spike_spacing
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = spike_spacing * 0.42
		cm.height = 0.72
		cm.radial_segments = 4
		cm.material = mat_blade
		cone.mesh = cm
		cone.position = Vector3(sx, 0.44 * dir_y, 0.0)
		cone.rotation_degrees.y = 45.0
		if upside_down:
			cone.rotation_degrees.z = 180.0
		add_child(cone)

		# Glowing red warning collar near the tip
		var tip := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.01
		tm.bottom_radius = 0.10
		tm.height = 0.18
		tm.radial_segments = 4
		tm.material = mat_tip
		tip.mesh = tm
		tip.position = Vector3(sx, 0.72 * dir_y, 0.0)
		tip.rotation_degrees.y = 45.0
		if upside_down:
			tip.rotation_degrees.z = 180.0
		add_child(tip)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(total_w * 0.88, 0.65, 1.4)
	col.shape = shape
	col.position = Vector3(0.0, -0.35 if upside_down else 0.35, 0.0)
	add_child(col)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).die()
