extends RefCounted

## Procedural LittleBigPlanet-inspired tactile craft texture & material library.
## Generates and caches albedo + bump-derived normal maps in code (no external assets).

static var _cache: Dictionary = {}


static func _get_texture_pair(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]

	var pair := {}
	match kind:
		"fabric":
			pair = _generate_fabric_textures()
		"cardboard":
			pair = _generate_cardboard_textures()
		"metal":
			pair = _generate_metal_textures()
		"felt":
			pair = _generate_felt_textures()
		"crystal":
			pair = _generate_crystal_textures()
		"stitch_trim":
			pair = _generate_stitch_trim_textures()
		_:
			pair = _generate_fabric_textures()

	_cache[kind] = pair
	return pair


static func _build_normal_from_height(height_img: Image, strength: float = 2.4) -> ImageTexture:
	var w := height_img.get_width()
	var h := height_img.get_height()
	var norm_img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	for y in range(h):
		var ym := (y - 1 + h) % h
		var yp := (y + 1) % h
		for x in range(w):
			var xm := (x - 1 + w) % w
			var xp := (x + 1) % w

			var hl := height_img.get_pixel(xm, y).r
			var hr := height_img.get_pixel(xp, y).r
			var hu := height_img.get_pixel(x, ym).r
			var hd := height_img.get_pixel(x, yp).r

			var dx := (hl - hr) * strength
			var dy := (hu - hd) * strength
			var n := Vector3(dx, dy, 1.0).normalized()
			norm_img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))

	norm_img.generate_mipmaps()
	return ImageTexture.create_from_image(norm_img)


static func _make_noise(seed_val: int, freq: float, octaves: int = 3) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.fractal_octaves = octaves
	return noise


static func _tex_size() -> int:
	return 64 if OS.has_feature("mobile") else 128


static func _generate_fabric_textures() -> Dictionary:
	var SIZE := _tex_size()
	var albedo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var noise := _make_noise(101, 0.14, 3)

	for y in range(SIZE):
		for x in range(SIZE):
			var cell_x := (x / 4) % 2
			var cell_y := (y / 4) % 2
			var lx := float(x % 4) / 4.0
			var ly := float(y % 4) / 4.0
			var over := (cell_x + cell_y) % 2 == 0

			var thread := sin(lx * PI) if over else sin(ly * PI)
			var cross := sin(ly * PI) * 0.35 if over else sin(lx * PI) * 0.35
			var grain := noise.get_noise_2d(float(x), float(y)) * 0.08
			var h_val := clampf(0.38 + thread * 0.42 + cross + grain, 0.0, 1.0)

			# Subtle stitched seam line along tile edge
			var stitch := 0.0
			if (y == 6 or y == 7) and (x % 12) < 7:
				stitch = -0.14
				h_val = clampf(h_val + 0.25, 0.0, 1.0)

			var shade := clampf(0.82 + (h_val - 0.5) * 0.28 + stitch, 0.55, 1.0)
			albedo.set_pixel(x, y, Color(shade, shade * 0.99, shade * 0.96, 1.0))
			height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))

	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _build_normal_from_height(height, 2.8)
	}


static func _generate_cardboard_textures() -> Dictionary:
	var SIZE := _tex_size()
	var albedo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var fiber := _make_noise(202, 0.22, 3)
	var speck := _make_noise(209, 0.48, 2)

	for y in range(SIZE):
		for x in range(SIZE):
			# Corrugated vertical flutes
			var flute := 0.5 + 0.5 * sin(float(x) * TAU / 8.0)
			var n_fiber := fiber.get_noise_2d(float(x) * 0.5, float(y) * 1.6) * 0.1
			var n_speck := speck.get_noise_2d(float(x), float(y))
			var fleck := -0.09 if n_speck > 0.58 else 0.0

			var h_val := clampf(0.32 + flute * 0.5 + n_fiber, 0.0, 1.0)
			var shade := clampf(0.84 + (flute - 0.5) * 0.18 + n_fiber * 0.4 + fleck, 0.58, 1.0)
			albedo.set_pixel(x, y, Color(shade, shade * 0.95, shade * 0.87, 1.0))
			height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))

	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _build_normal_from_height(height, 3.0)
	}


static func _generate_metal_textures() -> Dictionary:
	var SIZE := _tex_size()
	var albedo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var brush := _make_noise(303, 0.06, 3)

	for y in range(SIZE):
		for x in range(SIZE):
			# Horizontal brushed metal streaks
			var streak := brush.get_noise_2d(float(x) * 0.18, float(y) * 2.4) * 0.16
			var h_val := clampf(0.5 + streak, 0.0, 1.0)

			# Rivets near plate corners + subtle panel seam
			var rivet := 0.0
			var seam := 0.0
			if x == 0 or y == 0 or x == SIZE - 1 or y == SIZE - 1:
				seam = -0.18
				h_val = 0.15
			else:
				for rx in [12, SIZE - 13]:
					for ry in [12, SIZE - 13]:
						var d := Vector2(float(x - rx), float(y - ry)).length()
						if d < 5.0:
							var dome := cos(d / 5.0 * PI * 0.5)
							rivet = maxf(rivet, dome * 0.18)
							h_val = maxf(h_val, 0.55 + dome * 0.42)

			var shade := clampf(0.86 + streak * 0.55 + rivet + seam, 0.45, 1.0)
			albedo.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))

	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _build_normal_from_height(height, 2.5)
	}


static func _generate_felt_textures() -> Dictionary:
	var SIZE := _tex_size()
	var albedo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var fuzz := _make_noise(404, 0.42, 4)
	var mottling := _make_noise(409, 0.08, 2)

	for y in range(SIZE):
		for x in range(SIZE):
			var f := fuzz.get_noise_2d(float(x), float(y)) * 0.22
			var m := mottling.get_noise_2d(float(x), float(y)) * 0.09
			var h_val := clampf(0.5 + f + m, 0.0, 1.0)
			var shade := clampf(0.88 + f * 0.25 + m * 0.5, 0.65, 1.0)
			albedo.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))

	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _build_normal_from_height(height, 1.9)
	}


static func _generate_crystal_textures() -> Dictionary:
	var SIZE := _tex_size()
	var albedo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var cell := FastNoiseLite.new()
	cell.seed = 505
	cell.noise_type = FastNoiseLite.TYPE_CELLULAR
	cell.frequency = 0.075
	cell.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE

	for y in range(SIZE):
		for x in range(SIZE):
			var v := cell.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var diag := 0.08 * sin(float(x + y) * 0.12)
			var h_val := clampf(v + diag, 0.0, 1.0)
			var shade := clampf(0.76 + h_val * 0.26, 0.65, 1.0)
			albedo.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))

	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _build_normal_from_height(height, 3.2)
	}


static func _generate_stitch_trim_textures() -> Dictionary:
	const SIZE := 64
	var albedo := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)

	for y in range(SIZE):
		for x in range(SIZE):
			var is_dash := (y >= 26 and y <= 38) and ((x % 16) < 10)
			var h_val := 0.9 if is_dash else 0.35
			var c := Color(0.95, 0.92, 0.84, 1.0) if is_dash else Color(0.28, 0.25, 0.24, 1.0)
			albedo.set_pixel(x, y, c)
			height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))

	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _build_normal_from_height(height, 2.2)
	}


static func _configure_triplanar(mat: StandardMaterial3D, uv_scale: Vector3) -> void:
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func make_fabric_material(tint: Color, uv_scale: Vector3 = Vector3(0.75, 0.75, 0.75), roughness: float = 0.88) -> StandardMaterial3D:
	var pair := _get_texture_pair("fabric")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = pair["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = 0.85
	mat.roughness = roughness
	mat.metallic = 0.0
	mat.rim_enabled = true
	mat.rim = 0.28
	mat.rim_tint = 0.45
	_configure_triplanar(mat, uv_scale)
	return mat


static func make_cardboard_material(tint: Color, uv_scale: Vector3 = Vector3(0.55, 0.55, 0.55), roughness: float = 0.84) -> StandardMaterial3D:
	var pair := _get_texture_pair("cardboard")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = pair["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = 0.95
	mat.roughness = roughness
	mat.metallic = 0.02
	_configure_triplanar(mat, uv_scale)
	return mat


static func make_metal_material(
	tint: Color,
	emissive: Color = Color.BLACK,
	emissive_energy: float = 0.0,
	uv_scale: Vector3 = Vector3(0.65, 0.65, 0.65),
	metallic: float = 0.78,
	roughness: float = 0.34
) -> StandardMaterial3D:
	var pair := _get_texture_pair("metal")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = pair["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = 0.75
	mat.metallic = metallic
	mat.roughness = roughness
	if emissive_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emissive
		mat.emission_energy_multiplier = emissive_energy
	_configure_triplanar(mat, uv_scale)
	return mat


static func make_felt_material(
	tint: Color,
	emissive: Color = Color.BLACK,
	emissive_energy: float = 0.0,
	uv_scale: Vector3 = Vector3(0.7, 0.7, 0.7)
) -> StandardMaterial3D:
	var pair := _get_texture_pair("felt")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = pair["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = 0.7
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.rim_enabled = true
	mat.rim = 0.34
	mat.rim_tint = 0.55
	if emissive_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emissive
		mat.emission_energy_multiplier = emissive_energy
	_configure_triplanar(mat, uv_scale)
	return mat


static func make_crystal_material(tint: Color, emissive_energy: float = 0.55, uv_scale: Vector3 = Vector3(0.6, 0.6, 0.6)) -> StandardMaterial3D:
	var pair := _get_texture_pair("crystal")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = pair["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = 1.0
	mat.roughness = 0.24
	mat.metallic = 0.15
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = emissive_energy
	_configure_triplanar(mat, uv_scale)
	return mat


static func make_stitch_trim_material(tint: Color) -> StandardMaterial3D:
	var pair := _get_texture_pair("stitch_trim")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = pair["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = pair["normal"]
	mat.normal_scale = 0.7
	mat.roughness = 0.88
	_configure_triplanar(mat, Vector3(0.9, 0.9, 0.9))
	return mat
