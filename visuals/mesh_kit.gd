extends RefCounted

## Stylized 3D Mesh & Biome Prop Kit for Lie & Die.
## Builds chamfered/beveled geometry, multi-layer parallax silhouettes, and
## biome-specific architectural & nature props with custom shaders.

const SHADER_BIOME_PLATFORM := preload("res://visuals/shaders/biome_platform.gdshader")
const SHADER_ANIMATED_LAVA := preload("res://visuals/shaders/animated_lava.gdshader")
const SHADER_PARALLAX_HORIZON := preload("res://visuals/shaders/parallax_horizon.gdshader")
const CraftMaterials := preload("res://visuals/craft_materials.gd")


static func make_biome_platform_material(pal: Dictionary, world_style: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_BIOME_PLATFORM
	mat.set_shader_parameter("side_color", pal["plat_color"])
	mat.set_shader_parameter("top_color", pal["top_color"])
	mat.set_shader_parameter("accent_color", pal["trim_color"])
	var em_strength: float = float(pal.get("top_emissive", 0.0))
	mat.set_shader_parameter("emissive_color", pal["top_color"] if em_strength > 0.0 else pal["rim_color"])
	mat.set_shader_parameter("emissive_strength", em_strength)
	var is_metal := (str(pal.get("plat_kind", "")) == "metal")
	var is_crystal := (str(pal.get("top_kind", "")) == "crystal")
	mat.set_shader_parameter("metallic_val", 0.72 if is_metal else (0.22 if is_crystal else 0.06))
	mat.set_shader_parameter("roughness_val", 0.34 if is_metal else (0.24 if is_crystal else 0.74))
	mat.set_shader_parameter("pattern_scale", 0.85)
	mat.set_shader_parameter("style_mode", world_style)
	return mat


static func make_lava_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_ANIMATED_LAVA
	return mat


static func make_horizon_material(base_col: Color, horizon_col: Color, mist: float = 0.45) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_PARALLAX_HORIZON
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("horizon_color", horizon_col)
	mat.set_shader_parameter("mist_amount", mist)
	return mat


## Builds a chamfered 3D prism/box mesh (beveled top & bottom edges) using SurfaceTool.
static func make_beveled_box_mesh(size: Vector3, bevel: float = 0.14) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := minf(bevel, minf(hx * 0.35, minf(hy * 0.4, hz * 0.35)))

	# 4 horizontal cross-section rings from bottom (-hy) to top (+hy)
	var rings := [
		{"y": -hy, "rx": hx - b, "rz": hz - b},
		{"y": -hy + b, "rx": hx, "rz": hz},
		{"y": hy - b, "rx": hx, "rz": hz},
		{"y": hy, "rx": hx - b, "rz": hz - b},
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Helper to add a quad (a, b, c, d) in Godot clockwise front-face winding
	var add_quad := func(a: Vector3, b_pt: Vector3, c: Vector3, d: Vector3) -> void:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b_pt)
		st.add_vertex(a)
		st.add_vertex(d)
		st.add_vertex(c)

	# Side bands between rings
	for r in range(rings.size() - 1):
		var r0: Dictionary = rings[r]
		var r1: Dictionary = rings[r + 1]
		var y0: float = r0["y"]
		var y1: float = r1["y"]
		var x0: float = r0["rx"]
		var z0: float = r0["rz"]
		var x1: float = r1["rx"]
		var z1: float = r1["rz"]

		var p0 := [
			Vector3(-x0, y0, z0),
			Vector3(x0, y0, z0),
			Vector3(x0, y0, -z0),
			Vector3(-x0, y0, -z0),
		]
		var p1 := [
			Vector3(-x1, y1, z1),
			Vector3(x1, y1, z1),
			Vector3(x1, y1, -z1),
			Vector3(-x1, y1, -z1),
		]
		for side in range(4):
			var nxt := (side + 1) % 4
			add_quad.call(p0[side], p0[nxt], p1[nxt], p1[side])

	# Top cap (+hy)
	var rt: Dictionary = rings[3]
	var yt: float = rt["y"]
	var xt: float = rt["rx"]
	var zt: float = rt["rz"]
	add_quad.call(
		Vector3(-xt, yt, zt),
		Vector3(xt, yt, zt),
		Vector3(xt, yt, -zt),
		Vector3(-xt, yt, -zt)
	)

	# Bottom cap (-hy)
	var rb: Dictionary = rings[0]
	var yb: float = rb["y"]
	var xb: float = rb["rx"]
	var zb: float = rb["rz"]
	add_quad.call(
		Vector3(-xb, yb, -zb),
		Vector3(xb, yb, -zb),
		Vector3(xb, yb, zb),
		Vector3(-xb, yb, zb)
	)

	st.generate_normals()
	return st.commit()


## Builds a faceted rock/cliff underside wedge so floating platforms feel grounded & sculpted.
static func add_platform_underside(
	plat: StaticBody3D,
	sz: Vector3,
	mat_side: Material,
	mat_accent: Material,
	world_theme: int
) -> void:
	if sz.x < 2.2 or plat.position.y > 7.5:
		return

	var under_root := Node3D.new()
	under_root.name = "SculptedUnderside"
	plat.add_child(under_root)

	if world_theme in [3, 4, 8]:
		# Industrial / Cyber steel girder trusses & glowing underside conduits
		var girder := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(sz.x - 0.5, 0.32, sz.z * 0.58)
		gm.material = mat_accent
		girder.mesh = gm
		girder.position = Vector3(0.0, -sz.y * 0.5 - 0.16, 0.0)
		under_root.add_child(girder)

		var brace_count := maxi(2, int(sz.x / 3.8))
		var step := (sz.x - 1.2) / float(maxi(1, brace_count - 1))
		for i in range(brace_count):
			var bx := -(sz.x - 1.2) * 0.5 + float(i) * step
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.20
			pm.bottom_radius = 0.14
			pm.height = 1.6
			pm.radial_segments = 6
			pm.material = mat_accent
			post.mesh = pm
			post.position = Vector3(bx, -sz.y * 0.5 - 0.85, 0.0)
			under_root.add_child(post)
	elif world_theme in [5, 6, 7]:
		# Crystal / Ice stalactite spikes hanging beneath the platform
		var count := maxi(2, int(sz.x / 2.6))
		var step := (sz.x - 1.0) / float(maxi(1, count - 1))
		for i in range(count):
			var sx := -(sz.x - 1.0) * 0.5 + float(i) * step
			var sh := 0.9 + fmod(absf(sx * 0.73), 1.3)
			var spike := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.42
			sm.bottom_radius = 0.04
			sm.height = sh
			sm.radial_segments = 5
			sm.material = mat_side if i % 2 == 0 else mat_accent
			spike.mesh = sm
			spike.position = Vector3(sx, -sz.y * 0.5 - sh * 0.45, (float(i % 2) - 0.5) * 0.4)
			under_root.add_child(spike)
	else:
		# Tapered sculpted earth/stone bedrock base cleanly tucked beneath platform
		var rock := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.5
		rm.bottom_radius = 0.30
		rm.height = 1.0
		rm.radial_segments = 8
		rm.material = mat_side
		rock.mesh = rm
		rock.scale = Vector3(sz.x * 0.84, 0.85, sz.z * 0.72)
		rock.position = Vector3(0.0, -sz.y * 0.5 - 0.46, 0.0)
		under_root.add_child(rock)


## Builds multi-layer parallax mountain/city/crystal horizon silhouettes + clouds (replaces flat wall!).
static func build_parallax_world(
	parent: Node3D,
	pal: Dictionary,
	world_theme: int,
	max_x: float,
	animated_clouds: Array[Dictionary]
) -> void:
	if parent.get_node_or_null("ParallaxHorizon") != null:
		return

	var root := Node3D.new()
	root.name = "ParallaxHorizon"
	parent.add_child(root)

	var horizon_col: Color = pal["fog_color"]
	var far_col: Color = (pal["backdrop_color"] as Color).lerp(horizon_col, 0.25)
	var mid_col: Color = (pal["bg1_color"] as Color).darkened(0.18)

	var mat_far := make_horizon_material(far_col, horizon_col, 0.55)
	var mat_mid := make_horizon_material(mid_col, horizon_col, 0.32)

	var is_mobile := OS.has_feature("mobile")
	var span_end := maxf(110.0, max_x + 35.0)

	# Layer 1: Far horizon silhouettes at Z = -22.0
	var x := -28.0
	var idx := 0
	while x < span_end:
		idx += 1
		var w := 11.0 + float((idx * 5) % 9)
		var h := 12.0 + float((idx * 7) % 14)
		var sil := MeshInstance3D.new()
		if world_theme in [3, 4, 8]:
			# Industrial / Cyber skyline towers
			var bm := BoxMesh.new()
			bm.size = Vector3(w * 0.55, h, 2.2)
			bm.material = mat_far
			sil.mesh = bm
			sil.position = Vector3(x, h * 0.35 - 6.0, -22.0 - float(idx % 3) * 2.5)
		elif world_theme in [5, 6, 7]:
			# Jagged crystal / ice peaks
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2
			cm.bottom_radius = w * 0.45
			cm.height = h
			cm.radial_segments = 5
			cm.material = mat_far
			sil.mesh = cm
			sil.position = Vector3(x, h * 0.32 - 6.0, -22.0 - float(idx % 3) * 2.0)
			sil.rotation_degrees.z = float((idx % 3) - 1) * 7.0
		else:
			# Layered mountain peaks / temple ridges
			var pm := PrismMesh.new()
			pm.size = Vector3(w * 1.45, h, 3.0)
			pm.material = mat_far
			sil.mesh = pm
			sil.position = Vector3(x, h * 0.30 - 6.5, -22.0 - float(idx % 3) * 2.5)
		sil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sil)
		x += 12.5 if is_mobile else 9.5

	# Layer 2: Mid-distance ridges / arches / towers at Z = -13.5
	var mx := -20.0
	var midx := 0
	while mx < span_end:
		midx += 1
		var mh := 7.0 + float((midx * 3) % 8)
		var m_node := MeshInstance3D.new()
		if world_theme in [3, 4, 8, 9, 10]:
			var bm := BoxMesh.new()
			bm.size = Vector3(3.4 + float(midx % 3) * 1.2, mh, 1.8)
			bm.material = mat_mid
			m_node.mesh = bm
			m_node.position = Vector3(mx, mh * 0.32 - 5.5, -13.5 - float(midx % 2) * 1.8)
		else:
			var pm := PrismMesh.new()
			pm.size = Vector3(9.0 + float(midx % 4) * 2.0, mh, 2.2)
			pm.material = mat_mid
			m_node.mesh = pm
			m_node.position = Vector3(mx, mh * 0.28 - 5.5, -13.5 - float(midx % 2) * 1.6)
		m_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m_node)
		mx += 14.0 if is_mobile else 10.5

	# Layer 3: Drifting stylized low-poly clouds or glowing sky ribbons at Z = -15..-10
	var cloud_mat := StandardMaterial3D.new()
	var is_dark_world := world_theme in [4, 5, 6, 8, 10]
	var cloud_col: Color = (pal["rim_color"] as Color).lerp(Color.WHITE, 0.35) if is_dark_world else Color(0.98, 0.98, 1.0)
	cloud_mat.albedo_color = cloud_col
	cloud_mat.roughness = 0.92
	if is_dark_world:
		cloud_mat.emission_enabled = true
		cloud_mat.emission = pal["rim_color"]
		cloud_mat.emission_energy_multiplier = 0.45

	var cloud_count := 6 if is_mobile else 10
	for c in range(cloud_count):
		var cloud := Node3D.new()
		var cx := -10.0 + float(c) * (span_end / float(cloud_count))
		var cy := 8.5 + float((c * 3) % 5) * 1.5
		var cz := -11.0 - float(c % 3) * 3.0
		cloud.position = Vector3(cx, cy, cz)

		for puff in range(3):
			var pm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.15 if puff == 1 else 0.82
			sm.height = sm.radius * 1.25
			sm.radial_segments = 10
			sm.rings = 5
			sm.material = cloud_mat
			pm.mesh = sm
			pm.scale = Vector3(1.5, 0.72, 0.85)
			pm.position = Vector3((float(puff) - 1.0) * 1.35, 0.22 if puff == 1 else 0.0, 0.0)
			pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.add_child(pm)

		root.add_child(cloud)
		animated_clouds.append({
			"node": cloud,
			"speed": 0.45 + float(c % 4) * 0.22,
			"min_x": -22.0,
			"max_x": span_end + 15.0
		})


## Builds rich biome-specific 3D background props at Z = -5.2..-6.8 (replaces generic pinwheels!).
static func spawn_biome_props(
	parent: Node3D,
	pal: Dictionary,
	world_theme: int,
	max_x: float,
	rotators: Array[Dictionary],
	swayers: Array[Dictionary]
) -> void:
	var root := Node3D.new()
	root.name = "BiomeProps"
	parent.add_child(root)

	var is_mobile := OS.has_feature("mobile")
	var step := 15.0 if is_mobile else 11.5
	var x := -4.0
	var idx := 0

	var mat_primary := CraftMaterials.make_cardboard_material(pal["bg1_color"])
	var mat_accent := CraftMaterials.make_felt_material(pal["bg2_color"], pal["bg2_color"], float(pal.get("bg2_emissive", 0.0)))
	var mat_metal := CraftMaterials.make_metal_material(pal["rivet_color"], pal["rim_color"], 0.25)
	var mat_glow := StandardMaterial3D.new()
	mat_glow.albedo_color = pal["rim_color"]
	mat_glow.emission_enabled = true
	mat_glow.emission = pal["rim_color"]
	mat_glow.emission_energy_multiplier = 2.0

	while x <= maxf(85.0, max_x + 8.0):
		idx += 1
		var prop := Node3D.new()
		prop.position = Vector3(x, -1.8, -5.4 - float(idx % 2) * 1.1)

		if world_theme in [1, 2]:
			# Stylized multi-tiered pine tree OR rotating windmill
			if idx % 3 == 0:
				_build_windmill(prop, mat_primary, mat_accent, mat_metal, rotators, idx)
			else:
				_build_stylized_tree(prop, mat_primary, mat_accent, swayers, idx)
		elif world_theme in [3, 4]:
			# Industrial smokestack / rotating cogwheel / glowing pipe tower
			if idx % 2 == 0:
				_build_factory_gear_tower(prop, mat_primary, mat_metal, mat_glow, rotators, idx)
			else:
				_build_pipe_pillar(prop, mat_primary, mat_accent, mat_glow)
		elif world_theme in [5, 6]:
			# Glowing multi-shard crystal cluster
			_build_crystal_cluster(prop, mat_accent, mat_glow, idx)
		elif world_theme == 7:
			# Broken temple column & mossy archway
			_build_temple_column(prop, mat_primary, mat_accent, idx)
		elif world_theme == 8:
			# Volcanic obsidian spire with glowing lava core
			_build_volcanic_spire(prop, mat_primary, mat_glow, idx)
		elif world_theme in [9, 10]:
			# Royal fortress tower with swaying banner & brazier
			_build_royal_pillar(prop, mat_primary, mat_accent, mat_metal, mat_glow, swayers, idx)
		else:
			_build_stylized_tree(prop, mat_primary, mat_accent, swayers, idx)

		root.add_child(prop)
		x += step


static func _build_stylized_tree(prop: Node3D, mat_trunk: Material, mat_leaf: Material, swayers: Array[Dictionary], idx: int) -> void:
	var h_scale := 0.85 + float(idx % 3) * 0.25
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.36
	tm.height = 3.2 * h_scale
	tm.radial_segments = 7
	tm.material = mat_trunk
	trunk.mesh = tm
	trunk.position = Vector3(0.0, 1.6 * h_scale, 0.0)
	prop.add_child(trunk)

	var foliage := Node3D.new()
	foliage.position = Vector3(0.0, 2.7 * h_scale, 0.0)
	prop.add_child(foliage)

	for tier in range(3):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = (1.65 - float(tier) * 0.36) * h_scale
		cm.height = (1.7 - float(tier) * 0.2) * h_scale
		cm.radial_segments = 7
		cm.material = mat_leaf
		cone.mesh = cm
		cone.position = Vector3(0.0, float(tier) * 1.05 * h_scale, 0.0)
		foliage.add_child(cone)

	swayers.append({"node": foliage, "phase": float(idx) * 1.3})


static func _build_windmill(prop: Node3D, mat_body: Material, mat_sail: Material, mat_hub: Material, rotators: Array[Dictionary], idx: int) -> void:
	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.75
	tm.bottom_radius = 1.25
	tm.height = 6.2
	tm.radial_segments = 8
	tm.material = mat_body
	tower.mesh = tm
	tower.position = Vector3(0.0, 3.1, 0.0)
	prop.add_child(tower)

	var rotor := Node3D.new()
	rotor.position = Vector3(0.0, 5.4, 0.85)
	prop.add_child(rotor)

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.35
	hm.bottom_radius = 0.35
	hm.height = 0.35
	hm.material = mat_hub
	hub.mesh = hm
	hub.rotation_degrees.x = 90.0
	rotor.add_child(hub)

	var blade_m := BoxMesh.new()
	blade_m.size = Vector3(0.45, 2.6, 0.08)
	blade_m.material = mat_sail
	for b in range(4):
		var arm := Node3D.new()
		arm.rotation_degrees.z = float(b) * 90.0
		var blade := MeshInstance3D.new()
		blade.mesh = blade_m
		blade.position = Vector3(0.0, 1.5, 0.0)
		arm.add_child(blade)
		rotor.add_child(arm)

	rotators.append({"node": rotor, "speed": 0.45 if idx % 2 == 0 else -0.40})


static func _build_factory_gear_tower(prop: Node3D, mat_body: Material, mat_metal: Material, mat_glow: Material, rotators: Array[Dictionary], idx: int) -> void:
	var col := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.5, 7.5, 1.2)
	cm.material = mat_body
	col.mesh = cm
	col.position = Vector3(0.0, 3.75, 0.0)
	prop.add_child(col)

	var gear := Node3D.new()
	gear.position = Vector3(0.0, 5.6, 0.75)
	prop.add_child(gear)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 1.05
	rm.outer_radius = 1.55
	rm.rings = 12
	rm.ring_segments = 6
	rm.material = mat_metal
	ring.mesh = rm
	ring.rotation_degrees.x = 90.0
	gear.add_child(ring)

	var tooth_m := BoxMesh.new()
	tooth_m.size = Vector3(0.36, 0.48, 0.25)
	tooth_m.material = mat_metal
	for t in range(8):
		var a := float(t) * TAU / 8.0
		var tooth := MeshInstance3D.new()
		tooth.mesh = tooth_m
		tooth.position = Vector3(cos(a) * 1.68, sin(a) * 1.68, 0.0)
		tooth.rotation.z = a - PI * 0.5
		gear.add_child(tooth)

	var core := MeshInstance3D.new()
	var cr := SphereMesh.new()
	cr.radius = 0.35
	cr.height = 0.7
	cr.material = mat_glow
	core.mesh = cr
	gear.add_child(core)

	rotators.append({"node": gear, "speed": 0.55 if idx % 2 == 0 else -0.55})


static func _build_pipe_pillar(prop: Node3D, mat_body: Material, mat_accent: Material, mat_glow: Material) -> void:
	var pipe := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.55
	pm.bottom_radius = 0.55
	pm.height = 8.2
	pm.radial_segments = 10
	pm.material = mat_body
	pipe.mesh = pm
	pipe.position = Vector3(0.0, 4.1, 0.0)
	prop.add_child(pipe)

	for ry in [2.2, 5.4, 7.6]:
		var collar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.74
		cm.bottom_radius = 0.74
		cm.height = 0.38
		cm.radial_segments = 10
		cm.material = mat_accent if ry < 7.0 else mat_glow
		collar.mesh = cm
		collar.position = Vector3(0.0, ry, 0.0)
		prop.add_child(collar)


static func _build_crystal_cluster(prop: Node3D, mat_crystal: Material, mat_glow: Material, idx: int) -> void:
	var angles := [-24.0, 0.0, 22.0]
	var heights := [3.6, 5.4 + float(idx % 3) * 0.9, 3.1]
	for i in range(3):
		var shard := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.06
		sm.bottom_radius = 0.55 if i == 1 else 0.38
		sm.height = heights[i]
		sm.radial_segments = 6
		sm.material = mat_glow if i == 1 else mat_crystal
		shard.mesh = sm
		shard.position = Vector3((float(i) - 1.0) * 0.75, heights[i] * 0.45, 0.0)
		shard.rotation_degrees.z = angles[i]
		prop.add_child(shard)


static func _build_temple_column(prop: Node3D, mat_stone: Material, mat_moss: Material, idx: int) -> void:
	var h := 5.2 + float(idx % 3) * 1.5
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.58
	cm.bottom_radius = 0.68
	cm.height = h
	cm.radial_segments = 8
	cm.material = mat_stone
	col.mesh = cm
	col.position = Vector3(0.0, h * 0.5, 0.0)
	prop.add_child(col)

	var cap := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.85, 0.48, 1.55)
	bm.material = mat_moss if idx % 2 == 0 else mat_stone
	cap.mesh = bm
	cap.position = Vector3(0.0, h + 0.15, 0.0)
	prop.add_child(cap)


static func _build_volcanic_spire(prop: Node3D, mat_rock: Material, mat_glow: Material, idx: int) -> void:
	var h := 5.8 + float(idx % 3) * 1.6
	var spire := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.18
	sm.bottom_radius = 1.35
	sm.height = h
	sm.radial_segments = 6
	sm.material = mat_rock
	spire.mesh = sm
	spire.position = Vector3(0.0, h * 0.5, 0.0)
	prop.add_child(spire)

	var vein := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.22, h * 0.68, 0.9)
	vm.material = mat_glow
	vein.mesh = vm
	vein.position = Vector3(0.0, h * 0.40, 0.32)
	prop.add_child(vein)


static func _build_royal_pillar(
	prop: Node3D,
	mat_stone: Material,
	mat_banner: Material,
	mat_gold: Material,
	mat_glow: Material,
	swayers: Array[Dictionary],
	idx: int
) -> void:
	var pillar := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.4, 8.2, 1.2)
	pm.material = mat_stone
	pillar.mesh = pm
	pillar.position = Vector3(0.0, 4.1, 0.0)
	prop.add_child(pillar)

	var crown := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.85, 0.55, 1.5)
	cm.material = mat_gold
	crown.mesh = cm
	crown.position = Vector3(0.0, 8.2, 0.0)
	prop.add_child(crown)

	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.42
	fm.height = 0.84
	fm.material = mat_glow
	flame.mesh = fm
	flame.position = Vector3(0.0, 8.9, 0.0)
	prop.add_child(flame)

	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.92, 3.4, 0.10)
	bm.material = mat_banner
	banner.mesh = bm
	banner.position = Vector3(0.0, 5.4, 0.68)
	prop.add_child(banner)
	swayers.append({"node": banner, "phase": float(idx) * 0.9})
