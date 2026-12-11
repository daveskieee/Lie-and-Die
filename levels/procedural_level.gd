extends LevelBase

## 100-Stage Twist Blueprint Stage Builder for Stages 11–100.
## Replaces generic corridors with 8 distinct layout archetypes, 8 rule-breaking mutators,
## unique stage titles, and cheeky Architect signs so every stage feels new and surprising.

const StageBlueprints := preload("res://levels/stage_blueprints.gd")

const SCENE_COIN_TRAIL := preload("res://traps/coin_trail_trap.tscn")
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
	super._ready()
	_apply_stage_mutator()
	_spawn_blueprint_sign()
	if hud != null and hud.has_method("set_stage_twist"):
		hud.call("set_stage_twist", str(_blueprint["title"]), str(_blueprint["twist_badge"]))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _survival_active and not _survival_unlocked and player != null and not player.is_dead and not player.is_level_complete:
		if player.has_moved_since_spawn:
			_survival_timer -= delta
			if _survival_timer <= 0.0:
				_survival_unlocked = true
				if _survival_goal != null and _survival_goal.has_method("set_goal_revealed"):
					_survival_goal.call("set_goal_revealed", true)
				GameManager.play_sfx("checkpoint", 0.05, 1.15)
				GameManager.request_camera_shake(0.28, 0.22)


func _on_player_respawned() -> void:
	super._on_player_respawned()
	if _survival_active:
		_survival_unlocked = false
		_survival_timer = 10.0
		if _survival_goal != null and _survival_goal.has_method("set_goal_revealed"):
			_survival_goal.call("set_goal_revealed", false)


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
			max_x = _build_troll_box(geo, traps, rng, mut)
		"tower_climb":
			max_x = _build_tower_climb(geo, traps, cam, rng, mut, world_num)
		"freefall_shaft":
			max_x = _build_freefall_shaft(geo, traps, cam, rng, mut, world_num)
		"boomerang":
			max_x = _build_boomerang(geo, traps, rng, mut, world_num)
		"survival_arena":
			max_x = _build_survival_arena(geo, traps, rng, mut, world_num)
		"invisible_bridge":
			max_x = _build_invisible_bridge(geo, traps, rng, mut, world_num)
		"behind_you":
			max_x = _build_behind_you(geo, traps, cam, rng, mut, world_num)
		_:
			max_x = _build_gauntlet_sprint(geo, traps, rng, mut, world_num, is_boss)

	if cam != null:
		cam.max_x = max_x

	_populate_scenery(bg, fg, max_x, world_num)


# 1. TROLL BOX — Tight 1-screen rage-bait room packed with layered lies
func _build_troll_box(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, mut: String) -> float:
	_add_platform(geo, "Start", -3.0, 7.5, 0.0)
	_add_platform(geo, "MidFloor", 10.5, 19.0, 0.0)
	_add_platform(geo, "UpperBalcony", 11.0, 22.0, 4.4, 0.7, 2.4)
	_add_platform(geo, "GoalLedge", 22.0, 31.0, 0.0)

	# Middle gap twist: Jump-Toggle OR ShyBridge
	if mut == "jump_toggle":
		var jt := SCENE_JUMP_TOGGLE.instantiate()
		jt.position = Vector3(9.0, -0.3, 0.0)
		jt.block_size = Vector3(3.2, 0.65, 2.4)
		jt.starts_solid = true
		traps.add_child(jt)
	else:
		var sb := SCENE_SHY_BRIDGE.instantiate()
		sb.plank_count = 2
		sb.position = Vector3(9.0, 0.0, 0.0)
		traps.add_child(sb)

	# Bounce pad to upper balcony + Copycat ambush below
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(12.2, 0.0, 0.0)
	bp.bounce_velocity = 17.5
	traps.add_child(bp)

	var cc := SCENE_COPYCAT.instantiate()
	cc.position = Vector3(15.5, 3.0, 0.0)
	traps.add_child(cc)

	var sp := SCENE_SPIKE.instantiate()
	sp.spike_count = 3
	sp.position = Vector3(16.2, 0.0, 0.0)
	traps.add_child(sp)

	# Fake goal on the lower right — Real goal on upper balcony OR right edge with runaway
	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.position = Vector3(24.5, 0.0, 0.0)
	traps.add_child(fg)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	if rng.randi() % 2 == 0:
		rg.position = Vector3(20.2, 4.4, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(28.5, 0.0, 0.0), Vector3(13.5, 4.4, 0.0)]
	else:
		rg.position = Vector3(28.5, 0.0, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(20.0, 4.4, 0.0), Vector3(28.5, 0.0, 0.0)]
	traps.add_child(rg)
	_spawn_coin_arc(traps, 16.5, 5.8, 3)
	return 29.0


# 2. VERTICAL TOWER CLIMB — Ascend 20+ units via switchbacks, bounce pads & elevators
func _build_tower_climb(geo: Node3D, traps: Node3D, cam: GameCamera, rng: RandomNumberGenerator, mut: String, world_num: int) -> float:
	ceiling_limit_y = 38.0
	if cam != null:
		cam.min_x = -8.0
		cam.max_y = 30.0

	_add_platform(geo, "TowerBase", -5.0, 12.0, 0.0)
	var tiers := 5
	var y := 0.0
	var on_right := true

	for t in range(tiers):
		var next_y := y + 4.1
		if t % 2 == 0:
			# Spring bounce pad launch
			var bp := SCENE_BOUNCE_PAD.instantiate()
			bp.position = Vector3(9.5 if on_right else -2.5, y, 0.0)
			bp.bounce_velocity = 19.5
			traps.add_child(bp)
		else:
			# Vertical elevator hover platform
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.position = Vector3(10.5 if on_right else -3.5, y - 0.2, 0.0)
			mp.move_offset = Vector3(0.0, 4.2, 0.0)
			mp.move_speed = 1.85
			traps.add_child(mp)

		on_right = not on_right
		var lx1 := -5.0 if not on_right else 3.5
		var lx2 := 5.5 if not on_right else 13.0
		_add_platform(geo, "Tier_%d" % t, lx1, lx2, next_y, 0.85, 2.6)

		# Add tier hazard
		var mid_x := (lx1 + lx2) * 0.5
		if mut == "jump_toggle" and t % 2 == 1:
			var jt := SCENE_JUMP_TOGGLE.instantiate()
			jt.position = Vector3(mid_x + (3.2 if not on_right else -3.2), next_y + 1.8, 0.0)
			jt.starts_solid = (t % 4 == 1)
			traps.add_child(jt)
		elif t == 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(mid_x, next_y, 0.0)
			traps.add_child(cp)
		elif world_num >= 4 and t % 2 == 1:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(mid_x, next_y, 0.0)
			lg.beam_height = 3.2
			lg.phase_offset = float(t) * 0.9
			traps.add_child(lg)
		else:
			var sp := SCENE_SPIKE.instantiate()
			sp.spike_count = 2
			sp.position = Vector3(mid_x, next_y, 0.0)
			traps.add_child(sp)

		_spawn_coin_arc(traps, mid_x, next_y + 1.6, 2)
		y = next_y

	# Summit Goal Arena
	_add_platform(geo, "SummitArena", -4.0, 14.0, y + 3.6)
	var bp_top := SCENE_BOUNCE_PAD.instantiate()
	bp_top.position = Vector3(9.5 if on_right else -2.0, y, 0.0)
	bp_top.bounce_velocity = 19.0
	traps.add_child(bp_top)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(5.0, y + 3.6, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(-1.5, y + 3.6, 0.0), Vector3(11.5, y + 3.6, 0.0)]
	traps.add_child(rg)
	if rng.randi() % 2 == 0:
		var fg := SCENE_FAKE_GOAL.instantiate()
		fg.goal_mode = 0
		fg.position = Vector3(1.5, y + 3.6, 0.0)
		traps.add_child(fg)

	return 16.0


# 3. FREEFALL SHAFT — Drop downward dodging lasers & crumbling catch ledges
func _build_freefall_shaft(geo: Node3D, traps: Node3D, cam: GameCamera, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	fall_limit_y = -34.0
	if cam != null:
		cam.min_x = -8.0
		cam.min_y = -28.0

	_add_platform(geo, "DropStart", -4.0, 6.0, 0.0)
	var cur_y := -4.8
	for i in range(4):
		var left_side := (i % 2 == 0)
		var x1 := 5.0 if left_side else -4.0
		var x2 := 14.5 if left_side else 5.5
		_add_platform(geo, "Catch_%d" % i, x1, x2, cur_y, 0.85, 2.6)

		var mid_x := (x1 + x2) * 0.5
		if i == 1:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(mid_x, cur_y, 0.0)
			traps.add_child(cp)
		elif i % 2 == 0:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(mid_x, cur_y, 0.0)
			lg.beam_height = 3.4
			lg.phase_offset = float(i) * 0.8
			traps.add_child(lg)
		else:
			var cr := SCENE_CRUMBLE.instantiate()
			cr.position = Vector3(mid_x + (5.2 if not left_side else -5.2), cur_y - 0.3, 0.0)
			traps.add_child(cr)

		_spawn_coin_arc(traps, mid_x, cur_y + 1.4, 3)
		cur_y -= 4.8

	# Bottom Catch Arena
	_add_platform(geo, "ShaftBottom", -6.0, 18.0, cur_y)
	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.position = Vector3(2.0, cur_y, 0.0)
	traps.add_child(fg)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(14.0, cur_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(-3.0, cur_y, 0.0), Vector3(14.0, cur_y, 0.0)]
	traps.add_child(rg)
	return 18.0


# 4. BOOMERANG HEIST — Grab the key at the far right, then sprint BACK to the start!
func _build_boomerang(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, mut: String, world_num: int) -> float:
	_add_platform(geo, "HomeBase", -5.0, 8.0, 0.0)

	# Real Goal is hidden RIGHT AT THE START!
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(-2.6, 0.0, 0.0)
	traps.add_child(rg)

	var cur_x := 8.0
	for i in range(3):
		if i == 0:
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.position = Vector3(cur_x + 2.5, -0.3, 0.0)
			mp.move_offset = Vector3(4.8, 0.0, 0.0)
			mp.move_speed = 1.7
			traps.add_child(mp)
			cur_x += 10.2
		elif i == 1:
			var cr := SCENE_CRUMBLE.instantiate()
			cr.position = Vector3(cur_x + 3.0, -0.3, 0.0)
			traps.add_child(cr)
			cur_x += 6.5
		else:
			var sb := SCENE_SHY_BRIDGE.instantiate()
			sb.plank_count = 3
			sb.position = Vector3(cur_x + 3.6, 0.0, 0.0)
			traps.add_child(sb)
			cur_x += 7.4

		var pw := 8.5
		_add_platform(geo, "BoomPlat_%d" % i, cur_x, cur_x + pw, 0.0)
		if world_num >= 3 and i == 1:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(cur_x + pw * 0.5, 0.0, 0.0)
			traps.add_child(lg)
		else:
			var sp := SCENE_SPIKE.instantiate()
			sp.spike_count = 2
			sp.position = Vector3(cur_x + pw * 0.5, 0.0, 0.0)
			traps.add_child(sp)
		cur_x += pw

	# Upper return-trip expressway with coins
	_add_platform(geo, "ReturnExpress", 10.0, cur_x - 3.0, 4.2, 0.7, 2.2)
	_spawn_coin_arc(traps, (10.0 + cur_x) * 0.5, 5.5, 5)

	# Far-right Key Pedestal Arena
	cur_x += 2.2
	_add_platform(geo, "KeyArena", cur_x, cur_x + 11.0, 0.0)
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(cur_x + 2.0, 0.0, 0.0)
	bp.bounce_velocity = 17.8
	traps.add_child(bp)

	var sw := SCENE_SWITCH.instantiate()
	sw.position = Vector3(cur_x + 7.5, 0.0, 0.0)
	sw.linked_goal_path = NodePath("../RealGoal")
	traps.add_child(sw)

	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(5.5, 0.0, 0.0), Vector3(-2.6, 0.0, 0.0)]

	return cur_x + 11.0


# 5. SURVIVAL ARENA — Stay alive 10 seconds in a locked trap room until the door unlocks!
func _build_survival_arena(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	_survival_active = true
	_survival_timer = 10.0
	_survival_unlocked = false

	_add_platform(geo, "ArenaFloorLeft", -4.0, 6.0, 0.0)
	_add_platform(geo, "ArenaFloorRight", 14.0, 24.0, 0.0)
	# Center bridge made of crumbling blocks + upper safe-ish ledges
	for k in range(2):
		var cr := SCENE_CRUMBLE.instantiate()
		cr.position = Vector3(8.0 + float(k) * 4.0, -0.35, 0.0)
		cr.shake_duration = 0.55
		traps.add_child(cr)

	_add_platform(geo, "UpperLeft", -2.0, 6.5, 4.2, 0.75, 2.4)
	_add_platform(geo, "UpperRight", 13.5, 22.0, 4.2, 0.75, 2.4)

	# Bounce pads on both ends
	for bx in [-1.5, 21.5]:
		var bp := SCENE_BOUNCE_PAD.instantiate()
		bp.position = Vector3(bx, 0.0, 0.0)
		bp.bounce_velocity = 18.0
		traps.add_child(bp)

	# Cycling lasers across the arena
	for lx in [3.5, 16.5]:
		var lg := SCENE_LASER_GATE.instantiate()
		lg.position = Vector3(lx, 0.0, 0.0)
		lg.phase_offset = 0.0 if lx < 10.0 else 1.25
		traps.add_child(lg)

	# Moving top platform carrying coins
	var mp := SCENE_MOVING_PLAT.instantiate()
	mp.position = Vector3(6.8, 4.4, 0.0)
	mp.move_offset = Vector3(6.4, 0.0, 0.0)
	mp.move_speed = 1.9
	traps.add_child(mp)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(18.5, 4.2, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(2.0, 4.2, 0.0), Vector3(18.5, 4.2, 0.0)]
	traps.add_child(rg)
	_survival_goal = rg
	_spawn_coin_arc(traps, 10.0, 6.2, 4)
	return 24.0


# 6. INVISIBLE BRIDGE — "Impossible" chasm hides a solid glass path while upper route is a trap
func _build_invisible_bridge(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)

	# Invisible solid glass bridge across x = 9.0 .. 24.0
	var glass := StaticBody3D.new()
	glass.name = "InvisibleBridge"
	glass.position = Vector3(16.5, -0.5, 0.0)
	glass.collision_layer = 1
	glass.collision_mask = 0
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new()
	gsh.size = Vector3(15.2, 1.0, 2.8)
	gcol.shape = gsh
	glass.add_child(gcol)
	# Very subtle glowing dust specks so observant players catch the clue
	var glint_mat := StandardMaterial3D.new()
	glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glint_mat.albedo_color = Color(0.7, 0.95, 1.0, 0.14)
	glint_mat.emission_enabled = true
	glint_mat.emission = Color(0.5, 0.9, 1.0)
	glint_mat.emission_energy_multiplier = 0.4
	var gm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(15.0, 0.08, 2.4)
	bm.material = glint_mat
	gm.mesh = bm
	gm.position = Vector3(0.0, 0.46, 0.0)
	glass.add_child(gm)
	add_child(glass)

	# Bait upper route with ShyBridge + Spikes
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(7.2, 0.0, 0.0)
	bp.bounce_velocity = 17.5
	traps.add_child(bp)
	var sb := SCENE_SHY_BRIDGE.instantiate()
	sb.plank_count = 5
	sb.position = Vector3(16.5, 3.8, 0.0)
	traps.add_child(sb)
	_spawn_coin_arc(traps, 16.5, 1.3, 4)

	# Mid landing + final goal
	_add_platform(geo, "Landing", 24.0, 38.0, 0.0)
	var zp := SCENE_ZPOP.instantiate()
	zp.position = Vector3(29.5, 1.4, 0.0)
	traps.add_child(zp)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(35.0, 0.0, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(16.5, 0.0, 0.0), Vector3(35.0, 0.0, 0.0)]
	traps.add_child(rg)
	return 38.0


# 7. BEHIND YOU BETRAYAL — Shiny fake goal on the right; REAL exit hidden to the LEFT!
func _build_behind_you(geo: Node3D, traps: Node3D, cam: GameCamera, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	if cam != null:
		cam.min_x = -24.0

	_add_platform(geo, "Start", -4.0, 9.0, 0.0)

	# Decoy RIGHT path (looks like the whole level!)
	_add_platform(geo, "DecoyRight1", 11.8, 24.0, 0.0)
	var ct := SCENE_COIN_TRAIL.instantiate()
	ct.position = Vector3(16.0, 1.5, 0.0)
	traps.add_child(ct)
	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.position = Vector3(21.5, 0.0, 0.0)
	traps.add_child(fg)

	# Secret LEFT path behind spawn!
	var cr := SCENE_CRUMBLE.instantiate()
	cr.position = Vector3(-7.6, -0.35, 0.0)
	traps.add_child(cr)
	_add_platform(geo, "SecretLeft", -24.0, -11.5, 0.5)
	var sp := SCENE_SPIKE.instantiate()
	sp.spike_count = 2
	sp.position = Vector3(-15.5, 0.5, 0.0)
	traps.add_child(sp)
	_spawn_coin_arc(traps, -17.5, 2.2, 3)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(-21.5, 0.5, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(-12.5, 0.5, 0.0), Vector3(-21.5, 0.5, 0.0)]
	traps.add_child(rg)
	return 24.0


# 8. COMBO SPRINT GAUNTLET — Fast multi-tier sprint chaining crumbling floors, jump-toggle, & combos
func _build_gauntlet_sprint(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, mut: String, world_num: int, is_boss: bool) -> float:
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)
	var cur_x := 9.0
	var cur_y := 0.0

	if world_num == 6:
		var lava := SCENE_LAVA.instantiate()
		lava.position = Vector3(50.0, -4.5, 0.0)
		lava.width = 160.0
		lava.start_y = -4.5
		lava.max_y = 14.0
		lava.rise_speed = 0.52
		traps.add_child(lava)

	if world_num in [4, 10]:
		var mimic := SCENE_MIMIC.instantiate()
		mimic.delay_seconds = 1.25
		traps.add_child(mimic)

	var segs := 6 if is_boss else 5
	for seg in range(segs):
		cur_y = clampf(cur_y + (1.2 if world_num == 6 else rng.randf_range(-0.9, 1.1)), -1.5, 9.0 if world_num == 6 else 5.0)

		if mut == "jump_toggle" and seg % 2 == 0:
			for k in range(2):
				var jt := SCENE_JUMP_TOGGLE.instantiate()
				jt.position = Vector3(cur_x + 2.8 + float(k) * 5.2, cur_y - 0.3, 0.0)
				jt.starts_solid = (k == 0)
				traps.add_child(jt)
			cur_x += 11.4
		elif mut == "crumbling_chase" or seg % 3 == 0:
			for k in range(2):
				var cr := SCENE_CRUMBLE.instantiate()
				cr.position = Vector3(cur_x + 2.8 + float(k) * 5.0, cur_y - 0.35, 0.0)
				traps.add_child(cr)
			cur_x += 10.6
		elif seg % 3 == 1:
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.position = Vector3(cur_x + 2.6, cur_y - 0.3, 0.0)
			mp.move_offset = Vector3(5.2, 0.0, 0.0)
			mp.move_speed = 1.75
			traps.add_child(mp)
			cur_x += 10.6
		else:
			var sb := SCENE_SHY_BRIDGE.instantiate()
			sb.plank_count = 3
			sb.position = Vector3(cur_x + 3.6, cur_y, 0.0)
			traps.add_child(sb)
			cur_x += 7.6

		var pw := 9.5
		_add_platform(geo, "SprintPlat_%d" % seg, cur_x, cur_x + pw, cur_y)
		if seg == segs / 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(cur_x + pw * 0.5, cur_y, 0.0)
			traps.add_child(cp)
		elif world_num >= 3 and seg % 2 == 1:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(cur_x + pw * 0.5, cur_y, 0.0)
			traps.add_child(lg)
		else:
			var zp := SCENE_ZPOP.instantiate()
			zp.position = Vector3(cur_x + pw * 0.45, cur_y + 1.4, 0.0)
			traps.add_child(zp)
		_spawn_coin_arc(traps, cur_x + pw * 0.5, cur_y + 2.4, 3)
		cur_x += pw

	# Final Goal Arena
	cur_x += 2.8
	var arena_w := 22.0 if is_boss else 16.0
	_add_platform(geo, "EndArena", cur_x, cur_x + arena_w, cur_y)

	if is_boss:
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.starts_hidden = true
		rg.position = Vector3(cur_x + arena_w - 4.0, cur_y, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(cur_x + 5.0, cur_y, 0.0), Vector3(cur_x + arena_w - 4.0, cur_y, 0.0)]
		traps.add_child(rg)

		var fg_boss := SCENE_FAKE_GOAL.instantiate()
		fg_boss.name = "FakeGoalBoss"
		fg_boss.goal_mode = 1
		fg_boss.trigger_distance = 4.2
		fg_boss.linked_real_goal_path = NodePath("../RealGoal")
		fg_boss.position = Vector3(cur_x + 8.5, cur_y, 0.0)
		traps.add_child(fg_boss)
	else:
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.position = Vector3(cur_x + arena_w - 3.8, cur_y, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(cur_x + 4.5, cur_y, 0.0), Vector3(cur_x + arena_w - 3.8, cur_y, 0.0)]
		traps.add_child(rg)

	return cur_x + arena_w - 2.0


func _spawn_coin_arc(parent: Node3D, center_x: float, base_y: float, count: int) -> void:
	for i in range(count):
		var c := RealCoinScene.instantiate()
		var off := (float(i) - float(count - 1) * 0.5) * 1.35
		var arc_y := cos((float(i) / maxf(1.0, float(count - 1)) - 0.5) * PI) * 0.75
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
