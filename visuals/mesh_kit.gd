extends RefCounted

## Stylized 3D Mesh & 10-World Living Environment Kit for Lie & Die.
## Builds solid chamfered/beveled geometry, continuous multi-layer parallax horizons,
## celestial sky centerpieces, drifting cloud/aurora decks, and 10 distinct biome prop kits.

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


static func make_horizon_material(base_col: Color, horizon_col: Color, mist: float = 0.32) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_PARALLAX_HORIZON
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("horizon_color", horizon_col)
	mat.set_shader_parameter("mist_amount", mist)
	return mat


## Builds a solid chamfered 3D prism/box mesh in Godot clockwise front-face winding.
static func make_beveled_box_mesh(size: Vector3, bevel: float = 0.14) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := minf(bevel, minf(hx * 0.35, minf(hy * 0.4, hz * 0.35)))

	var rings := [
		{"y": -hy, "rx": hx - b, "rz": hz - b},
		{"y": -hy + b, "rx": hx, "rz": hz},
		{"y": hy - b, "rx": hx, "rz": hz},
		{"y": hy, "rx": hx - b, "rz": hz - b},
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var add_quad := func(a: Vector3, b_pt: Vector3, c: Vector3, d: Vector3) -> void:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b_pt)
		st.add_vertex(a)
		st.add_vertex(d)
		st.add_vertex(c)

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

	var rt: Dictionary = rings[3]
	var yt: float = rt["y"]
	var xt: float = rt["rx"]
	var zt: float = rt["rz"]
	add_quad.call(Vector3(-xt, yt, zt), Vector3(xt, yt, zt), Vector3(xt, yt, -zt), Vector3(-xt, yt, -zt))

	var rb: Dictionary = rings[0]
	var yb: float = rb["y"]
	var xb: float = rb["rx"]
	var zb: float = rb["rz"]
	add_quad.call(Vector3(-xb, yb, -zb), Vector3(xb, yb, -zb), Vector3(xb, yb, zb), Vector3(-xb, yb, zb))

	st.generate_normals()
	return st.commit()


static func add_platform_underside(
	plat: StaticBody3D,
	sz: Vector3,
	mat_side: Material,
	mat_accent: Material,
	world_theme: int
) -> void:
	if sz.x < 2.0 or plat.position.y > 7.5:
		return

	var under_root := Node3D.new()
	under_root.name = "WorldPlatformArch"
	plat.add_child(under_root)

	var half_x := sz.x * 0.5
	var top_y := sz.y * 0.5
	var bot_y := -sz.y * 0.5

	match world_theme:
		1:
			# W1 Sunlit Meadow: Deep earthy mound + back wooden fence posts + 3D grass tufts!
			var mound := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.5
			rm.bottom_radius = 0.26
			rm.height = 1.0
			rm.radial_segments = 8
			rm.material = mat_side
			mound.mesh = rm
			mound.scale = Vector3(sz.x * 0.86, 1.25, sz.z * 0.74)
			mound.position = Vector3(0.0, bot_y - 0.62, 0.0)
			under_root.add_child(mound)

			if sz.x >= 4.0:
				var rail := MeshInstance3D.new()
				var rbm := BoxMesh.new()
				rbm.size = Vector3(sz.x - 0.8, 0.12, 0.10)
				rbm.material = mat_side
				rail.mesh = rbm
				rail.position = Vector3(0.0, top_y + 0.55, -sz.z * 0.45)
				under_root.add_child(rail)
				var post_cnt := maxi(2, int(sz.x / 3.2))
				for i in range(post_cnt):
					var px := -half_x + 0.5 + float(i) * ((sz.x - 1.0) / float(maxi(1, post_cnt - 1)))
					var post := MeshInstance3D.new()
					var pm := BoxMesh.new()
					pm.size = Vector3(0.14, 0.82, 0.14)
					pm.material = mat_side
					post.mesh = pm
					post.position = Vector3(px, top_y + 0.36, -sz.z * 0.45)
					under_root.add_child(post)
		2:
			# W2 Iron Factory: Industrial steel I-beam trusses + tall vertical factory stilts + back safety rail!
			var girder := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(sz.x - 0.3, 0.36, sz.z * 0.62)
			gm.material = mat_accent
			girder.mesh = gm
			girder.position = Vector3(0.0, bot_y - 0.18, 0.0)
			under_root.add_child(girder)
			for side in [-1.0, 1.0]:
				var stilt := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(0.32, 6.5, 0.32)
				sm.material = mat_side
				stilt.mesh = sm
				stilt.position = Vector3(side * (half_x - 0.65), bot_y - 3.4, -0.35)
				under_root.add_child(stilt)
			if sz.x >= 4.0:
				var hrail := MeshInstance3D.new()
				var hm := BoxMesh.new()
				hm.size = Vector3(sz.x - 0.6, 0.10, 0.08)
				hm.material = mat_accent
				hrail.mesh = hm
				hrail.position = Vector3(0.0, top_y + 0.72, -sz.z * 0.46)
				under_root.add_child(hrail)
		3:
			# W3 Crystal Cavern: Hanging amethyst stalactites + glowing corner crystal shards!
			var count := maxi(2, int(sz.x / 2.4))
			for i in range(count):
				var sx := -(sz.x - 1.0) * 0.5 + float(i) * ((sz.x - 1.0) / float(maxi(1, count - 1)))
				var sh := 1.2 + fmod(absf(sx * 0.73), 1.6)
				var stal := MeshInstance3D.new()
				var sm := CylinderMesh.new()
				sm.top_radius = 0.42
				sm.bottom_radius = 0.04
				sm.height = sh
				sm.radial_segments = 5
				sm.material = mat_accent if i % 2 == 0 else mat_side
				stal.mesh = sm
				stal.position = Vector3(sx, bot_y - sh * 0.48, 0.0)
				under_root.add_child(stal)
			for side in [-1.0, 1.0]:
				var shard := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.04
				cm.bottom_radius = 0.24
				cm.height = 0.95
				cm.radial_segments = 6
				cm.material = mat_accent
				shard.mesh = cm
				shard.position = Vector3(side * (half_x - 0.35), top_y + 0.35, -sz.z * 0.42)
				shard.rotation_degrees.z = side * -18.0
				under_root.add_child(shard)
		4:
			# W4 Obsidian Abyss: Floating dark obelisk core + levitating glowing violet halo ring underneath!
			var core := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.45
			cm.bottom_radius = 0.08
			cm.height = 1.6
			cm.radial_segments = 4
			cm.material = mat_side
			core.mesh = cm
			core.scale = Vector3(minf(sz.x * 0.45, 3.0), 1.0, 1.0)
			core.position = Vector3(0.0, bot_y - 0.78, 0.0)
			under_root.add_child(core)

			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = minf(half_x * 0.65, 2.2)
			tm.outer_radius = minf(half_x * 0.65, 2.2) + 0.18
			tm.rings = 14
			tm.ring_segments = 6
			tm.material = mat_accent
			ring.mesh = tm
			ring.position = Vector3(0.0, bot_y - 1.15, 0.0)
			under_root.add_child(ring)
		5:
			# W5 Ancient Temple: Stepped carved sandstone plinth + fluted stone pillars descending!
			var plinth := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(sz.x - 0.7, 0.48, sz.z * 0.82)
			pm.material = mat_side
			plinth.mesh = pm
			plinth.position = Vector3(0.0, bot_y - 0.24, 0.0)
			under_root.add_child(plinth)
			for side in [-1.0, 1.0]:
				var col := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.44
				cm.bottom_radius = 0.52
				cm.height = 6.0
				cm.radial_segments = 8
				cm.material = mat_side
				col.mesh = cm
				col.position = Vector3(side * (half_x - 0.95), bot_y - 3.3, -0.25)
				under_root.add_child(col)
		6:
			# W6 Magma Core: Rugged basalt volcanic crags + glowing lava fissure strip along underside!
			var crag := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.52
			rm.bottom_radius = 0.22
			rm.height = 1.0
			rm.radial_segments = 6
			rm.material = mat_side
			crag.mesh = rm
			crag.scale = Vector3(sz.x * 0.88, 1.45, sz.z * 0.78)
			crag.position = Vector3(0.0, bot_y - 0.70, 0.0)
			under_root.add_child(crag)
			var fissure := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(sz.x * 0.76, 0.16, sz.z * 0.84)
			fm.material = mat_accent
			fissure.mesh = fm
			fissure.position = Vector3(0.0, bot_y - 0.18, 0.0)
			under_root.add_child(fissure)
		7:
			# W7 Frostbite Peak: Thick overhanging snow-drift pillows + long sharp glacial icicles!
			var ic_cnt := maxi(3, int(sz.x / 1.9))
			for i in range(ic_cnt):
				var ix := -(sz.x - 0.8) * 0.5 + float(i) * ((sz.x - 0.8) / float(maxi(1, ic_cnt - 1)))
				var ih := 1.1 + fmod(absf(ix * 1.17), 1.8)
				var ic := MeshInstance3D.new()
				var im := CylinderMesh.new()
				im.top_radius = 0.28
				im.bottom_radius = 0.02
				im.height = ih
				im.radial_segments = 5
				im.material = mat_accent
				ic.mesh = im
				ic.position = Vector3(ix, bot_y - ih * 0.48, (float(i % 2) - 0.5) * 0.5)
				under_root.add_child(ic)
		8:
			# W8 Cyber Grid: Sleek glowing neon under-frame + holographic corner beacons!
			var frame := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(sz.x + 0.12, 0.14, sz.z + 0.12)
			fm.material = mat_accent
			frame.mesh = fm
			frame.position = Vector3(0.0, bot_y - 0.08, 0.0)
			under_root.add_child(frame)
			for side in [-1.0, 1.0]:
				var beacon := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.18, 0.95, 0.18)
				bm.material = mat_accent
				beacon.mesh = bm
				beacon.position = Vector3(side * (half_x - 0.25), top_y + 0.45, -sz.z * 0.46)
				under_root.add_child(beacon)
		9:
			# W9 Sky Citadel: White marble platforms resting on puffy 3D cloud cushions underneath!
			var cloud_mat := StandardMaterial3D.new()
			cloud_mat.albedo_color = Color(0.98, 0.99, 1.0)
			cloud_mat.roughness = 0.92
			var puff_cnt := maxi(3, int(sz.x / 2.2))
			for i in range(puff_cnt):
				var cx := -(sz.x - 1.2) * 0.5 + float(i) * ((sz.x - 1.2) / float(maxi(1, puff_cnt - 1)))
				var puff := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 1.05
				sm.height = 1.5
				sm.radial_segments = 10
				sm.rings = 5
				sm.material = cloud_mat
				puff.mesh = sm
				puff.scale = Vector3(1.35, 0.65, 0.95)
				puff.position = Vector3(cx, bot_y - 0.35, 0.0)
				under_root.add_child(puff)
		_:
			# W10 Architect's Throne: Royal gold-trimmed castle underside + flanking glowing braziers!
			var trim := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(sz.x - 0.4, 0.42, sz.z * 0.85)
			tm.material = mat_accent
			trim.mesh = tm
			trim.position = Vector3(0.0, bot_y - 0.21, 0.0)
			under_root.add_child(trim)
			for side in [-1.0, 1.0]:
				var braz := MeshInstance3D.new()
				var bm := CylinderMesh.new()
				bm.top_radius = 0.26
				bm.bottom_radius = 0.14
				bm.height = 0.65
				bm.radial_segments = 6
				bm.material = mat_accent
				braz.mesh = bm
				braz.position = Vector3(side * (half_x - 0.4), top_y + 0.32, -sz.z * 0.44)
				under_root.add_child(braz)


## Builds dense, living multi-layer parallax horizons + celestial sky centerpieces + clouds/aurora/drones!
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
	var far_col: Color = (pal["backdrop_color"] as Color).lerp(horizon_col, 0.18)
	var mid_col: Color = (pal["bg1_color"] as Color).darkened(0.14)
	var mat_far := make_horizon_material(far_col, horizon_col, 0.36)
	var mat_mid := make_horizon_material(mid_col, horizon_col, 0.22)

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = pal["rim_color"]
	glow_mat.emission_enabled = true
	glow_mat.emission = pal["rim_color"]
	glow_mat.emission_energy_multiplier = 2.4

	var is_mobile := OS.has_feature("mobile")
	var span_end := maxf(120.0, max_x + 42.0)

	# 0. Celestial Sky Centerpieces (Sun / Eclipse / Aurora / Synthwave Grid Sun / Halo Ring)
	_build_sky_centerpieces(root, pal, world_theme, span_end, animated_clouds)

	# 1. Dense Continuous Far Horizon Range at Z = -24..-20 (overlapping silhouettes -> NO dead gaps!)
	var x := -34.0
	var idx := 0
	var far_step := 9.5 if is_mobile else 7.0
	while x < span_end:
		idx += 1
		var w := 12.0 + float((idx * 5) % 8)
		var h := 14.0 + float((idx * 7) % 15)
		var sil := MeshInstance3D.new()
		if world_theme in [2, 8]:
			# Industrial / Cyber mega-skyscrapers with glowing rooftop beacons
			var bm := BoxMesh.new()
			bm.size = Vector3(w * 0.55, h, 2.6)
			bm.material = mat_far
			sil.mesh = bm
			sil.position = Vector3(x, h * 0.36 - 6.5, -22.0 - float(idx % 3) * 2.2)
			if idx % 2 == 0:
				var strip := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(w * 0.42, 0.35, 0.3)
				sm.material = glow_mat
				strip.mesh = sm
				strip.position = Vector3(0.0, h * 0.42, 1.35)
				sil.add_child(strip)
		elif world_theme in [3, 4, 6, 7]:
			# Towering crystal / obsidian / volcanic / glacier spires
			var cm := CylinderMesh.new()
			cm.top_radius = 0.25
			cm.bottom_radius = w * 0.48
			cm.height = h
			cm.radial_segments = 5
			cm.material = mat_far
			sil.mesh = cm
			sil.position = Vector3(x, h * 0.34 - 6.5, -22.0 - float(idx % 3) * 2.0)
			sil.rotation_degrees.z = float((idx % 3) - 1) * 8.0
		elif world_theme == 9:
			# Floating Sky Citadel islands in the distance!
			var island := CylinderMesh.new()
			island.top_radius = w * 0.48
			island.bottom_radius = 0.35
			island.height = 5.5 + float(idx % 3) * 1.8
			island.radial_segments = 7
			island.material = mat_far
			sil.mesh = island
			sil.position = Vector3(x, 4.0 + float((idx * 3) % 7) * 1.6, -21.0 - float(idx % 3) * 2.5)
		else:
			# Overlapping mountain peaks / stepped temple silhouettes / royal towers
			var pm := PrismMesh.new()
			pm.size = Vector3(w * 1.65, h, 3.2)
			pm.material = mat_far
			sil.mesh = pm
			sil.position = Vector3(x, h * 0.32 - 6.8, -22.0 - float(idx % 3) * 2.2)
		sil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sil)
		x += far_step

	# 2. Dense Mid-Distance Living Landmarks at Z = -13.5..-11.5
	var mx := -24.0
	var midx := 0
	var mid_step := 10.5 if is_mobile else 7.8
	while mx < span_end:
		midx += 1
		var mh := 8.5 + float((midx * 3) % 9)
		var m_node := MeshInstance3D.new()
		if world_theme in [2, 8, 10]:
			var bm := BoxMesh.new()
			bm.size = Vector3(3.6 + float(midx % 3) * 1.4, mh, 2.0)
			bm.material = mat_mid
			m_node.mesh = bm
			m_node.position = Vector3(mx, mh * 0.34 - 5.8, -13.5 - float(midx % 2) * 1.8)
			# Glowing neon / furnace windows on mid-ground buildings
			for wy in range(2):
				var win := MeshInstance3D.new()
				var wm := BoxMesh.new()
				wm.size = Vector3(1.8, 0.28, 0.2)
				wm.material = glow_mat
				win.mesh = wm
				win.position = Vector3(0.0, mh * 0.15 + float(wy) * 1.6, 1.05)
				m_node.add_child(win)
		elif world_theme == 6:
			# Glowing lava waterfalls cascading down mid-distance volcanic cliffs!
			var bm := BoxMesh.new()
			bm.size = Vector3(4.8, mh, 2.0)
			bm.material = mat_mid
			m_node.mesh = bm
			m_node.position = Vector3(mx, mh * 0.34 - 5.8, -13.5)
			if midx % 2 == 0:
				var fall := MeshInstance3D.new()
				var fm := BoxMesh.new()
				fm.size = Vector3(0.95, mh * 0.92, 0.22)
				fm.material = make_lava_material()
				fall.mesh = fm
				fall.position = Vector3(0.0, 0.0, 1.06)
				m_node.add_child(fall)
		else:
			var pm := PrismMesh.new()
			pm.size = Vector3(10.5 + float(midx % 4) * 2.2, mh, 2.4)
			pm.material = mat_mid
			m_node.mesh = pm
			m_node.position = Vector3(mx, mh * 0.30 - 5.8, -13.5 - float(midx % 2) * 1.6)
		m_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m_node)
		mx += mid_step

	# 3. Drifting Multi-Height Clouds / Mist Ribbons / Cyber Drones at Z = -16..-9
	var cloud_mat := StandardMaterial3D.new()
	var is_dark_world := world_theme in [3, 4, 6, 8, 10]
	var cloud_col: Color = (pal["rim_color"] as Color).lerp(Color.WHITE, 0.25) if is_dark_world else Color(0.98, 0.99, 1.0)
	cloud_mat.albedo_color = cloud_col
	cloud_mat.roughness = 0.90
	if is_dark_world:
		cloud_mat.emission_enabled = true
		cloud_mat.emission = pal["rim_color"]
		cloud_mat.emission_energy_multiplier = 0.65

	var cloud_count := 10 if is_mobile else 16
	for c in range(cloud_count):
		var cloud := Node3D.new()
		var cx := -14.0 + float(c) * (span_end / float(cloud_count))
		var cy := 5.5 + float((c * 3) % 6) * 1.9
		var cz := -9.5 - float(c % 4) * 2.4
		cloud.position = Vector3(cx, cy, cz)

		if world_theme == 8:
			# Drifting glowing Cyber Grid data-drones / holographic bars
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.8 + float(c % 3) * 1.2, 0.24, 0.24)
			bm.material = glow_mat
			bar.mesh = bm
			cloud.add_child(bar)
		else:
			for puff in range(3):
				var pm := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 1.35 if puff == 1 else 0.92
				sm.height = sm.radius * 1.2
				sm.radial_segments = 10
				sm.rings = 5
				sm.material = cloud_mat
				pm.mesh = sm
				pm.scale = Vector3(1.65, 0.68, 0.85)
				pm.position = Vector3((float(puff) - 1.0) * 1.5, 0.25 if puff == 1 else 0.0, 0.0)
				pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cloud.add_child(pm)

		root.add_child(cloud)
		animated_clouds.append({
			"node": cloud,
			"speed": 0.65 + float(c % 4) * 0.28,
			"min_x": -24.0,
			"max_x": span_end + 18.0
		})


static func _build_sky_centerpieces(
	root: Node3D,
	pal: Dictionary,
	world_theme: int,
	span_end: float,
	animated_clouds: Array[Dictionary]
) -> void:
	var sun_mat := StandardMaterial3D.new()
	var sun_col: Color = pal["rim_color"]
	if world_theme == 1:
		sun_col = Color(1.0, 0.92, 0.56)
	elif world_theme == 5:
		sun_col = Color(1.0, 0.78, 0.36)
	elif world_theme == 6:
		sun_col = Color(1.0, 0.34, 0.08)
	elif world_theme == 7:
		sun_col = Color(0.28, 1.0, 0.78)
	elif world_theme == 8:
		sun_col = Color(1.0, 0.18, 0.68)
	elif world_theme == 9:
		sun_col = Color(1.0, 0.94, 0.68)
	elif world_theme == 10:
		sun_col = Color(1.0, 0.22, 0.28)
	sun_mat.albedo_color = sun_col
	sun_mat.emission_enabled = true
	sun_mat.emission = sun_col
	sun_mat.emission_energy_multiplier = 2.2

	if world_theme == 7:
		# World 7 Frostbite Peak: Shimmering Aurora Borealis sky ribbons!
		var aurora_mat := StandardMaterial3D.new()
		aurora_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		aurora_mat.albedo_color = Color(0.25, 1.0, 0.76, 0.38)
		aurora_mat.emission_enabled = true
		aurora_mat.emission = Color(0.20, 0.95, 0.82)
		aurora_mat.emission_energy_multiplier = 1.6
		for a in range(4):
			var rib := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(26.0, 2.2, 0.3)
			bm.material = aurora_mat
			rib.mesh = bm
			rib.position = Vector3(12.0 + float(a) * 32.0, 12.5 + float(a % 2) * 2.2, -19.0)
			rib.rotation_degrees.z = -8.0 if a % 2 == 0 else 7.0
			root.add_child(rib)
			animated_clouds.append({"node": rib, "speed": 0.35, "min_x": -25.0, "max_x": span_end + 25.0})
	else:
		# Place 2-3 dramatic celestial discs / halos / eclipses along the stage sky so it's always visible!
		var count := maxi(2, int(span_end / 55.0))
		for i in range(count):
			var orb_root := Node3D.new()
			orb_root.position = Vector3(16.0 + float(i) * 52.0, 11.5, -26.0)
			var disc := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 4.2
			sm.height = 8.4
			sm.radial_segments = 16
			sm.rings = 8
			sm.material = sun_mat
			disc.mesh = sm
			disc.scale = Vector3(1.0, 1.0, 0.2)
			orb_root.add_child(disc)

			if world_theme in [4, 10]:
				# Dark Eclipse core!
				var dark := MeshInstance3D.new()
				var dm := SphereMesh.new()
				dm.radius = 3.65
				dm.height = 7.3
				var dmat := StandardMaterial3D.new()
				dmat.albedo_color = Color(0.02, 0.01, 0.04)
				dm.material = dmat
				dark.mesh = dm
				dark.scale = Vector3(1.0, 1.0, 0.25)
				dark.position = Vector3(0.0, 0.0, 0.35)
				orb_root.add_child(dark)
			elif world_theme in [8, 9]:
				# Giant glowing Halo Ring around the celestial body!
				var halo := MeshInstance3D.new()
				var hm := TorusMesh.new()
				hm.inner_radius = 5.0
				hm.outer_radius = 5.45
				hm.rings = 18
				hm.ring_segments = 6
				hm.material = sun_mat
				halo.mesh = hm
				halo.rotation_degrees = Vector3(72.0, 0.0, 14.0)
				orb_root.add_child(halo)

			root.add_child(orb_root)


## Builds 10 GENUINELY DISTINCT Biome Prop Kits at Z = -5.0..-6.8 (dense, alive, zero recycling!)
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
	var step := 13.5 if is_mobile else 11.5
	var x := -8.0
	var idx := 0

	var mat_primary := CraftMaterials.make_cardboard_material(pal["bg1_color"])
	var mat_accent := CraftMaterials.make_felt_material(pal["bg2_color"], pal["bg2_color"], float(pal.get("bg2_emissive", 0.0)))
	var mat_metal := CraftMaterials.make_metal_material(pal["rivet_color"], pal["rim_color"], 0.25)
	var mat_glow := StandardMaterial3D.new()
	mat_glow.albedo_color = pal["rim_color"]
	mat_glow.emission_enabled = true
	mat_glow.emission = pal["rim_color"]
	mat_glow.emission_energy_multiplier = 2.2

	while x <= maxf(95.0, max_x + 12.0):
		idx += 1
		var prop := Node3D.new()
		prop.position = Vector3(x, -1.8, -6.6 - float(idx % 3) * 1.1)

		match world_theme:
			1: # Sunlit Meadow: Pine trees & rotating windmills
				if idx % 3 == 0:
					_build_windmill(prop, mat_primary, mat_accent, mat_metal, rotators, idx)
				else:
					_build_stylized_tree(prop, mat_primary, mat_accent, swayers, idx, false)
			2: # Iron Factory: Giant rotating cogwheels & riveted steam pipes
				if idx % 2 == 0:
					_build_factory_gear_tower(prop, mat_primary, mat_metal, mat_glow, rotators, idx)
				else:
					_build_pipe_pillar(prop, mat_primary, mat_accent, mat_glow)
			3: # Crystal Cavern: Multi-shard glowing crystal clusters & floating runic obelisks
				_build_crystal_cluster(prop, mat_accent, mat_glow, idx)
			4: # Obsidian Abyss: Jagged dark monoliths with floating eerie rings
				_build_obsidian_monolith(prop, mat_primary, mat_glow, rotators, idx)
			5: # Ancient Temple: Weathered stone columns & mossy temple archways
				_build_temple_column(prop, mat_primary, mat_accent, idx)
			6: # Magma Core: Obsidian volcanic spires with pulsing magma veins
				_build_volcanic_spire(prop, mat_primary, mat_glow, idx)
			7: # Frostbite Peak: Snow-capped pines & jagged cyan ice glaciers!
				if idx % 2 == 0:
					_build_stylized_tree(prop, mat_primary, mat_accent, swayers, idx, true)
				else:
					_build_crystal_cluster(prop, mat_accent, mat_glow, idx)
			8: # Cyber Grid: Neon wireframe pylons & spinning holographic diamonds!
				_build_cyber_beacon(prop, mat_primary, mat_accent, mat_glow, rotators, idx)
			9: # Sky Citadel: White marble sanctuary arches & floating golden halo rings!
				_build_sky_citadel_arch(prop, mat_primary, mat_metal, mat_glow, rotators, idx)
			_: # World 10 Architect's Throne: Royal obsidian & gold crown pillars + swaying crimson banners
				_build_royal_pillar(prop, mat_primary, mat_accent, mat_metal, mat_glow, swayers, idx)

		root.add_child(prop)
		x += step


static func _build_stylized_tree(prop: Node3D, mat_trunk: Material, mat_leaf: Material, swayers: Array[Dictionary], idx: int, snow_capped: bool) -> void:
	var h_scale := 0.90 + float(idx % 3) * 0.28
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

	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.94, 0.98, 1.0)
	snow_mat.roughness = 0.65

	for tier in range(3):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = (1.65 - float(tier) * 0.36) * h_scale
		cm.height = (1.7 - float(tier) * 0.2) * h_scale
		cm.radial_segments = 7
		cm.material = snow_mat if (snow_capped and tier == 2) else mat_leaf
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
	cm.size = Vector3(1.5, 7.8, 1.2)
	cm.material = mat_body
	col.mesh = cm
	col.position = Vector3(0.0, 3.9, 0.0)
	prop.add_child(col)

	var gear := Node3D.new()
	gear.position = Vector3(0.0, 5.8, 0.75)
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
	pm.height = 8.4
	pm.radial_segments = 10
	pm.material = mat_body
	pipe.mesh = pm
	pipe.position = Vector3(0.0, 4.2, 0.0)
	prop.add_child(pipe)

	for ry in [2.2, 5.4, 7.8]:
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
	var heights := [4.0, 6.2 + float(idx % 3) * 1.0, 3.6]
	for i in range(3):
		var shard := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.06
		sm.bottom_radius = 0.58 if i == 1 else 0.40
		sm.height = heights[i]
		sm.radial_segments = 6
		sm.material = mat_glow if i == 1 else mat_crystal
		shard.mesh = sm
		shard.position = Vector3((float(i) - 1.0) * 0.78, heights[i] * 0.45, 0.0)
		shard.rotation_degrees.z = angles[i]
		prop.add_child(shard)


static func _build_obsidian_monolith(prop: Node3D, mat_rock: Material, mat_glow: Material, rotators: Array[Dictionary], idx: int) -> void:
	var h := 6.6 + float(idx % 3) * 1.4
	var ob := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.15, h, 0.95)
	bm.material = mat_rock
	ob.mesh = bm
	ob.position = Vector3(0.0, h * 0.5, 0.0)
	prop.add_child(ob)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.15
	tm.rings = 12
	tm.ring_segments = 6
	tm.material = mat_glow
	ring.mesh = tm
	ring.position = Vector3(0.0, h + 0.9, 0.0)
	ring.rotation_degrees.x = 68.0
	prop.add_child(ring)
	rotators.append({"node": ring, "speed": 0.9 if idx % 2 == 0 else -0.9})


static func _build_temple_column(prop: Node3D, mat_stone: Material, mat_moss: Material, idx: int) -> void:
	var h := 5.6 + float(idx % 3) * 1.6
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
	bm.size = Vector3(1.95, 0.50, 1.55)
	bm.material = mat_moss if idx % 2 == 0 else mat_stone
	cap.mesh = bm
	cap.position = Vector3(0.0, h + 0.15, 0.0)
	prop.add_child(cap)


static func _build_volcanic_spire(prop: Node3D, mat_rock: Material, mat_glow: Material, idx: int) -> void:
	var h := 6.2 + float(idx % 3) * 1.6
	var spire := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.18
	sm.bottom_radius = 1.4
	sm.height = h
	sm.radial_segments = 6
	sm.material = mat_rock
	spire.mesh = sm
	spire.position = Vector3(0.0, h * 0.5, 0.0)
	prop.add_child(spire)

	var vein := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.26, h * 0.72, 0.9)
	vm.material = mat_glow
	vein.mesh = vm
	vein.position = Vector3(0.0, h * 0.42, 0.34)
	prop.add_child(vein)


static func _build_cyber_beacon(prop: Node3D, mat_dark: Material, mat_neon: Material, mat_glow: Material, rotators: Array[Dictionary], idx: int) -> void:
	var pylon := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.95, 6.8, 0.95)
	bm.material = mat_dark
	pylon.mesh = bm
	pylon.position = Vector3(0.0, 3.4, 0.0)
	prop.add_child(pylon)

	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.20, 6.2, 1.05)
	sm.material = mat_neon
	strip.mesh = sm
	strip.position = Vector3(0.0, 3.4, 0.0)
	prop.add_child(strip)

	var holo := MeshInstance3D.new()
	var dm := PrismMesh.new()
	dm.size = Vector3(1.1, 1.4, 1.1)
	dm.material = mat_glow
	holo.mesh = dm
	holo.position = Vector3(0.0, 7.9, 0.0)
	prop.add_child(holo)
	rotators.append({"node": holo, "speed": 1.4 if idx % 2 == 0 else -1.4})


static func _build_sky_citadel_arch(prop: Node3D, mat_marble: Material, mat_gold: Material, mat_glow: Material, rotators: Array[Dictionary], idx: int) -> void:
	for sx in [-1.1, 1.1]:
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.30
		cm.bottom_radius = 0.36
		cm.height = 6.4
		cm.radial_segments = 10
		cm.material = mat_marble
		col.mesh = cm
		col.position = Vector3(sx, 3.2, 0.0)
		prop.add_child(col)

	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.1, 0.55, 0.85)
	bm.material = mat_gold
	beam.mesh = bm
	beam.position = Vector3(0.0, 6.5, 0.0)
	prop.add_child(beam)

	var halo := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.75
	hm.outer_radius = 0.92
	hm.rings = 14
	hm.ring_segments = 6
	hm.material = mat_glow
	halo.mesh = hm
	halo.position = Vector3(0.0, 7.8, 0.0)
	halo.rotation_degrees.x = 75.0
	prop.add_child(halo)
	rotators.append({"node": halo, "speed": 0.8 if idx % 2 == 0 else -0.8})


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
	pm.size = Vector3(1.4, 8.4, 1.2)
	pm.material = mat_stone
	pillar.mesh = pm
	pillar.position = Vector3(0.0, 4.2, 0.0)
	prop.add_child(pillar)

	var crown := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.85, 0.55, 1.5)
	cm.material = mat_gold
	crown.mesh = cm
	crown.position = Vector3(0.0, 8.4, 0.0)
	prop.add_child(crown)

	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.42
	fm.height = 0.84
	fm.material = mat_glow
	flame.mesh = fm
	flame.position = Vector3(0.0, 9.1, 0.0)
	prop.add_child(flame)

	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.92, 3.6, 0.10)
	bm.material = mat_banner
	banner.mesh = bm
	banner.position = Vector3(0.0, 5.5, 0.68)
	prop.add_child(banner)
	swayers.append({"node": banner, "phase": float(idx) * 0.9})


## Builds continuous vertical shaft architecture (side ribs, depth bands, staggered pillars,
## turning rings/gears, and swaying hanging chains/banners) spanning [min_y..max_y] at Z = -4..-10.
static func build_vertical_shaft_diorama(
	parent: Node3D,
	pal: Dictionary,
	world_theme: int,
	min_x: float,
	max_x: float,
	min_y: float,
	max_y: float,
	rotators: Array[Dictionary],
	hangers: Array[Dictionary]
) -> void:
	if parent.get_node_or_null("VerticalShaftDiorama") != null:
		return

	var root := Node3D.new()
	root.name = "VerticalShaftDiorama"
	parent.add_child(root)

	var y_bottom := min_y - 8.0
	var y_top := max_y + 10.0
	var total_h := maxf(18.0, y_top - y_bottom)
	var mid_y := (y_bottom + y_top) * 0.5
	var center_x := (min_x + max_x) * 0.5
	var span_w := maxf(24.0, (max_x - min_x) + 12.0)

	var mat_rib := CraftMaterials.make_metal_material(
		(pal["bg1_color"] as Color).darkened(0.25), Color.BLACK, 0.0, Vector3(0.7, 0.7, 0.7), 0.65, 0.42
	)
	var mat_band := CraftMaterials.make_cardboard_material((pal["bg1_color"] as Color).darkened(0.10))
	var mat_glow := StandardMaterial3D.new()
	mat_glow.albedo_color = pal["rim_color"]
	mat_glow.emission_enabled = true
	mat_glow.emission = pal["rim_color"]
	mat_glow.emission_energy_multiplier = 2.0
	var mat_banner := CraftMaterials.make_felt_material(pal["bg2_color"], pal["bg2_color"], float(pal.get("bg2_emissive", 0.0)))

	# 1. Continuous side framing columns at Z = -4.8 & deep back pillars at Z = -9.2
	for side in [-1.0, 1.0]:
		var col := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(2.2, total_h, 1.6)
		cm.material = mat_rib
		col.mesh = cm
		col.position = Vector3(center_x + side * (span_w * 0.48), mid_y, -4.8)
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(col)

		var deep_col := MeshInstance3D.new()
		var dcm := BoxMesh.new()
		dcm.size = Vector3(3.2, total_h, 2.0)
		dcm.material = mat_band
		deep_col.mesh = dcm
		deep_col.position = Vector3(center_x + side * (span_w * 0.30), mid_y, -9.2)
		deep_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(deep_col)

	# 2. Horizontal altitude depth bands, glowing beacons, turning gears/rings, & hanging chains every 5.0u
	var y := y_bottom + 2.5
	var tier := 0
	var is_mobile := OS.has_feature("mobile")
	var step_y := 6.2 if is_mobile else 4.8
	while y <= y_top - 2.0:
		tier += 1
		# Horizontal cross-rib beam at Z = -6.4
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(span_w * 0.96, 0.55, 0.85)
		bm.material = mat_rib
		beam.mesh = bm
		beam.position = Vector3(center_x, y, -6.4)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(beam)

		# Glowing altitude accent strip along the beam
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(span_w * 0.55, 0.14, 0.92)
		sm.material = mat_glow
		strip.mesh = sm
		strip.position = Vector3(center_x, y, -6.35)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(strip)

		# Slowly turning background ring / gear at Z = -7.8
		if tier % 2 == 0:
			var ring_node := Node3D.new()
			ring_node.position = Vector3(center_x + (3.8 if tier % 4 == 0 else -3.8), y + 1.8, -7.8)
			var torus := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 1.6
			tm.outer_radius = 2.05
			tm.rings = 12
			tm.ring_segments = 6
			tm.material = mat_glow if world_theme in [3, 4, 8, 9] else mat_rib
			torus.mesh = tm
			torus.rotation_degrees.x = 90.0
			torus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring_node.add_child(torus)

			var cross := MeshInstance3D.new()
			var crm := BoxMesh.new()
			crm.size = Vector3(3.4, 0.28, 0.22)
			crm.material = mat_band
			cross.mesh = crm
			cross.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring_node.add_child(cross)

			root.add_child(ring_node)
			rotators.append({"node": ring_node, "speed": 0.42 if tier % 4 == 0 else -0.42})

		# Swaying hanging chain / craft banner at Z = -4.4
		var piv := Node3D.new()
		piv.position = Vector3(center_x + (-5.2 if tier % 2 == 0 else 5.2), y, -4.4)
		var hang := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.75 if tier % 2 == 0 else 0.16, 2.8, 0.12)
		hm.material = mat_banner if tier % 2 == 0 else mat_rib
		hang.mesh = hm
		hang.position = Vector3(0.0, -1.4, 0.0)
		hang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(hang)
		root.add_child(piv)
		hangers.append({"node": piv, "freq": 1.2 + float(tier % 3) * 0.2, "phase": float(tier) * 0.85, "amp": 4.8})

		y += step_y


## Builds a handcrafted multi-part LBP 2.5D diorama wall assembly (plinth + rivets,
## segmented panelled middle body with non-stretched proportions, and cornice cap).
## Purely visual; never alters the parent StaticBody3D's exact CollisionShape3D.
static func build_modular_wall_assembly(
	parent: Node3D,
	sz: Vector3,
	mat_body: Material,
	mat_trim: Material,
	mat_accent: Material
) -> Node3D:
	var old := parent.get_node_or_null("ModularWall")
	if old != null:
		old.queue_free()

	var wall := Node3D.new()
	wall.name = "ModularWall"
	parent.add_child(wall)

	var base_h := minf(0.34, sz.y * 0.22)
	var cap_h := minf(0.28, sz.y * 0.18)
	var mid_h := maxf(0.20, sz.y - base_h - cap_h)
	var bottom_y := -sz.y * 0.5
	var top_y := sz.y * 0.5

	# 1. Anchored base footing / plinth + brass corner rivets
	var plinth := MeshInstance3D.new()
	plinth.mesh = make_beveled_box_mesh(Vector3(sz.x + 0.14, base_h, sz.z + 0.12), 0.06)
	plinth.material_override = mat_trim
	plinth.position = Vector3(0.0, bottom_y + base_h * 0.5, 0.0)
	wall.add_child(plinth)

	for rx in [-sz.x * 0.36, sz.x * 0.36]:
		var bolt := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.06
		bm.bottom_radius = 0.06
		bm.height = 0.08
		bm.radial_segments = 8
		bm.material = mat_accent
		bolt.mesh = bm
		bolt.rotation_degrees.x = 90.0
		bolt.position = Vector3(rx, bottom_y + base_h * 0.5, sz.z * 0.5 + 0.06)
		wall.add_child(bolt)

	# 2. Segmented / panelled middle body (consistent ~1.5-unit segments so UVs never stretch!)
	var seg_count := clampi(int(round(mid_h / 1.55)), 1, 10)
	var seg_h := mid_h / float(seg_count)
	var start_mid_y := bottom_y + base_h

	for si in range(seg_count):
		var cy := start_mid_y + (float(si) + 0.5) * seg_h
		var panel := MeshInstance3D.new()
		panel.mesh = make_beveled_box_mesh(Vector3(sz.x, maxf(0.14, seg_h - 0.06), sz.z), 0.06)
		panel.material_override = mat_body
		panel.position = Vector3(0.0, cy, 0.0)
		wall.add_child(panel)

		# Horizontal seam/trim divider between segments
		if si < seg_count - 1:
			var seam_y := start_mid_y + float(si + 1) * seg_h
			var seam := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(sz.x + 0.06, 0.08, sz.z + 0.06)
			sm.material = mat_trim
			seam.mesh = sm
			seam.position = Vector3(0.0, seam_y, 0.0)
			wall.add_child(seam)

	# Vertical front silhouette framing stiles for crisp Z = 0 edge readability
	if sz.x >= 0.7:
		for sx in [-sz.x * 0.5 + 0.06, sz.x * 0.5 - 0.06]:
			var stile := MeshInstance3D.new()
			var stm := BoxMesh.new()
			stm.size = Vector3(0.09, mid_h, 0.08)
			stm.material = mat_trim
			stile.mesh = stm
			stile.position = Vector3(sx, start_mid_y + mid_h * 0.5, sz.z * 0.5 + 0.02)
			wall.add_child(stile)

	# 3. Distinct finished top cap / cornice trim + brass accent lip
	var cap := MeshInstance3D.new()
	cap.mesh = make_beveled_box_mesh(Vector3(sz.x + 0.18, cap_h, sz.z + 0.16), 0.07)
	cap.material_override = mat_trim
	cap.position = Vector3(0.0, top_y - cap_h * 0.5, 0.0)
	wall.add_child(cap)

	var lip := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(sz.x + 0.10, 0.07, 0.08)
	lm.material = mat_accent
	lip.mesh = lm
	lip.position = Vector3(0.0, top_y - cap_h - 0.02, sz.z * 0.5 + 0.05)
	wall.add_child(lip)
	return wall
