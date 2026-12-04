extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

var _time: float = 0.0
var _camera: Camera3D
var _trix_pivot: Node3D
var _trix_antenna: Node3D
var _trix_eyes: Array[MeshInstance3D] = []
var _trix_body_mat: StandardMaterial3D
var _trix_accent_mat: StandardMaterial3D
var _trix_dark_mat: StandardMaterial3D
var _trix_eye_mat: StandardMaterial3D
var _trix_orb_mat: StandardMaterial3D
var _saw_spinner: Node3D
var _mystery_cube: Node3D
var _marquee_label: Label3D
var _transitioning: bool = false


func _ready() -> void:
	_build_environment()
	_build_trap_stage()
	_build_trix_mascot()
	_build_stage_traps()
	_build_spark_particles()
	GameManager.graphics_changed.connect(_apply_live_graphics)
	GameManager.cosmetics_changed.connect(_apply_trix_skin)
	_apply_live_graphics()
	_apply_trix_skin()


func _apply_trix_skin() -> void:
	var skin := GameManager.get_equipped_skin_data()
	if _trix_body_mat != null:
		_trix_body_mat.albedo_color = skin["body"]
		_trix_body_mat.metallic = 0.65 if str(skin["id"]) == "trix_gold" else 0.08
	if _trix_accent_mat != null:
		_trix_accent_mat.albedo_color = skin["accent"]
	if _trix_dark_mat != null:
		_trix_dark_mat.albedo_color = skin["dark"]
	if _trix_eye_mat != null:
		_trix_eye_mat.albedo_color = skin["eye"]
		_trix_eye_mat.emission = skin["eye"]
	if _trix_orb_mat != null:
		_trix_orb_mat.albedo_color = skin["accent"]
		_trix_orb_mat.emission = skin["accent"]


func _apply_live_graphics() -> void:
	var is_mobile := OS.has_feature("mobile")
	for child in get_children():
		if child is WorldEnvironment and child.environment != null:
			child.environment.ssao_enabled = (GameManager.effects_quality >= 2 and not is_mobile)
			child.environment.glow_enabled = (GameManager.effects_quality >= 1)
			child.environment.glow_bloom = 0.16 if (GameManager.effects_quality >= 2 and not is_mobile) else 0.0
		elif child is DirectionalLight3D and child.shadow_enabled != false:
			child.shadow_enabled = (GameManager.shadow_quality >= 1)
			if GameManager.shadow_quality == 1:
				child.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		elif child is CPUParticles3D:
			child.visible = (GameManager.effects_quality >= 1)
			child.emitting = (GameManager.effects_quality >= 1)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.04, 0.05, 0.10)
	sky_mat.sky_horizon_color = Color(0.11, 0.12, 0.22)
	sky_mat.ground_bottom_color = Color(0.03, 0.03, 0.06)
	sky_mat.ground_horizon_color = Color(0.08, 0.09, 0.16)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.52, 0.72)
	env.ambient_light_energy = 0.50
	var is_mobile := OS.has_feature("mobile")
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = not is_mobile
	env.ssao_radius = 0.85
	env.ssao_intensity = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.09, 0.10, 0.18)
	env.fog_density = 0.30
	env.fog_depth_begin = 14.0
	env.fog_depth_end = 36.0
	env.glow_enabled = true
	env.glow_intensity = 0.35 if is_mobile else 0.55
	env.glow_bloom = 0.0 if is_mobile else 0.18
	we.environment = env
	add_child(we)

	_camera = Camera3D.new()
	_camera.fov = 44.0
	_camera.current = true
	_camera.position = Vector3(0.4, 2.3, 11.4)
	add_child(_camera)

	# Crisp white-gold studio key light
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.94, 0.84)
	key.light_energy = 1.3
	key.shadow_enabled = true
	key.shadow_blur = 1.0 if is_mobile else 1.8
	if is_mobile:
		key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	add_child(key)

	# Punchy cyan-magenta stage rim light
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.24, 0.86, 1.0)
	rim.light_energy = 0.55
	rim.shadow_enabled = false
	rim.rotation_degrees = Vector3(-20.0, 145.0, 0.0)
	add_child(rim)


func _build_trap_stage() -> void:
	var slate_mat := CraftMaterials.make_metal_material(Color(0.14, 0.16, 0.22), Color.BLACK, 0.0, Vector3(0.4, 0.4, 0.4), 0.35, 0.65)
	var gold_mat := CraftMaterials.make_metal_material(Color(1.0, 0.78, 0.18), Color(1.0, 0.72, 0.10), 0.25, Vector3(0.8, 0.8, 0.8), 0.75, 0.28)
	var red_mat := CraftMaterials.make_metal_material(Color(0.94, 0.20, 0.28), Color(0.95, 0.18, 0.25), 0.45, Vector3(0.8, 0.8, 0.8), 0.55, 0.35)
	var dark_mat := CraftMaterials.make_metal_material(Color(0.08, 0.09, 0.13), Color.BLACK, 0.0, Vector3(0.5, 0.5, 0.5), 0.4, 0.7)

	# Back soundstage wall with vertical neon rib accents
	var back_wall := MeshInstance3D.new()
	var bw := BoxMesh.new()
	bw.size = Vector3(34.0, 18.0, 0.6)
	bw.material = dark_mat
	back_wall.mesh = bw
	back_wall.position = Vector3(0.0, 3.0, -5.8)
	add_child(back_wall)

	for i in range(-4, 6):
		var rib := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.18, 16.0, 0.25)
		rm.material = gold_mat if i % 2 == 0 else slate_mat
		rib.mesh = rm
		rib.position = Vector3(float(i) * 3.0, 3.0, -5.4)
		add_child(rib)

	# Checkered main stage deck
	var floor_base := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(28.0, 1.2, 6.5)
	fb.material = slate_mat
	floor_base.mesh = fb
	floor_base.position = Vector3(0.0, -1.4, -0.8)
	add_child(floor_base)

	# Hazard-gold & charcoal front stage stripes
	for i in range(14):
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.1, 0.24, 0.14)
		sm.material = gold_mat if i % 2 == 0 else dark_mat
		stripe.mesh = sm
		stripe.position = Vector3(-7.0 + float(i) * 1.15, -0.88, 2.48)
		add_child(stripe)

	# Raised circular spotlight pedestal for Trix
	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.65
	pm.bottom_radius = 1.85
	pm.height = 0.45
	pm.radial_segments = 24
	pm.material = slate_mat
	ped.mesh = pm
	ped.position = Vector3(2.8, -0.58, 0.4)
	add_child(ped)

	var ped_ring := MeshInstance3D.new()
	var prm := CylinderMesh.new()
	prm.top_radius = 1.72
	prm.bottom_radius = 1.72
	prm.height = 0.10
	prm.radial_segments = 24
	prm.material = gold_mat
	ped_ring.mesh = prm
	ped_ring.position = Vector3(2.8, -0.36, 0.4)
	add_child(ped_ring)

	# Backstage flickering marquee sign ("100% SAFE" <-> "TOTAL LIE!")
	var sign_frame := MeshInstance3D.new()
	var sfm := BoxMesh.new()
	sfm.size = Vector3(5.8, 1.8, 0.28)
	sfm.material = red_mat
	sign_frame.mesh = sfm
	sign_frame.position = Vector3(3.1, 4.1, -4.6)
	add_child(sign_frame)

	var sign_inner := MeshInstance3D.new()
	var sim := BoxMesh.new()
	sim.size = Vector3(5.3, 1.35, 0.16)
	sim.material = dark_mat
	sign_inner.mesh = sim
	sign_inner.position = Vector3(3.1, 4.1, -4.46)
	add_child(sign_inner)

	_marquee_label = Label3D.new()
	_marquee_label.text = "100% SAFE"
	_marquee_label.font_size = 110
	_marquee_label.modulate = Color(0.22, 0.96, 0.62, 1.0)
	_marquee_label.outline_size = 10
	_marquee_label.outline_modulate = Color(0.04, 0.05, 0.08, 1.0)
	_marquee_label.position = Vector3(3.1, 4.1, -4.34)
	add_child(_marquee_label)

	# Subtle overhead studio spotlight cone
	var cone_mat := StandardMaterial3D.new()
	cone_mat.albedo_color = Color(0.28, 0.88, 1.0, 0.035)
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 2.6
	cm.height = 9.0
	cm.material = cone_mat
	cone.mesh = cm
	cone.position = Vector3(2.8, 3.6, 0.2)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)

	var spot_light := OmniLight3D.new()
	spot_light.light_color = Color(1.0, 0.90, 0.66)
	spot_light.light_energy = 2.4
	spot_light.omni_range = 10.0
	spot_light.position = Vector3(2.8, 3.4, 1.6)
	add_child(spot_light)


func _build_trix_mascot() -> void:
	# Trix: Original Crash-Test Trickster toy-bot mascot for "Lie & Die"
	_trix_pivot = Node3D.new()
	_trix_pivot.position = Vector3(2.8, -0.32, 0.4)
	_trix_pivot.rotation_degrees.y = -22.0
	add_child(_trix_pivot)

	_trix_body_mat = StandardMaterial3D.new()
	_trix_body_mat.albedo_color = Color(0.95, 0.96, 0.99)
	_trix_body_mat.roughness = 0.28
	_trix_body_mat.metallic = 0.08
	var ceramic_white := _trix_body_mat

	_trix_dark_mat = StandardMaterial3D.new()
	_trix_dark_mat.albedo_color = Color(0.14, 0.16, 0.22)
	_trix_dark_mat.roughness = 0.45
	var charcoal := _trix_dark_mat

	_trix_accent_mat = StandardMaterial3D.new()
	_trix_accent_mat.albedo_color = Color(1.0, 0.78, 0.16)
	_trix_accent_mat.roughness = 0.25
	_trix_accent_mat.metallic = 0.4
	var hazard_gold := _trix_accent_mat

	_trix_eye_mat = StandardMaterial3D.new()
	_trix_eye_mat.albedo_color = Color(0.22, 0.98, 0.88)
	_trix_eye_mat.emission_enabled = true
	_trix_eye_mat.emission = Color(0.20, 0.96, 0.86)
	_trix_eye_mat.emission_energy_multiplier = 2.2
	var eye_mat := _trix_eye_mat

	# Articulated boots
	for z_off in [-0.20, 0.20]:
		var boot := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, 0.24, 0.24)
		bm.material = charcoal
		boot.mesh = bm
		boot.position = Vector3(0.04, 0.12, z_off)
		_trix_pivot.add_child(boot)

	# Tapered torso + hazard crash-test chest plate
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.28
	tm.bottom_radius = 0.36
	tm.height = 0.62
	tm.material = ceramic_white
	torso.mesh = tm
	torso.position = Vector3(0.0, 0.56, 0.0)
	_trix_pivot.add_child(torso)

	var chest_badge := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.10, 0.28, 0.36)
	cbm.material = hazard_gold
	chest_badge.mesh = cbm
	chest_badge.position = Vector3(0.30, 0.58, 0.0)
	_trix_pivot.add_child(chest_badge)

	# Floating hands
	for z_off in [-0.46, 0.46]:
		var hand := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.13
		hm.height = 0.26
		hm.material = hazard_gold
		hand.mesh = hm
		hand.position = Vector3(0.10, 0.56, z_off)
		_trix_pivot.add_child(hand)

	# Rounded square ceramic head + dark visor + glowing LED eyes
	var head := MeshInstance3D.new()
	var hdm := BoxMesh.new()
	hdm.size = Vector3(0.68, 0.62, 0.74)
	hdm.material = ceramic_white
	head.mesh = hdm
	head.position = Vector3(0.0, 1.24, 0.0)
	_trix_pivot.add_child(head)

	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.10, 0.36, 0.58)
	vm.material = charcoal
	visor.mesh = vm
	visor.position = Vector3(0.32, 1.24, 0.0)
	_trix_pivot.add_child(visor)

	for z_off in [-0.15, 0.15]:
		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.06, 0.16, 0.10)
		em.material = eye_mat
		eye.mesh = em
		eye.position = Vector3(0.36, 1.25, z_off)
		_trix_pivot.add_child(eye)
		_trix_eyes.append(eye)

	# Spring bobble antenna
	_trix_antenna = Node3D.new()
	_trix_antenna.position = Vector3(0.0, 1.55, 0.0)
	_trix_pivot.add_child(_trix_antenna)

	var stalk := MeshInstance3D.new()
	var stm := CylinderMesh.new()
	stm.top_radius = 0.03
	stm.bottom_radius = 0.04
	stm.height = 0.36
	stm.material = charcoal
	stalk.mesh = stm
	stalk.position = Vector3(0.0, 0.18, 0.0)
	_trix_antenna.add_child(stalk)

	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.12
	om.height = 0.24
	_trix_orb_mat = StandardMaterial3D.new()
	_trix_orb_mat.albedo_color = Color(1.0, 0.78, 0.18)
	_trix_orb_mat.emission_enabled = true
	_trix_orb_mat.emission = Color(1.0, 0.74, 0.12)
	_trix_orb_mat.emission_energy_multiplier = 2.0
	om.material = _trix_orb_mat
	orb.mesh = om
	orb.position = Vector3(0.0, 0.40, 0.0)
	_trix_antenna.add_child(orb)


func _build_stage_traps() -> void:
	# 1. Spinning crimson-and-chrome buzzsaw on the right side of the stage
	_saw_spinner = Node3D.new()
	_saw_spinner.position = Vector3(5.8, 1.4, -1.6)
	add_child(_saw_spinner)

	var hub_mat := CraftMaterials.make_metal_material(Color(0.24, 0.26, 0.32), Color.BLACK, 0.0, Vector3(1, 1, 1), 0.85, 0.25)
	var blade_mat := CraftMaterials.make_metal_material(Color(0.96, 0.20, 0.28), Color(1.0, 0.16, 0.22), 0.9, Vector3(1, 1, 1), 0.8, 0.22)

	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.85
	dm.bottom_radius = 0.85
	dm.height = 0.20
	dm.material = hub_mat
	disc.mesh = dm
	disc.rotation_degrees.x = 90.0
	_saw_spinner.add_child(disc)

	for i in range(4):
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 0.28, 0.16)
		bm.material = blade_mat
		blade.mesh = bm
		blade.rotation_degrees.z = float(i) * 45.0
		_saw_spinner.add_child(blade)

	# 2. Floating bouncing Mystery '?' Trap Cube on the upper-left-center of the stage
	_mystery_cube = Node3D.new()
	_mystery_cube.position = Vector3(0.2, 2.5, -1.8)
	add_child(_mystery_cube)

	var cube_m := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.25, 1.25, 1.25)
	cm.material = CraftMaterials.make_metal_material(Color(1.0, 0.78, 0.18), Color(0.95, 0.68, 0.10), 0.3, Vector3(0.9, 0.9, 0.9), 0.6, 0.3)
	cube_m.mesh = cm
	_mystery_cube.add_child(cube_m)

	var q_lbl := Label3D.new()
	q_lbl.text = "?"
	q_lbl.font_size = 140
	q_lbl.modulate = Color(0.12, 0.12, 0.16, 1.0)
	q_lbl.position = Vector3(0.0, 0.0, 0.65)
	_mystery_cube.add_child(q_lbl)


func _build_spark_particles() -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(2.5, 2.0, -1.5)
	p.amount = 16 if OS.has_feature("mobile") else 36
	p.lifetime = 6.0
	p.preprocess = 2.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8.5, 4.5, 3.5)
	p.gravity = Vector3(0.0, 0.16, 0.0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 50.0
	var m := BoxMesh.new()
	m.size = Vector3(0.07, 0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.24)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.78, 0.22)
	mat.emission_energy_multiplier = 1.6
	m.material = mat
	p.mesh = m
	add_child(p)


func play_entry_transition(on_finished: Callable) -> void:
	if _transitioning:
		return
	_transitioning = true
	GameManager.play_sfx("checkpoint", 0.04, 0.85)
	var tw := create_tween().set_parallel(true)
	if _camera != null:
		tw.tween_property(_camera, "position", Vector3(2.8, 1.6, 5.0), 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _trix_pivot != null:
		tw.tween_property(_trix_pivot, "position:y", 0.55, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_trix_pivot, "rotation_degrees:y", 340.0, 0.36)
	tw.chain().tween_callback(on_finished)


func _process(delta: float) -> void:
	_time += delta

	if _saw_spinner != null:
		_saw_spinner.rotate_z(-4.2 * delta)

	if _mystery_cube != null:
		_mystery_cube.position.y = 2.5 + sin(_time * 2.4) * 0.28
		_mystery_cube.rotation_degrees.y = sin(_time * 1.2) * 22.0

	if _marquee_label != null:
		var lie_phase := fmod(_time, 4.2) > 2.7
		_marquee_label.text = "TOTAL LIE!" if lie_phase else "100% SAFE"
		_marquee_label.modulate = Color(1.0, 0.24, 0.30, 1.0) if lie_phase else Color(0.22, 0.96, 0.62, 1.0)

	if _trix_pivot != null and not _transitioning:
		var breath := 1.0 + sin(_time * 3.0) * 0.03
		_trix_pivot.scale = Vector3(1.0 / sqrt(breath), breath, 1.0 / sqrt(breath))
		if _trix_antenna != null:
			_trix_antenna.rotation_degrees.z = sin(_time * 3.8) * 14.0
		var blinking := fmod(_time, 3.6) > 3.45
		for eye in _trix_eyes:
			eye.scale.y = 0.15 if blinking else 1.0

	if _camera != null and not _transitioning:
		_camera.position.x = 0.4 + sin(_time * 0.4) * 0.24
		_camera.position.y = 2.3 + cos(_time * 0.5) * 0.10
