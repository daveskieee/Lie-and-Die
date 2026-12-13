class_name Player
extends CharacterBody3D

const MeshKit := preload("res://visuals/mesh_kit.gd")
const ParticleFxKit := preload("res://visuals/particle_fx_kit.gd")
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
var is_preview_dummy: bool = false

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
var _gpu_trail: GPUParticles3D
var _gpu_death_burst: GPUParticles3D
var _hat_root: Node3D
var _back_root: Node3D
var _propeller_node: Node3D
var _clockwork_key_node: Node3D
var _wing_left_node: Node3D
var _wing_right_node: Node3D
var _invuln_timer: float = 0.0
var _shock_timer: float = 0.0
var _shock_badge: Label3D
var _land_dust: CPUParticles3D
var _blob_shadow: MeshInstance3D
var _shadow_ray: RayCast3D
var _shadow_mat: ShaderMaterial

@onready var visual_pivot: Node3D = $VisualPivot
@onready var death_particles: CPUParticles3D = $DeathParticles
@onready var respawn_particles: CPUParticles3D = $RespawnParticles
@onready var collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	if not is_preview_dummy:
		add_to_group("player")
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	spawn_position = Vector3(global_position.x, global_position.y, 0.0)
	if not is_preview_dummy:
		global_position.z = 0.0
	_base_visual_y = visual_pivot.position.y
	_build_trix_model()
	if death_particles != null:
		death_particles.emitting = false
	if is_preview_dummy:
		set_physics_process(false)
		if _blob_shadow != null:
			_blob_shadow.visible = false
	else:
		GameManager.cosmetics_changed.connect(_apply_equipped_cosmetics)
		GameManager.graphics_changed.connect(_apply_equipped_cosmetics)
		GameManager.trap_mutated.connect(_on_trap_mutated_react)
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

	# Back Gear Attachment Socket (Scarves, Capes, Swords, Jetpack, Wings, Wind-Up Key)
	_back_root = Node3D.new()
	_back_root.name = "BackRoot"
	_back_root.position = Vector3(-0.38, -0.16, 0.0)
	rig.add_child(_back_root)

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

	# Expressive floating '!' reaction badge when a nearby trap mutates
	_shock_badge = Label3D.new()
	_shock_badge.name = "ShockBadge"
	_shock_badge.text = "!"
	_shock_badge.font_size = 64
	_shock_badge.outline_size = 12
	_shock_badge.modulate = Color(1.0, 0.86, 0.16)
	_shock_badge.outline_modulate = Color(0.14, 0.05, 0.08)
	_shock_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_shock_badge.no_depth_test = true
	_shock_badge.position = Vector3(0.0, 1.85, 0.0)
	_shock_badge.visible = false
	add_child(_shock_badge)

	# Equipped aura/trail GPUParticles3D (world-space so trails flow behind Trix)
	_gpu_trail = GPUParticles3D.new()
	_gpu_trail.name = "GpuTrailParticles"
	_gpu_trail.position = Vector3(0.0, 0.55, 0.0)
	_gpu_trail.local_coords = false
	_gpu_trail.visibility_aabb = AABB(Vector3(-18.0, -18.0, -18.0), Vector3(36.0, 36.0, 36.0))
	_gpu_trail.emitting = false
	add_child(_gpu_trail)

	# Equipped death burst GPUParticles3D (world-space so burst lingers at death point during fast respawn)
	_gpu_death_burst = GPUParticles3D.new()
	_gpu_death_burst.name = "GpuDeathBurst"
	_gpu_death_burst.position = Vector3(0.0, 0.75, 0.0)
	_gpu_death_burst.local_coords = false
	_gpu_death_burst.emitting = false
	add_child(_gpu_death_burst)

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
	apply_preview_cosmetics(
		GameManager.equipped_skin,
		GameManager.equipped_hat,
		GameManager.equipped_back,
		GameManager.equipped_trail
	)


func apply_preview_cosmetics(skin_id: String, hat_id: String, back_id: String, trail_id: String) -> void:
	var skin: Dictionary = GameManager.SHOP_SKINS[0]
	for s in GameManager.SHOP_SKINS:
		if str(s["id"]) == skin_id:
			skin = s
			break
	if _body_mat != null:
		_body_mat.albedo_color = skin["body"]
		_body_mat.metallic = 0.78 if (skin_id == "trix_gold" or skin_id == "trix_obsidian" or skin_id == "trix_diamond") else 0.08
		_body_mat.roughness = 0.14 if (skin_id == "trix_obsidian" or skin_id == "trix_diamond") else 0.28
	if _accent_mat != null:
		_accent_mat.albedo_color = skin["accent"]
	if _dark_mat != null:
		_dark_mat.albedo_color = skin["dark"]
	if _eye_mat_alive != null:
		_eye_mat_alive.albedo_color = skin["eye"]
		_eye_mat_alive.emission = skin["eye"]
	var trail_data: Dictionary = GameManager.SHOP_TRAILS[0]
	for tr in GameManager.SHOP_TRAILS:
		if str(tr["id"]) == trail_id:
			trail_data = tr
			break
	var lantern_col: Color = trail_data["color"] if trail_id != "trail_none" else skin["accent"]
	if _orb_mat != null:
		_orb_mat.albedo_color = lantern_col
		_orb_mat.emission = lantern_col
	if _beacon_light != null and not is_dead:
		_beacon_light.light_color = lantern_col if trail_id != "trail_none" else skin["eye"]

	if _gpu_trail != null:
		ParticleFxKit.configure_trail(_gpu_trail, trail_id, GameManager.effects_quality)

	_rebuild_equipped_hat(hat_id)
	_rebuild_equipped_back(back_id)
	if _gpu_death_burst != null:
		ParticleFxKit.configure_death_burst(_gpu_death_burst, GameManager.equipped_burst, GameManager.effects_quality)


func _rebuild_equipped_hat(override_hat_id: String = "") -> void:
	if _hat_root == null:
		return
	for c in _hat_root.get_children():
		c.queue_free()
	_propeller_node = null

	var hat_id := override_hat_id if not override_hat_id.is_empty() else GameManager.equipped_hat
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
	elif hat_id == "hat_chef":
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.98, 0.98, 1.0)
		wm.roughness = 0.72
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.30
		bm.bottom_radius = 0.28
		bm.height = 0.22
		bm.radial_segments = 12
		bm.material = wm
		band.mesh = bm
		band.position = Vector3(0.0, 0.11, 0.0)
		_hat_root.add_child(band)
		for p in [Vector3(0.0, 0.32, 0.0), Vector3(0.16, 0.29, 0.0), Vector3(-0.16, 0.29, 0.0), Vector3(0.0, 0.29, 0.16), Vector3(0.0, 0.29, -0.16)]:
			var puff := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.20
			sm.height = 0.36
			sm.radial_segments = 10
			sm.rings = 5
			sm.material = wm
			puff.mesh = sm
			puff.position = p
			_hat_root.add_child(puff)
	elif hat_id == "hat_tophat":
		var blk := StandardMaterial3D.new()
		blk.albedo_color = Color(0.11, 0.11, 0.15)
		blk.roughness = 0.45
		var gld := StandardMaterial3D.new()
		gld.albedo_color = Color(1.0, 0.80, 0.20)
		gld.metallic = 0.7
		var brim := MeshInstance3D.new()
		var brm := CylinderMesh.new()
		brm.top_radius = 0.44
		brm.bottom_radius = 0.44
		brm.height = 0.05
		brm.radial_segments = 14
		brm.material = blk
		brim.mesh = brm
		brim.position = Vector3(0.0, 0.03, 0.0)
		_hat_root.add_child(brim)
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.30
		cm.bottom_radius = 0.26
		cm.height = 0.48
		cm.radial_segments = 14
		cm.material = blk
		cyl.mesh = cm
		cyl.position = Vector3(0.0, 0.27, 0.0)
		_hat_root.add_child(cyl)
		var rib := MeshInstance3D.new()
		var rbm := CylinderMesh.new()
		rbm.top_radius = 0.285
		rbm.bottom_radius = 0.275
		rbm.height = 0.09
		rbm.radial_segments = 14
		rbm.material = gld
		rib.mesh = rbm
		rib.position = Vector3(0.0, 0.11, 0.0)
		_hat_root.add_child(rib)
	elif hat_id == "hat_viking":
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.62, 0.68, 0.76)
		iron.metallic = 0.78
		iron.roughness = 0.28
		var bone := StandardMaterial3D.new()
		bone.albedo_color = Color(0.96, 0.92, 0.80)
		bone.roughness = 0.55
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 0.37
		dm.height = 0.44
		dm.is_hemisphere = true
		dm.material = iron
		dome.mesh = dm
		dome.position = Vector3(0.0, 0.02, 0.0)
		_hat_root.add_child(dome)
		for hz in [-0.34, 0.34]:
			var horn := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.015
			hm.bottom_radius = 0.09
			hm.height = 0.38
			hm.radial_segments = 8
			hm.material = bone
			horn.mesh = hm
			horn.position = Vector3(0.02, 0.22, hz * 1.15)
			horn.rotation_degrees.x = 42.0 if hz > 0.0 else -42.0
			_hat_root.add_child(horn)
	elif hat_id == "hat_wizard":
		var wiz := StandardMaterial3D.new()
		wiz.albedo_color = Color(0.24, 0.16, 0.68)
		wiz.roughness = 0.62
		var star := StandardMaterial3D.new()
		star.albedo_color = Color(1.0, 0.86, 0.22)
		star.emission_enabled = true
		star.emission = Color(1.0, 0.82, 0.18)
		star.emission_energy_multiplier = 1.1
		var brim := MeshInstance3D.new()
		var brm := CylinderMesh.new()
		brm.top_radius = 0.48
		brm.bottom_radius = 0.50
		brm.height = 0.05
		brm.radial_segments = 14
		brm.material = wiz
		brim.mesh = brm
		brim.position = Vector3(0.0, 0.03, 0.0)
		_hat_root.add_child(brim)
		var cone := MeshInstance3D.new()
		var cnm := CylinderMesh.new()
		cnm.top_radius = 0.02
		cnm.bottom_radius = 0.30
		cnm.height = 0.68
		cnm.radial_segments = 12
		cnm.material = wiz
		cone.mesh = cnm
		cone.position = Vector3(-0.04, 0.36, 0.0)
		cone.rotation_degrees.z = 12.0
		_hat_root.add_child(cone)
		var band := MeshInstance3D.new()
		var bndm := CylinderMesh.new()
		bndm.top_radius = 0.29
		bndm.bottom_radius = 0.31
		bndm.height = 0.09
		bndm.radial_segments = 12
		bndm.material = star
		band.mesh = bndm
		band.position = Vector3(-0.01, 0.09, 0.0)
		_hat_root.add_child(band)
	elif hat_id == "hat_tv":
		var shell := StandardMaterial3D.new()
		shell.albedo_color = Color(0.26, 0.28, 0.34)
		shell.roughness = 0.35
		var scr := StandardMaterial3D.new()
		scr.albedo_color = Color(0.22, 0.96, 0.78)
		scr.emission_enabled = true
		scr.emission = Color(0.22, 0.96, 0.78)
		scr.emission_energy_multiplier = 1.6
		var box := MeshInstance3D.new()
		var bxm := BoxMesh.new()
		bxm.size = Vector3(0.46, 0.38, 0.52)
		bxm.material = shell
		box.mesh = bxm
		box.position = Vector3(0.0, 0.19, 0.0)
		_hat_root.add_child(box)
		var screen := MeshInstance3D.new()
		var scm := BoxMesh.new()
		scm.size = Vector3(0.04, 0.26, 0.38)
		scm.material = scr
		screen.mesh = scm
		screen.position = Vector3(0.23, 0.19, 0.0)
		_hat_root.add_child(screen)
		for ez in [-0.12, 0.12]:
			var rod := MeshInstance3D.new()
			var rdm := CylinderMesh.new()
			rdm.top_radius = 0.015
			rdm.bottom_radius = 0.02
			rdm.height = 0.32
			rdm.material = shell
			rod.mesh = rdm
			rod.position = Vector3(0.0, 0.48, ez * 1.4)
			rod.rotation_degrees.x = 28.0 if ez > 0.0 else -28.0
			_hat_root.add_child(rod)


func _rebuild_equipped_back(override_back_id: String = "") -> void:
	if _back_root == null:
		return
	for c in _back_root.get_children():
		c.queue_free()
	_clockwork_key_node = null
	_wing_left_node = null
	_wing_right_node = null

	var back_id := override_back_id if not override_back_id.is_empty() else GameManager.equipped_back
	if back_id == "back_none":
		return

	if back_id == "back_scarf":
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.94, 0.24, 0.28)
		smat.roughness = 0.85
		var trim := StandardMaterial3D.new()
		trim.albedo_color = Color(1.0, 0.84, 0.24)
		var collar := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.56, 0.12, 0.56)
		cm.material = smat
		collar.mesh = cm
		collar.position = Vector3(0.36, 0.26, 0.0)
		_back_root.add_child(collar)
		var tail := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.56, 0.10, 0.26)
		tm.material = smat
		tail.mesh = tm
		tail.position = Vector3(-0.18, 0.14, 0.0)
		tail.rotation_degrees.z = 22.0
		_back_root.add_child(tail)
		var tip := MeshInstance3D.new()
		var tpm := BoxMesh.new()
		tpm.size = Vector3(0.14, 0.11, 0.27)
		tpm.material = trim
		tip.mesh = tpm
		tip.position = Vector3(-0.42, 0.04, 0.0)
		tip.rotation_degrees.z = 22.0
		_back_root.add_child(tip)
	elif back_id == "back_cape":
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.84, 0.12, 0.22)
		cmat.roughness = 0.75
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(1.0, 0.82, 0.20)
		gmat.metallic = 0.7
		var sheet := MeshInstance3D.new()
		var shm := BoxMesh.new()
		shm.size = Vector3(0.08, 0.78, 0.64)
		shm.material = cmat
		sheet.mesh = shm
		sheet.position = Vector3(-0.18, -0.06, 0.0)
		sheet.rotation_degrees.z = -18.0
		_back_root.add_child(sheet)
		var hem := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.09, 0.09, 0.65)
		hm.material = gmat
		hem.mesh = hm
		hem.position = Vector3(-0.30, -0.40, 0.0)
		hem.rotation_degrees.z = -18.0
		_back_root.add_child(hem)
	elif back_id == "back_sword":
		var card := StandardMaterial3D.new()
		card.albedo_color = Color(0.80, 0.64, 0.42)
		card.roughness = 0.82
		var grip := StandardMaterial3D.new()
		grip.albedo_color = Color(0.28, 0.20, 0.14)
		var pivot := Node3D.new()
		pivot.rotation_degrees.x = 38.0
		pivot.position = Vector3(-0.08, 0.08, 0.0)
		_back_root.add_child(pivot)
		var blade := MeshInstance3D.new()
		var blm := BoxMesh.new()
		blm.size = Vector3(0.07, 1.05, 0.22)
		blm.material = card
		blade.mesh = blm
		blade.position = Vector3(0.0, 0.10, 0.0)
		pivot.add_child(blade)
		var guard := MeshInstance3D.new()
		var gdm := BoxMesh.new()
		gdm.size = Vector3(0.11, 0.10, 0.46)
		gdm.material = grip
		guard.mesh = gdm
		guard.position = Vector3(0.0, 0.56, 0.0)
		pivot.add_child(guard)
		var hilt := MeshInstance3D.new()
		var hlm := CylinderMesh.new()
		hlm.top_radius = 0.045
		hlm.bottom_radius = 0.045
		hlm.height = 0.24
		hlm.material = grip
		hilt.mesh = hlm
		hilt.position = Vector3(0.0, 0.72, 0.0)
		pivot.add_child(hilt)
	elif back_id == "back_clockwork":
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color(1.0, 0.78, 0.20)
		brass.metallic = 0.85
		brass.roughness = 0.22
		_clockwork_key_node = Node3D.new()
		_clockwork_key_node.position = Vector3(-0.18, 0.02, 0.0)
		_back_root.add_child(_clockwork_key_node)
		var shaft := MeshInstance3D.new()
		var sfm := CylinderMesh.new()
		sfm.top_radius = 0.055
		sfm.bottom_radius = 0.055
		sfm.height = 0.34
		sfm.material = brass
		shaft.mesh = sfm
		shaft.rotation_degrees.z = 90.0
		_clockwork_key_node.add_child(shaft)
		for ly in [-0.18, 0.18]:
			var loop := MeshInstance3D.new()
			var lm := TorusMesh.new()
			lm.inner_radius = 0.11
			lm.outer_radius = 0.18
			lm.rings = 12
			lm.ring_segments = 6
			lm.material = brass
			loop.mesh = lm
			loop.position = Vector3(-0.18, ly, 0.0)
			loop.rotation_degrees.x = 90.0
			_clockwork_key_node.add_child(loop)
	elif back_id == "back_jetpack":
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color(0.86, 0.62, 0.22)
		brass.metallic = 0.75
		brass.roughness = 0.28
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.22, 0.94, 1.0)
		glow.emission_enabled = true
		glow.emission = Color(0.22, 0.94, 1.0)
		glow.emission_energy_multiplier = 2.4
		for jz in [-0.18, 0.18]:
			var tank := MeshInstance3D.new()
			var tkm := CylinderMesh.new()
			tkm.top_radius = 0.13
			tkm.bottom_radius = 0.14
			tkm.height = 0.56
			tkm.radial_segments = 10
			tkm.material = brass
			tank.mesh = tkm
			tank.position = Vector3(-0.10, 0.04, jz)
			_back_root.add_child(tank)
			var noz := MeshInstance3D.new()
			var nzm := CylinderMesh.new()
			nzm.top_radius = 0.09
			nzm.bottom_radius = 0.12
			nzm.height = 0.14
			nzm.radial_segments = 10
			nzm.material = glow
			noz.mesh = nzm
			noz.position = Vector3(-0.10, -0.30, jz)
			_back_root.add_child(noz)
	elif back_id == "back_wings":
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(1.0, 0.96, 0.78)
		wmat.emission_enabled = true
		wmat.emission = Color(1.0, 0.88, 0.42)
		wmat.emission_energy_multiplier = 1.4
		for side in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(-0.08, 0.10, side * 0.16)
			_back_root.add_child(pivot)
			for fi in range(3):
				var feather := MeshInstance3D.new()
				var fm := BoxMesh.new()
				fm.size = Vector3(0.06, 0.52 - float(fi) * 0.10, 0.14)
				fm.material = wmat
				feather.mesh = fm
				feather.position = Vector3(-0.16 - float(fi) * 0.10, 0.16 - float(fi) * 0.12, side * (0.20 + float(fi) * 0.12))
				feather.rotation_degrees = Vector3(side * (24.0 + float(fi) * 10.0), 0.0, -24.0 - float(fi) * 12.0)
				pivot.add_child(feather)
			if side < 0.0:
				_wing_left_node = pivot
			else:
				_wing_right_node = pivot


func _physics_process(delta: float) -> void:
	if is_preview_dummy:
		return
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
			GameManager.vibrate(14)
			jumped.emit(global_position)
		elif _can_double_jump:
			velocity.y = DOUBLE_JUMP_VELOCITY * jump_scale * grav_sign
			_can_double_jump = false
			_jump_buffer_timer = 0.0
			_squash_scale = Vector3(0.72, 1.34, 0.72)
			_double_jump_spin = TAU
			if _land_dust != null:
				_land_dust.restart()
				_land_dust.emitting = true
			if _beacon_light != null:
				_beacon_light.light_energy = 2.8
			GameManager.play_sfx("double_jump", 0.06, 0.95)
			GameManager.vibrate(20)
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
	if _clockwork_key_node != null:
		_clockwork_key_node.rotate_x(3.6 * delta)
	if _wing_left_node != null and _wing_right_node != null:
		var flap := sin(_anim_time * (8.5 if not on_floor else 3.2)) * (16.0 if not on_floor else 6.0)
		_wing_left_node.rotation_degrees.y = flap
		_wing_right_node.rotation_degrees.y = -flap

	if _shock_timer > 0.0:
		_shock_timer = maxf(0.0, _shock_timer - delta)
		if _shock_badge != null:
			_shock_badge.visible = _shock_timer > 0.0
			_shock_badge.position.y = 1.85 + sin(_anim_time * 24.0) * 0.08

	var blinking := fmod(_anim_time, 3.8) > 3.68
	var eye_h := 1.48 if _shock_timer > 0.0 else (0.18 if blinking else (1.28 if not on_floor else 1.0))
	for eye in _eye_meshes:
		eye.scale.y = eye_h


func _on_trap_mutated_react(trap_type: String, _quip: String) -> void:
	if is_dead or is_level_complete or trap_type == "secret_stash":
		return
	_shock_timer = 0.62
	if _shock_badge != null:
		_shock_badge.visible = true
	if _beacon_light != null:
		_beacon_light.light_energy = 2.6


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


func die(cause: String = "") -> void:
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

	var burst_host: Node = get_parent() if get_parent() != null else self
	ParticleFxKit.spawn_death_burst(burst_host, global_position + Vector3(0.0, 0.75, 0.0), GameManager.equipped_burst, GameManager.effects_quality)
	if _gpu_trail != null:
		_gpu_trail.emitting = false
	_shock_timer = 0.0
	if _shock_badge != null:
		_shock_badge.visible = false
	if _beacon_light != null:
		_beacon_light.light_color = Color(1.0, 0.22, 0.25)
		_beacon_light.light_energy = 3.0

	GameManager.play_sfx("death", 0.08, 1.0)
	GameManager.vibrate(48)
	GameManager.request_camera_shake(0.45, 0.22)
	GameManager.register_death(cause)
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
	_shock_timer = 0.0
	if _shock_badge != null:
		_shock_badge.visible = false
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
		var trail_data := GameManager.get_equipped_trail_data()
		_beacon_light.light_color = trail_data["color"] if GameManager.equipped_trail != "trail_none" else skin["eye"]
		_beacon_light.light_energy = 1.1

	if _gpu_trail != null and GameManager.equipped_trail != "trail_none":
		_gpu_trail.emitting = true
	respawn_particles.restart()
	respawn_particles.emitting = true
	respawned.emit()
