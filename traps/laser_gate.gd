extends Area3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var beam_height: float = 3.6
@export var on_duration: float = 1.35
@export var off_duration: float = 1.45
@export var warn_duration: float = 0.45
@export var phase_offset: float = 0.0
@export var beam_color: Color = Color(1.0, 0.16, 0.36)

var _timer: float = 0.0
var _is_lethal: bool = false
var _beam_mesh: MeshInstance3D
var _warn_mesh: MeshInstance3D
var _col: CollisionShape3D


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 0
	collision_mask = 2
	_build_visuals()
	body_entered.connect(_on_body_entered)
	reset_trap()


func _build_visuals() -> void:
	for c in get_children():
		c.queue_free()

	var pod_mat := CraftMaterials.make_metal_material(Color(0.18, 0.20, 0.28), beam_color, 0.25, Vector3(1, 1, 1), 0.85, 0.25)
	for py in [0.15, beam_height + 0.15]:
		var pod := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.36
		pm.bottom_radius = 0.44
		pm.height = 0.30
		pm.radial_segments = 8
		pm.material = pod_mat
		pod.mesh = pm
		pod.position = Vector3(0.0, py, 0.0)
		add_child(pod)

	# Warning sightline
	_warn_mesh = MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.04
	wm.bottom_radius = 0.04
	wm.height = beam_height
	wm.radial_segments = 6
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(1.0, 0.84, 0.22)
	wmat.emission_enabled = true
	wmat.emission = Color(1.0, 0.78, 0.18)
	wmat.emission_energy_multiplier = 2.2
	wm.material = wmat
	_warn_mesh.mesh = wm
	_warn_mesh.position = Vector3(0.0, beam_height * 0.5 + 0.15, 0.0)
	add_child(_warn_mesh)

	# Full lethal laser beam
	_beam_mesh = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.18
	bm.bottom_radius = 0.18
	bm.height = beam_height
	bm.radial_segments = 10
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = beam_color
	bmat.emission_enabled = true
	bmat.emission = beam_color
	bmat.emission_energy_multiplier = 3.2
	bm.material = bmat
	_beam_mesh.mesh = bm
	_beam_mesh.position = Vector3(0.0, beam_height * 0.5 + 0.15, 0.0)
	add_child(_beam_mesh)

	_col = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.42, beam_height * 0.92, 1.4)
	_col.shape = sh
	_col.position = Vector3(0.0, beam_height * 0.5 + 0.15, 0.0)
	add_child(_col)


func _physics_process(delta: float) -> void:
	var cycle := off_duration + warn_duration + on_duration
	_timer = fmod(_timer + delta, cycle)

	if _timer < off_duration:
		_set_beam_state(false, false)
	elif _timer < off_duration + warn_duration:
		var blink := fmod(_timer * 18.0, 1.0) > 0.35
		_set_beam_state(false, blink)
	else:
		_set_beam_state(true, false)
		var pulse := 1.0 + sin(_timer * 28.0) * 0.16
		_beam_mesh.scale = Vector3(pulse, 1.0, pulse)


func _set_beam_state(lethal: bool, warning: bool) -> void:
	var changed := (_is_lethal != lethal)
	_is_lethal = lethal
	if _beam_mesh != null:
		_beam_mesh.visible = lethal
	if _warn_mesh != null:
		_warn_mesh.visible = warning
	if _col != null and (changed or _col.disabled == lethal):
		_col.set_deferred("disabled", not lethal)


func _on_body_entered(body: Node3D) -> void:
	if _is_lethal and body is Player:
		(body as Player).die()


func reset_trap() -> void:
	var cycle := off_duration + warn_duration + on_duration
	_timer = fmod(phase_offset, cycle)
	_set_beam_state(false, false)
