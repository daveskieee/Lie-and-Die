class_name Player
extends CharacterBody3D

const MeshKit := preload("res://visuals/mesh_kit.gd")
const SHADER_BLOB_SHADOW := preload("res://visuals/shaders/blob_shadow.gdshader")

signal jumped(pos: Vector3)
signal died
signal respawned
signal gravity_changed(inverted: bool)

const MOVE_SPEED := 9.0
const GROUND_ACCEL := 68.0
const GROUND_DECEL := 78.0
const AIR_ACCEL := 44.0
const AIR_DECEL := 18.0
const GRAVITY := 32.0
const MAX_FALL_SPEED := 24.0
const JUMP_VELOCITY := 13.5
const DOUBLE_JUMP_VELOCITY := 12.0
const JUMP_CUT_MULTIPLIER := 0.45
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.1
const RESPAWN_DELAY := 0.22

var spawn_position: Vector3 = Vector3.ZERO
var is_dead: bool = false
var is_level_complete: bool = false
var gravity_inverted: bool = false
var has_moved_since_spawn: bool = false
var conveyor_velocity_x: float = 0.0
var ice_friction_mode: bool = false
var invert_controls: bool = false
var gravity_scale: float = 1.0
var speed_scale: float = 1.0
var jump_scale: float = 1.0

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _can_double_jump: bool = true
var _was_on_floor: bool = false
var _facing_dir: float = 1.0
var _squash_scale: Vector3 = Vector3.ONE
var _external_knockback_x: float = 0.0
var _anim_time: float = 0.0
var _double_jump_spin: float = 0.0
var _respawn_timer: float = 0.0
var _base_visual_y: float = 0.75

# Original "Trix" Crash-Test Trickster articulated parts
var _antenna_pivot: Node3D
var _beacon_light: OmniLight3D
var _left_boot: MeshInstance3D
var _right_boot: MeshInstance3D
var _left_hand: MeshInstance3D
var _right_hand: MeshInstance3D
var _eye_meshes: Array[MeshInstance3D] = []
var _eye_mat_alive: StandardMaterial3D
var _eye_mat_dead: StandardMaterial3D
var _body_mat: StandardMaterial3D
var _accent_mat: StandardMaterial3D
var _dark_mat: StandardMaterial3D
var _orb_mat: StandardMaterial3D
var _trail_particles: CPUParticles3D
var _trail_mat: StandardMaterial3D
var _hat_root: Node3D
var _propeller_node: Node3D
var _invuln_timer: float = 0.0
var _land_dust: CPUParticles3D
var _blob_shadow: MeshInstance3D
var _shadow_ray: RayCast3D
var _shadow_mat: ShaderMaterial

@onready var visual_pivot: Node3D = $VisualPivot
@onready var death_particles: CPUParticles3D = $DeathParticles
@onready var respawn_particles: CPUParticles3D = $RespawnParticles
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("player")
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	spawn_position = Vector3(global_position.x, global_position.y, 0.0)
	global_position.z = 0.0
	_base_visual_y = visual_pivot.position.y
	_build_trix_model()
	GameManager.cosmetics_changed.connect(_apply_equipped_cosmetics)
	_apply_equipped_cosmetics()


func _build_trix_model() -> void:
	# Hide legacy placeholder meshes
	for legacy_name in ["BodyMesh", "VisorMesh", "ScarfMesh"]:
		var node := visual_pivot.get_node_or_null(legacy_name) as Node3D
		if node != null:
			node.visible = false

	if visual_pivot.get_node_or_null("TrixRig") != null:
		return

	var rig := Node3D.new()
	rig.name = "TrixRig"
	# VisualPivot sits at y = 0.75 (center of 1.5 capsule), so feet sit at local y = -0.75
	visual_pivot.add_child(rig)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.95, 0.96, 0.99)
	_body_mat.roughness = 0.28
	_body_mat.metallic = 0.08
	var ceramic_white := _body_mat

	_dark_mat = StandardMaterial3D.new()
	_dark_mat.albedo_color = Color(0.13, 0.15, 0.21)
	_dark_mat.roughness = 0.42
	var charcoal := _dark_mat

	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = Color(1.0, 0.78, 0.16)
	_accent_mat.roughness = 0.25
	_accent_mat.metallic = 0.42
	var hazard_gold := _accent_mat

	_eye_mat_alive = StandardMaterial3D.new()
	_eye_mat_alive.albedo_color = Color(0.22, 0.98, 0.88)
	_eye_mat_alive.emission_enabled = true
	_eye_mat_alive.emission = Color(0.20, 0.96, 0.86)
	_eye_mat_alive.emission_energy_multiplier = 2.2

	_eye_mat_dead = StandardMaterial3D.new()
	_eye_mat_dead.albedo_color = Color(1.0, 0.22, 0.26)
	_eye_mat_dead.emission_enabled = true
	_eye_mat_dead.emission = Color(1.0, 0.18, 0.22)
	_eye_mat_dead.emission_energy_multiplier = 2.6

	# Articulated boots
	var boot_mesh := BoxMesh.new()
	boot_mesh.size = Vector3(0.32, 0.22, 0.22)
	boot_mesh.material = charcoal

	_left_boot = MeshInstance3D.new()
	_left_boot.mesh = boot_mesh
	_left_boot.position = Vector3(0.04, -0.64, -0.18)
	rig.add_child(_left_boot)

	_right_boot = MeshInstance3D.new()
	_right_boot.mesh = boot_mesh
	_right_boot.position = Vector3(0.04, -0.64, 0.18)
	rig.add_child(_right_boot)

	# Tapered torso + hazard-gold chest badge
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.26
	tm.bottom_radius = 0.34
	tm.height = 0.56
	tm.material = ceramic_white
	torso.mesh = tm
	torso.position = Vector3(0.0, -0.22, 0.0)
	rig.add_child(torso)

	var chest_badge := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.10, 0.26, 0.34)
	cbm.material = hazard_gold
	chest_badge.mesh = cbm
	chest_badge.position = Vector3(0.28, -0.20, 0.0)
	rig.add_child(chest_badge)

	# Floating articulated hands
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.12
	hand_mesh.height = 0.24
	hand_mesh.material = hazard_gold

	_left_hand = MeshInstance3D.new()
	_left_hand.mesh = hand_mesh
	_left_hand.position = Vector3(0.08, -0.22, -0.44)
	rig.add_child(_left_hand)

	_right_hand = MeshInstance3D.new()
	_right_hand.mesh = hand_mesh
	_right_hand.position = Vector3(0.08, -0.22, 0.44)
	rig.add_child(_right_hand)

	# Rounded ceramic head + side ear-pods + mini jetpack + dark LED visor
	var head := MeshInstance3D.new()
	head.mesh = MeshKit.make_beveled_box_mesh(Vector3(0.66, 0.58, 0.72), 0.14)
	head.material_override = ceramic_white
	head.position = Vector3(0.0, 0.38, 0.0)
	rig.add_child(head)

	# Side headphone / ear-pods
	var ear_m := CylinderMesh.new()
	ear_m.top_radius = 0.16
	ear_m.bottom_radius = 0.16
	ear_m.height = 0.12
	ear_m.radial_segments = 12
	ear_m.material = hazard_gold
	for ez in [-0.38, 0.38]:
		var ear := MeshInstance3D.new()
		ear.mesh = ear_m
		ear.rotation_degrees.x = 90.0
		ear.position = Vector3(0.0, 0.38, ez)
		rig.add_child(ear)

	# Mini twin-thruster backpack
	var pack := MeshInstance3D.new()
	pack.mesh = MeshKit.make_beveled_box_mesh(Vector3(0.24, 0.42, 0.44), 0.06)
	pack.material_override = charcoal
	pack.position = Vector3(-0.34, -0.18, 0.0)
	rig.add_child(pack)

	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.10, 0.32, 0.54)
	vm.material = charcoal
	visor.mesh = vm
	visor.position = Vector3(0.31, 0.38, 0.0)
	rig.add_child(visor)

	_eye_meshes.clear()
	for z_off in [-0.14, 0.14]:
		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.06, 0.15, 0.10)
		em.material = _eye_mat_alive
		eye.mesh = em
		eye.position = Vector3(0.34, 0.39, z_off)
		rig.add_child(eye)
		_eye_meshes.append(eye)

	# Spring antenna + glowing gold bobble beacon + Hat Attachment Socket
	_hat_root = Node3D.new()
	_hat_root.name = "HatRoot"
	_hat_root.position = Vector3(0.0, 0.67, 0.0)
	rig.add_child(_hat_root)

	_antenna_pivot = Node3D.new()
	_antenna_pivot.position = Vector3(0.0, 0.67, 0.0)
	rig.add_child(_antenna_pivot)

	var stalk := MeshInstance3D.new()
	var stm := CylinderMesh.new()
	stm.top_radius = 0.028
	stm.bottom_radius = 0.036
	stm.height = 0.32
	stm.material = charcoal
	stalk.mesh = stm
	stalk.position = Vector3(0.0, 0.16, 0.0)
	_antenna_pivot.add_child(stalk)

	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.11
	om.height = 0.22
	_orb_mat = StandardMaterial3D.new()
	_orb_mat.albedo_color = Color(1.0, 0.80, 0.18)
	_orb_mat.emission_enabled = true
	_orb_mat.emission = Color(1.0, 0.76, 0.14)
	_orb_mat.emission_energy_multiplier = 2.1
	om.material = _orb_mat
	orb.mesh = om
	orb.position = Vector3(0.0, 0.36, 0.0)
	_antenna_pivot.add_child(orb)

	_beacon_light = OmniLight3D.new()
	_beacon_light.light_color = Color(0.55, 0.92, 1.0)
	_beacon_light.light_energy = 1.1
	_beacon_light.omni_range = 5.5
	_beacon_light.position = Vector3(0.0, 0.36, 0.15)
	_antenna_pivot.add_child(_beacon_light)

	# Equipped aura/trail particles
	_trail_particles = CPUParticles3D.new()
	_trail_particles.name = "TrailParticles"
	_trail_particles.position = Vector3(0.0, 0.55, 0.0)
	_trail_particles.emitting = false
	_trail_particles.amount = 14 if OS.has_feature("mobile") else 24
	_trail_particles.lifetime = 0.45
	_trail_particles.gravity = Vector3(0.0, -1.5, 0.0)
	_trail_particles.initial_velocity_min = 0.5
	_trail_particles.initial_velocity_max = 1.8
	_trail_particles.spread = 180.0
	var tm_box := BoxMesh.new()
	tm_box.size = Vector3(0.14, 0.14, 0.14)
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.emission_enabled = true
	_trail_mat.emission_energy_multiplier = 1.8
	tm_box.material = _trail_mat
	_trail_particles.mesh = tm_box
	add_child(_trail_particles)

	# Landing / jump dust puff particles
	_land_dust = CPUParticles3D.new()
	_land_dust.name = "LandDust"
	_land_dust.position = Vector3(0.0, 0.06, 0.0)
	_land_dust.emitting = false
	_land_dust.one_shot = true
	_land_dust.explosiveness = 0.92
	_land_dust.amount = 10
	_land_dust.lifetime = 0.28
	_land_dust.direction = Vector3(0.0, 0.4, 0.0)
	_land_dust.spread = 85.0
	_land_dust.gravity = Vector3(0.0, -3.5, 0.0)
	_land_dust.initial_velocity_min = 1.6
	_land_dust.initial_velocity_max = 3.6
	var dm := SphereMesh.new()
	dm.radius = 0.11
	dm.height = 0.22
	dm.radial_segments = 6
	dm.rings = 3
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.95, 0.96, 1.0, 0.85)
	dmat.roughness = 0.95
	dm.material = dmat
	_land_dust.mesh = dm
	add_child(_land_dust)

	# Raycasted under-character soft blob shadow for 2.5D landing readability
	_shadow_ray = RayCast3D.new()
	_shadow_ray.name = "ShadowRay"
	_shadow_ray.position = Vector3(0.0, 0.4, 0.0)
	_shadow_ray.target_position = Vector3(0.0, -9.5, 0.0)
	_shadow_ray.collision_mask = 1
	_shadow_ray.enabled = true
	add_child(_shadow_ray)

	_blob_shadow = MeshInstance3D.new()
	_blob_shadow.name = "BlobShadow"
	var qm := QuadMesh.new()
	qm.size = Vector2(1.15, 1.15)
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = SHADER_BLOB_SHADOW
	_shadow_mat.set_shader_parameter("opacity", 0.55)
	qm.material = _shadow_mat
	_blob_shadow.mesh = qm
	_blob_shadow.rotation_degrees.x = -90.0
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blob_shadow.top_level = true
	add_child(_blob_shadow)


func _apply_equipped_cosmetics() -> void:
	var skin := GameManager.get_equipped_skin_data()
	if _body_mat != null:
		_body_mat.albedo_color = skin["body"]
		_body_mat.metallic = 0.65 if str(skin["id"]) == "trix_gold" else 0.08
	if _accent_mat != null:
		_accent_mat.albedo_color = skin["accent"]
	if _dark_mat != null:
		_dark_mat.albedo_color = skin["dark"]
	if _eye_mat_alive != null:
		_eye_mat_alive.albedo_color = skin["eye"]
		_eye_mat_alive.emission = skin["eye"]
	if _orb_mat != null:
		_orb_mat.albedo_color = skin["accent"]
		_orb_mat.emission = skin["accent"]
	if _beacon_light != null and not is_dead:
		_beacon_light.light_color = skin["eye"]

	var trail := GameManager.get_equipped_trail_data()
	if _trail_particles != null and _trail_mat != null:
		var tid := str(trail["id"])
		var has_trail := tid != "trail_none"
		_trail_particles.emitting = has_trail
		if has_trail:
			var tc: Color = trail["color"]
			_trail_mat.albedo_color = tc
			_trail_mat.emission = tc
			_trail_particles.gravity = Vector3(0.0, 1.8, 0.0) if tid == "trail_shadow" else Vector3(0.0, -1.5, 0.0)

	_rebuild_equipped_hat()
	_apply_equipped_death_burst()


func _rebuild_equipped_hat() -> void:
	if _hat_root == null:
		return
	for c in _hat_root.get_children():
		c.queue_free()
	_propeller_node = null

	var hat_id := GameManager.equipped_hat
	if hat_id == "hat_none":
		return

	if hat_id == "hat_crown":
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(1.0, 0.84, 0.16)
		gold.metallic = 0.85
		gold.roughness = 0.2
		gold.emission_enabled = true
		gold.emission = Color(1.0, 0.78, 0.12)
		gold.emission_energy_multiplier = 0.35
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.32
		bm.bottom_radius = 0.28
		bm.height = 0.20
		bm.radial_segments = 8
		bm.material = gold
		band.mesh = bm
		band.position = Vector3(0.0, 0.10, 0.0)
		_hat_root.add_child(band)
		for i in range(4):
			var a := float(i) * TAU / 4.0
			var peak := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.18, 0.22, 0.12)
			pm.material = gold
			peak.mesh = pm
			peak.position = Vector3(cos(a) * 0.26, 0.28, sin(a) * 0.26)
			_hat_root.add_child(peak)
	elif hat_id == "hat_hardhat":
		var ym := StandardMaterial3D.new()
		ym.albedo_color = Color(1.0, 0.80, 0.10)
		ym.roughness = 0.28
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.38
		sm.height = 0.42
		sm.material = ym
		dome.mesh = sm
		dome.position = Vector3(0.0, 0.10, 0.0)
		_hat_root.add_child(dome)
		var brim := MeshInstance3D.new()
		var brm := CylinderMesh.new()
		brm.top_radius = 0.46
		brm.bottom_radius = 0.46
		brm.height = 0.06
		brm.material = ym
		brim.mesh = brm
		brim.position = Vector3(0.06, 0.02, 0.0)
		_hat_root.add_child(brim)
	elif hat_id == "hat_propeller":
		var cap_m := StandardMaterial3D.new()
		cap_m.albedo_color = Color(0.18, 0.78, 1.0)
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.36
		sm.material = cap_m
		dome.mesh = sm
		dome.position = Vector3(0.0, 0.08, 0.0)
		_hat_root.add_child(dome)
		_propeller_node = Node3D.new()
		_propeller_node.position = Vector3(0.0, 0.30, 0.0)
		var blade_m := StandardMaterial3D.new()
		blade_m.albedo_color = Color(1.0, 0.28, 0.32)
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, 0.04, 0.12)
		bm.material = blade_m
		blade.mesh = bm
		_propeller_node.add_child(blade)
		_hat_root.add_child(_propeller_node)
	elif hat_id == "hat_paperbag":
		var bag_m := StandardMaterial3D.new()
		bag_m.albedo_color = Color(0.76, 0.56, 0.34)
		bag_m.roughness = 0.92
		var bag := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.74, 0.66, 0.78)
		bm.material = bag_m
		bag.mesh = bm
		bag.position = Vector3(0.0, -0.26, 0.0)
		_hat_root.add_child(bag)
	elif hat_id == "hat_horns":
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.96, 0.16, 0.22)
		hm.emission_enabled = true
		hm.emission = Color(1.0, 0.18, 0.24)
		hm.emission_energy_multiplier = 1.2
		for hz in [-0.22, 0.22]:
			var horn := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.11
			cm.height = 0.38
			cm.radial_segments = 6
			cm.material = hm
			horn.mesh = cm
			horn.position = Vector3(0.04, 0.16, hz)
			horn.rotation_degrees = Vector3(hz * -75.0, 0.0, -14.0)
			_hat_root.add_child(horn)
	elif hat_id == "hat_halo":
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(1.0, 0.92, 0.30)
		hmat.emission_enabled = true
		hmat.emission = Color(1.0, 0.86, 0.20)
		hmat.emission_energy_multiplier = 2.2
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.28
		tm.outer_radius = 0.36
		tm.rings = 14
		tm.ring_segments = 6
		tm.material = hmat
		halo.mesh = tm
		halo.position = Vector3(0.0, 0.34, 0.0)
		_hat_root.add_child(halo)
	elif hat_id == "hat_bandaid":
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.96, 0.92, 0.84)
		bmat.roughness = 0.85
		for rot_z in [-35.0, 35.0]:
			var strip := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.36, 0.05, 0.14)
			bm.material = bmat
			strip.mesh = bm
			strip.position = Vector3(0.14, 0.02, 0.0)
			strip.rotation_degrees.y = rot_z
			_hat_root.add_child(strip)


func _apply_equipped_death_burst() -> void:
	if death_particles == null:
		return
	var bid := GameManager.equipped_burst
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	if bid == "burst_confetti":
		mat.albedo_color = Color(1.0, 0.42, 0.80)
		mat.emission = Color(1.0, 0.52, 0.85)
		mat.emission_energy_multiplier = 1.6
		var m := BoxMesh.new()
		m.size = Vector3(0.24, 0.06, 0.16)
		m.material = mat
		death_particles.mesh = m
		death_particles.amount = 34
	elif bid == "burst_pixel":
		mat.albedo_color = Color(0.18, 0.96, 1.0)
		mat.emission = Color(0.18, 0.96, 1.0)
		mat.emission_energy_multiplier = 2.0
		var m := BoxMesh.new()
		m.size = Vector3(0.18, 0.18, 0.18)
		m.material = mat
		death_particles.mesh = m
		death_particles.amount = 28
	elif bid == "burst_coins":
		mat.albedo_color = Color(1.0, 0.84, 0.18)
		mat.metallic = 0.85
		mat.roughness = 0.2
		mat.emission = Color(1.0, 0.78, 0.14)
		mat.emission_energy_multiplier = 1.2
		var m := CylinderMesh.new()
		m.top_radius = 0.16
		m.bottom_radius = 0.16
		m.height = 0.05
		m.radial_segments = 8
		m.material = mat
		death_particles.mesh = m
		death_particles.amount = 28
	else:
		mat.albedo_color = Color(1.0, 0.25, 0.20)
		mat.emission = Color(1.0, 0.30, 0.15)
		mat.emission_energy_multiplier = 1.6
		var m := BoxMesh.new()
		m.size = Vector3(0.22, 0.22, 0.22)
		m.material = mat
		death_particles.mesh = m
		death_particles.amount = 22


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	_anim_time += delta

	if is_dead:
		visual_pivot.rotate_z(15.0 * delta)
		visual_pivot.scale = visual_pivot.scale.lerp(Vector3(0.2, 0.2, 0.2), minf(1.0, 12.0 * delta))
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			respawn()
		return

	if is_level_complete:
		_update_procedural_animations(delta, 0.0, true)
		return

	if Input.is_action_just_pressed("restart"):
		die()
		return

	var grav_sign := -1.0 if gravity_inverted else 1.0
	up_direction = Vector3.DOWN if gravity_inverted else Vector3.UP

	var on_floor := is_on_floor()

	if on_floor:
		_coyote_timer = COYOTE_TIME
		_can_double_jump = true
		if not _was_on_floor:
			_squash_scale = Vector3(1.36, 0.66, 1.36)
			if _land_dust != null:
				_land_dust.restart()
				_land_dust.emitting = true
			GameManager.play_sfx("land", 0.1, 0.7)
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	_was_on_floor = on_floor

	# Jump buffering
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME
		has_moved_since_spawn = true
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	# Horizontal movement
	var input_x := Input.get_axis("move_left", "move_right")
	if invert_controls:
		input_x = -input_x
	if absf(input_x) > 0.05:
		has_moved_since_spawn = true
		_facing_dir = signf(input_x)

	var target_vx := input_x * MOVE_SPEED * speed_scale
	var g_accel := 22.0 if ice_friction_mode else GROUND_ACCEL
	var g_decel := 10.5 if ice_friction_mode else GROUND_DECEL
	var accel := (g_accel if absf(input_x) > 0.05 else g_decel) if on_floor else (AIR_ACCEL if absf(input_x) > 0.05 else AIR_DECEL)

	# Decay external knockback
	_external_knockback_x = move_toward(_external_knockback_x, 0.0, 28.0 * delta)
	var base_vx := move_toward(velocity.x - conveyor_velocity_x - _external_knockback_x, target_vx, accel * delta)
	velocity.x = base_vx + conveyor_velocity_x + _external_knockback_x

	# Apply gravity
	if not on_floor:
		velocity.y -= GRAVITY * gravity_scale * grav_sign * delta
		if not gravity_inverted:
			velocity.y = maxf(velocity.y, -MAX_FALL_SPEED)
		else:
			velocity.y = minf(velocity.y, MAX_FALL_SPEED)
	else:
		velocity.y = -0.5 * grav_sign

	# Execute jump (coyote / buffered / double jump)
	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY * jump_scale * grav_sign
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_squash_scale = Vector3(0.70, 1.38, 0.70)
			if _beacon_light != null:
				_beacon_light.light_energy = 2.4
			GameManager.play_sfx("jump", 0.08, 0.9)
			jumped.emit(global_position)
		elif _can_double_jump:
			velocity.y = DOUBLE_JUMP_VELOCITY * jump_scale * grav_sign
			_can_double_jump = false
			_jump_buffer_timer = 0.0
			_squash_scale = Vector3(0.72, 1.34, 0.72)
			_double_jump_spin = TAU
			if _beacon_light != null:
				_beacon_light.light_energy = 2.8
			GameManager.play_sfx("double_jump", 0.06, 0.95)
			jumped.emit(global_position)

	# Variable jump height on release
	if Input.is_action_just_released("jump"):
		if not gravity_inverted and velocity.y > 0.0:
			velocity.y *= JUMP_CUT_MULTIPLIER
		elif gravity_inverted and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULTIPLIER

	velocity.z = 0.0
	move_and_slide()
	global_position.z = 0.0

	_update_procedural_animations(delta, input_x, on_floor)
	_update_blob_shadow()
	conveyor_velocity_x = 0.0


func _update_blob_shadow() -> void:
	if _blob_shadow == null or _shadow_ray == null:
		return
	if is_dead:
		_blob_shadow.visible = false
		return
	var dir_y := 1.0 if gravity_inverted else -1.0
	_shadow_ray.target_position = Vector3(0.0, 9.5 * dir_y, 0.0)
	if _shadow_ray.is_colliding():
		var hit_pt := _shadow_ray.get_collision_point()
		var dist := absf(global_position.y - hit_pt.y)
		var factor := clampf(1.0 - dist / 8.5, 0.25, 1.0)
		_blob_shadow.visible = true
		_blob_shadow.global_position = Vector3(global_position.x, hit_pt.y + (0.04 if not gravity_inverted else -0.04), 0.0)
		_blob_shadow.scale = Vector3(factor, factor, 1.0)
		if _shadow_mat != null:
			_shadow_mat.set_shader_parameter("opacity", 0.56 * factor)
	else:
		_blob_shadow.visible = false


func restore_double_jump() -> void:
	_can_double_jump = true


func get_facing_dir() -> float:
	return _facing_dir


func _update_procedural_animations(delta: float, input_x: float, on_floor: bool) -> void:
	_squash_scale = _squash_scale.lerp(Vector3.ONE, minf(1.0, 14.0 * delta))

	var speed_ratio := clampf(absf(velocity.x) / MOVE_SPEED, 0.0, 1.0)
	var breath := 1.0 + sin(_anim_time * 3.0) * 0.03 * (1.0 - speed_ratio)
	visual_pivot.scale = _squash_scale * Vector3(1.0 / sqrt(breath), breath, 1.0 / sqrt(breath))

	var bob := absf(sin(_anim_time * 14.0)) * 0.08 * speed_ratio if on_floor else 0.0
	visual_pivot.position.y = _base_visual_y + bob

	var target_rot_y := 0.0 if _facing_dir >= 0.0 else PI
	visual_pivot.rotation.y = lerp_angle(visual_pivot.rotation.y, target_rot_y, minf(1.0, 18.0 * delta))

	if _double_jump_spin > 0.0:
		_double_jump_spin = maxf(0.0, _double_jump_spin - 18.0 * delta)
	var base_rot_z := PI if gravity_inverted else 0.0
	var run_tilt := -0.14 * speed_ratio if on_floor else clampf(velocity.y * 0.015, -0.22, 0.22)
	if absf(input_x) < 0.05 and on_floor:
		run_tilt = 0.0
	visual_pivot.rotation.z = lerp_angle(visual_pivot.rotation.z, base_rot_z + run_tilt - _double_jump_spin, minf(1.0, 16.0 * delta))

	# Articulated boot & hand run/jump cycle
	var stride := sin(_anim_time * 15.0) * 0.24 * speed_ratio if on_floor else 0.14
	if _left_boot != null and _right_boot != null:
		_left_boot.position.x = 0.04 + stride
		_right_boot.position.x = 0.04 - stride
		_left_boot.position.y = -0.64 + (maxf(0.0, cos(_anim_time * 15.0)) * 0.12 * speed_ratio if on_floor else -0.04)
		_right_boot.position.y = -0.64 + (maxf(0.0, -cos(_anim_time * 15.0)) * 0.12 * speed_ratio if on_floor else 0.06)

	if _left_hand != null and _right_hand != null:
		var hand_y := -0.22 + (0.20 if not on_floor else 0.0)
		_left_hand.position.x = 0.08 - stride * 0.85
		_right_hand.position.x = 0.08 + stride * 0.85
		_left_hand.position.y = lerpf(_left_hand.position.y, hand_y, minf(1.0, 14.0 * delta))
		_right_hand.position.y = lerpf(_right_hand.position.y, hand_y, minf(1.0, 14.0 * delta))

	# Spring antenna whip & periodic eye blink
	if _antenna_pivot != null:
		var whip := clampf(-velocity.x * 2.8, -32.0, 32.0) + sin(_anim_time * 4.2) * 6.0
		_antenna_pivot.rotation_degrees.z = lerpf(_antenna_pivot.rotation_degrees.z, whip, minf(1.0, 12.0 * delta))
		if _beacon_light != null:
			_beacon_light.light_energy = lerpf(_beacon_light.light_energy, 1.1, minf(1.0, 6.0 * delta))

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		visual_pivot.visible = (fmod(_invuln_timer * 20.0, 1.0) > 0.35) or _invuln_timer <= 0.0

	if _propeller_node != null:
		_propeller_node.rotate_y(14.0 * delta)

	if GameManager.equipped_trail == "trail_rainbow" and _trail_mat != null:
		var rc := Color.from_hsv(fmod(_anim_time * 0.45, 1.0), 0.85, 1.0)
		_trail_mat.albedo_color = rc
		_trail_mat.emission = rc

	var blinking := fmod(_anim_time, 3.8) > 3.68
	var eye_h := 0.18 if blinking else (1.28 if not on_floor else 1.0)
	for eye in _eye_meshes:
		eye.scale.y = eye_h


func set_gravity_inverted(inverted: bool) -> void:
	if gravity_inverted == inverted:
		return
	gravity_inverted = inverted
	up_direction = Vector3.DOWN if gravity_inverted else Vector3.UP
	gravity_changed.emit(gravity_inverted)


func launch_impulse(impulse: Vector3) -> void:
	if is_dead or is_level_complete:
		return
	_external_knockback_x = impulse.x
	velocity.x = impulse.x
	velocity.y = impulse.y
	_coyote_timer = 0.0
	_squash_scale = Vector3(0.7, 1.4, 0.7)


func set_checkpoint(pos: Vector3) -> void:
	spawn_position = Vector3(pos.x, pos.y, 0.0)


func die() -> void:
	if is_dead or is_level_complete:
		return
	if _invuln_timer > 0.0:
		return
	# Safety Helmet consumable absorbs 1 spike/trap hit (not bottomless pit falls)!
	if GameManager.helmet_active_this_run and global_position.y > -7.5:
		if GameManager.consume_safety_helmet():
			_invuln_timer = 1.15
			var grav_sign := -1.0 if gravity_inverted else 1.0
			velocity.y = 11.5 * grav_sign
			_squash_scale = Vector3(1.35, 0.65, 1.35)
			GameManager.play_sfx("checkpoint", 0.12, 1.15)
			GameManager.request_camera_shake(0.32, 0.18)
			GameManager.trap_mutated.emit("safety_helmet", "SAFETY HELMET ABSORBED THAT HIT!")
			return
	is_dead = true
	velocity = Vector3.ZERO
	conveyor_velocity_x = 0.0
	_external_knockback_x = 0.0
	collision_shape.set_deferred("disabled", true)

	for eye in _eye_meshes:
		eye.material_override = _eye_mat_dead

	death_particles.restart()
	death_particles.emitting = true
	if _beacon_light != null:
		_beacon_light.light_color = Color(1.0, 0.22, 0.25)
		_beacon_light.light_energy = 3.0

	GameManager.play_sfx("death", 0.08, 1.0)
	GameManager.request_camera_shake(0.45, 0.22)
	GameManager.register_death()
	died.emit()
	_respawn_timer = RESPAWN_DELAY


func respawn() -> void:
	if not is_inside_tree():
		return
	is_dead = false
	has_moved_since_spawn = false
	velocity = Vector3.ZERO
	conveyor_velocity_x = 0.0
	_external_knockback_x = 0.0
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_can_double_jump = true
	_was_on_floor = false
	_double_jump_spin = 0.0
	_invuln_timer = 0.0
	set_gravity_inverted(false)

	global_position = Vector3(spawn_position.x, spawn_position.y, 0.0)
	collision_shape.set_deferred("disabled", false)
	visual_pivot.visible = true
	_squash_scale = Vector3(1.25, 0.75, 1.25)
	visual_pivot.scale = _squash_scale
	visual_pivot.position.y = _base_visual_y
	visual_pivot.rotation.z = 0.0

	for eye in _eye_meshes:
		eye.material_override = _eye_mat_alive
	if _beacon_light != null:
		var skin := GameManager.get_equipped_skin_data()
		_beacon_light.light_color = skin["eye"]
		_beacon_light.light_energy = 1.1

	respawn_particles.restart()
	respawn_particles.emitting = true
	respawned.emit()
