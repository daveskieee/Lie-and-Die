extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var note_id: String = ""
@export var sign_text: String = "100% SAFE!\nTrust This Sign!"

var _time: float = 0.0
var _discovered: bool = false
var _board_pivot: Node3D
var _beacon_orb: MeshInstance3D
var _beacon_mat: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_build_visuals()
	body_entered.connect(_on_body_entered)


func setup_note(p_note_id: String, p_text: String) -> void:
	note_id = p_note_id
	sign_text = p_text
	if _label != null:
		_apply_label_layout()
	if GameManager.is_note_discovered(note_id):
		_discovered = true


func _apply_label_layout() -> void:
	if _label == null:
		return
	_label.text = sign_text
	_label.pixel_size = 0.005
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.width = 468.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.line_spacing = 2.0
	var slen := sign_text.length()
	if slen > 44:
		_label.font_size = 24
	elif slen > 28:
		_label.font_size = 28
	else:
		_label.font_size = 32


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 3.0, 2.2)
	col.shape = shape
	col.position = Vector3(0.0, 1.4, 0.0)
	add_child(col)

	var metal_dark := CraftMaterials.make_metal_material(Color(0.14, 0.16, 0.22), Color.BLACK, 0.0, Vector3(0.9, 0.9, 0.9), 0.75, 0.35)
	var hazard_yellow := StandardMaterial3D.new()
	hazard_yellow.albedo_color = Color(1.0, 0.80, 0.16)
	hazard_yellow.roughness = 0.32
	hazard_yellow.metallic = 0.2

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(1.0, 0.24, 0.30)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(1.0, 0.20, 0.26)
	_beacon_mat.emission_energy_multiplier = 1.6

	# Steel pole behind Z = 0
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.08
	pm.height = 2.0
	pm.material = metal_dark
	post.mesh = pm
	post.position = Vector3(0.0, 1.0, -0.78)
	add_child(post)

	_board_pivot = Node3D.new()
	_board_pivot.position = Vector3(0.0, 2.15, -0.74)
	add_child(_board_pivot)

	# Sleek hazard-yellow framed warning billboard with generous inner padding
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(2.90, 1.38, 0.14)
	fm.material = hazard_yellow
	frame.mesh = fm
	_board_pivot.add_child(frame)

	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.66, 1.14, 0.06)
	sm.material = metal_dark
	screen.mesh = sm
	screen.position = Vector3(0.0, 0.0, 0.08)
	_board_pivot.add_child(screen)

	# Blinking hazard beacon bulb on top
	_beacon_orb = MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.14
	om.height = 0.28
	om.material = _beacon_mat
	_beacon_orb.mesh = om
	_beacon_orb.position = Vector3(0.0, 0.78, 0.0)
	_board_pivot.add_child(_beacon_orb)

	_label = Label3D.new()
	_label.modulate = Color(1.0, 0.86, 0.24, 1.0)
	_label.outline_size = 5
	_label.outline_modulate = Color(0.05, 0.06, 0.10, 1.0)
	_label.position = Vector3(0.0, 0.0, 0.14)
	_apply_label_layout()
	_board_pivot.add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	if _board_pivot != null:
		_board_pivot.position.y = 2.15 + sin(_time * 2.6) * 0.05
	if _beacon_mat != null:
		_beacon_mat.emission_energy_multiplier = 1.2 + sin(_time * 6.0) * 0.8


func _on_body_entered(body: Node3D) -> void:
	if not (body is Player):
		return
	if note_id.is_empty():
		return
	if not _discovered:
		_discovered = true
		GameManager.play_sfx("note", 0.05, 0.85)
		GameManager.discover_note(note_id)
		if _beacon_orb != null:
			var tw := create_tween()
			tw.tween_property(_beacon_orb, "scale", Vector3(1.6, 1.6, 1.6), 0.14).set_trans(Tween.TRANS_BACK)
			tw.tween_property(_beacon_orb, "scale", Vector3.ONE, 0.14)
