class_name LevelBase
extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")
const ArchitectNoteScene := preload("res://traps/architect_note.tscn")
const RealCoinScene := preload("res://traps/real_coin.tscn")
const RealPrizeBlockScene := preload("res://traps/real_prize_block.tscn")

@export var level_number: int = 1
@export var fall_limit_y: float = -10.0
@export var ceiling_limit_y: float = 24.0

var player: Player
var camera: GameCamera
var hud: GameHUD

var _anim_time: float = 0.0
var _bg_gears: Array[Dictionary] = []
var _hanging_props: Array[Dictionary] = []
var _sway_cutouts: Array[Dictionary] = []

const NOTE_POSITIONS: Dictionary = {
	1: Vector3(14.5, 0.5, 0.0),
	2: Vector3(8.5, 0.0, 0.0),
	3: Vector3(5.5, 0.0, 0.0),
	4: Vector3(8.5, 0.0, 0.0),
	5: Vector3(7.5, 0.0, 0.0),
	6: Vector3(6.5, 0.0, 0.0),
	7: Vector3(14.5, 0.5, 0.0),
	8: Vector3(5.0, 0.0, 0.0),
	9: Vector3(6.5, 0.0, 0.0),
	10: Vector3(80.5, 1.8, 0.0),
}

const CRAFT_PALETTES: Dictionary = {
	# 1-1 Grassland: soft felt grass, kraft cardboard earth, sunlit sky backdrop
	1: {
		"plat_kind": "cardboard", "plat_color": Color(0.62, 0.44, 0.27),
		"top_kind": "felt", "top_color": Color(0.28, 0.72, 0.30), "top_emissive": 0.0,
		"trim_color": Color(0.20, 0.14, 0.10), "rivet_color": Color(0.86, 0.68, 0.28),
		"bg1_kind": "cardboard", "bg1_color": Color(0.56, 0.40, 0.26),
		"bg2_kind": "felt", "bg2_color": Color(0.22, 0.58, 0.28), "bg2_emissive": 0.0,
		"fg_color": Color(0.14, 0.26, 0.14),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.46, 0.68, 0.86),
		"fog_color": Color(0.68, 0.84, 0.96), "rim_color": Color(0.55, 0.82, 1.0),
	},
	# 1-2 Sunset Hills: warm terracotta fabric, golden felt, amber kraft cardboard
	2: {
		"plat_kind": "fabric", "plat_color": Color(0.64, 0.36, 0.24),
		"top_kind": "felt", "top_color": Color(0.95, 0.60, 0.22), "top_emissive": 0.0,
		"trim_color": Color(0.26, 0.13, 0.10), "rivet_color": Color(0.94, 0.74, 0.32),
		"bg1_kind": "cardboard", "bg1_color": Color(0.58, 0.34, 0.28),
		"bg2_kind": "felt", "bg2_color": Color(0.86, 0.44, 0.24), "bg2_emissive": 0.0,
		"fg_color": Color(0.22, 0.11, 0.14),
		"backdrop_kind": "cardboard", "backdrop_color": Color(0.74, 0.42, 0.34),
		"fog_color": Color(0.92, 0.56, 0.34), "rim_color": Color(0.62, 0.54, 0.92),
	},
	# 2-1 Steel Factory: riveted steel plates, hazard-yellow metal trim, cardboard crates
	3: {
		"plat_kind": "metal", "plat_color": Color(0.36, 0.40, 0.46),
		"top_kind": "metal", "top_color": Color(0.92, 0.72, 0.16), "top_emissive": 0.0,
		"trim_color": Color(0.16, 0.18, 0.22), "rivet_color": Color(0.84, 0.66, 0.28),
		"bg1_kind": "cardboard", "bg1_color": Color(0.46, 0.38, 0.28),
		"bg2_kind": "metal", "bg2_color": Color(0.42, 0.46, 0.52), "bg2_emissive": 0.0,
		"fg_color": Color(0.12, 0.14, 0.18),
		"backdrop_kind": "cardboard", "backdrop_color": Color(0.22, 0.26, 0.32),
		"fog_color": Color(0.26, 0.32, 0.40), "rim_color": Color(1.0, 0.72, 0.42),
	},
	# 2-2 Neon Foundry: dark riveted metal, glowing cyan felt/neon trim, magenta props
	4: {
		"plat_kind": "metal", "plat_color": Color(0.16, 0.16, 0.24),
		"top_kind": "felt", "top_color": Color(0.12, 0.90, 0.98), "top_emissive": 0.45,
		"trim_color": Color(0.08, 0.08, 0.14), "rivet_color": Color(0.22, 0.92, 1.0),
		"bg1_kind": "cardboard", "bg1_color": Color(0.18, 0.14, 0.28),
		"bg2_kind": "crystal", "bg2_color": Color(0.95, 0.18, 0.62), "bg2_emissive": 0.55,
		"fg_color": Color(0.08, 0.06, 0.14),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.10, 0.08, 0.20),
		"fog_color": Color(0.14, 0.08, 0.26), "rim_color": Color(0.95, 0.30, 0.78),
	},
	# 3-1 Crystal Cave: stitched velvet/felt stone & glowing craft crystals
	5: {
		"plat_kind": "fabric", "plat_color": Color(0.26, 0.20, 0.42),
		"top_kind": "crystal", "top_color": Color(0.44, 0.84, 1.0), "top_emissive": 0.45,
		"trim_color": Color(0.14, 0.10, 0.26), "rivet_color": Color(0.66, 0.88, 1.0),
		"bg1_kind": "felt", "bg1_color": Color(0.22, 0.14, 0.38),
		"bg2_kind": "crystal", "bg2_color": Color(0.70, 0.36, 1.0), "bg2_emissive": 0.60,
		"fg_color": Color(0.10, 0.06, 0.22),
		"backdrop_kind": "felt", "backdrop_color": Color(0.14, 0.08, 0.28),
		"fog_color": Color(0.20, 0.12, 0.38), "rim_color": Color(0.38, 0.92, 1.0),
	},
	# 3-2 Echo Chamber: deep stitched midnight velvet & glowing violet craft trim
	6: {
		"plat_kind": "fabric", "plat_color": Color(0.14, 0.12, 0.22),
		"top_kind": "felt", "top_color": Color(0.66, 0.26, 0.96), "top_emissive": 0.40,
		"trim_color": Color(0.06, 0.05, 0.10), "rivet_color": Color(0.78, 0.48, 1.0),
		"bg1_kind": "cardboard", "bg1_color": Color(0.12, 0.10, 0.20),
		"bg2_kind": "crystal", "bg2_color": Color(0.48, 0.18, 0.76), "bg2_emissive": 0.45,
		"fg_color": Color(0.05, 0.04, 0.10),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.07, 0.05, 0.14),
		"fog_color": Color(0.09, 0.05, 0.18), "rim_color": Color(0.64, 0.38, 1.0),
	},
	# 4-1 Ruined Temple: weathered kraft cardboard sandstone & lush moss felt
	7: {
		"plat_kind": "cardboard", "plat_color": Color(0.68, 0.60, 0.44),
		"top_kind": "felt", "top_color": Color(0.34, 0.60, 0.30), "top_emissive": 0.0,
		"trim_color": Color(0.28, 0.24, 0.16), "rivet_color": Color(0.86, 0.72, 0.36),
		"bg1_kind": "cardboard", "bg1_color": Color(0.56, 0.50, 0.36),
		"bg2_kind": "felt", "bg2_color": Color(0.36, 0.48, 0.28), "bg2_emissive": 0.0,
		"fg_color": Color(0.22, 0.20, 0.14),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.56, 0.56, 0.44),
		"fog_color": Color(0.68, 0.64, 0.48), "rim_color": Color(0.52, 0.82, 0.72),
	},
	# 4-2 Lava Core: charred corrugated cardboard, basalt metal & glowing ember felt
	8: {
		"plat_kind": "cardboard", "plat_color": Color(0.22, 0.16, 0.16),
		"top_kind": "felt", "top_color": Color(0.98, 0.36, 0.10), "top_emissive": 0.55,
		"trim_color": Color(0.10, 0.06, 0.06), "rivet_color": Color(1.0, 0.56, 0.18),
		"bg1_kind": "cardboard", "bg1_color": Color(0.20, 0.12, 0.12),
		"bg2_kind": "crystal", "bg2_color": Color(0.92, 0.28, 0.08), "bg2_emissive": 0.55,
		"fg_color": Color(0.10, 0.05, 0.05),
		"backdrop_kind": "cardboard", "backdrop_color": Color(0.24, 0.08, 0.06),
		"fog_color": Color(0.42, 0.12, 0.05), "rim_color": Color(1.0, 0.48, 0.16),
	},
	# 5-1 Royal Fortress: heavy craft stone-cardboard & crimson stitched felt banners
	9: {
		"plat_kind": "cardboard", "plat_color": Color(0.34, 0.30, 0.40),
		"top_kind": "fabric", "top_color": Color(0.84, 0.22, 0.28), "top_emissive": 0.0,
		"trim_color": Color(0.16, 0.14, 0.20), "rivet_color": Color(0.92, 0.74, 0.26),
		"bg1_kind": "cardboard", "bg1_color": Color(0.26, 0.22, 0.32),
		"bg2_kind": "metal", "bg2_color": Color(0.84, 0.66, 0.24), "bg2_emissive": 0.0,
		"fg_color": Color(0.12, 0.10, 0.16),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.22, 0.16, 0.28),
		"fog_color": Color(0.32, 0.20, 0.36), "rim_color": Color(0.76, 0.62, 1.0),
	},
	# 5-2 Throne Room: plush royal velvet fabric & brushed brass trim
	10: {
		"plat_kind": "fabric", "plat_color": Color(0.24, 0.12, 0.20),
		"top_kind": "metal", "top_color": Color(0.96, 0.78, 0.22), "top_emissive": 0.25,
		"trim_color": Color(0.14, 0.06, 0.10), "rivet_color": Color(1.0, 0.84, 0.30),
		"bg1_kind": "fabric", "bg1_color": Color(0.28, 0.12, 0.18),
		"bg2_kind": "metal", "bg2_color": Color(0.96, 0.76, 0.22), "bg2_emissive": 0.20,
		"fg_color": Color(0.12, 0.05, 0.09),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.22, 0.07, 0.12),
		"fog_color": Color(0.34, 0.09, 0.15), "rim_color": Color(1.0, 0.82, 0.44),
	},
}


func _ready() -> void:
	GameManager.current_level = level_number

	player = get_node_or_null("Player") as Player
	camera = get_node_or_null("GameCamera") as GameCamera
	hud = get_node_or_null("HUD") as GameHUD

	if player != null:
		player.respawned.connect(_on_player_respawned)
		if camera != null:
			camera.set_target(player)
			player.gravity_changed.connect(camera.set_gravity_tilt)

	if hud != null:
		hud.setup_level(level_number)

	_apply_diorama_presentation()
	GameManager.graphics_changed.connect(_apply_live_graphics)
	_apply_live_graphics()


func _apply_live_graphics() -> void:
	var is_mobile := OS.has_feature("mobile")
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		env.ssao_enabled = (GameManager.effects_quality >= 2 and not is_mobile)
		env.glow_enabled = (GameManager.effects_quality >= 1)
		env.glow_intensity = 0.42 if GameManager.effects_quality >= 2 else 0.28
		env.glow_bloom = 0.12 if (GameManager.effects_quality >= 2 and not is_mobile) else 0.0

	var key_light := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if key_light != null:
		key_light.shadow_enabled = (GameManager.shadow_quality >= 1)
		if GameManager.shadow_quality >= 2:
			key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			key_light.shadow_blur = 1.8
		elif GameManager.shadow_quality == 1:
			key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			key_light.shadow_blur = 1.0
			key_light.directional_shadow_max_distance = 45.0

	var dust := get_node_or_null("LivingWorkshop/AtmosphericDust") as CPUParticles3D
	if dust != null:
		dust.visible = (GameManager.effects_quality >= 1)
		dust.emitting = (GameManager.effects_quality >= 1)
		if GameManager.effects_quality >= 2 and not is_mobile:
			dust.amount = 65
		elif GameManager.effects_quality >= 1:
			dust.amount = 24


func _physics_process(_delta: float) -> void:
	if player == null or player.is_dead or player.is_level_complete:
		return
	if player.global_position.y < fall_limit_y or player.global_position.y > ceiling_limit_y:
		player.die()


func _process(delta: float) -> void:
	_anim_time += delta
	for g in _bg_gears:
		(g["node"] as Node3D).rotate_z(float(g["speed"]) * delta)
	for h in _hanging_props:
		(h["node"] as Node3D).rotation_degrees.z = sin(_anim_time * float(h["freq"]) + float(h["phase"])) * float(h["amp"])
	for c in _sway_cutouts:
		(c["node"] as Node3D).rotation_degrees.z = sin(_anim_time * 0.85 + float(c["phase"])) * 1.4


func _on_player_respawned() -> void:
	get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, "traps", "reset_trap")


func _make_palette_mat(kind: String, color: Color, emissive_energy: float = 0.0) -> StandardMaterial3D:
	match kind:
		"cardboard":
			return CraftMaterials.make_cardboard_material(color)
		"metal":
			return CraftMaterials.make_metal_material(color, color, emissive_energy)
		"felt":
			return CraftMaterials.make_felt_material(color, color, emissive_energy)
		"crystal":
			return CraftMaterials.make_crystal_material(color, maxf(0.35, emissive_energy))
		_:
			return CraftMaterials.make_fabric_material(color)


func _apply_diorama_presentation() -> void:
	var pal_key := level_number if level_number <= 10 else (((level_number - 1) / 10) + 1)
	var pal: Dictionary = CRAFT_PALETTES.get(pal_key, CRAFT_PALETTES[1])

	_upgrade_environment_and_lights(pal)
	_build_diorama_backdrop(pal)
	_upgrade_platforms(pal)
	_upgrade_scenery(pal)
	_spawn_living_workshop_props(pal)
	_spawn_architect_note()
	_spawn_real_loot()


func _upgrade_environment_and_lights(pal: Dictionary) -> void:
	var is_mobile := OS.has_feature("mobile")
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.ssao_enabled = not is_mobile
		env.ssao_radius = 0.85
		env.ssao_intensity = 1.15
		env.ssao_power = 1.35
		env.ssao_horizon = 0.08
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = pal["fog_color"]
		env.fog_light_energy = 0.85
		env.fog_density = 0.38
		env.fog_depth_begin = 16.5
		env.fog_depth_end = 44.0
		env.glow_enabled = true
		env.glow_intensity = 0.30 if is_mobile else 0.42
		env.glow_bloom = 0.0 if is_mobile else 0.12

	var key_light := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if key_light != null:
		key_light.shadow_enabled = true
		key_light.shadow_blur = 1.0 if is_mobile else 1.8
		key_light.shadow_bias = 0.05 if is_mobile else 0.04
		key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if is_mobile else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		if is_mobile:
			key_light.directional_shadow_max_distance = 45.0

	# Add cool/contrasting rim light for warm-key / cool-rim LittleBigPlanet miniature depth
	if get_node_or_null("DioramaRimLight") == null:
		var rim := DirectionalLight3D.new()
		rim.name = "DioramaRimLight"
		rim.light_color = pal["rim_color"]
		rim.light_energy = 0.44
		rim.shadow_enabled = false
		rim.rotation_degrees = Vector3(-28.0, 145.0, 0.0)
		add_child(rim)


func _build_diorama_backdrop(pal: Dictionary) -> void:
	if get_node_or_null("DioramaBackdrop") != null:
		return
	var backdrop_root := Node3D.new()
	backdrop_root.name = "DioramaBackdrop"
	add_child(backdrop_root)

	# Main theatre backdrop wall at Z = -8.4 receiving soft shadows from Z = -5 cut-outs
	var wall := MeshInstance3D.new()
	wall.name = "BackdropWall"
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(170.0, 44.0, 0.5)
	var wall_mat := _make_palette_mat(pal["backdrop_kind"], pal["backdrop_color"])
	wall_mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	wall_mesh.material = wall_mat
	wall.mesh = wall_mesh
	wall.position = Vector3(48.0, 6.0, -8.4)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop_root.add_child(wall)

	# Layered corrugated cardboard diorama shelf strip at Z = -7.2
	var hill_strip := MeshInstance3D.new()
	hill_strip.name = "CardboardHorizonStrip"
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(166.0, 7.5, 0.35)
	var strip_mat := CraftMaterials.make_cardboard_material((pal["backdrop_color"] as Color).darkened(0.22))
	strip_mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	strip_mesh.material = strip_mat
	hill_strip.mesh = strip_mesh
	hill_strip.position = Vector3(48.0, -4.8, -7.2)
	hill_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	backdrop_root.add_child(hill_strip)


func _upgrade_platforms(pal: Dictionary) -> void:
	var geo := get_node_or_null("Geometry")
	if geo == null:
		return

	var mat_main := _make_palette_mat(pal["plat_kind"], pal["plat_color"])
	var mat_top := _make_palette_mat(pal["top_kind"], pal["top_color"], float(pal["top_emissive"]))
	var mat_trim := CraftMaterials.make_stitch_trim_material(pal["trim_color"])
	var mat_rivet := CraftMaterials.make_metal_material(pal["rivet_color"], Color.BLACK, 0.0, Vector3(1.0, 1.0, 1.0), 0.85, 0.25)

	var rivet_mesh := CylinderMesh.new()
	rivet_mesh.top_radius = 0.09
	rivet_mesh.bottom_radius = 0.09
	rivet_mesh.height = 0.08
	rivet_mesh.material = mat_rivet

	for child in geo.get_children():
		if not (child is StaticBody3D):
			continue
		var main_mesh := child.get_node_or_null("MainMesh") as MeshInstance3D
		var top_trim := child.get_node_or_null("TopTrim") as MeshInstance3D
		if main_mesh != null:
			main_mesh.material_override = mat_main
		if top_trim != null:
			top_trim.material_override = mat_top

		# Add crisp dark stitched-style bevel strip & brass corner pins on front walkable edge (visual only)
		if main_mesh != null and main_mesh.mesh is BoxMesh:
			var sz := (main_mesh.mesh as BoxMesh).size
			var front_strip := MeshInstance3D.new()
			front_strip.name = "StitchedEdgeTrim"
			var strip_box := BoxMesh.new()
			strip_box.size = Vector3(sz.x + 0.08, 0.14, 0.12)
			strip_box.material = mat_trim
			front_strip.mesh = strip_box
			front_strip.position = Vector3(0.0, sz.y * 0.5 - 0.19, sz.z * 0.5 + 0.04)
			child.add_child(front_strip)

			# Brass corner rivets along the front face
			if sz.x >= 2.2:
				for side in [-1.0, 1.0]:
					var r := MeshInstance3D.new()
					r.mesh = rivet_mesh
					r.rotation_degrees.x = 90.0
					r.position = Vector3(side * (sz.x * 0.5 - 0.35), sz.y * 0.5 - 0.36, sz.z * 0.5 + 0.03)
					child.add_child(r)


func _upgrade_scenery(pal: Dictionary) -> void:
	var is_mobile := OS.has_feature("mobile")
	var bg_root := get_node_or_null("Scenery/Background")
	if bg_root != null:
		var mat_bg1 := _make_palette_mat(pal["bg1_kind"], pal["bg1_color"])
		var mat_bg2 := _make_palette_mat(pal["bg2_kind"], pal["bg2_color"], float(pal["bg2_emissive"]))
		var mat_backing := CraftMaterials.make_cardboard_material(Color(0.36, 0.25, 0.16))

		var bg_children := bg_root.get_children()
		for child in bg_children:
			if not (child is MeshInstance3D):
				continue
			var mi := child as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_mobile else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

			# Flatten slightly into layered cardboard/felt diorama cut-outs
			mi.scale.z = minf(mi.scale.z, 0.45)

			if mi.mesh is PrismMesh:
				mi.material_override = mat_bg2
			else:
				mi.material_override = mat_bg1

			_sway_cutouts.append({"node": mi, "phase": mi.position.x * 0.17})

			if not is_mobile:
				# Add subtle corrugated cardboard backing lip behind each cut-out on desktop
				var back := MeshInstance3D.new()
				back.name = "%s_CardboardBack" % mi.name
				back.mesh = mi.mesh
				back.material_override = mat_backing
				back.transform = mi.transform
				back.position.z -= 0.18
				back.scale = mi.scale * Vector3(1.05, 1.03, 0.75)
				back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				bg_root.add_child(back)
				_sway_cutouts.append({"node": back, "phase": mi.position.x * 0.17})

	var fg_root := get_node_or_null("Scenery/Foreground")
	if fg_root != null:
		var mat_fg := CraftMaterials.make_felt_material(pal["fg_color"])
		for child in fg_root.get_children():
			if child is MeshInstance3D:
				var mi := child as MeshInstance3D
				mi.material_override = mat_fg
				mi.scale.z = minf(mi.scale.z, 0.42)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_living_workshop_props(pal: Dictionary) -> void:
	var living_root := Node3D.new()
	living_root.name = "LivingWorkshop"
	add_child(living_root)

	# 1. Slow-rotating geometric hazard pinwheel dials at Z = -6.3..-7.0
	var dial_tint: Color = pal["rivet_color"]
	var dial_mat := CraftMaterials.make_metal_material(dial_tint.darkened(0.15), dial_tint, 0.20, Vector3(0.6, 0.6, 0.6), 0.78, 0.30)
	var hub_mat := CraftMaterials.make_metal_material(Color(0.12, 0.14, 0.20), Color.BLACK, 0.0, Vector3(0.8, 0.8, 0.8), 0.65, 0.45)
	for i in range(6):
		var gx := 4.0 + float(i) * 18.0
		var gy := 4.8 + (float(i % 2) * 3.0)
		var gz := -6.3 - (float(i % 2) * 0.65)
		var radius := 2.0 + float(i % 3) * 0.65
		var dial := Node3D.new()
		dial.position = Vector3(gx, gy, gz)

		var hub := MeshInstance3D.new()
		var hcyl := CylinderMesh.new()
		hcyl.top_radius = radius * 0.42
		hcyl.bottom_radius = radius * 0.42
		hcyl.height = 0.24
		hcyl.radial_segments = 8
		hcyl.material = hub_mat
		hub.mesh = hcyl
		hub.rotation_degrees.x = 90.0
		dial.add_child(hub)

		var fin_m := BoxMesh.new()
		fin_m.size = Vector3(radius * 1.9, 0.28, 0.16)
		fin_m.material = dial_mat
		for t in range(3):
			var fin := MeshInstance3D.new()
			fin.mesh = fin_m
			fin.rotation_degrees.z = float(t) * 60.0
			dial.add_child(fin)

		living_root.add_child(dial)
		_bg_gears.append({"node": dial, "speed": 0.22 if i % 2 == 0 else -0.28})

	# 2. Swaying overhead studio spotlight cans suspended at Z = -3.8
	var rod_mat := CraftMaterials.make_metal_material(Color(0.16, 0.18, 0.24), Color.BLACK, 0.0, Vector3(1, 1, 1), 0.7, 0.4)
	var spot_col: Color = pal["rim_color"] if level_number in [4, 5, 6] else Color(1.0, 0.84, 0.36)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = spot_col
	bulb_mat.emission_enabled = true
	bulb_mat.emission = spot_col
	bulb_mat.emission_energy_multiplier = 2.0

	for i in range(6):
		var hx := 9.0 + float(i) * 16.0
		var pivot := Node3D.new()
		pivot.position = Vector3(hx, 13.5, -3.8)

		var cord := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.035
		cm.height = 4.4
		cm.material = rod_mat
		cord.mesh = cm
		cord.position = Vector3(0.0, -2.2, 0.0)
		pivot.add_child(cord)

		var can := MeshInstance3D.new()
		var can_m := CylinderMesh.new()
		can_m.top_radius = 0.24
		can_m.bottom_radius = 0.42
		can_m.height = 0.65
		can_m.material = rod_mat
		can.mesh = can_m
		can.position = Vector3(0.0, -4.65, 0.0)
		pivot.add_child(can)

		var lens := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.36
		lm.bottom_radius = 0.36
		lm.height = 0.08
		lm.material = bulb_mat
		lens.mesh = lm
		lens.position = Vector3(0.0, -4.98, 0.0)
		pivot.add_child(lens)

		if i % 2 == 0 and not OS.has_feature("mobile"):
			var glow_light := OmniLight3D.new()
			glow_light.light_color = spot_col
			glow_light.light_energy = 1.4
			glow_light.omni_range = 10.5
			glow_light.position = Vector3(0.0, -5.1, 0.6)
			pivot.add_child(glow_light)

		living_root.add_child(pivot)
		_hanging_props.append({
			"node": pivot,
			"freq": 1.15 + float(i % 3) * 0.25,
			"phase": float(i) * 1.1,
			"amp": 4.5 + float(i % 2) * 2.0
		})

	# 3. Drifting atmospheric dust / ember particles across the diorama
	var dust := CPUParticles3D.new()
	dust.name = "AtmosphericDust"
	dust.position = Vector3(44.0, 4.0, -2.5)
	dust.amount = 24 if OS.has_feature("mobile") else 65
	dust.lifetime = 8.0
	dust.preprocess = 3.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(54.0, 8.0, 3.2)
	dust.gravity = Vector3(0.0, 0.35 if level_number == 8 else 0.08, 0.0)
	dust.direction = Vector3(0.15, 1.0, 0.0)
	dust.spread = 55.0
	dust.initial_velocity_min = 0.1
	dust.initial_velocity_max = 0.45 if level_number == 8 else 0.25

	var pm := BoxMesh.new()
	pm.size = Vector3(0.08, 0.08, 0.08)
	var pmat := StandardMaterial3D.new()
	var mote_col := Color(1.0, 0.45, 0.12) if level_number == 8 else (pal["rim_color"] as Color).lerp(Color(1.0, 0.94, 0.75), 0.55)
	pmat.albedo_color = mote_col
	pmat.emission_enabled = true
	pmat.emission = mote_col
	pmat.emission_energy_multiplier = 1.6
	pm.material = pmat
	dust.mesh = pm
	living_root.add_child(dust)


func _spawn_architect_note() -> void:
	var note_data := GameManager.get_note_for_level(level_number)
	if note_data.is_empty():
		return
	var pos: Vector3 = NOTE_POSITIONS.get(level_number, Vector3(6.0, 0.0, 0.0))
	var note_inst := ArchitectNoteScene.instantiate()
	note_inst.name = "ArchitectNote_%d" % level_number
	note_inst.position = pos
	add_child(note_inst)
	if note_inst.has_method("setup_note"):
		note_inst.setup_note(str(note_data["id"]), str(note_data["sign_text"]))


func _is_spot_clear_of_traps(pos_x: float, min_dist: float) -> bool:
	var traps_root := get_node_or_null("Traps")
	if traps_root == null:
		return true
	for t in traps_root.get_children():
		if t is Node3D:
			if absf((t as Node3D).position.x - pos_x) < min_dist:
				return false
	return true


func _find_clear_x_on_platform(plat_x: float, plat_w: float, min_dist: float) -> float:
	var half := plat_w * 0.5 - 1.4
	if half <= 0.0:
		return NAN
	var candidates := [0.0, -half * 0.55, half * 0.55, -half * 0.85, half * 0.85]
	for off in candidates:
		var cand_x: float = plat_x + float(off)
		if _is_spot_clear_of_traps(cand_x, min_dist):
			return cand_x
	return NAN


func _spawn_real_loot() -> void:
	# Spawn genuine collectible coins & real '?' prize blocks with guaranteed clearance from all traps!
	var geo := get_node_or_null("Geometry")
	if geo == null:
		return
	var loot_root := Node3D.new()
	loot_root.name = "RealLoot"
	add_child(loot_root)

	var plat_idx := 0
	for child in geo.get_children():
		if not (child is StaticBody3D):
			continue
		var plat := child as StaticBody3D
		var main_mesh := plat.get_node_or_null("MainMesh") as MeshInstance3D
		if main_mesh == null or not (main_mesh.mesh is BoxMesh):
			continue
		var sz := (main_mesh.mesh as BoxMesh).size
		if sz.x < 6.0:
			continue
		# Skip ceiling platforms in Level 5 / Level 9 / World 3
		if plat.position.y > 7.5:
			continue

		var top_y: float = plat.position.y + sz.y * 0.5
		if plat_idx == 0:
			# Friendly 3-coin welcome row near the start (away from player spawn x=0)
			for k in range(3):
				var cx: float = plat.position.x + 1.0 + float(k) * 1.3
				if _is_spot_clear_of_traps(cx, 1.8):
					var c := RealCoinScene.instantiate()
					c.position = Vector3(cx, top_y + 1.15, 0.0)
					loot_root.add_child(c)
			var pb_x := _find_clear_x_on_platform(plat.position.x, sz.x, 3.6)
			if not is_nan(pb_x):
				var pb := RealPrizeBlockScene.instantiate()
				pb.position = Vector3(pb_x, top_y + 3.6, 0.0)
				loot_root.add_child(pb)
		elif plat_idx % 2 == 1:
			var c_x := _find_clear_x_on_platform(plat.position.x, sz.x, 2.8)
			if not is_nan(c_x):
				for k in range(2):
					var c := RealCoinScene.instantiate()
					c.position = Vector3(c_x - 0.7 + float(k) * 1.4, top_y + 1.25, 0.0)
					loot_root.add_child(c)
		else:
			var pb_x := _find_clear_x_on_platform(plat.position.x, sz.x, 3.8)
			if not is_nan(pb_x):
				var pb := RealPrizeBlockScene.instantiate()
				pb.position = Vector3(pb_x, top_y + 3.6, 0.0)
				loot_root.add_child(pb)
		plat_idx += 1
