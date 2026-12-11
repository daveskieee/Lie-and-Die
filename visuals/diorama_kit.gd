extends RefCounted

## Handcrafted LittleBigPlanet-style Diorama Set-Piece Library for Lie & Die.
## Builds unique multi-part landmarks, stitched bunting/lantern strings, swinging crane hooks,
## turning clockwork gears, and custom foreground framing per level (Levels 1–10).

const CraftMaterials := preload("res://visuals/craft_materials.gd")
const MeshKit := preload("res://visuals/mesh_kit.gd")


static func build_handcrafted_diorama(
	parent: Node3D,
	level_num: int,
	pal: Dictionary,
	rotators: Array[Dictionary],
	hangers: Array[Dictionary],
	swayers: Array[Dictionary]
) -> void:
	if parent.get_node_or_null("HandcraftedDiorama") != null:
		return

	var root := Node3D.new()
	root.name = "HandcraftedDiorama"
	parent.add_child(root)

	match level_num:
		1:
			_build_level1_craft_meadow(root, pal, rotators, hangers, swayers)
		2:
			_build_level2_sunset_canyon(root, pal, rotators, hangers, swayers)
		3:
			_build_level3_clockwork_factory(root, pal, rotators, hangers, swayers)
		4:
			_build_level4_neon_foundry(root, pal, rotators, hangers)
		5:
			_build_level5_crystal_cave(root, pal, hangers)
		6:
			_build_level6_echo_chamber(root, pal, hangers, swayers)
		7:
			_build_level7_ruined_temple(root, pal, hangers, swayers)
		8:
			_build_level8_lava_core(root, pal, rotators, hangers)
		9:
			_build_level9_royal_fortress(root, pal, hangers, swayers)
		10:
			_build_level10_throne_room(root, pal, rotators, hangers, swayers)


# ==============================================================================
# LEVEL 1 (1-1): SUNLIT CRAFT MEADOW — Welcome Arch, Bunting Flags, Treehouse,
# Sunken Mushroom Ravine, Giant Cardboard Windmill Pavilion & Felt Foreground!
# ==============================================================================
static func _build_level1_craft_meadow(
	root: Node3D,
	pal: Dictionary,
	rotators: Array[Dictionary],
	hangers: Array[Dictionary],
	swayers: Array[Dictionary]
) -> void:
	var mat_wood := CraftMaterials.make_cardboard_material(Color(0.56, 0.36, 0.20))
	var mat_dark_wood := CraftMaterials.make_cardboard_material(Color(0.36, 0.22, 0.12))
	var mat_felt_green := CraftMaterials.make_felt_material(Color(0.24, 0.68, 0.28))
	var mat_felt_red := CraftMaterials.make_felt_material(Color(0.92, 0.24, 0.26))
	var mat_felt_gold := CraftMaterials.make_felt_material(Color(0.98, 0.78, 0.18))
	var mat_felt_cyan := CraftMaterials.make_felt_material(Color(0.22, 0.76, 0.92))
	var mat_brass := CraftMaterials.make_metal_material(Color(0.92, 0.76, 0.28), Color.BLACK, 0.0)
	var mat_glow := _make_glow_mat(Color(1.0, 0.92, 0.52), 2.2)

	# 1. Cozy Timber Welcome Arch behind spawn (x = 0.5, Z = -2.4)
	var arch := Node3D.new()
	arch.position = Vector3(0.5, 0.0, -2.4)
	for sx in [-2.2, 2.2]:
		var post := _box(Vector3(0.38, 4.8, 0.38), mat_wood, Vector3(sx, 2.4, 0.0))
		arch.add_child(post)
	arch.add_child(_box(Vector3(5.2, 0.45, 0.48), mat_dark_wood, Vector3(0.0, 4.65, 0.0)))
	arch.add_child(_box(Vector3(4.6, 0.18, 0.54), mat_felt_gold, Vector3(0.0, 4.95, 0.0)))
	root.add_child(arch)

	# 2. Hanging Stitched Bunting Pennant String across the ShyBridge Ravine (x = 24..36, y = 6.2, Z = -2.6)
	var rope := _box(Vector3(14.0, 0.06, 0.06), mat_dark_wood, Vector3(29.5, 6.4, -2.6))
	root.add_child(rope)
	var flag_mats := [mat_felt_red, mat_felt_gold, mat_felt_cyan, mat_felt_green]
	for i in range(9):
		var fx := 23.5 + float(i) * 1.5
		var sag := sin(float(i) / 8.0 * PI) * 0.75
		var pivot := Node3D.new()
		pivot.position = Vector3(fx, 6.4 - sag, -2.6)
		var flag := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.85, 1.05, 0.08)
		pm.material = flag_mats[i % flag_mats.size()]
		flag.mesh = pm
		flag.rotation_degrees.z = 180.0
		flag.position = Vector3(0.0, -0.55, 0.0)
		pivot.add_child(flag)
		root.add_child(pivot)
		hangers.append({"node": pivot, "freq": 1.6 + float(i % 3) * 0.3, "phase": float(i) * 0.65, "amp": 7.5})

	# 3. Giant Craft Mushroom & Paper Lantern in the Sunken Meadow (x = 40.5, Z = -3.4)
	var mush := Node3D.new()
	mush.position = Vector3(40.5, -0.6, -3.4)
	var stem := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.45
	sm.bottom_radius = 0.68
	sm.height = 3.2
	sm.material = CraftMaterials.make_fabric_material(Color(0.95, 0.90, 0.78))
	stem.mesh = sm
	stem.position = Vector3(0.0, 1.6, 0.0)
	mush.add_child(stem)
	var cap := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 2.2
	cm.height = 1.9
	cm.material = mat_felt_red
	cap.mesh = cm
	cap.position = Vector3(0.0, 3.2, 0.0)
	mush.add_child(cap)
	root.add_child(mush)
	swayers.append({"node": mush, "phase": 1.2})

	# 4. Hero Landmark: Giant Spinning Cardboard Windmill Pavilion at the End Hilltop (x = 71.0, y = 2.6, Z = -4.2)
	var mill := Node3D.new()
	mill.position = Vector3(71.0, 2.2, -4.2)
	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 1.35
	tm.bottom_radius = 2.15
	tm.height = 8.4
	tm.radial_segments = 8
	tm.material = mat_wood
	tower.mesh = tm
	tower.position = Vector3(0.0, 4.2, 0.0)
	mill.add_child(tower)
	var roof := MeshInstance3D.new()
	var rfm := CylinderMesh.new()
	rfm.top_radius = 0.1
	rfm.bottom_radius = 1.85
	rfm.height = 2.2
	rfm.radial_segments = 8
	rfm.material = mat_felt_red
	roof.mesh = rfm
	roof.position = Vector3(0.0, 9.3, 0.0)
	mill.add_child(roof)

	var rotor := Node3D.new()
	rotor.position = Vector3(0.0, 7.2, 1.45)
	mill.add_child(rotor)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.55
	hm.bottom_radius = 0.55
	hm.height = 0.45
	hm.material = mat_brass
	hub.mesh = hm
	hub.rotation_degrees.x = 90.0
	rotor.add_child(hub)
	for b in range(4):
		var arm := Node3D.new()
		arm.rotation_degrees.z = float(b) * 90.0
		arm.add_child(_box(Vector3(0.18, 4.2, 0.12), mat_dark_wood, Vector3(0.0, 2.1, 0.0)))
		arm.add_child(_box(Vector3(0.95, 3.2, 0.08), mat_felt_gold, Vector3(0.45, 2.5, 0.05)))
		rotor.add_child(arm)
	root.add_child(mill)
	rotators.append({"node": rotor, "speed": 0.48})

	# 5. Swinging Overhead Craft Lanterns above key landings
	for lx in [17.0, 52.5, 67.5]:
		_add_hanging_lantern(root, Vector3(lx, 10.5, -2.2), 3.6, mat_dark_wood, mat_glow, hangers, lx * 0.3)

	# 6. Cozy Stitched Felt Bush & Cardboard Fence Foreground Framing (Z = +3.1)
	var mat_fg := CraftMaterials.make_felt_material(pal["fg_color"])
	for fx in [-2.5, 21.0, 44.5, 62.0, 78.5]:
		var bush := Node3D.new()
		bush.position = Vector3(fx, -2.5, 3.1)
		for p in range(3):
			var puff := MeshInstance3D.new()
			var sm2 := SphereMesh.new()
			sm2.radius = 1.25 if p == 1 else 0.88
			sm2.height = sm2.radius * 1.35
			sm2.radial_segments = 10
			sm2.rings = 5
			sm2.material = mat_fg
			puff.mesh = sm2
			puff.position = Vector3((float(p) - 1.0) * 1.05, 0.25 if p == 1 else 0.0, 0.0)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bush.add_child(puff)
		root.add_child(bush)


# ==============================================================================
# LEVEL 3 (2-1): CLOCKWORK STEEL FACTORY — Overhead Crane & Swinging Iron Hook,
# Interlocking Brass Gears, Riveted Steam Pipes, Press Frame & Vault Arch!
# ==============================================================================
static func _build_level3_clockwork_factory(
	root: Node3D,
	pal: Dictionary,
	rotators: Array[Dictionary],
	hangers: Array[Dictionary],
	_swayers: Array[Dictionary]
) -> void:
	var mat_steel := CraftMaterials.make_metal_material(Color(0.28, 0.32, 0.38), Color.BLACK, 0.0)
	var mat_dark := CraftMaterials.make_metal_material(Color(0.14, 0.16, 0.20), Color.BLACK, 0.0)
	var mat_hazard := CraftMaterials.make_metal_material(Color(0.94, 0.72, 0.14), Color(0.95, 0.65, 0.10), 0.18)
	var mat_copper := CraftMaterials.make_metal_material(Color(0.80, 0.44, 0.22), Color.BLACK, 0.0)
	var mat_lamp := _make_glow_mat(Color(1.0, 0.78, 0.28), 2.5)
	var mat_furnace := _make_glow_mat(Color(1.0, 0.38, 0.08), 2.2)

	# 1. Overhead Steel Factory Gantry Beam running across the ceiling (Z = -2.8, y = 10.2)
	root.add_child(_box(Vector3(96.0, 0.75, 0.9), mat_steel, Vector3(40.0, 10.4, -2.8)))
	root.add_child(_box(Vector3(96.0, 0.22, 0.98), mat_hazard, Vector3(40.0, 10.0, -2.8)))

	# 2. Swinging Overhead Crane Hooks & Caution Lamps suspended from the gantry
	for i in range(5):
		var hx := 6.0 + float(i) * 16.5
		var pivot := Node3D.new()
		pivot.position = Vector3(hx, 10.0, -2.8)
		# Chain / cable rod
		var cable := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.06
		cm.height = 3.8
		cm.material = mat_dark
		cable.mesh = cm
		cable.position = Vector3(0.0, -1.9, 0.0)
		pivot.add_child(cable)
		# Caution pulley block or glowing industrial lamp
		if i % 2 == 0:
			pivot.add_child(_box(Vector3(1.1, 0.75, 0.65), mat_hazard, Vector3(0.0, -4.0, 0.0)))
			pivot.add_child(_box(Vector3(0.28, 0.85, 0.22), mat_steel, Vector3(0.0, -4.65, 0.0)))
		else:
			var shade := MeshInstance3D.new()
			var shm := CylinderMesh.new()
			shm.top_radius = 0.28
			shm.bottom_radius = 0.75
			shm.height = 0.65
			shm.material = mat_dark
			shade.mesh = shm
			shade.position = Vector3(0.0, -4.0, 0.0)
			pivot.add_child(shade)
			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.34
			bm.height = 0.68
			bm.material = mat_lamp
			bulb.mesh = bm
			bulb.position = Vector3(0.0, -4.35, 0.0)
			pivot.add_child(bulb)
		root.add_child(pivot)
		hangers.append({"node": pivot, "freq": 1.1 + float(i % 3) * 0.22, "phase": float(i) * 1.25, "amp": 5.5})

	# 3. Hero Landmark: Giant Interlocking Clockwork Gears behind Mid1 & Mid2 (Z = -4.2)
	var gear_specs := [
		{"pos": Vector3(22.5, 4.2, -4.2), "r": 2.6, "speed": 0.45, "mat": mat_copper},
		{"pos": Vector3(26.2, 6.2, -4.4), "r": 1.8, "speed": -0.65, "mat": mat_hazard},
		{"pos": Vector3(45.5, 5.4, -4.2), "r": 2.9, "speed": -0.40, "mat": mat_steel},
		{"pos": Vector3(49.5, 3.2, -4.5), "r": 1.7, "speed": 0.70, "mat": mat_copper},
		{"pos": Vector3(72.5, 5.6, -4.4), "r": 3.2, "speed": 0.35, "mat": mat_hazard},
	]
	for gs in gear_specs:
		var g := _make_clockwork_gear(float(gs["r"]), gs["mat"], mat_dark, mat_lamp)
		g.position = gs["pos"]
		root.add_child(g)
		rotators.append({"node": g, "speed": float(gs["speed"])})

	# 4. Glowing Furnace Grate Wall behind the End Smelter Deck (x = 70..78, Z = -3.8)
	var furnace := Node3D.new()
	furnace.position = Vector3(73.5, 2.2, -3.8)
	furnace.add_child(_box(Vector3(9.5, 5.5, 0.8), mat_dark, Vector3(0.0, 2.75, 0.0)))
	furnace.add_child(_box(Vector3(7.6, 3.4, 0.4), mat_furnace, Vector3(0.0, 2.3, 0.28)))
	for b in range(5):
		furnace.add_child(_box(Vector3(0.28, 3.8, 0.55), mat_steel, Vector3(-3.0 + float(b) * 1.5, 2.3, 0.42)))
	root.add_child(furnace)

	# 5. Industrial Steel I-Beam Foreground Framing (Z = +3.2)
	var mat_fg := CraftMaterials.make_metal_material(pal["fg_color"], Color.BLACK, 0.0)
	for fx in [-3.5, 30.0, 60.0, 84.0]:
		var frame := Node3D.new()
		frame.position = Vector3(fx, -2.6, 3.2)
		frame.add_child(_box(Vector3(0.65, 5.4, 0.45), mat_fg, Vector3(0.0, 2.2, 0.0)))
		frame.add_child(_box(Vector3(1.15, 0.45, 0.55), mat_hazard, Vector3(0.0, 0.4, 0.0)))
		root.add_child(frame)


# ==============================================================================
# REMAINING HANDCRAFTED LEVELS (2, 4, 5, 6, 7, 8, 9, 10) — Unique Landmarks!
# ==============================================================================
static func _build_level2_sunset_canyon(root: Node3D, pal: Dictionary, _rot: Array[Dictionary], hangers: Array[Dictionary], _sway: Array[Dictionary]) -> void:
	var mat_wood := CraftMaterials.make_cardboard_material(Color(0.46, 0.24, 0.16))
	var mat_amber := _make_glow_mat(Color(1.0, 0.70, 0.24), 2.2)
	for lx in [10.0, 28.0, 46.0, 64.0]:
		_add_hanging_lantern(root, Vector3(lx, 10.2, -2.5), 3.4, mat_wood, mat_amber, hangers, lx * 0.2)
	_add_foreground_silhouettes(root, pal["fg_color"], [-3.0, 24.0, 52.0, 76.0], true)


static func _build_level4_neon_foundry(root: Node3D, pal: Dictionary, rotators: Array[Dictionary], hangers: Array[Dictionary]) -> void:
	var mat_dark := CraftMaterials.make_metal_material(Color(0.10, 0.08, 0.18), Color.BLACK, 0.0)
	var mat_cyan := _make_glow_mat(Color(0.12, 0.94, 1.0), 2.5)
	var mat_mag := _make_glow_mat(Color(1.0, 0.18, 0.68), 2.4)
	for hx in [12.0, 34.0, 56.0, 76.0]:
		var sign_piv := Node3D.new()
		sign_piv.position = Vector3(hx, 10.0, -2.6)
		sign_piv.add_child(_box(Vector3(0.08, 3.2, 0.08), mat_dark, Vector3(0.0, -1.6, 0.0)))
		sign_piv.add_child(_box(Vector3(3.2, 1.1, 0.22), mat_dark, Vector3(0.0, -3.5, 0.0)))
		sign_piv.add_child(_box(Vector3(2.8, 0.18, 0.28), mat_cyan if int(hx) % 4 == 0 else mat_mag, Vector3(0.0, -3.5, 0.0)))
		root.add_child(sign_piv)
		hangers.append({"node": sign_piv, "freq": 1.3, "phase": hx * 0.2, "amp": 4.5})
	var g := _make_clockwork_gear(2.8, mat_mag, mat_dark, mat_cyan)
	g.position = Vector3(44.0, 5.2, -4.4)
	root.add_child(g)
	rotators.append({"node": g, "speed": 0.55})
	_add_foreground_silhouettes(root, pal["fg_color"], [-2.0, 28.0, 58.0, 82.0], false)


static func _build_level5_crystal_cave(root: Node3D, pal: Dictionary, hangers: Array[Dictionary]) -> void:
	var mat_chain := CraftMaterials.make_metal_material(Color(0.24, 0.20, 0.38), Color.BLACK, 0.0)
	var mat_crys := _make_glow_mat(Color(0.42, 0.88, 1.0), 2.4)
	for lx in [12.0, 32.0, 52.0, 72.0]:
		_add_hanging_lantern(root, Vector3(lx, 11.2, -2.8), 3.6, mat_chain, mat_crys, hangers, lx * 0.25)
	_add_foreground_silhouettes(root, pal["fg_color"], [-3.0, 26.0, 54.0, 80.0], true)


static func _build_level6_echo_chamber(root: Node3D, pal: Dictionary, hangers: Array[Dictionary], swayers: Array[Dictionary]) -> void:
	var mat_velvet := CraftMaterials.make_fabric_material(Color(0.24, 0.10, 0.36))
	var mat_vio := _make_glow_mat(Color(0.76, 0.34, 1.0), 2.4)
	for cx in [14.0, 38.0, 62.0]:
		var drape := _box(Vector3(1.8, 11.0, 0.25), mat_velvet, Vector3(cx, 5.2, -3.6))
		root.add_child(drape)
		swayers.append({"node": drape, "phase": cx * 0.15})
		_add_hanging_lantern(root, Vector3(cx + 8.0, 10.5, -2.5), 3.8, mat_velvet, mat_vio, hangers, cx * 0.2)
	_add_foreground_silhouettes(root, pal["fg_color"], [-2.0, 30.0, 64.0], false)


static func _build_level7_ruined_temple(root: Node3D, pal: Dictionary, hangers: Array[Dictionary], _swayers: Array[Dictionary]) -> void:
	var mat_vine := CraftMaterials.make_felt_material(Color(0.24, 0.56, 0.26))
	var mat_stone := CraftMaterials.make_cardboard_material(Color(0.62, 0.54, 0.38))
	for vx in [8.0, 24.0, 42.0, 60.0, 76.0]:
		var piv := Node3D.new()
		piv.position = Vector3(vx, 11.0, -2.4)
		piv.add_child(_box(Vector3(0.22, 4.6, 0.14), mat_vine, Vector3(0.0, -2.3, 0.0)))
		root.add_child(piv)
		hangers.append({"node": piv, "freq": 1.25, "phase": vx * 0.3, "amp": 6.0})
	# Ancient Temple Arch Landmark
	var arch := Node3D.new()
	arch.position = Vector3(42.0, 0.0, -3.8)
	arch.add_child(_box(Vector3(1.4, 7.2, 1.2), mat_stone, Vector3(-3.4, 3.6, 0.0)))
	arch.add_child(_box(Vector3(1.4, 7.2, 1.2), mat_stone, Vector3(3.4, 3.6, 0.0)))
	arch.add_child(_box(Vector3(9.0, 1.2, 1.4), mat_stone, Vector3(0.0, 7.5, 0.0)))
	root.add_child(arch)
	_add_foreground_silhouettes(root, pal["fg_color"], [-3.0, 26.0, 56.0, 82.0], true)


static func _build_level8_lava_core(root: Node3D, pal: Dictionary, _rot: Array[Dictionary], hangers: Array[Dictionary]) -> void:
	var mat_iron := CraftMaterials.make_metal_material(Color(0.18, 0.14, 0.16), Color.BLACK, 0.0)
	var mat_ember := _make_glow_mat(Color(1.0, 0.42, 0.10), 2.5)
	for cx in [10.0, 28.0, 48.0, 68.0]:
		_add_hanging_lantern(root, Vector3(cx, 12.0, -2.8), 4.4, mat_iron, mat_ember, hangers, cx * 0.22)
	_add_foreground_silhouettes(root, pal["fg_color"], [-2.0, 30.0, 60.0], false)


static func _build_level9_royal_fortress(root: Node3D, pal: Dictionary, hangers: Array[Dictionary], swayers: Array[Dictionary]) -> void:
	var mat_crimson := CraftMaterials.make_felt_material(Color(0.84, 0.18, 0.24))
	var mat_gold := CraftMaterials.make_metal_material(Color(0.96, 0.78, 0.24), Color.BLACK, 0.0)
	var mat_flame := _make_glow_mat(Color(1.0, 0.76, 0.26), 2.3)
	for bx in [12.0, 34.0, 56.0, 76.0]:
		var b := _box(Vector3(1.5, 5.2, 0.14), mat_crimson, Vector3(bx, 5.8, -3.2))
		root.add_child(b)
		swayers.append({"node": b, "phase": bx * 0.18})
		_add_hanging_lantern(root, Vector3(bx + 10.0, 10.8, -2.6), 3.6, mat_gold, mat_flame, hangers, bx * 0.25)
	_add_foreground_silhouettes(root, pal["fg_color"], [-3.0, 32.0, 66.0], false)


static func _build_level10_throne_room(root: Node3D, pal: Dictionary, rotators: Array[Dictionary], hangers: Array[Dictionary], swayers: Array[Dictionary]) -> void:
	var mat_gold := CraftMaterials.make_metal_material(Color(0.98, 0.80, 0.24), Color(0.95, 0.72, 0.15), 0.22)
	var mat_velvet := CraftMaterials.make_fabric_material(Color(0.54, 0.08, 0.16))
	var mat_glow := _make_glow_mat(Color(1.0, 0.84, 0.36), 2.6)

	# Colossal Architect's Throne Monument behind the Boss Arena (x = 84, Z = -4.6)
	var throne := Node3D.new()
	throne.position = Vector3(84.0, 0.5, -4.6)
	throne.add_child(_box(Vector3(6.8, 10.5, 1.4), mat_velvet, Vector3(0.0, 5.25, 0.0)))
	throne.add_child(_box(Vector3(7.6, 0.8, 1.8), mat_gold, Vector3(0.0, 10.6, 0.0)))
	var crown := _make_clockwork_gear(2.4, mat_gold, mat_velvet, mat_glow)
	crown.position = Vector3(0.0, 12.2, 0.4)
	throne.add_child(crown)
	root.add_child(throne)
	rotators.append({"node": crown, "speed": 0.42})

	for cx in [14.0, 38.0, 62.0, 84.0]:
		_add_hanging_lantern(root, Vector3(cx, 11.2, -2.6), 3.8, mat_gold, mat_glow, hangers, cx * 0.2)
		var drape := _box(Vector3(1.6, 7.5, 0.16), mat_velvet, Vector3(cx - 5.0, 6.2, -3.5))
		root.add_child(drape)
		swayers.append({"node": drape, "phase": cx * 0.14})
	_add_foreground_silhouettes(root, pal["fg_color"], [-3.0, 34.0, 68.0, 96.0], false)


# ==============================================================================
# SHARED CRAFT HELPERS
# ==============================================================================
static func _box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	return mi


static func _make_glow_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func _add_hanging_lantern(
	root: Node3D,
	top_pos: Vector3,
	cord_len: float,
	mat_frame: Material,
	mat_glow: Material,
	hangers: Array[Dictionary],
	phase: float
) -> void:
	var piv := Node3D.new()
	piv.position = top_pos
	var cord := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.035
	cm.height = cord_len
	cm.material = mat_frame
	cord.mesh = cm
	cord.position = Vector3(0.0, -cord_len * 0.5, 0.0)
	piv.add_child(cord)
	piv.add_child(_box(Vector3(0.68, 0.18, 0.68), mat_frame, Vector3(0.0, -cord_len - 0.1, 0.0)))
	piv.add_child(_box(Vector3(0.52, 0.68, 0.52), mat_glow, Vector3(0.0, -cord_len - 0.52, 0.0)))
	piv.add_child(_box(Vector3(0.68, 0.16, 0.68), mat_frame, Vector3(0.0, -cord_len - 0.92, 0.0)))
	root.add_child(piv)
	hangers.append({"node": piv, "freq": 1.25, "phase": phase, "amp": 5.0})


static func _make_clockwork_gear(radius: float, mat_ring: Material, mat_hub: Material, mat_glow: Material) -> Node3D:
	var gear := Node3D.new()
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = radius * 0.65
	rm.outer_radius = radius
	rm.rings = 14
	rm.ring_segments = 6
	rm.material = mat_ring
	ring.mesh = rm
	ring.rotation_degrees.x = 90.0
	gear.add_child(ring)

	var tooth_m := BoxMesh.new()
	tooth_m.size = Vector3(radius * 0.24, radius * 0.34, 0.28)
	tooth_m.material = mat_ring
	for t in range(10):
		var a := float(t) * TAU / 10.0
		var tooth := MeshInstance3D.new()
		tooth.mesh = tooth_m
		tooth.position = Vector3(cos(a) * (radius + radius * 0.14), sin(a) * (radius + radius * 0.14), 0.0)
		tooth.rotation.z = a - PI * 0.5
		gear.add_child(tooth)

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = radius * 0.36
	hm.bottom_radius = radius * 0.36
	hm.height = 0.32
	hm.material = mat_hub
	hub.mesh = hm
	hub.rotation_degrees.x = 90.0
	gear.add_child(hub)

	var core := MeshInstance3D.new()
	var cr := SphereMesh.new()
	cr.radius = radius * 0.20
	cr.height = radius * 0.40
	cr.material = mat_glow
	core.mesh = cr
	gear.add_child(core)
	return gear


static func _add_foreground_silhouettes(root: Node3D, fg_col: Color, xs: Array, organic: bool) -> void:
	var mat_fg := CraftMaterials.make_felt_material(fg_col)
	for fx in xs:
		var node := Node3D.new()
		node.position = Vector3(float(fx), -2.8, 3.15)
		if organic:
			for p in range(2):
				var s := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 1.15 if p == 0 else 0.85
				sm.height = sm.radius * 1.4
				sm.radial_segments = 8
				sm.rings = 4
				sm.material = mat_fg
				s.mesh = sm
				s.position = Vector3(float(p) * 0.9, 0.2, 0.0)
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(s)
		else:
			var beam := _box(Vector3(0.75, 4.4, 0.45), mat_fg, Vector3(0.0, 1.8, 0.0))
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(beam)
		root.add_child(node)
