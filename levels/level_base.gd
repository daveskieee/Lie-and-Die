class_name LevelBase
extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")
const MeshKit := preload("res://visuals/mesh_kit.gd")
const DioramaKit := preload("res://visuals/diorama_kit.gd")
const ArchitectNoteScene := preload("res://traps/architect_note.tscn")
const RealCoinScene := preload("res://traps/real_coin.tscn")
const RealPrizeBlockScene := preload("res://traps/real_prize_block.tscn")
const CoinTrailTrapScene := preload("res://traps/coin_trail_trap.tscn")
const SecretStashScript := preload("res://traps/secret_stash.gd")
const TaxCoinScript := preload("res://traps/tax_collector_coin.gd")
const RunawayCpScript := preload("res://traps/runaway_checkpoint.gd")
const GhostRecorderScript := preload("res://player/ghost_recorder.gd")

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
var _parallax_clouds: Array[Dictionary] = []
var _parallax_root: Node3D
var _parallax_base_y: float = 0.0
var _bait_fired_this_stage: bool = false
var _ghost_recorder: Node3D
var _chalk_marks_root: Node3D
var _chalk_count: int = 0

const NOTE_POSITIONS: Dictionary = {
	1: Vector3(14.5, 1.4, 0.0),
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

## Dedicated 10-World Palettes for Stages 11–100 so every single world (W1–W10) has its own unique look!
const WORLD_PALETTES: Dictionary = {
	# W1 Sunlit Meadow
	1: {
		"plat_kind": "cardboard", "plat_color": Color(0.58, 0.40, 0.24),
		"top_kind": "felt", "top_color": Color(0.26, 0.74, 0.30), "top_emissive": 0.0,
		"trim_color": Color(0.18, 0.13, 0.09), "rivet_color": Color(0.88, 0.70, 0.28),
		"bg1_kind": "cardboard", "bg1_color": Color(0.50, 0.36, 0.22),
		"bg2_kind": "felt", "bg2_color": Color(0.22, 0.62, 0.28), "bg2_emissive": 0.0,
		"fg_color": Color(0.14, 0.28, 0.14),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.36, 0.60, 0.84),
		"fog_color": Color(0.68, 0.86, 0.98), "rim_color": Color(0.98, 0.90, 0.54),
	},
	# W2 Iron Factory
	2: {
		"plat_kind": "metal", "plat_color": Color(0.30, 0.34, 0.42),
		"top_kind": "metal", "top_color": Color(0.94, 0.72, 0.14), "top_emissive": 0.08,
		"trim_color": Color(0.14, 0.16, 0.20), "rivet_color": Color(0.90, 0.72, 0.24),
		"bg1_kind": "cardboard", "bg1_color": Color(0.34, 0.30, 0.28),
		"bg2_kind": "metal", "bg2_color": Color(0.46, 0.50, 0.58), "bg2_emissive": 0.0,
		"fg_color": Color(0.10, 0.12, 0.16),
		"backdrop_kind": "cardboard", "backdrop_color": Color(0.22, 0.26, 0.34),
		"fog_color": Color(0.34, 0.38, 0.48), "rim_color": Color(1.0, 0.68, 0.24),
	},
	# W3 Crystal Cavern
	3: {
		"plat_kind": "fabric", "plat_color": Color(0.24, 0.18, 0.42),
		"top_kind": "crystal", "top_color": Color(0.34, 0.88, 1.0), "top_emissive": 0.48,
		"trim_color": Color(0.12, 0.08, 0.24), "rivet_color": Color(0.62, 0.90, 1.0),
		"bg1_kind": "felt", "bg1_color": Color(0.20, 0.12, 0.36),
		"bg2_kind": "crystal", "bg2_color": Color(0.72, 0.34, 1.0), "bg2_emissive": 0.65,
		"fg_color": Color(0.08, 0.05, 0.18),
		"backdrop_kind": "felt", "backdrop_color": Color(0.14, 0.08, 0.30),
		"fog_color": Color(0.24, 0.14, 0.46), "rim_color": Color(0.32, 0.94, 1.0),
	},
	# W4 Obsidian Abyss
	4: {
		"plat_kind": "fabric", "plat_color": Color(0.11, 0.10, 0.18),
		"top_kind": "felt", "top_color": Color(0.68, 0.24, 0.98), "top_emissive": 0.45,
		"trim_color": Color(0.05, 0.04, 0.08), "rivet_color": Color(0.80, 0.46, 1.0),
		"bg1_kind": "cardboard", "bg1_color": Color(0.10, 0.08, 0.16),
		"bg2_kind": "crystal", "bg2_color": Color(0.54, 0.18, 0.86), "bg2_emissive": 0.55,
		"fg_color": Color(0.04, 0.03, 0.08),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.06, 0.04, 0.14),
		"fog_color": Color(0.12, 0.06, 0.22), "rim_color": Color(0.76, 0.34, 1.0),
	},
	# W5 Ancient Temple
	5: {
		"plat_kind": "cardboard", "plat_color": Color(0.68, 0.58, 0.40),
		"top_kind": "felt", "top_color": Color(0.32, 0.64, 0.30), "top_emissive": 0.0,
		"trim_color": Color(0.28, 0.22, 0.14), "rivet_color": Color(0.90, 0.74, 0.34),
		"bg1_kind": "cardboard", "bg1_color": Color(0.58, 0.48, 0.34),
		"bg2_kind": "felt", "bg2_color": Color(0.30, 0.54, 0.28), "bg2_emissive": 0.0,
		"fg_color": Color(0.20, 0.18, 0.12),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.54, 0.52, 0.38),
		"fog_color": Color(0.74, 0.68, 0.48), "rim_color": Color(0.36, 0.92, 0.64),
	},
	# W6 Magma Core
	6: {
		"plat_kind": "cardboard", "plat_color": Color(0.20, 0.14, 0.14),
		"top_kind": "felt", "top_color": Color(1.0, 0.36, 0.08), "top_emissive": 0.65,
		"trim_color": Color(0.09, 0.05, 0.05), "rivet_color": Color(1.0, 0.56, 0.16),
		"bg1_kind": "cardboard", "bg1_color": Color(0.18, 0.11, 0.11),
		"bg2_kind": "crystal", "bg2_color": Color(0.96, 0.30, 0.08), "bg2_emissive": 0.65,
		"fg_color": Color(0.10, 0.04, 0.04),
		"backdrop_kind": "cardboard", "backdrop_color": Color(0.26, 0.08, 0.05),
		"fog_color": Color(0.52, 0.14, 0.05), "rim_color": Color(1.0, 0.46, 0.12),
	},
	# W7 Frostbite Peak (Snow & Glacial Ice!)
	7: {
		"plat_kind": "crystal", "plat_color": Color(0.36, 0.58, 0.78),
		"top_kind": "felt", "top_color": Color(0.92, 0.97, 1.0), "top_emissive": 0.14,
		"trim_color": Color(0.20, 0.38, 0.56), "rivet_color": Color(0.62, 0.92, 1.0),
		"bg1_kind": "cardboard", "bg1_color": Color(0.32, 0.44, 0.58),
		"bg2_kind": "crystal", "bg2_color": Color(0.46, 0.86, 0.98), "bg2_emissive": 0.35,
		"fg_color": Color(0.14, 0.26, 0.40),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.28, 0.50, 0.74),
		"fog_color": Color(0.64, 0.88, 1.0), "rim_color": Color(0.28, 1.0, 0.82),
	},
	# W8 Cyber Grid (Neon Synthwave Matrix!)
	8: {
		"plat_kind": "metal", "plat_color": Color(0.10, 0.08, 0.20),
		"top_kind": "crystal", "top_color": Color(0.10, 0.96, 1.0), "top_emissive": 0.72,
		"trim_color": Color(0.04, 0.03, 0.10), "rivet_color": Color(1.0, 0.18, 0.72),
		"bg1_kind": "metal", "bg1_color": Color(0.10, 0.08, 0.22),
		"bg2_kind": "crystal", "bg2_color": Color(1.0, 0.16, 0.68), "bg2_emissive": 0.80,
		"fg_color": Color(0.05, 0.03, 0.12),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.08, 0.04, 0.22),
		"fog_color": Color(0.20, 0.06, 0.38), "rim_color": Color(1.0, 0.22, 0.76),
	},
	# W9 Sky Citadel (White Marble & Sun-Gold Clouds!)
	9: {
		"plat_kind": "fabric", "plat_color": Color(0.88, 0.90, 0.96),
		"top_kind": "metal", "top_color": Color(0.98, 0.82, 0.28), "top_emissive": 0.18,
		"trim_color": Color(0.56, 0.62, 0.76), "rivet_color": Color(1.0, 0.84, 0.32),
		"bg1_kind": "fabric", "bg1_color": Color(0.84, 0.86, 0.94),
		"bg2_kind": "metal", "bg2_color": Color(0.98, 0.82, 0.30), "bg2_emissive": 0.20,
		"fg_color": Color(0.42, 0.50, 0.68),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.44, 0.64, 0.92),
		"fog_color": Color(0.92, 0.88, 1.0), "rim_color": Color(1.0, 0.92, 0.58),
	},
	# W10 Architect's Throne (Obsidian, Gold & Crimson!)
	10: {
		"plat_kind": "fabric", "plat_color": Color(0.18, 0.08, 0.14),
		"top_kind": "metal", "top_color": Color(1.0, 0.80, 0.22), "top_emissive": 0.32,
		"trim_color": Color(0.10, 0.04, 0.08), "rivet_color": Color(1.0, 0.84, 0.30),
		"bg1_kind": "fabric", "bg1_color": Color(0.20, 0.09, 0.14),
		"bg2_kind": "felt", "bg2_color": Color(0.86, 0.14, 0.22), "bg2_emissive": 0.25,
		"fg_color": Color(0.09, 0.03, 0.06),
		"backdrop_kind": "fabric", "backdrop_color": Color(0.18, 0.04, 0.09),
		"fog_color": Color(0.40, 0.08, 0.16), "rim_color": Color(1.0, 0.32, 0.24),
	},
}


func _ready() -> void:
	GameManager.current_level = level_number

	player = get_node_or_null("Player") as Player
	camera = get_node_or_null("GameCamera") as GameCamera
	hud = get_node_or_null("HUD") as GameHUD

	if player != null:
		player.respawned.connect(_on_player_respawned)
		player.died.connect(_on_player_died_juice)
		if camera != null:
			camera.set_target(player)
			player.gravity_changed.connect(camera.set_gravity_tilt)
		_ghost_recorder = Node3D.new()
		_ghost_recorder.name = "GhostRecorder"
		_ghost_recorder.set_script(GhostRecorderScript)
		add_child(_ghost_recorder)
		_ghost_recorder.call("setup", level_number, player)
		_chalk_marks_root = Node3D.new()
		_chalk_marks_root.name = "ChalkDeathMarks"
		add_child(_chalk_marks_root)

	if hud != null:
		hud.setup_level(level_number)

	_apply_diorama_presentation()
	_link_fake_and_real_goals()
	_spawn_secret_stash()
	call_deferred("_deduplicate_overlapping_blocks")
	call_deferred("_sanitize_all_coin_positions")
	GameManager.graphics_changed.connect(_apply_live_graphics)
	_apply_live_graphics()


func _link_fake_and_real_goals() -> void:
	# On handcrafted Levels 1-10, hide RealGoal until the player triggers & dodges any FakeGoal!
	if level_number > 10:
		return
	var traps_root := get_node_or_null("Traps")
	if traps_root == null:
		return
	var real_goal: Node3D = null
	var fake_goals: Array[Node3D] = []
	for t in traps_root.get_children():
		if not (t is Node3D):
			continue
		var sc: Script = t.get_script()
		var spath := sc.resource_path if sc != null else ""
		if spath.ends_with("real_goal.gd"):
			real_goal = t as Node3D
		elif spath.ends_with("fake_goal.gd"):
			fake_goals.append(t as Node3D)
	if real_goal != null and not fake_goals.is_empty():
		real_goal.set("starts_hidden", true)
		if real_goal.has_method("set_goal_revealed"):
			real_goal.call("set_goal_revealed", false)
		for fg in fake_goals:
			if (fg.get("linked_real_goal_path") as NodePath).is_empty():
				fg.set("linked_real_goal_path", fg.get_path_to(real_goal))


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
		var world_idx := ((level_number - 1) / 10) + 1
		if world_idx == 6 or level_number == 8:
			# Magma Core: rising glowing embers
			dust.gravity = Vector3(0.0, 2.4, 0.0)
			if dust.mesh != null and dust.mesh.material is StandardMaterial3D:
				(dust.mesh.material as StandardMaterial3D).albedo_color = Color(1.0, 0.56, 0.16, 0.85)
		elif world_idx == 7:
			# Frostbite Peak: gentle falling snow
			dust.gravity = Vector3(-0.6, -1.8, 0.0)
			if dust.mesh != null and dust.mesh.material is StandardMaterial3D:
				(dust.mesh.material as StandardMaterial3D).albedo_color = Color(0.92, 0.98, 1.0, 0.90)
		elif world_idx == 3 or world_idx == 8:
			# Crystal / Cyber: floating neon motes
			dust.gravity = Vector3(0.0, 0.65, 0.0)
			if dust.mesh != null and dust.mesh.material is StandardMaterial3D:
				(dust.mesh.material as StandardMaterial3D).albedo_color = Color(0.32, 0.96, 1.0, 0.85)
		if GameManager.effects_quality >= 2 and not is_mobile:
			dust.amount = 65
		elif GameManager.effects_quality >= 1:
			dust.amount = 24


func _physics_process(_delta: float) -> void:
	if player == null or player.is_dead or player.is_level_complete:
		return
	if player.global_position.y < fall_limit_y or player.global_position.y > ceiling_limit_y:
		player.die("pit_fall")
		return
	if not _bait_fired_this_stage and (player.global_position.x > 26.0 or GameManager.level_deaths == 3):
		_bait_fired_this_stage = true
		var baits := [
			["ACHIEVEMENT UNLOCKED!", "TOTALLY SAFE ZONE AHEAD (TRUST ME)"],
			["PRO TIP DETECTED", "THE NEXT PLATFORM DEFINITELY WON'T MOVE"],
			["ARCHITECT AUDIT", "YOUR JUMP TIMING HAS BEEN NOTED."],
		]
		var pick: Array = baits[level_number % baits.size()]
		GameManager.trigger_fake_ui_bait(str(pick[0]), str(pick[1]))


func _process(delta: float) -> void:
	_anim_time += delta
	if GameManager.effects_quality >= 1:
		for g in _bg_gears:
			(g["node"] as Node3D).rotate_z(float(g["speed"]) * delta)
		for h in _hanging_props:
			(h["node"] as Node3D).rotation_degrees.z = sin(_anim_time * float(h["freq"]) + float(h["phase"])) * float(h["amp"])
		for c in _sway_cutouts:
			(c["node"] as Node3D).rotation_degrees.z = sin(_anim_time * 1.15 + float(c["phase"])) * 2.2
		for cl in _parallax_clouds:
			var node := cl["node"] as Node3D
			node.position.x += float(cl["speed"]) * delta
			if node.position.x > float(cl["max_x"]):
				node.position.x = float(cl["min_x"])
	if _parallax_root != null and camera != null:
		# Gentle vertical parallax tracking so high climbs & deep drops always show rich horizon depth!
		var target_py := _parallax_base_y + (camera.global_position.y - 3.2) * 0.42
		_parallax_root.position.y = lerpf(_parallax_root.position.y, target_py, minf(1.0, 6.0 * delta))


func _on_player_died_juice() -> void:
	if player == null or _chalk_marks_root == null:
		return
	# Leave a cheeky glowing chalk 'X' mark at the exact spot Trix died (up to 25 per stage attempt!)
	if _chalk_count < 25:
		_chalk_count += 1
		var mark := Node3D.new()
		mark.position = Vector3(player.global_position.x, player.global_position.y + 0.65, 0.28)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(1.0, 0.96, 0.88, 0.85)
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.emission_enabled = true
		cmat.emission = Color(1.0, 0.32, 0.36)
		cmat.emission_energy_multiplier = 0.9
		for ang in [45.0, -45.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.52, 0.09, 0.04)
			bm.material = cmat
			bar.mesh = bm
			bar.rotation_degrees.z = ang
			mark.add_child(bar)
		_chalk_marks_root.add_child(mark)

	# Gauntlet mode life check
	if GameManager.gauntlet_mode:
		GameManager.gauntlet_lives = maxi(0, GameManager.gauntlet_lives - 1)
		if GameManager.gauntlet_lives <= 0:
			GameManager.trap_mutated.emit("gauntlet_over", "GAUNTLET OVER! STREAK: %d (BEST: %d)" % [GameManager.gauntlet_streak, GameManager.best_gauntlet_streak])
			get_tree().create_timer(1.2).timeout.connect(func():
				if is_inside_tree():
					GameManager.go_to_main_menu()
			)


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


func _get_world_theme() -> int:
	if level_number > 10:
		return clampi(((level_number - 1) / 10) + 1, 1, 10)
	match level_number:
		1, 2: return 1
		3, 4: return 2
		5: return 3
		6: return 4
		7: return 5
		8: return 6
		_: return 10


func _get_active_palette() -> Dictionary:
	if level_number > 10:
		var w := clampi(((level_number - 1) / 10) + 1, 1, 10)
		return WORLD_PALETTES.get(w, WORLD_PALETTES[1])
	return CRAFT_PALETTES.get(level_number, CRAFT_PALETTES[1])


func _apply_diorama_presentation() -> void:
	var pal := _get_active_palette()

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


func _get_stage_bounds() -> Dictionary:
	var min_x := -6.0
	var max_x := camera.max_x if camera != null else 95.0
	var min_y := 0.0
	var max_y := 6.0
	var geo := get_node_or_null("Geometry")
	if geo != null:
		for child in geo.get_children():
			if child is Node3D:
				var p := (child as Node3D).position
				min_x = minf(min_x, p.x - 6.0)
				max_x = maxf(max_x, p.x + 6.0)
				min_y = minf(min_y, p.y - 2.0)
				max_y = maxf(max_y, p.y + 4.0)
	return {"min_x": min_x, "max_x": max_x, "min_y": min_y, "max_y": max_y}


func _build_diorama_backdrop(pal: Dictionary) -> void:
	var world_theme := _get_world_theme()
	var b := _get_stage_bounds()
	MeshKit.build_parallax_world(self, pal, world_theme, float(b["max_x"]), _parallax_clouds)
	_parallax_root = get_node_or_null("ParallaxHorizon") as Node3D
	if _parallax_root != null:
		_parallax_base_y = _parallax_root.position.y


func _get_world_shader_style(world_theme: int) -> int:
	if world_theme == 2:
		return 1 # Industrial bolted metal
	if world_theme in [3, 4, 7]:
		return 2 # Faceted crystal / obsidian / glacier ice
	if world_theme == 8:
		return 3 # Cyber glowing neon grid
	return 0 # Stylized masonry / earth / marble


func _upgrade_platforms(pal: Dictionary) -> void:
	var geo := get_node_or_null("Geometry")
	if geo == null:
		return

	var world_theme := _get_world_theme()
	var world_style := _get_world_shader_style(world_theme)
	var mat_biome := MeshKit.make_biome_platform_material(pal, world_style)
	var mat_trim := CraftMaterials.make_stitch_trim_material(pal["trim_color"])
	var mat_accent := CraftMaterials.make_metal_material(pal["rivet_color"], pal["rim_color"], 0.15, Vector3(0.8, 0.8, 0.8), 0.72, 0.34)
	var mat_under := _make_palette_mat(pal["plat_kind"], (pal["plat_color"] as Color).darkened(0.24))

	for child in geo.get_children():
		if not (child is StaticBody3D):
			continue
		var plat := child as StaticBody3D
		var main_mesh := plat.get_node_or_null("MainMesh") as MeshInstance3D
		var top_trim := plat.get_node_or_null("TopTrim") as MeshInstance3D

		if main_mesh != null and main_mesh.mesh is BoxMesh:
			var sz := (main_mesh.mesh as BoxMesh).size
			var is_vertical_wall := (sz.y >= 2.0 and sz.y >= sz.x * 0.75)
			if is_vertical_wall:
				main_mesh.visible = false
				if top_trim != null:
					top_trim.visible = false
				MeshKit.build_modular_wall_assembly(plat, sz, mat_biome, mat_trim, mat_accent)
			else:
				main_mesh.mesh = MeshKit.make_beveled_box_mesh(sz, 0.14)
				main_mesh.material_override = mat_biome

				if top_trim != null and top_trim.mesh is BoxMesh:
					var tsz := (top_trim.mesh as BoxMesh).size
					top_trim.mesh = MeshKit.make_beveled_box_mesh(tsz, 0.08)
					top_trim.material_override = mat_biome

				# Crisp beveled underside structural support (rock/truss/icicles)
				MeshKit.add_platform_underside(plat, sz, mat_under, mat_accent, world_theme)

				# Subtle dark bevel lip along front edge for depth readability
				var front_strip := MeshInstance3D.new()
				front_strip.name = "StitchedEdgeTrim"
				var strip_box := BoxMesh.new()
				strip_box.size = Vector3(sz.x + 0.04, 0.10, 0.08)
				strip_box.material = mat_trim
				front_strip.mesh = strip_box
				front_strip.position = Vector3(0.0, sz.y * 0.5 - 0.19, sz.z * 0.5 + 0.03)
				plat.add_child(front_strip)
		else:
			if main_mesh != null:
				main_mesh.material_override = mat_biome
			if top_trim != null:
				top_trim.material_override = mat_biome


func _upgrade_scenery(pal: Dictionary) -> void:
	# Hide legacy stretched-primitive background blocks in favor of sculpted BiomeProps & ParallaxHorizon
	var bg_root := get_node_or_null("Scenery/Background") as Node3D
	if bg_root != null:
		bg_root.visible = false

	# On handcrafted Levels 1-10, hide uniform FG_Prop_1..7 cylinders/prisms in favor of DioramaKit framing
	var fg_root := get_node_or_null("Scenery/Foreground") as Node3D
	if fg_root != null:
		if level_number <= 10:
			fg_root.visible = false
		else:
			var mat_fg := CraftMaterials.make_felt_material(pal["fg_color"])
			for child in fg_root.get_children():
				if child is MeshInstance3D:
					var mi := child as MeshInstance3D
					mi.material_override = mat_fg
					mi.scale.z = maxf(mi.scale.z, 0.75)
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_living_workshop_props(pal: Dictionary) -> void:
	var living_root := Node3D.new()
	living_root.name = "LivingWorkshop"
	add_child(living_root)

	var world_theme := _get_world_theme()
	var b := _get_stage_bounds()
	var span_x := float(b["max_x"])
	var min_y := float(b["min_y"])
	var max_y := float(b["max_y"])
	MeshKit.spawn_biome_props(living_root, pal, world_theme, span_x, _bg_gears, _sway_cutouts)
	if (max_y - min_y) > 9.0:
		# Tall climb or deep freefall shaft stage: spawn full-height shaft architecture!
		MeshKit.build_vertical_shaft_diorama(
			living_root, pal, world_theme,
			float(b["min_x"]), span_x, min_y, max_y,
			_bg_gears, _hanging_props
		)
	if level_number <= 10:
		DioramaKit.build_handcrafted_diorama(living_root, level_number, pal, _bg_gears, _hanging_props, _sway_cutouts)

	# Drifting atmospheric dust / snow / ember / neon particles spanning FULL stage height & width
	var dust := CPUParticles3D.new()
	dust.name = "AtmosphericDust"
	dust.position = Vector3((float(b["min_x"]) + span_x) * 0.5, (min_y + max_y) * 0.5, -2.2)
	dust.amount = 34 if OS.has_feature("mobile") else 90
	dust.lifetime = 8.0
	dust.preprocess = 3.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(maxf(50.0, (span_x - float(b["min_x"])) * 0.55), maxf(9.0, (max_y - min_y) * 0.65), 3.2)
	var is_snow := (world_theme == 7)
	var is_ember := (world_theme == 6)
	dust.gravity = Vector3(0.0, -0.55 if is_snow else (0.42 if is_ember else 0.10), 0.0)
	dust.direction = Vector3(-0.22 if is_snow else 0.15, -1.0 if is_snow else 1.0, 0.0)
	dust.spread = 55.0
	dust.initial_velocity_min = 0.18
	dust.initial_velocity_max = 0.65 if (is_ember or is_snow) else 0.32

	var pm := SphereMesh.new()
	pm.radius = 0.06
	pm.height = 0.12
	pm.radial_segments = 6
	pm.rings = 3
	var pmat := StandardMaterial3D.new()
	var mote_col := Color(0.92, 0.97, 1.0) if is_snow else (Color(1.0, 0.45, 0.12) if is_ember else (pal["rim_color"] as Color).lerp(Color(1.0, 0.94, 0.75), 0.55))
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


func _is_spot_clear_of_traps(pos_x: float, pos_y: float, min_dist_x: float, min_dist_y: float = 3.0) -> bool:
	# Keep clear of player spawn (0, 0)
	if absf(pos_x) < 2.2 and absf(pos_y) < 2.5:
		return false
	# Keep clear of ANY ArchitectNote or StageHintSign in the level
	for child in get_children():
		if child is Node3D and (child.name.begins_with("ArchitectNote") or child.name.begins_with("StageHintSign")):
			var sp := (child as Node3D).position
			if absf(sp.x - pos_x) < 2.8 and absf(sp.y - pos_y) < 3.5:
				return false
	var traps_root := get_node_or_null("Traps")
	if traps_root == null:
		return true
	for t in traps_root.get_children():
		if t is Node3D:
			var tp := (t as Node3D).position
			var sc: Script = t.get_script()
			var spath := sc.resource_path if sc != null else ""
			# Wide traps (coin trails, bridges, conveyors, elastic gaps) need wider exclusion!
			var req_x := min_dist_x
			if spath.ends_with("coin_trail_trap.gd") or spath.ends_with("shy_bridge.gd") or spath.ends_with("reverse_conveyor.gd"):
				req_x = maxf(req_x, 5.2)
			if absf(tp.x - pos_x) < req_x and absf(tp.y - pos_y) < min_dist_y:
				return false
	return true


func _has_overhead_platform(pos_x: float, base_y: float, clearance_h: float) -> bool:
	var geo := get_node_or_null("Geometry")
	if geo == null:
		return false
	for child in geo.get_children():
		if not (child is StaticBody3D):
			continue
		var plat := child as StaticBody3D
		var main_mesh := plat.get_node_or_null("MainMesh") as MeshInstance3D
		if main_mesh == null or main_mesh.mesh == null:
			continue
		var sz := main_mesh.mesh.get_aabb().size
		var half_w := sz.x * 0.5 + 0.8
		var bottom_y := plat.position.y - sz.y * 0.5
		if absf(pos_x - plat.position.x) <= half_w and bottom_y > base_y + 0.2 and bottom_y < base_y + clearance_h:
			return true
	return false


func _find_clear_x_on_platform(plat_x: float, plat_w: float, top_y: float, min_dist: float, need_overhead_h: float = 0.0) -> float:
	var half := plat_w * 0.5 - 1.6
	if half <= 0.0:
		return NAN
	var candidates := [0.0, -half * 0.55, half * 0.55, -half * 0.85, half * 0.85]
	for off in candidates:
		var cand_x: float = plat_x + float(off)
		if not _is_spot_clear_of_traps(cand_x, top_y, min_dist, 3.2):
			continue
		if need_overhead_h > 0.0 and _has_overhead_platform(cand_x, top_y, need_overhead_h):
			continue
		return cand_x
	return NAN


func _spawn_real_loot() -> void:
	# Spawn geometry-matched loot across every level:
	# 1) Genuine safe curved coin arcs ONLY over real jump gaps
	# 2) Grounded horizontal coin lines & prize blocks on flat walkways
	# 3) Varied multi-pattern CoinTrailTraps (HORIZONTAL_LINE, VERTICAL_LINE, DIAMOND_CLUSTER) on Levels 1-10
	var geo := get_node_or_null("Geometry")
	if geo == null:
		return
	var loot_root := Node3D.new()
	loot_root.name = "RealLoot"
	add_child(loot_root)

	var plat_infos: Array[Dictionary] = []
	for child in geo.get_children():
		if not (child is StaticBody3D):
			continue
		var plat := child as StaticBody3D
		var main_mesh := plat.get_node_or_null("MainMesh") as MeshInstance3D
		if main_mesh == null or main_mesh.mesh == null:
			continue
		var sz := main_mesh.mesh.get_aabb().size
		if sz.x < 3.0:
			continue
		if plat.position.y > 7.5 and level_number <= 10:
			continue
		plat_infos.append({
			"x": plat.position.x,
			"y": plat.position.y,
			"w": sz.x,
			"h": sz.y,
			"left": plat.position.x - sz.x * 0.5,
			"right": plat.position.x + sz.x * 0.5,
			"top_y": plat.position.y + sz.y * 0.5,
		})

	plat_infos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))

	# 1. Spawn safe curved collectible jump arcs ONLY over true open jump gaps (no bridge/conveyor spanning gap)
	var gap_arcs_spawned := 0
	for pi in range(plat_infos.size() - 1):
		if gap_arcs_spawned >= 2:
			break
		var p1: Dictionary = plat_infos[pi]
		var p2: Dictionary = plat_infos[pi + 1]
		var gap_start: float = float(p1["right"])
		var gap_end: float = float(p2["left"])
		var gap_w := gap_end - gap_start
		var dy := absf(float(p2["top_y"]) - float(p1["top_y"]))
		if gap_w >= 2.4 and gap_w <= 8.5 and dy <= 3.6:
			var mid_x := (gap_start + gap_end) * 0.5
			var base_y := maxf(float(p1["top_y"]), float(p2["top_y"])) + 0.85
			if _is_gap_bridged(gap_start, gap_end, base_y):
				continue
			if _is_spot_clear_of_traps(mid_x, base_y, gap_w * 0.5 + 0.8, 2.6) and not _has_overhead_platform(mid_x, base_y, 3.0):
				var peak_h := clampf(gap_w * 0.28, 1.15, 2.05)
				for k in range(5):
					var t := float(k) / 4.0
					var cx := lerpf(gap_start + 0.35, gap_end - 0.35, t)
					var cy := lerpf(float(p1["top_y"]) + 0.9, float(p2["top_y"]) + 0.9, t) + sin(t * PI) * peak_h
					var c := RealCoinScene.instantiate()
					c.position = Vector3(cx, cy, 0.0)
					loot_root.add_child(c)
				gap_arcs_spawned += 1

	# 2. Grounded horizontal coin lines & well-spaced '?' prize blocks on flat walkable surfaces
	var traps_root := get_node_or_null("Traps")
	var spawned_varied_trap := false
	var prize_blocks_spawned := 0
	var last_prize_x := -999.0
	for plat_idx in range(plat_infos.size()):
		var pi_d: Dictionary = plat_infos[plat_idx]
		var px: float = float(pi_d["x"])
		var pw: float = float(pi_d["w"])
		var top_y: float = float(pi_d["top_y"])
		if pw < 5.5:
			continue

		if plat_idx == 0:
			# Friendly grounded 3-coin horizontal welcome line only if all 3 spots are cleanly clear
			var line_ok := true
			for k in range(3):
				var cx: float = px + 1.6 + float(k) * 1.25
				if cx <= px - pw * 0.5 + 1.0 or cx >= px + pw * 0.5 - 1.0 or not _is_spot_clear_of_traps(cx, top_y, 2.2, 2.4) or _has_overhead_platform(cx, top_y, 2.2):
					line_ok = false
					break
			if line_ok:
				for k in range(3):
					var c := RealCoinScene.instantiate()
					c.position = Vector3(px + 1.6 + float(k) * 1.25, top_y + 1.10, 0.0)
					loot_root.add_child(c)
			var pb_x := _find_clear_x_on_platform(px, pw, top_y, 4.8, 5.2)
			if not is_nan(pb_x) and prize_blocks_spawned < 2 and absf(pb_x - last_prize_x) >= 16.0 and _is_spot_clear_of_traps(pb_x, top_y + 3.5, 4.5, 3.0):
				var pb := RealPrizeBlockScene.instantiate()
				pb.position = Vector3(pb_x, top_y + 3.5, 0.0)
				loot_root.add_child(pb)
				prize_blocks_spawned += 1
				last_prize_x = pb_x
		elif level_number <= 10 and not spawned_varied_trap and plat_idx >= 1 and traps_root != null and pw >= 8.0:
			# Ensure Levels 2-8 also feature geometry-matched non-curved CoinTrailTraps (Line / Vertical / Diamond)
			var tx := _find_clear_x_on_platform(px, pw, top_y, 4.5, 3.6)
			if not is_nan(tx) and not _has_overhead_platform(tx, top_y, 3.6):
				var ct := CoinTrailTrapScene.instantiate()
				var pat_idx: int = [1, 3, 2][(level_number + plat_idx) % 3] # 1=HORIZONTAL_LINE, 3=DIAMOND_CLUSTER, 2=VERTICAL_LINE
				ct.set("pattern", pat_idx)
				ct.set("trigger_mode", 1 if (level_number % 2 == 0) else 0) # Mix FIRST_COIN & LAST_COIN
				ct.set("spacing", 1.25)
				var y_off := 1.15 if pat_idx == 1 else (2.15 if pat_idx == 3 else 1.20)
				ct.position = Vector3(tx, top_y + y_off, 0.0)
				traps_root.add_child(ct)
				spawned_varied_trap = true
		elif plat_idx % 2 == 1:
			var c_x := _find_clear_x_on_platform(px, pw, top_y, 3.6, 2.4)
			if not is_nan(c_x):
				for k in range(3):
					var c := RealCoinScene.instantiate()
					c.position = Vector3(c_x - 1.2 + float(k) * 1.2, top_y + 1.10, 0.0)
					loot_root.add_child(c)
		elif prize_blocks_spawned < 2:
			var pb_x := _find_clear_x_on_platform(px, pw, top_y, 5.2, 5.2)
			if not is_nan(pb_x) and absf(pb_x - last_prize_x) >= 16.0 and _is_spot_clear_of_traps(pb_x, top_y + 3.5, 4.5, 3.0):
				var pb := RealPrizeBlockScene.instantiate()
				pb.position = Vector3(pb_x, top_y + 3.5, 0.0)
				loot_root.add_child(pb)
				prize_blocks_spawned += 1
				last_prize_x = pb_x

	_declutter_background_columns()


func _deduplicate_overlapping_blocks() -> void:
	if not is_inside_tree():
		return
	var kept_blocks: Array[Node3D] = []
	var kept_traps: Array[Node3D] = []
	# Check Traps first so handcrafted scene traps always take priority over procedural loot!
	for cname in ["Traps", "RealLoot"]:
		var cont := get_node_or_null(cname)
		if cont == null:
			continue
		for child in cont.get_children():
			if not (child is Node3D) or child.is_queued_for_deletion():
				continue
			var n3 := child as Node3D
			var sc: Script = n3.get_script()
			var sfile := sc.resource_path.get_file() if sc != null else ""
			if sfile == "real_coin.gd":
				continue
			var pos2 := Vector2(n3.global_position.x, n3.global_position.y)
			var is_q_block := (sfile == "copycat_block.gd" or sfile == "real_prize_block.gd" or sfile == "jump_toggle_block.gd")
			if is_q_block:
				var overlap := false
				for kb in kept_blocks:
					if pos2.distance_to(Vector2(kb.global_position.x, kb.global_position.y)) < 1.65:
						overlap = true
						break
				if overlap:
					n3.queue_free()
					continue
				kept_blocks.append(n3)
			else:
				var dup := false
				for kt in kept_traps:
					var ksc: Script = kt.get_script()
					var kfile := ksc.resource_path.get_file() if ksc != null else ""
					if kfile == sfile and pos2.distance_to(Vector2(kt.global_position.x, kt.global_position.y)) < 0.65:
						dup = true
						break
				if dup:
					n3.queue_free()
					continue
				kept_traps.append(n3)


func _declutter_background_columns() -> void:
	# Nudge any BiomeProps background column that lines up directly behind key '?' blocks, spawn, or goals
	var props_root := get_node_or_null("LivingWorkshop/BiomeProps")
	if props_root == null:
		return
	var focal_xs: Array[float] = []
	if player != null:
		focal_xs.append(player.global_position.x)
	for container_name in ["RealLoot", "Traps"]:
		var cont := get_node_or_null(container_name)
		if cont == null:
			continue
		for node in cont.get_children():
			if not (node is Node3D):
				continue
			var sc: Script = node.get_script()
			var sp := sc.resource_path if sc != null else ""
			if sp.ends_with("copycat_block.gd") or sp.ends_with("real_prize_block.gd") or sp.ends_with("real_goal.gd") or sp.ends_with("fake_goal.gd"):
				focal_xs.append((node as Node3D).global_position.x)

	for prop in props_root.get_children():
		if not (prop is Node3D):
			continue
		var p3 := prop as Node3D
		for fx in focal_xs:
			if absf(p3.position.x - fx) < 2.6:
				p3.position.x += 3.4 if p3.position.x >= fx else -3.4
				break


func _spawn_secret_stash() -> void:
	# Spawn a hidden Fake-Wall Secret Coin Stash in select stages (1, 2, 3, 5, 7, and every 5th stage)
	if not (level_number in [1, 2, 3, 5, 7] or (level_number % 5 == 0)):
		return
	var spawn_x := player.global_position.x if player != null else 0.0
	var spawn_y := player.global_position.y if player != null else 1.0
	var stash := Node3D.new()
	stash.name = "SecretStash_%d" % level_number
	stash.set_script(SecretStashScript)
	stash.set("secret_id", "secret_lvl_%d" % level_number)
	stash.set("bonus_coins", 35 + ((level_number - 1) / 10) * 10)
	# Tucked behind/above the starting ledge as a classic curiosity-rewarding false wall!
	stash.position = Vector3(spawn_x - 3.6, spawn_y + 1.8, 0.0)
	add_child(stash)

	# Viral Rage-Bait Cameos: Tax Collector Mega-Coin on even stages (2,4,6,8)
	var traps_root := get_node_or_null("Traps")
	if traps_root != null and level_number in [2, 4, 6, 8]:
		var tax := Area3D.new()
		tax.name = "TaxCollectorMegaCoin"
		tax.set_script(TaxCoinScript)
		tax.position = Vector3(spawn_x + 7.5, spawn_y + 2.4, 0.0)
		traps_root.add_child(tax)


func _collect_solid_floor_aabbs() -> Array[AABB]:
	var boxes: Array[AABB] = []
	var geo := get_node_or_null("Geometry")
	if geo == null:
		return boxes
	for child in geo.get_children():
		if not (child is StaticBody3D):
			continue
		var sb := child as StaticBody3D
		var found_mesh := false
		for sub in sb.get_children():
			if sub is MeshInstance3D and (sub as MeshInstance3D).mesh != null:
				var mi := sub as MeshInstance3D
				var local_aabb := mi.mesh.get_aabb()
				var world_aabb := mi.global_transform * local_aabb
				boxes.append(world_aabb)
				found_mesh = true
				break
		if not found_mesh:
			for sub in sb.get_children():
				if sub is CollisionShape3D and (sub as CollisionShape3D).shape is BoxShape3D:
					var cs := sub as CollisionShape3D
					var sz: Vector3 = (cs.shape as BoxShape3D).size
					var cpos := cs.global_position
					boxes.append(AABB(cpos - sz * 0.5, sz))
					break
	return boxes


func _collect_hazard_and_block_aabbs() -> Array[AABB]:
	var boxes: Array[AABB] = []
	var block_or_hazard := [
		"copycat_block.gd", "real_prize_block.gd", "jump_toggle_block.gd",
		"z_pop_wall.gd", "hazard_spike.gd", "rising_lava.gd", "laser_gate.gd"
	]
	for cname in ["Traps", "RealLoot"]:
		var cont := get_node_or_null(cname)
		if cont == null:
			continue
		for child in cont.get_children():
			if not (child is Node3D) or child.is_queued_for_deletion():
				continue
			var n3 := child as Node3D
			var sc: Script = n3.get_script()
			var sfile := sc.resource_path.get_file() if sc != null else ""
			if sfile == "coin_trail_trap.gd":
				for sub in n3.get_children():
					if sub is Area3D:
						var ap := (sub as Area3D).global_position
						boxes.append(AABB(ap - Vector3(0.55, 0.55, 0.5), Vector3(1.1, 1.1, 1.0)))
				continue
			if not (sfile in block_or_hazard):
				continue
			var added := false
			for sub in n3.find_children("*", "CollisionShape3D", true, false):
				var cs := sub as CollisionShape3D
				if cs.shape is BoxShape3D:
					var sz: Vector3 = (cs.shape as BoxShape3D).size
					boxes.append(AABB(cs.global_position - sz * 0.5, sz))
					added = true
			if not added:
				var fallback_sz := Vector3(1.5, 1.5, 1.8)
				boxes.append(AABB(n3.global_position - fallback_sz * 0.5, fallback_sz))
	return boxes


func _point_overlaps_any(gx: float, gy: float, boxes: Array[AABB], mx: float, my: float) -> bool:
	for box in boxes:
		if box.position.z > 0.6 or box.end.z < -0.6:
			continue
		if gx >= box.position.x - mx and gx <= box.end.x + mx and gy >= box.position.y - my and gy <= box.end.y + my:
			return true
	return false


func _is_gap_bridged(gap_start: float, gap_end: float, ref_y: float) -> bool:
	var traps_root := get_node_or_null("Traps")
	if traps_root == null:
		return false
	for t in traps_root.get_children():
		if not (t is Node3D):
			continue
		var sc: Script = t.get_script()
		var sf := sc.resource_path.get_file() if sc != null else ""
		if sf in ["shy_bridge.gd", "reverse_conveyor.gd", "moving_platform.gd", "crumble_platform.gd", "elastic_gap.gd"]:
			var tx := (t as Node3D).global_position.x
			var ty := (t as Node3D).global_position.y
			if tx >= gap_start - 2.0 and tx <= gap_end + 2.0 and absf(ty - ref_y) < 3.5:
				return true
	return false


func _collect_near_z0_prop_mesh_aabbs() -> Array[AABB]:
	var boxes: Array[AABB] = []
	for cname in ["LivingWorkshop", "Scenery", "Traps"]:
		var root_c := get_node_or_null(cname)
		if root_c == null:
			continue
		for mi_node in root_c.find_children("*", "MeshInstance3D", true, false):
			var mi := mi_node as MeshInstance3D
			if not mi.visible or mi.mesh == null or mi.is_queued_for_deletion():
				continue
			# Skip RealCoin / CoinTrailTrap / ArchitectNote / Shadow meshes
			var anc: Node = mi.get_parent()
			var skip := false
			while anc != null and anc != root_c:
				var sc: Script = anc.get_script()
				if sc != null:
					var sf := sc.resource_path.get_file()
					if sf in ["real_coin.gd", "coin_trail_trap.gd", "architect_note.gd", "secret_stash.gd", "gravity_zone.gd"]:
						skip = true
						break
				anc = anc.get_parent()
			if skip:
				continue
			if absf(mi.global_position.z) >= 1.2:
				continue
			var wa := mi.global_transform * mi.mesh.get_aabb()
			if wa.position.z <= 0.8 and wa.end.z >= -0.8:
				boxes.append(wa)
	return boxes


func _sanitize_all_coin_positions() -> void:
	if not is_inside_tree():
		return
	var solid_aabbs := _collect_solid_floor_aabbs()
	if solid_aabbs.is_empty():
		return

	# 1. Sanitize every CoinTrailTrap arc so no coin or saw clips overhead/floor geometry
	var traps_root := get_node_or_null("Traps")
	if traps_root != null:
		for t in traps_root.get_children():
			if t.has_method("enforce_clear_air"):
				t.call("enforce_clear_air", solid_aabbs)

	var hazard_aabbs := _collect_hazard_and_block_aabbs()
	var prop_mesh_aabbs := _collect_near_z0_prop_mesh_aabbs()
	var kept_coin_positions: Array[Vector2] = []

	# 2. Sanitize every standalone RealCoin against solid geometry, trap blocks, hazards, Z-near-0 meshes, & other coins
	for container_name in ["RealLoot", "Traps"]:
		var container := get_node_or_null(container_name)
		if container == null:
			continue
		for node in container.get_children():
			if not (node is Node3D) or node.is_queued_for_deletion():
				continue
			var sc: Script = node.get_script()
			if sc == null or not sc.resource_path.ends_with("real_coin.gd"):
				continue
			var coin := node as Node3D
			var gx := coin.global_position.x
			var gy := coin.global_position.y
			var mx := 0.50
			var my := 0.58
			for _pass in range(3):
				for hbox in hazard_aabbs:
					if hbox.position.z > 0.6 or hbox.end.z < -0.6:
						continue
					if gx >= hbox.position.x - mx and gx <= hbox.end.x + mx and gy >= hbox.position.y - my and gy <= hbox.end.y + my:
						gy = hbox.end.y + my + 0.14
				for pbox in prop_mesh_aabbs:
					if gx >= pbox.position.x - mx and gx <= pbox.end.x + mx and gy >= pbox.position.y - my and gy <= pbox.end.y + my:
						gy = pbox.end.y + my + 0.14
				for box in solid_aabbs:
					if box.position.z > 0.6 or box.end.z < -0.6:
						continue
					if gx >= box.position.x - mx and gx <= box.end.x + mx:
						if gy >= box.position.y - my and gy <= box.end.y + my:
							var mid_y := (box.position.y + box.end.y) * 0.5
							if gy >= mid_y:
								gy = box.end.y + my + 0.08
							else:
								gy = box.position.y - my - 0.08

			var too_close := false
			var p2 := Vector2(gx, gy)
			for kp in kept_coin_positions:
				if p2.distance_to(kp) < 0.72:
					too_close = true
					break
			if too_close or _point_overlaps_any(gx, gy, solid_aabbs, 0.36, 0.36) or _point_overlaps_any(gx, gy, hazard_aabbs, 0.36, 0.36) or _point_overlaps_any(gx, gy, prop_mesh_aabbs, 0.36, 0.36):
				coin.queue_free()
			else:
				coin.global_position = Vector3(gx, gy, 0.0)
				kept_coin_positions.append(p2)
