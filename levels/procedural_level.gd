extends LevelBase

## 100-Stage Parametric Twist Blueprint Builder for Stages 11–100.
## 12 distinct layout archetypes × 4 structural variants × 8 rule-breaking mutators × 13 trap types
## so every single stage in Worlds 2–10 has unique geometry, height profile, and surprise choreography.

const StageBlueprints := preload("res://levels/stage_blueprints.gd")

const SCENE_COIN_TRAIL := preload("res://traps/coin_trail_trap.tscn")
const SCRIPT_TAX_COIN := preload("res://traps/tax_collector_coin.gd")
const SCRIPT_RUNAWAY_CP := preload("res://traps/runaway_checkpoint.gd")
const SCRIPT_LASER_CRUSHER := preload("res://traps/laser_crusher.gd")
const SCRIPT_LIAR_SEESAW := preload("res://traps/liar_seesaw.gd")
const SCENE_SHY_BRIDGE := preload("res://traps/shy_bridge.tscn")
const SCENE_COPYCAT := preload("res://traps/copycat_block.tscn")
const SCENE_ELASTIC := preload("res://traps/elastic_gap.tscn")
const SCENE_ZPOP := preload("res://traps/z_pop_wall.tscn")
const SCENE_CONVEYOR := preload("res://traps/reverse_conveyor.tscn")
const SCENE_GRAVITY := preload("res://traps/gravity_zone.tscn")
const SCENE_MIMIC := preload("res://traps/shadow_mimic.tscn")
const SCENE_FAKE_CP := preload("res://traps/fake_checkpoint.tscn")
const SCENE_REAL_CP := preload("res://traps/real_checkpoint.tscn")
const SCENE_FAKE_GOAL := preload("res://traps/fake_goal.tscn")
const SCENE_REAL_GOAL := preload("res://traps/real_goal.tscn")
const SCENE_SPIKE := preload("res://traps/hazard_spike.tscn")
const SCENE_LAVA := preload("res://traps/rising_lava.tscn")
const SCENE_MOVING_PLAT := preload("res://traps/moving_platform.tscn")
const SCENE_BOUNCE_PAD := preload("res://traps/bounce_pad.tscn")
const SCENE_LASER_GATE := preload("res://traps/laser_gate.tscn")
const SCENE_JUMP_TOGGLE := preload("res://traps/jump_toggle_block.tscn")
const SCENE_CRUMBLE := preload("res://traps/crumble_platform.tscn")
const SCENE_SWITCH := preload("res://traps/stage_switch.tscn")

const WORLD_SKIES: Dictionary = {
	1: [Color(0.18, 0.56, 0.96), Color(0.72, 0.90, 1.0), Color(0.20, 0.36, 0.18)],
	2: [Color(0.14, 0.18, 0.26), Color(0.38, 0.42, 0.52), Color(0.10, 0.12, 0.16)],
	3: [Color(0.08, 0.04, 0.22), Color(0.26, 0.14, 0.48), Color(0.05, 0.03, 0.14)],
	4: [Color(0.03, 0.02, 0.08), Color(0.12, 0.06, 0.24), Color(0.02, 0.01, 0.05)],
	5: [Color(0.26, 0.38, 0.40), Color(0.76, 0.70, 0.50), Color(0.20, 0.22, 0.16)],
	6: [Color(0.18, 0.04, 0.02), Color(0.58, 0.16, 0.05), Color(0.24, 0.05, 0.02)],
	7: [Color(0.10, 0.28, 0.52), Color(0.68, 0.90, 1.0), Color(0.18, 0.32, 0.46)],
	8: [Color(0.03, 0.02, 0.14), Color(0.22, 0.06, 0.42), Color(0.02, 0.01, 0.08)],
	9: [Color(0.24, 0.50, 0.90), Color(0.94, 0.88, 1.0), Color(0.48, 0.60, 0.82)],
	10: [Color(0.14, 0.02, 0.08), Color(0.46, 0.10, 0.18), Color(0.10, 0.02, 0.05)],
}

var _blueprint: Dictionary = {}
var _survival_active: bool = false
var _survival_timer: float = 0.0
var _survival_unlocked: bool = false
var _survival_goal: Node3D


func _ready() -> void:
	level_number = GameManager.current_level
	_blueprint = StageBlueprints.get_blueprint(level_number)
	_generate_stage(level_number)
	_spawn_blueprint_sign()
	super._ready()
	_apply_stage_mutator()
	if hud != null and hud.has_method("set_stage_twist"):
		hud.call("set_stage_twist", str(_blueprint["title"]), str(_blueprint["twist_badge"]))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _survival_active:
		if not _survival_unlocked and player != null and not player.is_dead and not player.is_level_complete:
			if player.has_moved_since_spawn:
				_survival_timer -= delta
				if _survival_timer <= 0.0:
					_survival_unlocked = true
					if _survival_goal != null and _survival_goal.has_method("set_goal_revealed"):
						_survival_goal.call("set_goal_revealed", true)
					GameManager.play_sfx("checkpoint", 0.05, 1.15)
					GameManager.request_camera_shake(0.28, 0.22)
		if hud != null and hud.has_method("set_survival_countdown"):
			hud.call("set_survival_countdown", str(_blueprint.get("title", "")), _survival_timer, _survival_unlocked)


func _on_player_respawned() -> void:
	super._on_player_respawned()
	if _survival_active:
		_survival_unlocked = false
		_survival_timer = 10.0
		if _survival_goal != null and _survival_goal.has_method("set_goal_revealed"):
			_survival_goal.call("set_goal_revealed", false)
		if hud != null and hud.has_method("set_survival_countdown"):
			hud.call("set_survival_countdown", str(_blueprint.get("title", "")), _survival_timer, false)


func _apply_stage_mutator() -> void:
	var mut: String = str(_blueprint.get("mutator", "none"))
	if player != null:
		match mut:
			"invert_controls":
				player.invert_controls = true
			"moon_gravity":
				player.gravity_scale = 0.56
				player.jump_scale = 0.92
			"turbo_speed":
				player.speed_scale = 1.30
			"ice_floor":
				player.ice_friction_mode = true

	if mut == "dark_spotlight":
		var key_light := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
		if key_light != null:
			key_light.light_energy = 0.18
		var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world_env != null and world_env.environment != null:
			world_env.environment.ambient_light_energy = 0.14


func _spawn_blueprint_sign() -> void:
	var hint: String = str(_blueprint.get("sign_hint", ""))
	if hint.is_empty():
		return
	var note_inst := ArchitectNoteScene.instantiate()
	note_inst.name = "StageHintSign_%d" % level_number
	note_inst.position = Vector3(3.2, 0.0, 0.0)
	add_child(note_inst)
	if note_inst.has_method("setup_note"):
		note_inst.setup_note("stage_hint_%d" % level_number, hint)


func _generate_stage(lvl: int) -> void:
	var world_num: int = int(_blueprint["world"])
	var layout: String = str(_blueprint["layout"])
	var variant: int = int(_blueprint.get("variant", 0))
	var mut: String = str(_blueprint["mutator"])
	var is_boss: bool = bool(_blueprint["is_boss"])

	var rng := RandomNumberGenerator.new()
	rng.seed = lvl * 7919 + world_num * 313

	# Apply world sky
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null and world_env.environment.sky != null:
		var sm := world_env.environment.sky.sky_material as ProceduralSkyMaterial
		if sm != null:
			var sky_cols: Array = WORLD_SKIES.get(world_num, WORLD_SKIES[1])
			sm.sky_top_color = sky_cols[0]
			sm.sky_horizon_color = sky_cols[1]
			sm.ground_bottom_color = sky_cols[2]
			sm.ground_horizon_color = sky_cols[1]

	var geo := $Geometry as Node3D
	var traps := $Traps as Node3D
	var bg := $Scenery/Background as Node3D
	var fg := $Scenery/Foreground as Node3D
	var cam := get_node_or_null("GameCamera") as GameCamera

	var max_x := 60.0
	match layout:
		"troll_box":
			max_x = _build_troll_box(geo, traps, rng, variant, mut)
		"tower_climb":
			max_x = _build_tower_climb(geo, traps, cam, rng, variant, mut, world_num)
		"freefall_shaft":
			max_x = _build_freefall_shaft(geo, traps, cam, rng, variant, mut, world_num)
		"boomerang":
			max_x = _build_boomerang(geo, traps, rng, variant, mut, world_num)
		"survival_arena":
			max_x = _build_survival_arena(geo, traps, rng, variant, mut, world_num)
		"invisible_bridge":
			max_x = _build_invisible_bridge(geo, traps, rng, variant, mut, world_num)
		"behind_you":
			max_x = _build_behind_you(geo, traps, cam, rng, variant, mut, world_num)
		"gravity_inversion":
			max_x = _build_gravity_inversion(geo, traps, rng, variant, mut, world_num)
		"staircase_ascent":
			max_x = _build_staircase_ascent(geo, traps, cam, rng, variant, mut, world_num)
		"pit_hopper":
			max_x = _build_pit_hopper(geo, traps, rng, variant, mut, world_num)
		"double_cross":
			max_x = _build_double_cross(geo, traps, rng, variant, mut, world_num)
		"low_tunnel":
			max_x = _build_low_tunnel(geo, traps, rng, variant, mut, world_num)
		_:
			max_x = _build_gauntlet_sprint(geo, traps, rng, variant, mut, world_num, is_boss)

	if cam != null:
		cam.max_x = max_x

	_populate_scenery(bg, fg, max_x, world_num)


# 1. TROLL BOX — 4 structural variants (different bridge, balcony side, height, & traps!)
func _build_troll_box(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, variant: int, mut: String) -> float:
	var gap_w := 4.4 if variant in [0, 1] else 7.8
	var mid_y := 0.0 if variant % 2 == 0 else 1.2
	var balc_y := mid_y + 4.3
	_add_platform(geo, "Start", -3.0, 8.0, 0.0)
	var mid_x1 := 8.0 + gap_w
	var mid_x2 := mid_x1 + rng.randf_range(8.5, 11.0)
	_add_platform(geo, "MidFloor", mid_x1, mid_x2, mid_y)

	# Bridge across first gap varies by variant!
	if mut == "jump_toggle" or variant == 0:
		var jt := SCENE_JUMP_TOGGLE.instantiate()
		jt.block_size = Vector3(3.2, 0.65, 2.4)
		jt.position = Vector3(8.0 + gap_w * 0.5, mid_y * 0.5 - 0.325, 0.0)
		jt.starts_solid = true
		traps.add_child(jt)
	elif variant == 1:
		var sb := SCENE_SHY_BRIDGE.instantiate()
		sb.plank_count = 2
		sb.position = Vector3(8.0 + gap_w * 0.5, mid_y * 0.5 - 0.225, 0.0)
		traps.add_child(sb)
	elif variant == 2:
		var conv := SCENE_CONVEYOR.instantiate()
		conv.belt_length = 6.2
		conv.position = Vector3(8.0 + gap_w * 0.5, -0.25, 0.0)
		traps.add_child(conv)
	else:
		var el := SCENE_ELASTIC.instantiate()
		el.position = Vector3(11.0, -0.3, 0.0)
		traps.add_child(el)

	# Upper balcony clear of BouncePad at x = 6.2
	var bx1 := mid_x1 - 0.5
	var bx2 := mid_x2 + 1.0
	_add_platform(geo, "UpperBalcony", bx1, bx2, balc_y, 0.75, 2.4)

	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(6.2, 0.0, 0.0)
	bp.bounce_velocity = 18.8 + mid_y * 0.5
	traps.add_child(bp)

	# Distinct hazards on both lower and upper paths
	_spawn_on_plat_hazard(traps, (mid_x1 + mid_x2) * 0.5, mid_y, variant, rng)
	var u_lg := SCENE_LASER_GATE.instantiate()
	u_lg.position = Vector3((bx1 + bx2) * 0.5, balc_y, 0.0)
	u_lg.beam_height = 2.8
	u_lg.phase_offset = 0.65 * float(variant)
	traps.add_child(u_lg)

	# Goal Ledge
	var gx1 := mid_x2 + 2.8
	var gx2 := gx1 + 10.5
	var gy := 0.0 if variant in [0, 3] else 0.8
	_add_platform(geo, "GoalLedge", gx1, gx2, gy)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	if variant % 2 == 0:
		rg.position = Vector3(bx2 - 2.0, balc_y, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(gx2 - 2.5, gy, 0.0), Vector3(bx1 + 2.2, balc_y, 0.0)]
	else:
		rg.position = Vector3(gx2 - 2.5, gy, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(bx2 - 2.0, balc_y, 0.0), Vector3(gx2 - 2.5, gy, 0.0)]
	traps.add_child(rg)

	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.linked_real_goal_path = NodePath("../RealGoal")
	fg.position = Vector3(gx1 + 2.8, gy, 0.0)
	traps.add_child(fg)

	_spawn_coin_arc(traps, (bx1 + bx2) * 0.5, balc_y + 2.6, 3)
	return gx2


# 2. VERTICAL TOWER CLIMB — Varies tier count (4..6), lift types, & mirrored start direction
func _build_tower_climb(geo: Node3D, traps: Node3D, cam: GameCamera, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	ceiling_limit_y = 42.0
	if cam != null:
		cam.min_x = -7.0
		cam.max_y = 34.0

	_add_platform(geo, "TowerBase", -6.0, 15.0, 0.0)
	var tiers := 4 + (variant % 3) # 4, 5, or 6 tiers
	var step_h := 3.5 + float(variant % 2) * 0.25
	var y := 0.0
	var on_right := (variant % 2 == 0)

	for t in range(tiers):
		var next_y := y + step_h
		var use_elev := ((t + variant) % 2 == 1)
		if not use_elev:
			var bp := SCENE_BOUNCE_PAD.instantiate()
			bp.position = Vector3(9.2 if on_right else -0.2, y, 0.0)
			bp.bounce_velocity = 18.6
			traps.add_child(bp)
		else:
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.platform_size = Vector3(3.2, 0.55, 2.4)
			var start_y := 0.35 if t == 0 else (y - 0.275)
			mp.position = Vector3(4.5, start_y, 0.0)
			mp.move_offset = Vector3(0.0, maxf(1.5, next_y - 0.275 - start_y), 0.0)
			mp.move_speed = 1.65 + float(variant) * 0.12
			traps.add_child(mp)

		on_right = not on_right
		var lx1 := -6.0 if not on_right else 7.0
		var lx2 := 2.0 if not on_right else 15.0
		_add_platform(geo, "Tier_%d" % t, lx1, lx2, next_y, 0.85, 2.6)

		var safe_mid_x := (lx1 + lx2) * 0.5
		if t == tiers / 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(safe_mid_x, next_y, 0.0)
			traps.add_child(cp)
		elif mut == "jump_toggle" and t % 2 == 1:
			var jt := SCENE_JUMP_TOGGLE.instantiate()
			jt.block_size = Vector3(3.2, 0.65, 2.4)
			jt.position = Vector3(4.5, next_y - 0.325, 0.0)
			jt.starts_solid = (t % 4 == 1)
			traps.add_child(jt)
		else:
			_spawn_on_plat_hazard(traps, safe_mid_x + (-1.2 if not on_right else 1.2), next_y, t + variant + world_num, rng)

		_spawn_coin_arc(traps, 4.5, next_y + 1.3, 2)
		y = next_y

	var bp_top := SCENE_BOUNCE_PAD.instantiate()
	bp_top.position = Vector3(8.5 if on_right else 0.5, y, 0.0)
	bp_top.bounce_velocity = 18.8
	traps.add_child(bp_top)

	var summit_y := y + step_h
	var sx1 := -6.0 if on_right else 6.0
	var sx2 := 4.5 if on_right else 16.5
	_add_platform(geo, "SummitArena", sx1, sx2, summit_y)

	var has_fake := (variant % 2 == 0)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = has_fake
	rg.position = Vector3(sx2 - 2.2, summit_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(sx1 + 2.2, summit_y, 0.0), Vector3(sx2 - 2.2, summit_y, 0.0)]
	traps.add_child(rg)
	if has_fake:
		var fg := SCENE_FAKE_GOAL.instantiate()
		fg.goal_mode = 0
		fg.linked_real_goal_path = NodePath("../RealGoal")
		fg.position = Vector3(sx1 + 2.2, summit_y, 0.0)
		traps.add_child(fg)

	return 16.5


# 3. FREEFALL SHAFT — Varies drop count, chute offsets, & hazard mix
func _build_freefall_shaft(geo: Node3D, traps: Node3D, cam: GameCamera, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	var drops := 4 + (variant % 2) # 4 or 5 drops
	fall_limit_y = -12.0 - float(drops) * 4.5
	if cam != null:
		cam.min_x = -7.0
		cam.min_y = -6.0 - float(drops) * 4.5

	_add_platform(geo, "DropStart", -5.0, 5.5, 0.0)
	var cur_y := -4.2
	for i in range(drops):
		var right_side := ((i + variant) % 2 == 0)
		var x1 := 6.5 if right_side else -5.0
		var x2 := 15.5 if right_side else 4.0
		_add_platform(geo, "Catch_%d" % i, x1, x2, cur_y, 0.85, 2.6)

		var mid_x := (x1 + x2) * 0.5
		if i == 1:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(mid_x, cur_y, 0.0)
			traps.add_child(cp)
		elif (i + variant) % 3 == 0:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(mid_x + (1.4 if right_side else -1.4), cur_y, 0.0)
			lg.beam_height = 2.8
			lg.phase_offset = float(i) * 0.85
			traps.add_child(lg)
		elif (i + variant) % 3 == 1:
			var cr := SCENE_CRUMBLE.instantiate()
			cr.block_size = Vector3(2.4, 0.75, 2.4)
			cr.position = Vector3(5.25, cur_y - 0.375, 0.0)
			traps.add_child(cr)
		else:
			_spawn_on_plat_hazard(traps, mid_x, cur_y, i + world_num, rng)

		_spawn_coin_arc(traps, 5.25, cur_y + 1.8, 2)
		cur_y -= 4.2

	_add_platform(geo, "ShaftBottom", -6.0, 18.0, cur_y)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(14.5, cur_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(-3.0, cur_y, 0.0), Vector3(14.5, cur_y, 0.0)]
	traps.add_child(rg)

	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.linked_real_goal_path = NodePath("../RealGoal")
	fg.position = Vector3(6.5, cur_y, 0.0)
	traps.add_child(fg)
	return 18.0


# 4. BOOMERANG HEIST — Varied outbound bridges + varied return highway (solid vs sky-islands!)
func _build_boomerang(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	_add_platform(geo, "HomeBase", -6.5, 7.5, 0.0)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(-4.2, 0.0, 0.0)
	traps.add_child(rg)

	var cur_x := 7.5
	var seg_count := 3 + (variant % 2)
	for i in range(seg_count):
		var bridge_kind := (i + variant) % 4
		cur_x = _spawn_gap_bridge(traps, cur_x, 0.0, 0.0, bridge_kind)
		var pw := rng.randf_range(8.5, 10.5)
		_add_platform(geo, "BoomPlat_%d" % i, cur_x, cur_x + pw, 0.0)
		_spawn_on_plat_hazard(traps, cur_x + pw * 0.5, 0.0, i + variant + world_num, rng)
		cur_x += pw

	# Return path varies: solid overhead highway OR stepped crumbling sky-islands!
	if variant % 2 == 0:
		_add_platform(geo, "ReturnExpress", 9.0, cur_x - 1.5, 4.6, 0.75, 2.2)
		var ret_lg := SCENE_LASER_GATE.instantiate()
		ret_lg.position = Vector3((9.0 + cur_x - 1.5) * 0.5, 4.6, 0.0)
		ret_lg.beam_height = 2.8
		ret_lg.phase_offset = 0.8
		traps.add_child(ret_lg)
		_spawn_coin_arc(traps, (9.0 + cur_x - 1.5) * 0.5, 6.2, 5)
	else:
		var rx := cur_x - 4.0
		var ridx := 0
		while rx > 10.0:
			ridx += 1
			_add_platform(geo, "SkyRet_%d" % ridx, rx - 3.6, rx, 4.6, 0.7, 2.2)
			_spawn_coin_arc(traps, rx - 1.8, 5.8, 2)
			rx -= 7.2

	cur_x += 2.2
	_add_platform(geo, "KeyArena", cur_x, cur_x + 12.0, 0.0)
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(cur_x + 2.2, 0.0, 0.0)
	bp.bounce_velocity = 19.2
	traps.add_child(bp)

	var sw := SCENE_SWITCH.instantiate()
	sw.position = Vector3(cur_x + 8.5, 0.0, 0.0)
	sw.linked_goal_path = NodePath("../RealGoal")
	traps.add_child(sw)

	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(5.2, 0.0, 0.0), Vector3(-4.2, 0.0, 0.0)]

	return cur_x + 12.0


# 5. SURVIVAL ARENA — 4 COMPLETELY DIFFERENT ARENA ARCHITECTURES (never recycled!)
func _build_survival_arena(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, variant: int, mut: String, _world_num: int) -> float:
	_survival_active = true
	_survival_timer = 10.0
	_survival_unlocked = false

	var mimic := SCENE_MIMIC.instantiate()
	mimic.delay_seconds = 1.45
	traps.add_child(mimic)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true

	if variant == 0:
		# Variant A: Twin outer bounce pads + crumbling center bridge + upper balconies
		_add_platform(geo, "ArenaFloorLeft", -5.5, 6.0, 0.0)
		_add_platform(geo, "ArenaFloorRight", 14.0, 25.5, 0.0)
		for k in range(2):
			var cr := SCENE_CRUMBLE.instantiate()
			cr.block_size = Vector3(3.2, 0.75, 2.5)
			cr.position = Vector3(8.1 + float(k) * 3.8, -0.375, 0.0)
			cr.shake_duration = 0.55
			traps.add_child(cr)
		_add_platform(geo, "UpperLeft", -0.5, 6.2, 4.2, 0.75, 2.4)
		_add_platform(geo, "UpperRight", 13.8, 20.5, 4.2, 0.75, 2.4)
		for bx in [-3.6, 23.6]:
			var bp := SCENE_BOUNCE_PAD.instantiate()
			bp.position = Vector3(bx, 0.0, 0.0)
			bp.bounce_velocity = 18.5
			traps.add_child(bp)
		for lx in [5.2, 14.8]:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(lx, 0.0, 0.0)
			lg.beam_height = 2.9
			lg.phase_offset = 0.0 if lx < 10.0 else 1.25
			traps.add_child(lg)
		var mp := SCENE_MOVING_PLAT.instantiate()
		mp.platform_size = Vector3(3.0, 0.55, 2.2)
		mp.position = Vector3(8.4, 4.2 - 0.275, 0.0)
		mp.move_offset = Vector3(3.2, 0.0, 0.0)
		mp.move_speed = 1.85
		traps.add_child(mp)
		rg.position = Vector3(18.0, 4.2, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(2.0, 4.2, 0.0), Vector3(18.0, 4.2, 0.0)]
		traps.add_child(rg)
		_survival_goal = rg
		_spawn_coin_arc(traps, 10.0, 5.8, 4)
		return 25.5

	elif variant == 1:
		# Variant B: 3-Tier Pyramid Island Arena with twin vertical elevators!
		_add_platform(geo, "PyrBase", -5.0, 23.0, 0.0)
		_add_platform(geo, "PyrMid", 4.0, 14.0, 3.8, 0.75, 2.4)
		_add_platform(geo, "PyrTop", 6.5, 11.5, 7.6, 0.75, 2.4)
		for side_x in [-2.8, 20.8]:
			var bp := SCENE_BOUNCE_PAD.instantiate()
			bp.position = Vector3(side_x, 0.0, 0.0)
			bp.bounce_velocity = 19.2
			traps.add_child(bp)
		var bp_mid := SCENE_BOUNCE_PAD.instantiate()
		bp_mid.position = Vector3(4.8, 3.8, 0.0)
		bp_mid.bounce_velocity = 18.0
		traps.add_child(bp_mid)
		var sp := SCENE_SPIKE.instantiate()
		sp.spike_count = 3
		sp.position = Vector3(9.0, 0.0, 0.0)
		traps.add_child(sp)
		var lg := SCENE_LASER_GATE.instantiate()
		lg.position = Vector3(12.2, 3.8, 0.0)
		lg.beam_height = 2.8
		traps.add_child(lg)
		rg.position = Vector3(9.0, 7.6, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(17.5, 0.0, 0.0), Vector3(9.0, 7.6, 0.0)]
		traps.add_child(rg)
		_survival_goal = rg
		_spawn_coin_arc(traps, 9.0, 9.2, 3)
		return 23.0

	elif variant == 2:
		# Variant C: Gravity-Flip Dual Floor/Ceiling Arena!
		_add_platform(geo, "GravFloor", -5.0, 22.0, 0.0)
		_add_platform(geo, "GravCeil", -2.0, 20.0, 8.8)
		var gz := SCENE_GRAVITY.instantiate()
		gz.zone_size = Vector3(10.0, 8.0, 3.0)
		gz.position = Vector3(9.5, 4.4, 0.0)
		traps.add_child(gz)
		var sp_bot := SCENE_SPIKE.instantiate()
		sp_bot.spike_count = 3
		sp_bot.position = Vector3(9.5, 0.0, 0.0)
		traps.add_child(sp_bot)
		var sp_top := SCENE_SPIKE.instantiate()
		sp_top.spike_count = 3
		sp_top.upside_down = true
		sp_top.position = Vector3(14.5, 7.8, 0.0)
		traps.add_child(sp_top)
		rg.position = Vector3(18.5, 0.0, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(-2.5, 0.0, 0.0), Vector3(18.5, 0.0, 0.0)]
		traps.add_child(rg)
		_survival_goal = rg
		_spawn_coin_arc(traps, 9.5, 4.5, 4)
		return 22.0

	else:
		# Variant D: Conveyor Pit + Jump-Toggle Sky Refuge Arena!
		_add_platform(geo, "ConvLeft", -5.0, 5.5, 0.0)
		_add_platform(geo, "ConvRight", 14.5, 24.5, 0.0)
		var conv := SCENE_CONVEYOR.instantiate()
		conv.belt_length = 8.4
		conv.position = Vector3(10.0, -0.25, 0.0)
		traps.add_child(conv)
		for k in range(3):
			var jt := SCENE_JUMP_TOGGLE.instantiate()
			jt.block_size = Vector3(3.4, 0.65, 2.4)
			jt.position = Vector3(4.0 + float(k) * 6.0, 3.6 - 0.325, 0.0)
			jt.starts_solid = (k % 2 == 0)
			traps.add_child(jt)
		var bp := SCENE_BOUNCE_PAD.instantiate()
		bp.position = Vector3(-3.0, 0.0, 0.0)
		bp.bounce_velocity = 18.2
		traps.add_child(bp)
		var bp2 := SCENE_BOUNCE_PAD.instantiate()
		bp2.position = Vector3(22.0, 0.0, 0.0)
		bp2.bounce_velocity = 18.2
		traps.add_child(bp2)
		rg.position = Vector3(19.0, 0.0, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(-1.5, 0.0, 0.0), Vector3(19.0, 0.0, 0.0)]
		traps.add_child(rg)
		_survival_goal = rg
		_spawn_coin_arc(traps, 10.0, 5.2, 4)
		return 24.5


# 6. INVISIBLE BRIDGE — Varies flat chasm vs ascending invisible stairs!
func _build_invisible_bridge(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)

	var end_y := 0.0
	if variant % 2 == 0:
		# Flat 15-unit glass bridge
		_add_invisible_slab(9.0, 24.0, 0.0)
		var bp := SCENE_BOUNCE_PAD.instantiate()
		bp.position = Vector3(7.0, 0.0, 0.0)
		bp.bounce_velocity = 18.0
		traps.add_child(bp)
		var sb := SCENE_SHY_BRIDGE.instantiate()
		sb.plank_count = 5
		sb.position = Vector3(16.5, 3.8, 0.0)
		traps.add_child(sb)
		_spawn_coin_arc(traps, 16.5, 1.3, 4)
	else:
		# Ascending invisible 3-step staircase up to y = 3.0!
		_add_invisible_slab(9.0, 14.5, 0.8)
		_add_invisible_slab(14.0, 19.5, 1.9)
		_add_invisible_slab(19.0, 24.5, 3.0)
		end_y = 3.0
		_spawn_coin_arc(traps, 16.5, 3.4, 4)

	_add_platform(geo, "Landing", 24.0, 39.0, end_y)
	_spawn_on_plat_hazard(traps, 29.5, end_y, variant + world_num, rng)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(36.0, end_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(26.5, end_y, 0.0), Vector3(36.0, end_y, 0.0)]
	traps.add_child(rg)
	return 39.0


# 7. BEHIND YOU BETRAYAL — Varied secret left path (crumble / elevator / jump-toggle / bounce climb!)
func _build_behind_you(geo: Node3D, traps: Node3D, cam: GameCamera, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	if cam != null:
		cam.min_x = -26.0

	_add_platform(geo, "Start", -4.0, 9.0, 0.0)

	# Decoy RIGHT path
	_add_platform(geo, "DecoyRight1", 11.8, 25.0, 0.0)
	_spawn_on_plat_hazard(traps, 16.2, 0.0, variant + 1, rng)
	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.position = Vector3(22.0, 0.0, 0.0)
	traps.add_child(fg)

	# Secret LEFT path varies by variant!
	var left_y := 0.5
	if variant == 0:
		var cr := SCENE_CRUMBLE.instantiate()
		cr.block_size = Vector3(3.8, 0.75, 2.5)
		cr.position = Vector3(-7.7, -0.125, 0.0)
		traps.add_child(cr)
	elif variant == 1:
		var mp := SCENE_MOVING_PLAT.instantiate()
		mp.platform_size = Vector3(3.2, 0.55, 2.4)
		mp.position = Vector3(-9.2, -0.15, 0.0)
		mp.move_offset = Vector3(3.0, 0.0, 0.0)
		mp.move_speed = 1.75
		traps.add_child(mp)
	elif variant == 2:
		var jt := SCENE_JUMP_TOGGLE.instantiate()
		jt.block_size = Vector3(3.6, 0.65, 2.4)
		jt.position = Vector3(-7.7, -0.1, 0.0)
		jt.starts_solid = true
		traps.add_child(jt)
	else:
		left_y = 3.8
		var bp := SCENE_BOUNCE_PAD.instantiate()
		bp.position = Vector3(-2.6, 0.0, 0.0)
		bp.bounce_velocity = 18.8
		traps.add_child(bp)

	_add_platform(geo, "SecretLeft", -25.0, -11.4, left_y)
	_spawn_on_plat_hazard(traps, -16.0, left_y, variant + world_num, rng)
	_spawn_coin_arc(traps, -16.0, left_y + 2.4, 3)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(-22.2, left_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(-13.0, left_y, 0.0), Vector3(-22.2, left_y, 0.0)]
	traps.add_child(rg)
	return 25.0


# 8. GRAVITY INVERSION — Ceiling-walk stage with inverted spikes & coin traps!
func _build_gravity_inversion(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, variant: int, mut: String, _world_num: int) -> float:
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)
	var cur_x := 9.0
	var flips := 2 + (variant % 2) # 2 or 3 gravity tunnels

	for f in range(flips):
		var gw := 15.0
		var gz := SCENE_GRAVITY.instantiate()
		gz.zone_size = Vector3(gw, 11.5, 3.0)
		gz.position = Vector3(cur_x + gw * 0.5, 4.5, 0.0)
		traps.add_child(gz)

		_add_platform(geo, "GravCeil_%d" % f, cur_x - 0.5, cur_x + gw + 0.5, 9.4)
		if f % 2 == 0:
			var inv_sp := SCENE_SPIKE.instantiate()
			inv_sp.spike_count = 3
			inv_sp.upside_down = true
			inv_sp.position = Vector3(cur_x + gw * 0.5, 8.4, 0.0)
			traps.add_child(inv_sp)
		else:
			var inv_c := SCENE_COIN_TRAIL.instantiate()
			inv_c.inverted = true
			inv_c.set("pattern", 1) # HORIZONTAL_LINE along flat ceiling
			inv_c.set("spacing", 1.3)
			inv_c.position = Vector3(cur_x + gw * 0.5, 7.6, 0.0)
			traps.add_child(inv_c)

		cur_x += gw + 1.2
		_add_platform(geo, "GravRest_%d" % f, cur_x, cur_x + 9.0, 0.0)
		if f == 0:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(cur_x + 4.5, 0.0, 0.0)
			traps.add_child(cp)
		_spawn_coin_arc(traps, cur_x + 4.5, 2.2, 3)
		cur_x += 9.0

	cur_x += 2.5
	_add_platform(geo, "GravEnd", cur_x, cur_x + 15.0, 0.0)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(cur_x + 11.5, 0.0, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(cur_x + 3.5, 0.0, 0.0), Vector3(cur_x + 11.5, 0.0, 0.0)]
	traps.add_child(rg)
	return cur_x + 15.0


# 9. STAIRCASE ASCENT — Diagonal mountain climb up to y = +14 with bounce chains & summit boss!
func _build_staircase_ascent(geo: Node3D, traps: Node3D, cam: GameCamera, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	ceiling_limit_y = 32.0
	if cam != null:
		cam.max_y = 24.0

	_add_platform(geo, "Start", -4.0, 9.0, 0.0)
	var cur_x := 9.0
	var cur_y := 0.0
	var steps := 5 + (variant % 2)

	for s in range(steps):
		var climb := 2.4 if s % 2 == 0 else 3.4
		if climb > 2.8:
			var bp := SCENE_BOUNCE_PAD.instantiate()
			bp.position = Vector3(cur_x - 1.6, cur_y, 0.0)
			bp.bounce_velocity = 18.6
			traps.add_child(bp)
			cur_x += 3.2
		else:
			cur_x += 2.4
		cur_y += climb
		var pw := rng.randf_range(7.5, 10.0)
		_add_platform(geo, "Stair_%d" % s, cur_x, cur_x + pw, cur_y)
		if s == steps / 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(cur_x + pw * 0.5, cur_y, 0.0)
			traps.add_child(cp)
		else:
			_spawn_on_plat_hazard(traps, cur_x + pw * 0.48, cur_y, s + variant + world_num, rng)
		_spawn_coin_arc(traps, cur_x + pw * 0.5, cur_y + 2.4, 2)
		cur_x += pw

	cur_x += 2.6
	_add_platform(geo, "PeakArena", cur_x, cur_x + 16.0, cur_y)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(cur_x + 12.8, cur_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(cur_x + 4.0, cur_y, 0.0), Vector3(cur_x + 12.8, cur_y, 0.0)]
	traps.add_child(rg)

	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.linked_real_goal_path = NodePath("../RealGoal")
	fg.position = Vector3(cur_x + 5.5, cur_y, 0.0)
	traps.add_child(fg)
	return cur_x + 16.0


# 10. PIT HOPPER — Precision tiny-island chain over deep abyss!
func _build_pit_hopper(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, variant: int, mut: String, _world_num: int) -> float:
	_add_platform(geo, "Start", -4.0, 8.0, 0.0)
	var cur_x := 8.0
	var cur_y := 0.0
	var hops := 7 + (variant % 2)

	for h in range(hops):
		cur_y = clampf(cur_y + rng.randf_range(-1.1, 1.1), -2.0, 4.5)
		var kind := (h + variant) % 4
		if kind == 0:
			var cr := SCENE_CRUMBLE.instantiate()
			cr.block_size = Vector3(3.4, 0.75, 2.4)
			cr.position = Vector3(cur_x + 3.4, cur_y - 0.375, 0.0)
			traps.add_child(cr)
			cur_x += 6.8
		elif kind == 1:
			var jt := SCENE_JUMP_TOGGLE.instantiate()
			jt.block_size = Vector3(3.4, 0.65, 2.4)
			jt.position = Vector3(cur_x + 3.4, cur_y - 0.325, 0.0)
			jt.starts_solid = (h % 2 == 0)
			traps.add_child(jt)
			cur_x += 6.8
		elif kind == 2:
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.platform_size = Vector3(3.2, 0.55, 2.4)
			mp.position = Vector3(cur_x + 2.8, cur_y - 0.275, 0.0)
			mp.move_offset = Vector3(4.2, 0.0, 0.0)
			mp.move_speed = 1.85
			traps.add_child(mp)
			cur_x += 9.8
		else:
			cur_x += 2.6
			_add_platform(geo, "TinyIsle_%d" % h, cur_x, cur_x + 4.2, cur_y)
			if h == hops / 2:
				var cp := SCENE_REAL_CP.instantiate()
				cp.position = Vector3(cur_x + 2.1, cur_y, 0.0)
				traps.add_child(cp)
			cur_x += 4.2
		_spawn_coin_arc(traps, cur_x - 2.0, cur_y + 1.8, 2)

	cur_x += 2.6
	_add_platform(geo, "HopEnd", cur_x, cur_x + 13.0, cur_y)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(cur_x + 9.5, cur_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(cur_x + 3.0, cur_y, 0.0), Vector3(cur_x + 9.5, cur_y, 0.0)]
	traps.add_child(rg)
	return cur_x + 13.0


# 11. DOUBLE CROSS — Split high/low paths with key switch vs fake-checkpoint trap!
func _build_double_cross(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int) -> float:
	_add_platform(geo, "Start", -4.0, 9.5, 0.0)
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(7.5, 0.0, 0.0)
	bp.bounce_velocity = 18.8
	traps.add_child(bp)

	# Low road (x = 12..34, y = 0.0) and High road (x = 12..34, y = 4.6)
	_add_platform(geo, "LowRoad", 12.0, 34.0, 0.0)
	_add_platform(geo, "HighRoad", 12.0, 34.0, 4.6, 0.75, 2.4)

	_spawn_on_plat_hazard(traps, 19.0, 0.0, variant + 1, rng)
	_spawn_on_plat_hazard(traps, 20.0, 4.6, variant + world_num, rng)

	# Key switch is on HighRoad (even variant) or LowRoad (odd variant); opposite road has a FakeCheckpoint!
	var key_on_high := (variant % 2 == 0)
	var sw := SCENE_SWITCH.instantiate()
	sw.position = Vector3(30.5, 4.6 if key_on_high else 0.0, 0.0)
	sw.linked_goal_path = NodePath("../RealGoal")
	traps.add_child(sw)

	var fcp := SCENE_FAKE_CP.instantiate()
	fcp.trap_mode = variant % 2
	fcp.position = Vector3(29.5, 0.0 if key_on_high else 4.6, 0.0)
	traps.add_child(fcp)

	_add_platform(geo, "CrossEnd", 36.8, 50.0, 0.0)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(46.0, 0.0, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(39.5, 0.0, 0.0), Vector3(46.0, 0.0, 0.0)]
	traps.add_child(rg)
	_spawn_coin_arc(traps, 24.0, 6.2, 4)
	return 50.0


# 12. TIGHT LOW-CEILING TUNNEL — Claustrophobic short-hop corridor with overhead ceiling & lasers!
func _build_low_tunnel(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, variant: int, mut: String, _world_num: int) -> float:
	_add_platform(geo, "TunnelEntry", -4.0, 9.0, 0.0)
	var cur_x := 9.0
	var segs := 4

	for s in range(segs):
		# Crumbling or solid tunnel floor + tight low ceiling slab at y_top = 4.4 (bottom at 3.4 -> 3.4u headroom!)
		if s % 2 == 1:
			var cr := SCENE_CRUMBLE.instantiate()
			cr.block_size = Vector3(3.8, 0.75, 2.5)
			cr.position = Vector3(cur_x + 2.8, -0.375, 0.0)
			traps.add_child(cr)
			cur_x += 5.8
		else:
			cur_x += 2.2

		var pw := 10.5
		_add_platform(geo, "TunnelFloor_%d" % s, cur_x, cur_x + pw, 0.0)
		_add_platform(geo, "TunnelRoof_%d" % s, cur_x - 1.0, cur_x + pw + 1.0, 4.4, 1.0, 2.8)

		if s == 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(cur_x + pw * 0.5, 0.0, 0.0)
			traps.add_child(cp)
		elif (s + variant) % 2 == 0:
			var sp := SCENE_SPIKE.instantiate()
			sp.spike_count = 2
			sp.position = Vector3(cur_x + pw * 0.48, 0.0, 0.0)
			traps.add_child(sp)
		else:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(cur_x + pw * 0.5, 0.0, 0.0)
			lg.beam_height = 2.6
			lg.phase_offset = float(s) * 0.75
			traps.add_child(lg)
		_spawn_coin_arc(traps, cur_x + pw * 0.5, 1.8, 3)
		cur_x += pw

	cur_x += 2.4
	_add_platform(geo, "TunnelExit", cur_x, cur_x + 16.0, 0.0)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(cur_x + 12.8, 0.0, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(cur_x + 3.5, 0.0, 0.0), Vector3(cur_x + 12.8, 0.0, 0.0)]
	traps.add_child(rg)

	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.linked_real_goal_path = NodePath("../RealGoal")
	fg.position = Vector3(cur_x + 5.5, 0.0, 0.0)
	traps.add_child(fg)
	return cur_x + 16.0


# 13. COMBO SPRINT GAUNTLET — Draws from all bridge & hazard types with safe boss arena!
func _build_gauntlet_sprint(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, variant: int, mut: String, world_num: int, is_boss: bool) -> float:
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)
	var cur_x := 9.0
	var cur_y := 0.0

	var lava_node: Node3D = null
	if world_num == 6:
		var lava := SCENE_LAVA.instantiate()
		lava.position = Vector3(50.0, -4.5, 0.0)
		lava.width = 200.0
		lava.start_y = -4.5
		lava.max_y = 4.0
		lava.rise_speed = 0.24
		traps.add_child(lava)
		lava_node = lava

	if world_num in [4, 10]:
		var mimic := SCENE_MIMIC.instantiate()
		mimic.delay_seconds = 2.1
		traps.add_child(mimic)

	var segs := 6 if is_boss else 5
	for seg in range(segs):
		var next_y := clampf(cur_y + (1.0 if world_num == 6 else rng.randf_range(-0.9, 1.0)), -1.5, 8.5 if world_num == 6 else 5.0)
		var bridge_kind := (seg + variant + rng.randi_range(0, 3)) % 5
		if mut == "jump_toggle" and seg % 2 == 0:
			bridge_kind = 0
		elif mut == "crumbling_chase":
			bridge_kind = 1
		cur_x = _spawn_gap_bridge(traps, cur_x, cur_y, next_y, bridge_kind)

		cur_y = next_y
		var pw := rng.randf_range(9.2, 11.4)
		_add_platform(geo, "SprintPlat_%d" % seg, cur_x, cur_x + pw, cur_y)
		if seg == segs / 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(cur_x + pw * 0.5, cur_y, 0.0)
			traps.add_child(cp)
		else:
			_spawn_on_plat_hazard(traps, cur_x + pw * 0.48, cur_y, seg + variant + world_num, rng, world_num in [4, 10])
		_spawn_coin_arc(traps, cur_x + pw * 0.5, cur_y + 2.8, 3)
		cur_x += pw

	cur_x += 2.6
	var arena_w := 24.0 if is_boss else 16.0
	_add_platform(geo, "EndArena", cur_x, cur_x + arena_w, cur_y)

	# Keep RisingLava thrilling right beneath the final arena without ever submerging the boss/goal!
	if lava_node != null:
		lava_node.position.x = (cur_x + arena_w) * 0.5
		lava_node.set("width", cur_x + arena_w + 40.0)
		lava_node.set("max_y", cur_y - 2.2)

	if is_boss:
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.starts_hidden = true
		rg.position = Vector3(cur_x + arena_w - 3.5, cur_y, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(cur_x + 13.0, cur_y, 0.0), Vector3(cur_x + arena_w - 3.5, cur_y, 0.0)]
		traps.add_child(rg)

		var fg_boss := SCENE_FAKE_GOAL.instantiate()
		fg_boss.name = "FakeGoalBoss"
		fg_boss.goal_mode = 1
		fg_boss.trigger_distance = 4.2
		fg_boss.linked_real_goal_path = NodePath("../RealGoal")
		fg_boss.position = Vector3(cur_x + 6.5, cur_y, 0.0)
		traps.add_child(fg_boss)
	else:
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.position = Vector3(cur_x + arena_w - 3.8, cur_y, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(cur_x + 4.5, cur_y, 0.0), Vector3(cur_x + arena_w - 3.8, cur_y, 0.0)]
		traps.add_child(rg)

	return cur_x + arena_w - 2.0


func _spawn_gap_bridge(traps: Node3D, cur_x: float, cur_y: float, next_y: float, kind: int) -> float:
	var by := (cur_y + next_y) * 0.5
	match kind % 5:
		0: # JumpToggle pair
			for k in range(2):
				var jt := SCENE_JUMP_TOGGLE.instantiate()
				jt.block_size = Vector3(3.6, 0.65, 2.4)
				jt.position = Vector3(cur_x + 2.8 + float(k) * 5.0, by - 0.325, 0.0)
				jt.starts_solid = (k == 0)
				traps.add_child(jt)
			return cur_x + 10.6
		1: # Crumble pair
			for k in range(2):
				var cr := SCENE_CRUMBLE.instantiate()
				cr.block_size = Vector3(3.6, 0.75, 2.5)
				cr.position = Vector3(cur_x + 2.8 + float(k) * 4.8, by - 0.375, 0.0)
				traps.add_child(cr)
			return cur_x + 10.4
		2: # Hover MovingPlatform
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.platform_size = Vector3(3.4, 0.55, 2.4)
			mp.position = Vector3(cur_x + 2.6, by - 0.275, 0.0)
			mp.move_offset = Vector3(5.0, 0.0, 0.0)
			mp.move_speed = 1.7
			traps.add_child(mp)
			return cur_x + 10.2
		3: # Reverse Conveyor
			var conv := SCENE_CONVEYOR.instantiate()
			conv.belt_length = 7.4
			conv.position = Vector3(cur_x + 4.8, by - 0.25, 0.0)
			traps.add_child(conv)
			return cur_x + 9.6
		_: # ShyBridge
			var sb := SCENE_SHY_BRIDGE.instantiate()
			sb.plank_count = 3
			sb.position = Vector3(cur_x + 3.6, by - 0.225, 0.0)
			traps.add_child(sb)
			return cur_x + 7.2


func _spawn_on_plat_hazard(traps: Node3D, x: float, y: float, seed_idx: int, rng: RandomNumberGenerator, gentle_laser: bool = false) -> void:
	match seed_idx % 9:
		0:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(x, y, 0.0)
			lg.beam_height = 2.8
			lg.phase_offset = float(seed_idx) * 0.7
			if gentle_laser:
				lg.on_duration = 1.0
				lg.off_duration = 1.75
			traps.add_child(lg)
		1:
			var zp := SCENE_ZPOP.instantiate()
			zp.position = Vector3(x, y + 1.4, 0.0)
			traps.add_child(zp)
		2:
			var sp := SCENE_SPIKE.instantiate()
			sp.spike_count = 3
			sp.position = Vector3(x, y, 0.0)
			traps.add_child(sp)
		3:
			var ct := SCENE_COIN_TRAIL.instantiate()
			var pat: int = 1 if (rng.randi() % 2 == 0) else 3 # HORIZONTAL_LINE or DIAMOND_CLUSTER on flat ground
			ct.set("pattern", pat)
			ct.set("trigger_mode", rng.randi() % 2)
			ct.set("spacing", 1.25)
			ct.position = Vector3(x, y + (1.15 if pat == 1 else 2.15), 0.0)
			traps.add_child(ct)
		4:
			var fcp := SCENE_FAKE_CP.instantiate()
			fcp.trap_mode = rng.randi() % 2
			fcp.position = Vector3(x, y, 0.0)
			traps.add_child(fcp)
		5:
			var lc := Node3D.new()
			lc.name = "LaserCrusher_%d" % int(x)
			lc.set_script(SCRIPT_LASER_CRUSHER)
			lc.position = Vector3(x, y + 6.0, 0.0)
			traps.add_child(lc)
		6:
			var tax := Area3D.new()
			tax.name = "TaxCoin_%d" % int(x)
			tax.set_script(SCRIPT_TAX_COIN)
			tax.position = Vector3(x, y + 2.2, 0.0)
			traps.add_child(tax)
		7:
			var rcp := Node3D.new()
			rcp.name = "RunawayCP_%d" % int(x)
			rcp.set_script(SCRIPT_RUNAWAY_CP)
			rcp.position = Vector3(x, y, 0.0)
			traps.add_child(rcp)
		_:
			var cc := SCENE_COPYCAT.instantiate()
			cc.position = Vector3(x, y + 3.5, 0.0)
			traps.add_child(cc)


func _add_invisible_slab(x1: float, x2: float, y_top: float) -> void:
	var w := x2 - x1
	var glass := StaticBody3D.new()
	glass.name = "InvisibleBridge_%d" % int(x1)
	glass.position = Vector3((x1 + x2) * 0.5, y_top - 0.5, 0.0)
	glass.collision_layer = 1
	glass.collision_mask = 0
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new()
	gsh.size = Vector3(w + 0.2, 1.0, 2.8)
	gcol.shape = gsh
	glass.add_child(gcol)

	var glint_mat := StandardMaterial3D.new()
	glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glint_mat.albedo_color = Color(0.7, 0.95, 1.0, 0.14)
	glint_mat.emission_enabled = true
	glint_mat.emission = Color(0.5, 0.9, 1.0)
	glint_mat.emission_energy_multiplier = 0.4
	var gm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.08, 2.4)
	bm.material = glint_mat
	gm.mesh = bm
	gm.position = Vector3(0.0, 0.46, 0.0)
	glass.add_child(gm)
	add_child(glass)


func _spawn_coin_arc(parent: Node3D, center_x: float, base_y: float, count: int, curved: bool = false) -> void:
	for i in range(count):
		var c := RealCoinScene.instantiate()
		var off := (float(i) - float(count - 1) * 0.5) * 1.35
		var arc_y := cos((float(i) / maxf(1.0, float(count - 1)) - 0.5) * PI) * 0.75 if curved else 0.0
		c.position = Vector3(center_x + off, base_y + arc_y, 0.0)
		parent.add_child(c)


func _add_platform(geo: Node3D, p_name: String, x1: float, x2: float, y_top: float, thickness: float = 1.0, depth: float = 2.8) -> void:
	var w := x2 - x1
	var body := StaticBody3D.new()
	body.name = p_name
	body.position = Vector3((x1 + x2) * 0.5, y_top - thickness * 0.5, 0.0)
	body.collision_layer = 1
	body.collision_mask = 0

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, thickness, depth)
	col.shape = sh
	body.add_child(col)

	var main_m := MeshInstance3D.new()
	main_m.name = "MainMesh"
	var bm := BoxMesh.new()
	bm.size = Vector3(w, thickness, depth)
	main_m.mesh = bm
	body.add_child(main_m)

	var top_m := MeshInstance3D.new()
	top_m.name = "TopTrim"
	var tm := BoxMesh.new()
	tm.size = Vector3(w + 0.06, 0.22, depth + 0.08)
	top_m.mesh = tm
	top_m.position = Vector3(0.0, thickness * 0.5 - 0.08, 0.0)
	body.add_child(top_m)

	geo.add_child(body)


func _populate_scenery(_bg: Node3D, fg: Node3D, max_x: float, world_num: int) -> void:
	var cyl_m := CylinderMesh.new()
	cyl_m.top_radius = 0.25
	cyl_m.bottom_radius = 0.45
	cyl_m.height = 1.0
	var prism_m := PrismMesh.new()
	prism_m.size = Vector3.ONE

	var fx := -4.0
	var fidx := 0
	while fx <= max_x + 6.0:
		fidx += 1
		var fp := MeshInstance3D.new()
		fp.name = "FG_%d" % fidx
		fp.mesh = prism_m if world_num in [3, 7, 9] else cyl_m
		fp.position = Vector3(fx, -3.5, 3.2)
		fp.scale = Vector3(1.2, 2.8, 0.8)
		fg.add_child(fp)
		fx += 18.0
