extends LevelBase

## 100-Stage Twist Blueprint Stage Builder for Stages 11–100.
## Precision-aligned floor heights, jump-pad headroom, non-clipping moving platforms,
## and guaranteed clearances across all 8 layout archetypes and 8 rule-breaking mutators.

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


# 1. TROLL BOX — Compact 1-screen rage-bait room with 100% clear jump-pad headroom
func _build_troll_box(geo: Node3D, traps: Node3D, rng: RandomNumberGenerator, mut: String) -> float:
	_add_platform(geo, "Start", -3.0, 8.0, 0.0)
	_add_platform(geo, "MidFloor", 12.2, 21.0, 0.0)
	# UpperBalcony starts at x=11.0 (completely clear of BouncePad at x=6.2!)
	_add_platform(geo, "UpperBalcony", 11.0, 22.0, 4.2, 0.75, 2.4)
	_add_platform(geo, "GoalLedge", 24.0, 34.0, 0.0)

	# Middle gap (x = 8.0..12.2, width = 4.2): flush Jump-Toggle OR ShyBridge
	if mut == "jump_toggle":
		var jt := SCENE_JUMP_TOGGLE.instantiate()
		jt.block_size = Vector3(3.4, 0.65, 2.4)
		jt.position = Vector3(10.1, -0.325, 0.0)
		jt.starts_solid = true
		traps.add_child(jt)
	else:
		var sb := SCENE_SHY_BRIDGE.instantiate()
		sb.plank_count = 2
		sb.position = Vector3(10.1, -0.225, 0.0)
		traps.add_child(sb)

	# BouncePad on Start right edge (x = 6.2) with open sky directly above -> launches onto UpperBalcony!
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(6.2, 0.0, 0.0)
	bp.bounce_velocity = 18.5
	traps.add_child(bp)

	# Lower MidFloor hazard + UpperBalcony LaserGate so neither route is a free bypass!
	var sp := SCENE_SPIKE.instantiate()
	sp.spike_count = 3
	sp.position = Vector3(16.5, 0.0, 0.0)
	traps.add_child(sp)

	var u_lg := SCENE_LASER_GATE.instantiate()
	u_lg.position = Vector3(15.5, 4.2, 0.0)
	u_lg.beam_height = 2.8
	u_lg.phase_offset = 0.7
	traps.add_child(u_lg)

	# Copycat on GoalLedge where there is full open sky above (x = 29.0, y = 3.6)
	var cc := SCENE_COPYCAT.instantiate()
	cc.position = Vector3(29.0, 3.6, 0.0)
	traps.add_child(cc)

	# Fake goal on lower GoalLedge left — Real goal stays HIDDEN until you dodge the fake goal!
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	if rng.randi() % 2 == 0:
		rg.position = Vector3(19.8, 4.2, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(31.5, 0.0, 0.0), Vector3(13.5, 4.2, 0.0)]
	else:
		rg.position = Vector3(31.5, 0.0, 0.0)
		if mut == "runaway_goal":
			rg.runaway_positions = [Vector3(19.8, 4.2, 0.0), Vector3(31.5, 0.0, 0.0)]
	traps.add_child(rg)

	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.linked_real_goal_path = NodePath("../RealGoal")
	fg.position = Vector3(26.2, 0.0, 0.0)
	traps.add_child(fg)
	_spawn_coin_arc(traps, 16.0, 5.5, 3)
	return 32.0


# 2. VERTICAL TOWER CLIMB — 3-column shaft (Left -6..2, Open Center 2..7, Right 7..15) -> ZERO clipping!
func _build_tower_climb(geo: Node3D, traps: Node3D, cam: GameCamera, rng: RandomNumberGenerator, mut: String, world_num: int) -> float:
	ceiling_limit_y = 38.0
	if cam != null:
		cam.min_x = -7.0
		cam.max_y = 30.0

	_add_platform(geo, "TowerBase", -6.0, 15.0, 0.0)
	var tiers := 5
	var y := 0.0
	var on_right := true # First launch is from Right side (x=10.5) up to Left Tier_0 (-6..2)

	for t in range(tiers):
		var next_y := y + 3.6
		if t % 2 == 0:
			# BouncePad positioned on the OPPOSITE column from the next ledge -> 100% open sky above!
			var bp := SCENE_BOUNCE_PAD.instantiate()
			bp.position = Vector3(9.2 if on_right else -0.2, y, 0.0)
			bp.bounce_velocity = 18.5
			traps.add_child(bp)
		else:
			# Vertical hover elevator glides cleanly in the OPEN center shaft (x = 4.5, width = 3.2 -> 2.9..6.1)
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.platform_size = Vector3(3.2, 0.55, 2.4)
			mp.position = Vector3(4.5, y - 0.275, 0.0)
			mp.move_offset = Vector3(0.0, 3.6, 0.0)
			mp.move_speed = 1.8
			traps.add_child(mp)

		on_right = not on_right
		var lx1 := -6.0 if not on_right else 7.0
		var lx2 := 2.0 if not on_right else 15.0
		_add_platform(geo, "Tier_%d" % t, lx1, lx2, next_y, 0.85, 2.6)

		var safe_mid_x := (lx1 + lx2) * 0.5
		if t == 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(safe_mid_x, next_y, 0.0)
			traps.add_child(cp)
		elif mut == "jump_toggle" and t % 2 == 1:
			var jt := SCENE_JUMP_TOGGLE.instantiate()
			jt.block_size = Vector3(3.2, 0.65, 2.4)
			jt.position = Vector3(4.5, next_y - 0.325, 0.0)
			jt.starts_solid = (t % 4 == 1)
			traps.add_child(jt)
		elif world_num >= 4 and t % 2 == 1:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(safe_mid_x + (-1.2 if not on_right else 1.2), next_y, 0.0)
			lg.beam_height = 2.6
			lg.phase_offset = float(t) * 0.9
			traps.add_child(lg)
		else:
			var sp := SCENE_SPIKE.instantiate()
			sp.spike_count = 2
			sp.position = Vector3(safe_mid_x + (-1.4 if not on_right else 1.4), next_y, 0.0)
			traps.add_child(sp)

		_spawn_coin_arc(traps, 4.5, next_y + 1.3, 2)
		y = next_y

	# Final vertical bounce from top tier up to Summit Arena
	var bp_top := SCENE_BOUNCE_PAD.instantiate()
	bp_top.position = Vector3(8.5 if on_right else 0.5, y, 0.0)
	bp_top.bounce_velocity = 18.8
	traps.add_child(bp_top)

	var summit_y := y + 3.6
	var sx1 := -6.0 if on_right else 6.0
	var sx2 := 4.5 if on_right else 16.5
	_add_platform(geo, "SummitArena", sx1, sx2, summit_y)

	var has_fake := (rng.randi() % 2 == 0)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = has_fake
	rg.position = Vector3((sx1 + sx2) * 0.5 + 1.8, summit_y, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(sx1 + 2.2, summit_y, 0.0), Vector3(sx2 - 2.2, summit_y, 0.0)]
	traps.add_child(rg)
	if has_fake:
		var fg := SCENE_FAKE_GOAL.instantiate()
		fg.goal_mode = 0
		fg.linked_real_goal_path = NodePath("../RealGoal")
		fg.position = Vector3(sx1 + 2.0, summit_y, 0.0)
		traps.add_child(fg)

	return 16.0


# 3. FREEFALL SHAFT — Staggered Left/Right catch ledges with open 3.0-unit center drop chute
func _build_freefall_shaft(geo: Node3D, traps: Node3D, cam: GameCamera, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	fall_limit_y = -32.0
	if cam != null:
		cam.min_x = -7.0
		cam.min_y = -26.0

	_add_platform(geo, "DropStart", -5.0, 5.5, 0.0)
	var cur_y := -4.2
	for i in range(4):
		var right_side := (i % 2 == 0)
		var x1 := 6.5 if right_side else -5.0
		var x2 := 15.5 if right_side else 4.0
		_add_platform(geo, "Catch_%d" % i, x1, x2, cur_y, 0.85, 2.6)

		var mid_x := (x1 + x2) * 0.5
		if i == 1:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(mid_x, cur_y, 0.0)
			traps.add_child(cp)
		elif i % 2 == 0:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(mid_x + (1.4 if right_side else -1.4), cur_y, 0.0)
			lg.beam_height = 2.8
			lg.phase_offset = float(i) * 0.85
			traps.add_child(lg)
		else:
			# Crumble bridge centered cleanly in the open chute (x = 5.25)
			var cr := SCENE_CRUMBLE.instantiate()
			cr.block_size = Vector3(2.4, 0.75, 2.4)
			cr.position = Vector3(5.25, cur_y - 0.375, 0.0)
			traps.add_child(cr)

		_spawn_coin_arc(traps, 5.25, cur_y + 1.8, 2)
		cur_y -= 4.2

	# Bottom Catch Arena — FakeGoal stands in open center (x=6.5); RealGoal stays HIDDEN until dodged!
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


# 4. BOOMERANG HEIST — Sprint right for the Key Pedestal, bounce cleanly onto ReturnExpress, run back!
func _build_boomerang(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, mut: String, world_num: int) -> float:
	_add_platform(geo, "HomeBase", -6.5, 7.5, 0.0)

	# Real Goal hidden at the start (clear of player spawn x=0 and sign x=3.2)
	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(-4.2, 0.0, 0.0)
	traps.add_child(rg)

	var cur_x := 7.5
	for i in range(3):
		if i == 0:
			# MovingPlatform width=3.4 (half=1.7): x=10.0..14.8 -> left=8.3, right=16.5 (clean gaps to 7.5 & 17.5!)
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.platform_size = Vector3(3.4, 0.55, 2.4)
			mp.position = Vector3(cur_x + 2.5, -0.275, 0.0)
			mp.move_offset = Vector3(4.8, 0.0, 0.0)
			mp.move_speed = 1.65
			traps.add_child(mp)
			cur_x += 10.0
		elif i == 1:
			# CrumblePlatform width=3.8 (half=1.9): centered at cur_x + 3.2 -> 1.3 gap each side
			var cr := SCENE_CRUMBLE.instantiate()
			cr.block_size = Vector3(3.8, 0.75, 2.5)
			cr.position = Vector3(cur_x + 3.2, -0.375, 0.0)
			traps.add_child(cr)
			cur_x += 6.4
		else:
			var sb := SCENE_SHY_BRIDGE.instantiate()
			sb.plank_count = 3
			sb.position = Vector3(cur_x + 3.6, -0.225, 0.0)
			traps.add_child(sb)
			cur_x += 7.2

		var pw := 9.0
		_add_platform(geo, "BoomPlat_%d" % i, cur_x, cur_x + pw, 0.0)
		if world_num >= 3 and i == 1:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(cur_x + pw * 0.5, 0.0, 0.0)
			lg.beam_height = 3.0
			traps.add_child(lg)
		else:
			var sp := SCENE_SPIKE.instantiate()
			sp.spike_count = 2
			sp.position = Vector3(cur_x + pw * 0.5, 0.0, 0.0)
			traps.add_child(sp)
		cur_x += pw

	# Upper ReturnExpress at y = 4.6 (full 1.6 clearance above laser pods!) with its own return-trip LaserGate
	_add_platform(geo, "ReturnExpress", 9.0, cur_x - 1.5, 4.6, 0.75, 2.2)
	var ret_lg := SCENE_LASER_GATE.instantiate()
	ret_lg.position = Vector3((9.0 + cur_x - 1.5) * 0.5, 4.6, 0.0)
	ret_lg.beam_height = 2.8
	ret_lg.phase_offset = 0.8
	traps.add_child(ret_lg)
	_spawn_coin_arc(traps, (9.0 + cur_x - 1.5) * 0.5, 6.2, 5)

	# Far-right Key Pedestal Arena — BouncePad at cur_x + 3.2 is COMPLETELY clear of ReturnExpress!
	cur_x += 2.2
	_add_platform(geo, "KeyArena", cur_x, cur_x + 12.0, 0.0)
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(cur_x + 2.2, 0.0, 0.0)
	bp.bounce_velocity = 19.0
	traps.add_child(bp)

	var sw := SCENE_SWITCH.instantiate()
	sw.position = Vector3(cur_x + 8.5, 0.0, 0.0)
	sw.linked_goal_path = NodePath("../RealGoal")
	traps.add_child(sw)

	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(5.2, 0.0, 0.0), Vector3(-4.2, 0.0, 0.0)]

	return cur_x + 12.0


# 5. SURVIVAL ARENA — ShadowMimic forces nonstop movement through bounce pads, lasers, and bridges!
func _build_survival_arena(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	_survival_active = true
	_survival_timer = 10.0
	_survival_unlocked = false

	# ShadowMimic chases Trix's path 1.35s behind -> ZERO safe-spot camping!
	var mimic := SCENE_MIMIC.instantiate()
	mimic.delay_seconds = 1.35
	traps.add_child(mimic)

	_add_platform(geo, "ArenaFloorLeft", -5.5, 6.0, 0.0)
	_add_platform(geo, "ArenaFloorRight", 14.0, 25.5, 0.0)

	# Center bridge made of flush crumbling blocks (x = 6.0..14.0, width = 8.0 -> two 3.2 blocks at 8.1 and 11.9)
	for k in range(2):
		var cr := SCENE_CRUMBLE.instantiate()
		cr.block_size = Vector3(3.2, 0.75, 2.5)
		cr.position = Vector3(8.1 + float(k) * 3.8, -0.375, 0.0)
		cr.shake_duration = 0.55
		traps.add_child(cr)

	# Upper balconies inset from outer edges so BouncePads at -3.6 and 23.6 have 100% OPEN SKY!
	_add_platform(geo, "UpperLeft", -0.5, 6.2, 4.2, 0.75, 2.4)
	_add_platform(geo, "UpperRight", 13.8, 20.5, 4.2, 0.75, 2.4)

	for bx in [-3.6, 23.6]:
		var bp := SCENE_BOUNCE_PAD.instantiate()
		bp.position = Vector3(bx, 0.0, 0.0)
		bp.bounce_velocity = 18.5
		traps.add_child(bp)

	# Cycling lasers clear of StageHintSign (x=3.2) and cleanly clearing the 4.2 balconies above!
	for lx in [5.2, 14.8]:
		var lg := SCENE_LASER_GATE.instantiate()
		lg.position = Vector3(lx, 0.0, 0.0)
		lg.beam_height = 2.9
		lg.phase_offset = 0.0 if lx < 10.0 else 1.25
		traps.add_child(lg)

	# Moving top platform (width = 3.0, half = 1.5): origin x = 8.4 -> left 6.9 (> 6.2!), max x = 11.6 -> right 13.1 (< 13.8!)
	var mp := SCENE_MOVING_PLAT.instantiate()
	mp.platform_size = Vector3(3.0, 0.55, 2.2)
	mp.position = Vector3(8.4, 4.2 - 0.275, 0.0)
	mp.move_offset = Vector3(3.2, 0.0, 0.0)
	mp.move_speed = 1.85
	traps.add_child(mp)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.starts_hidden = true
	rg.position = Vector3(18.0, 4.2, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(2.0, 4.2, 0.0), Vector3(18.0, 4.2, 0.0)]
	traps.add_child(rg)
	_survival_goal = rg
	_spawn_coin_arc(traps, 10.0, 5.8, 4)
	return 25.5


# 6. INVISIBLE BRIDGE — Seamless flush glass bridge across 15-unit chasm + upper bait ShyBridge
func _build_invisible_bridge(geo: Node3D, traps: Node3D, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)

	# Solid invisible glass bridge flush at y_top = 0.0 across x = 9.0 .. 24.0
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

	# Upper bait route (BouncePad at x = 7.0 has full open sky!)
	var bp := SCENE_BOUNCE_PAD.instantiate()
	bp.position = Vector3(7.0, 0.0, 0.0)
	bp.bounce_velocity = 18.0
	traps.add_child(bp)
	var sb := SCENE_SHY_BRIDGE.instantiate()
	sb.plank_count = 5
	sb.position = Vector3(16.5, 3.8, 0.0)
	traps.add_child(sb)
	_spawn_coin_arc(traps, 16.5, 1.3, 4)

	# Landing + final goal
	_add_platform(geo, "Landing", 24.0, 38.0, 0.0)
	var zp := SCENE_ZPOP.instantiate()
	zp.position = Vector3(29.5, 1.4, 0.0)
	traps.add_child(zp)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(35.2, 0.0, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(16.5, 0.0, 0.0), Vector3(35.2, 0.0, 0.0)]
	traps.add_child(rg)
	return 38.0


# 7. BEHIND YOU BETRAYAL — Shiny fake goal on right; real exit hidden to the LEFT!
func _build_behind_you(geo: Node3D, traps: Node3D, cam: GameCamera, _rng: RandomNumberGenerator, mut: String, _world_num: int) -> float:
	if cam != null:
		cam.min_x = -24.0

	_add_platform(geo, "Start", -4.0, 9.0, 0.0)

	# Decoy RIGHT path
	_add_platform(geo, "DecoyRight1", 11.8, 24.0, 0.0)
	var ct := SCENE_COIN_TRAIL.instantiate()
	ct.position = Vector3(16.0, 1.5, 0.0)
	traps.add_child(ct)
	var fg := SCENE_FAKE_GOAL.instantiate()
	fg.goal_mode = 0
	fg.position = Vector3(21.5, 0.0, 0.0)
	traps.add_child(fg)

	# Secret LEFT path behind spawn (flush bridge height y_top = 0.25 -> pos.y = -0.125)
	var cr := SCENE_CRUMBLE.instantiate()
	cr.block_size = Vector3(3.8, 0.75, 2.5)
	cr.position = Vector3(-7.7, -0.125, 0.0)
	traps.add_child(cr)
	_add_platform(geo, "SecretLeft", -24.5, -11.4, 0.5)
	var sp := SCENE_SPIKE.instantiate()
	sp.spike_count = 2
	sp.position = Vector3(-15.5, 0.5, 0.0)
	traps.add_child(sp)
	_spawn_coin_arc(traps, -15.5, 2.6, 3)

	var rg := SCENE_REAL_GOAL.instantiate()
	rg.name = "RealGoal"
	rg.position = Vector3(-21.8, 0.5, 0.0)
	if mut == "runaway_goal":
		rg.runaway_positions = [Vector3(-12.8, 0.5, 0.0), Vector3(-21.8, 0.5, 0.0)]
	traps.add_child(rg)
	return 24.0


# 8. COMBO SPRINT GAUNTLET — Precision-aligned flush bridges, smooth height steps, & clean boss arena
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
		lava.rise_speed = 0.48
		traps.add_child(lava)

	if world_num in [4, 10]:
		var mimic := SCENE_MIMIC.instantiate()
		mimic.delay_seconds = 2.1
		traps.add_child(mimic)

	var segs := 6 if is_boss else 5
	for seg in range(segs):
		var next_y := clampf(cur_y + (1.0 if world_num == 6 else rng.randf_range(-0.8, 0.9)), -1.5, 8.5 if world_num == 6 else 4.8)
		var bridge_y := (cur_y + next_y) * 0.5

		if mut == "jump_toggle" and seg % 2 == 0:
			for k in range(2):
				var jt := SCENE_JUMP_TOGGLE.instantiate()
				jt.block_size = Vector3(3.6, 0.65, 2.4)
				jt.position = Vector3(cur_x + 2.8 + float(k) * 5.0, bridge_y - 0.325, 0.0)
				jt.starts_solid = (k == 0)
				traps.add_child(jt)
			cur_x += 10.6
		elif mut == "crumbling_chase" or seg % 3 == 0:
			for k in range(2):
				var cr := SCENE_CRUMBLE.instantiate()
				cr.block_size = Vector3(3.6, 0.75, 2.5)
				cr.position = Vector3(cur_x + 2.8 + float(k) * 4.8, bridge_y - 0.375, 0.0)
				traps.add_child(cr)
			cur_x += 10.4
		elif seg % 3 == 1:
			# MovingPlatform width=3.4 (half=1.7): left=cur_x+0.9, right=cur_x+9.3 -> next plat at cur_x+10.2!
			var mp := SCENE_MOVING_PLAT.instantiate()
			mp.platform_size = Vector3(3.4, 0.55, 2.4)
			mp.position = Vector3(cur_x + 2.6, bridge_y - 0.275, 0.0)
			mp.move_offset = Vector3(5.0, 0.0, 0.0)
			mp.move_speed = 1.7
			traps.add_child(mp)
			cur_x += 10.2
		else:
			var sb := SCENE_SHY_BRIDGE.instantiate()
			sb.plank_count = 3
			sb.position = Vector3(cur_x + 3.6, bridge_y - 0.225, 0.0)
			traps.add_child(sb)
			cur_x += 7.2

		cur_y = next_y
		var pw := 9.8
		_add_platform(geo, "SprintPlat_%d" % seg, cur_x, cur_x + pw, cur_y)
		if seg == segs / 2:
			var cp := SCENE_REAL_CP.instantiate()
			cp.position = Vector3(cur_x + pw * 0.5, cur_y, 0.0)
			traps.add_child(cp)
		elif world_num >= 3 and seg % 2 == 1:
			var lg := SCENE_LASER_GATE.instantiate()
			lg.position = Vector3(cur_x + pw * 0.5, cur_y, 0.0)
			lg.beam_height = 3.2
			if world_num in [4, 10]:
				lg.on_duration = 1.0
				lg.off_duration = 1.75
			traps.add_child(lg)
		else:
			var zp := SCENE_ZPOP.instantiate()
			zp.position = Vector3(cur_x + pw * 0.45, cur_y + 1.4, 0.0)
			traps.add_child(zp)
		_spawn_coin_arc(traps, cur_x + pw * 0.5, cur_y + 2.8, 3)
		cur_x += pw

	# Final Goal Arena
	cur_x += 2.6
	var arena_w := 24.0 if is_boss else 16.0
	_add_platform(geo, "EndArena", cur_x, cur_x + arena_w, cur_y)

	if is_boss:
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.starts_hidden = true
		rg.position = Vector3(cur_x + arena_w - 3.5, cur_y, 0.0)
		if mut == "runaway_goal":
			# Dodge cleanly in the open space to the right of FakeGoalBoss's fallen banner (which spans cur_x+3.7..9.3)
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
