extends LevelBase

## Deterministic 100-level generator for Stages 11–100 across 10 distinct World Maps.
## Every stage uses a fixed RNG seed derived from level_number so every level is 100% consistent and beatable.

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

const WORLD_SKIES: Dictionary = {
	1: [Color(0.22, 0.58, 0.96), Color(0.68, 0.88, 1.0), Color(0.18, 0.34, 0.16)],
	2: [Color(0.12, 0.16, 0.22), Color(0.32, 0.36, 0.44), Color(0.08, 0.10, 0.14)],
	3: [Color(0.08, 0.04, 0.18), Color(0.22, 0.12, 0.42), Color(0.05, 0.03, 0.12)],
	4: [Color(0.02, 0.02, 0.06), Color(0.08, 0.04, 0.16), Color(0.01, 0.01, 0.03)],
	5: [Color(0.24, 0.34, 0.36), Color(0.72, 0.68, 0.48), Color(0.18, 0.20, 0.14)],
	6: [Color(0.16, 0.03, 0.02), Color(0.50, 0.12, 0.04), Color(0.22, 0.04, 0.01)],
	7: [Color(0.10, 0.24, 0.42), Color(0.62, 0.86, 0.98), Color(0.14, 0.26, 0.38)], # Frostbite Peak
	8: [Color(0.03, 0.02, 0.12), Color(0.18, 0.05, 0.34), Color(0.02, 0.01, 0.06)], # Cyber Grid
	9: [Color(0.26, 0.48, 0.86), Color(0.92, 0.86, 0.98), Color(0.45, 0.56, 0.78)], # Sky Citadel
	10: [Color(0.12, 0.02, 0.06), Color(0.40, 0.08, 0.14), Color(0.08, 0.02, 0.04)], # Architect's Throne
}


func _ready() -> void:
	level_number = GameManager.current_level
	_generate_stage(level_number)
	super._ready()


func _generate_stage(lvl: int) -> void:
	var world_num := ((lvl - 1) / 10) + 1 # 1..10
	var stage_in_world := ((lvl - 1) % 10) + 1 # 1..10
	var is_boss := (stage_in_world == 10)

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

	# Start platform
	_add_platform(geo, "Start", -4.0, 9.0, 0.0)
	var cur_x := 9.0
	var cur_y := 0.0

	# Rising lava in World 6 (Magma Core)
	var ascending := (world_num == 6)
	if ascending:
		var lava := SCENE_LAVA.instantiate()
		lava.position = Vector3(55.0, -4.5, 0.0)
		lava.width = 150.0
		lava.start_y = -4.5
		lava.max_y = 14.0
		lava.rise_speed = 0.48 + float(stage_in_world) * 0.025
		traps.add_child(lava)

	# Shadow mimic in World 4 (Obsidian Abyss) and late World 8/10
	if world_num == 4 or (world_num == 8 and stage_in_world >= 6) or (world_num == 10 and stage_in_world >= 5):
		var mimic := SCENE_MIMIC.instantiate()
		mimic.delay_seconds = maxf(1.15, 1.45 - float(stage_in_world) * 0.025)
		traps.add_child(mimic)

	var segments := 5 + mini(4, (lvl / 20) + (1 if is_boss else 0))
	var cp_segment := segments / 2

	for seg in range(segments):
		var step_y := 1.1 if ascending else rng.randf_range(-0.6, 0.9)
		cur_y = clampf(cur_y + step_y, -1.5, 12.0 if ascending else 4.0)

		var trap_choice := _pick_world_trap(world_num, rng)

		if trap_choice == "shy":
			var sb := SCENE_SHY_BRIDGE.instantiate()
			sb.plank_count = 4
			sb.position = Vector3(cur_x + 4.4, cur_y, 0.0)
			traps.add_child(sb)
			cur_x += 8.8
			var pw := rng.randf_range(8.5, 11.5)
			_add_platform(geo, "Plat_%d" % seg, cur_x, cur_x + pw, cur_y)
			_maybe_add_checkpoint(traps, seg, cp_segment, cur_x + pw * 0.5, cur_y)
			cur_x += pw
		elif trap_choice == "elastic":
			var el := SCENE_ELASTIC.instantiate()
			el.position = Vector3(cur_x + 3.4, cur_y - 0.3, 0.0)
			traps.add_child(el)
			cur_x += 9.2
			var pw := rng.randf_range(8.5, 11.5)
			_add_platform(geo, "Plat_%d" % seg, cur_x, cur_x + pw, cur_y)
			_maybe_add_checkpoint(traps, seg, cp_segment, cur_x + pw * 0.5, cur_y)
			cur_x += pw
		elif trap_choice == "conveyor":
			var conv := SCENE_CONVEYOR.instantiate()
			conv.belt_length = 8.0
			conv.position = Vector3(cur_x + 5.2, cur_y - 0.2, 0.0)
			traps.add_child(conv)
			cur_x += 10.6
			var pw := rng.randf_range(8.5, 11.0)
			_add_platform(geo, "Plat_%d" % seg, cur_x, cur_x + pw, cur_y + 0.3)
			cur_y += 0.3
			_maybe_add_checkpoint(traps, seg, cp_segment, cur_x + pw * 0.5, cur_y)
			cur_x += pw
		elif trap_choice == "gravity" and not ascending:
			var gz := SCENE_GRAVITY.instantiate()
			gz.zone_size = Vector3(14.0, 12.0, 3.0)
			gz.position = Vector3(cur_x + 7.5, cur_y + 4.5, 0.0)
			traps.add_child(gz)
			_add_platform(geo, "Ceil_%d" % seg, cur_x + 0.5, cur_x + 15.0, cur_y + 9.2)
			var inv_c := SCENE_COIN_TRAIL.instantiate()
			inv_c.inverted = true
			inv_c.position = Vector3(cur_x + 7.5, cur_y + 6.4, 0.0)
			traps.add_child(inv_c)
			cur_x += 15.5
			_add_platform(geo, "Plat_%d" % seg, cur_x, cur_x + 10.0, cur_y)
			_maybe_add_checkpoint(traps, seg, cp_segment, cur_x + 5.0, cur_y)
			cur_x += 10.0
		else:
			# Standard gap + platform with on-platform trap (Copycat, ZPop, CoinTrail, FakeCP, or Spike)
			cur_x += rng.randf_range(2.6, 3.8)
			var pw := rng.randf_range(10.5, 13.5)
			_add_platform(geo, "Plat_%d" % seg, cur_x, cur_x + pw, cur_y)
			var mid_x := cur_x + pw * 0.45
			if trap_choice == "copycat":
				var cc := SCENE_COPYCAT.instantiate()
				cc.position = Vector3(mid_x, cur_y + 3.6, 0.0)
				traps.add_child(cc)
			elif trap_choice == "zpop":
				var zp := SCENE_ZPOP.instantiate()
				zp.wall_size = Vector3(1.2, 2.8, 2.0)
				zp.position = Vector3(mid_x, cur_y + 1.4, 0.0)
				traps.add_child(zp)
			elif trap_choice == "coin":
				var ct := SCENE_COIN_TRAIL.instantiate()
				ct.position = Vector3(mid_x, cur_y + 1.5, 0.0)
				traps.add_child(ct)
			elif trap_choice == "fake_cp":
				var fcp := SCENE_FAKE_CP.instantiate()
				fcp.trap_mode = rng.randi() % 2
				fcp.position = Vector3(mid_x, cur_y, 0.0)
				traps.add_child(fcp)
			else:
				var sp := SCENE_SPIKE.instantiate()
				sp.spike_count = 3
				sp.position = Vector3(mid_x, cur_y, 0.0)
				traps.add_child(sp)
			_maybe_add_checkpoint(traps, seg, cp_segment, cur_x + pw - 2.2, cur_y)
			cur_x += pw

	# Final Goal Arena
	cur_x += 3.0
	var arena_w := 24.0 if is_boss else 17.0
	_add_platform(geo, "EndArena", cur_x, cur_x + arena_w, cur_y)

	if is_boss:
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.starts_hidden = true
		rg.position = Vector3(cur_x + arena_w - 4.5, cur_y, 0.0)
		traps.add_child(rg)

		var fg_boss := SCENE_FAKE_GOAL.instantiate()
		fg_boss.name = "FakeGoalBoss"
		fg_boss.goal_mode = 1
		fg_boss.trigger_distance = 4.2
		fg_boss.linked_real_goal_path = NodePath("../RealGoal")
		fg_boss.position = Vector3(cur_x + 9.5, cur_y, 0.0)
		traps.add_child(fg_boss)
	else:
		if stage_in_world % 3 == 0:
			var fg_spear := SCENE_FAKE_GOAL.instantiate()
			fg_spear.goal_mode = 0
			fg_spear.position = Vector3(cur_x + 6.5, cur_y, 0.0)
			traps.add_child(fg_spear)
		var rg := SCENE_REAL_GOAL.instantiate()
		rg.name = "RealGoal"
		rg.position = Vector3(cur_x + arena_w - 4.0, cur_y, 0.0)
		traps.add_child(rg)

	# Update camera max_x
	var cam := get_node_or_null("GameCamera") as GameCamera
	if cam != null:
		cam.max_x = cur_x + arena_w - 2.0

	# Populate Z = -5 background & Z = +3 foreground props
	_populate_scenery(bg, fg, cur_x + arena_w, world_num)


func _pick_world_trap(world_num: int, rng: RandomNumberGenerator) -> String:
	var pool: Array[String] = []
	match world_num:
		2: pool = ["conveyor", "copycat", "zpop", "coin"]
		3: pool = ["gravity", "coin", "shy", "copycat"]
		4: pool = ["elastic", "spike", "shy", "zpop"]
		5: pool = ["fake_cp", "copycat", "spike", "elastic"]
		6: pool = ["shy", "elastic", "spike"]
		7: pool = ["conveyor", "shy", "zpop", "elastic"]
		8: pool = ["zpop", "gravity", "conveyor", "coin"]
		9: pool = ["shy", "elastic", "copycat", "fake_cp"]
		_: pool = ["coin", "shy", "copycat", "elastic", "zpop", "conveyor", "fake_cp", "gravity"]
	return pool[rng.randi() % pool.size()]


func _maybe_add_checkpoint(traps: Node3D, seg: int, cp_seg: int, x: float, y: float) -> void:
	if seg == cp_seg:
		var cp := SCENE_REAL_CP.instantiate()
		cp.position = Vector3(x, y, 0.0)
		traps.add_child(cp)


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


func _populate_scenery(bg: Node3D, fg: Node3D, max_x: float, world_num: int) -> void:
	var x := -8.0
	var idx := 0
	var box_m := BoxMesh.new()
	box_m.size = Vector3.ONE
	var cyl_m := CylinderMesh.new()
	cyl_m.top_radius = 0.45
	cyl_m.bottom_radius = 0.55
	cyl_m.height = 1.0
	var prism_m := PrismMesh.new()
	prism_m.size = Vector3.ONE

	while x <= max_x + 10.0:
		idx += 1
		var h := 6.0 + float(idx % 3) * 2.2
		var p := MeshInstance3D.new()
		p.name = "BG_%d" % idx
		p.mesh = prism_m if world_num in [3, 7] else (cyl_m if idx % 2 == 0 else box_m)
		p.position = Vector3(x, h * 0.35 - 2.0, -5.0)
		p.scale = Vector3(2.0, h, 1.5)
		bg.add_child(p)
		x += 11.0

	var fx := -4.0
	var fidx := 0
	while fx <= max_x + 6.0:
		fidx += 1
		var fp := MeshInstance3D.new()
		fp.name = "FG_%d" % fidx
		fp.mesh = prism_m if world_num in [3, 7, 9] else cyl_m
		fp.position = Vector3(fx, -3.4, 3.0)
		fp.scale = Vector3(1.4, 3.2, 1.0)
		fg.add_child(fp)
		fx += 16.0
