extends RefCounted

## Procedural GPUParticles3D & ParticleProcessMaterial FX Library for Lie & Die.
## Gives every Trail and Death Burst variant genuinely distinct 3D geometry,
## procedural radial-falloff textures, scale/alpha curves, and physics motion.

static var _puff_tex: GradientTexture2D = null


static func _get_soft_puff_texture() -> GradientTexture2D:
	if _puff_tex != null:
		return _puff_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.80, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.55),
		Color(1.0, 1.0, 1.0, 0.14),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	_puff_tex = tex
	return tex


static func _make_scale_curve(pts: Array[Vector2]) -> CurveTexture:
	var c := Curve.new()
	for p in pts:
		c.add_point(p)
	var ct := CurveTexture.new()
	ct.curve = c
	return ct


static func _make_color_ramp(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = colors
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


static func _scaled_amount(base_desktop: int, quality_level: int) -> int:
	var is_mobile := OS.has_feature("mobile")
	var mult := 1.0
	if quality_level <= 0:
		mult = 0.30 if is_mobile else 0.45
	elif quality_level == 1:
		mult = 0.50 if is_mobile else 0.78
	else:
		mult = 0.65 if is_mobile else 1.0
	return maxi(6, int(round(float(base_desktop) * mult)))


static func configure_trail(gpu: GPUParticles3D, trail_id: String, quality_level: int = 1) -> void:
	if trail_id == "trail_none":
		gpu.emitting = false
		return

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22

	if trail_id == "trail_gold":
		# EMBER / SPARK STYLE: Velocity-aligned spark needles with gravity arc & quick shrink
		gpu.amount = _scaled_amount(34, quality_level)
		gpu.lifetime = 0.42
		pm.particle_flag_align_y = true
		pm.direction = Vector3(-0.3, 0.6, 0.0)
		pm.spread = 115.0
		pm.initial_velocity_min = 2.4
		pm.initial_velocity_max = 4.6
		pm.gravity = Vector3(0.0, -7.8, 0.0)
		pm.damping_min = 2.0
		pm.damping_max = 3.2
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 1.15), Vector2(0.55, 0.7), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.5, 1.0]),
			PackedColorArray([Color(1.0, 0.96, 0.65, 1.0), Color(1.0, 0.68, 0.14, 0.9), Color(0.95, 0.25, 0.05, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_energy_multiplier = 2.2
		var m := BoxMesh.new()
		m.size = Vector3(0.055, 0.26, 0.055)
		m.material = mat
		gpu.draw_pass_1 = m

	elif trail_id == "trail_cyan":
		# STITCH / THREAD STYLE: Elongated craft thread dashes with subtle flutter & low drift
		gpu.amount = _scaled_amount(28, quality_level)
		gpu.lifetime = 0.52
		pm.direction = Vector3(-1.0, 0.15, 0.0)
		pm.spread = 38.0
		pm.initial_velocity_min = 0.6
		pm.initial_velocity_max = 1.6
		pm.gravity = Vector3(0.0, 0.22, 0.0)
		pm.angular_velocity_min = -45.0
		pm.angular_velocity_max = 45.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.85), Vector2(0.3, 1.1), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.7, 1.0]),
			PackedColorArray([Color(0.24, 0.98, 1.0, 1.0), Color(0.18, 0.78, 1.0, 0.8), Color(0.10, 0.45, 0.95, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.18, 0.96, 1.0)
		mat.emission_energy_multiplier = 2.0
		var m := BoxMesh.new()
		m.size = Vector3(0.36, 0.055, 0.055)
		m.material = mat
		gpu.draw_pass_1 = m

	elif trail_id == "trail_sakura":
		# BLOSSOM PETALS: Soft drifting pink craft petals with gentle float & spin
		gpu.amount = _scaled_amount(32, quality_level)
		gpu.lifetime = 0.90
		pm.direction = Vector3(-0.6, 0.5, 0.0)
		pm.spread = 110.0
		pm.initial_velocity_min = 0.7
		pm.initial_velocity_max = 1.9
		pm.gravity = Vector3(0.0, -0.85, 0.0)
		pm.damping_min = 1.6
		pm.damping_max = 2.6
		pm.particle_flag_rotate_y = true
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -190.0
		pm.angular_velocity_max = 190.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.4), Vector2(0.25, 1.05), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.5, 1.0]),
			PackedColorArray([Color(1.0, 0.72, 0.86, 1.0), Color(1.0, 0.48, 0.72, 0.9), Color(1.0, 0.82, 0.92, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.56, 0.78)
		mat.emission_energy_multiplier = 0.9
		var m := QuadMesh.new()
		m.size = Vector2(0.26, 0.14)
		m.material = mat
		gpu.draw_pass_1 = m

	elif trail_id == "trail_stars":
		# STARLIGHT ORBS: Floating luminous celestial spheres pulsing gently upward
		gpu.amount = _scaled_amount(30, quality_level)
		gpu.lifetime = 0.78
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 140.0
		pm.initial_velocity_min = 0.6
		pm.initial_velocity_max = 1.8
		pm.gravity = Vector3(0.0, 0.65, 0.0)
		pm.damping_min = 1.2
		pm.damping_max = 2.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.2), Vector2(0.3, 1.15), Vector2(0.7, 0.75), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.55, 1.0]),
			PackedColorArray([Color(1.0, 0.98, 0.80, 1.0), Color(1.0, 0.86, 0.34, 0.9), Color(0.95, 0.72, 1.0, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.92, 0.52)
		mat.emission_energy_multiplier = 2.4
		var m := SphereMesh.new()
		m.radius = 0.11
		m.height = 0.22
		m.radial_segments = 8
		m.rings = 4
		m.material = mat
		gpu.draw_pass_1 = m

	elif trail_id == "trail_plasma":
		# PLASMA RINGS: Expanding electric neon torus rings trailing behind Trix!
		gpu.amount = _scaled_amount(22, quality_level)
		gpu.lifetime = 0.58
		pm.direction = Vector3(-1.0, 0.0, 0.0)
		pm.spread = 35.0
		pm.initial_velocity_min = 0.3
		pm.initial_velocity_max = 0.9
		pm.gravity = Vector3.ZERO
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.35), Vector2(0.55, 1.25), Vector2(1.0, 1.85)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.45, 1.0]),
			PackedColorArray([Color(1.0, 0.28, 0.96, 0.95), Color(0.24, 0.92, 1.0, 0.7), Color(0.45, 0.14, 1.0, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.98, 0.26, 0.94)
		mat.emission_energy_multiplier = 2.5
		var m := TorusMesh.new()
		m.inner_radius = 0.12
		m.outer_radius = 0.18
		m.rings = 10
		m.ring_segments = 6
		m.material = mat
		gpu.draw_pass_1 = m

	elif trail_id == "trail_rainbow":
		# PAPER / CONFETTI STYLE: Thin multi-color tumbling confetti slips with gentle drag
		gpu.amount = _scaled_amount(36, quality_level)
		gpu.lifetime = 0.75
		pm.direction = Vector3(0.0, 0.8, 0.0)
		pm.spread = 140.0
		pm.initial_velocity_min = 1.0
		pm.initial_velocity_max = 2.6
		pm.gravity = Vector3(0.0, -1.8, 0.0)
		pm.damping_min = 1.4
		pm.damping_max = 2.2
		pm.particle_flag_rotate_y = true
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -280.0
		pm.angular_velocity_max = 280.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.6), Vector2(0.2, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.72, 1.0]),
			PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.92), Color(1.0, 1.0, 1.0, 0.0)])
		)
		pm.color_initial_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0]),
			PackedColorArray([
				Color(1.0, 0.28, 0.55), Color(1.0, 0.84, 0.16),
				Color(0.22, 0.96, 0.62), Color(0.20, 0.86, 1.0), Color(0.84, 0.36, 1.0)
			])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.45
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.35, 0.35)
		mat.emission_energy_multiplier = 0.6
		var m := QuadMesh.new()
		m.size = Vector2(0.24, 0.16)
		m.material = mat
		gpu.draw_pass_1 = m

	elif trail_id == "trail_shadow":
		# MIST / PUFF STYLE: Soft radial-falloff billboard smoke puffs that expand & fade smoothly!
		gpu.amount = _scaled_amount(28, quality_level)
		gpu.lifetime = 0.85
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 65.0
		pm.initial_velocity_min = 0.4
		pm.initial_velocity_max = 1.2
		pm.gravity = Vector3(0.0, 1.9, 0.0)
		pm.damping_min = 0.8
		pm.damping_max = 1.4
		pm.angle_min = 0.0
		pm.angle_max = 360.0
		pm.angular_velocity_min = -40.0
		pm.angular_velocity_max = 40.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.35), Vector2(0.45, 1.05), Vector2(1.0, 1.55)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.35, 1.0]),
			PackedColorArray([Color(0.46, 0.16, 0.86, 0.72), Color(0.22, 0.08, 0.42, 0.45), Color(0.08, 0.03, 0.16, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = _get_soft_puff_texture()
		var m := QuadMesh.new()
		m.size = Vector2(0.62, 0.62)
		m.material = mat
		gpu.draw_pass_1 = m

	else:
		# CHAMPION AURA (trail_prism): Faceted golden-cyan diamond shards spiraling upward!
		gpu.amount = _scaled_amount(32, quality_level)
		gpu.lifetime = 0.62
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 160.0
		pm.initial_velocity_min = 0.9
		pm.initial_velocity_max = 2.2
		pm.radial_accel_min = 1.2
		pm.radial_accel_max = 2.2
		pm.gravity = Vector3(0.0, 1.4, 0.0)
		pm.angular_velocity_min = -220.0
		pm.angular_velocity_max = 220.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.2), Vector2(0.25, 1.1), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.5, 1.0]),
			PackedColorArray([Color(1.0, 0.94, 0.42, 1.0), Color(0.26, 0.98, 1.0, 0.9), Color(1.0, 1.0, 1.0, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.88, 0.34)
		mat.emission_energy_multiplier = 2.0
		var m := CylinderMesh.new()
		m.top_radius = 0.01
		m.bottom_radius = 0.12
		m.height = 0.26
		m.radial_segments = 4
		m.material = mat
		gpu.draw_pass_1 = m

	gpu.process_material = pm
	gpu.emitting = true


static func _make_curve(pts: Array[Vector2]) -> Curve:
	var c := Curve.new()
	for p in pts:
		c.add_point(p)
	return c


static func _make_gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> Gradient:
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = colors
	return g


## Spawns a guaranteed frame-0 visible, world-space death burst that lingers at the death
## position even during 0.22s instant respawn and works identically on D3D12, Android, and SubViewports.
static func spawn_death_burst(parent: Node, world_pos: Vector3, burst_id: String, quality_level: int = 1, velocity_scale: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var cpu := CPUParticles3D.new()
	cpu.name = "DeathBurstFX"
	cpu.one_shot = true
	cpu.explosiveness = 0.96
	cpu.local_coords = false
	cpu.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cpu.emission_sphere_radius = 0.28

	if burst_id == "burst_confetti":
		cpu.amount = _scaled_amount(46, quality_level)
		cpu.lifetime = 0.72
		cpu.direction = Vector3(0.0, 1.0, 0.0)
		cpu.spread = 155.0
		cpu.initial_velocity_min = 5.5
		cpu.initial_velocity_max = 11.5
		cpu.gravity = Vector3(0.0, -5.5, 0.0)
		cpu.damping_min = 2.8
		cpu.damping_max = 4.4
		cpu.angle_min = -180.0
		cpu.angle_max = 180.0
		cpu.angular_velocity_min = -360.0
		cpu.angular_velocity_max = 360.0
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 1.0), Vector2(0.72, 0.92), Vector2(1.0, 0.0)])
		cpu.color_initial_ramp = _make_gradient(
			PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0]),
			PackedColorArray([
				Color(1.0, 0.24, 0.54), Color(1.0, 0.84, 0.16),
				Color(0.24, 0.96, 0.56), Color(0.20, 0.88, 1.0), Color(0.86, 0.34, 1.0)
			])
		)
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.42, 0.42, 0.42)
		mat.emission_energy_multiplier = 0.8
		var m := QuadMesh.new()
		m.size = Vector2(0.32, 0.20)
		m.material = mat
		cpu.mesh = m

	elif burst_id == "burst_hearts":
		cpu.amount = _scaled_amount(38, quality_level)
		cpu.lifetime = 0.70
		cpu.direction = Vector3(0.0, 1.0, 0.0)
		cpu.spread = 145.0
		cpu.initial_velocity_min = 4.5
		cpu.initial_velocity_max = 9.8
		cpu.gravity = Vector3(0.0, -4.0, 0.0)
		cpu.damping_min = 2.2
		cpu.damping_max = 3.5
		cpu.angular_velocity_min = -260.0
		cpu.angular_velocity_max = 260.0
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 0.5), Vector2(0.2, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
		cpu.color_ramp = _make_gradient(
			PackedFloat32Array([0.0, 0.55, 1.0]),
			PackedColorArray([Color(1.0, 0.34, 0.68, 1.0), Color(1.0, 0.14, 0.36, 0.95), Color(1.0, 0.72, 0.86, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.24, 0.56)
		mat.emission_energy_multiplier = 2.0
		var m := PrismMesh.new()
		m.size = Vector3(0.32, 0.32, 0.16)
		m.material = mat
		cpu.mesh = m

	elif burst_id == "burst_smoke":
		cpu.amount = _scaled_amount(32, quality_level)
		cpu.lifetime = 0.74
		cpu.direction = Vector3(0.0, 0.6, 0.0)
		cpu.spread = 180.0
		cpu.initial_velocity_min = 2.4
		cpu.initial_velocity_max = 6.0
		cpu.gravity = Vector3(0.0, 2.2, 0.0)
		cpu.damping_min = 3.0
		cpu.damping_max = 4.5
		cpu.scale_amount_min = 0.8
		cpu.scale_amount_max = 1.4
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 0.4), Vector2(0.45, 0.9), Vector2(1.0, 1.0)])
		cpu.color_ramp = _make_gradient(
			PackedFloat32Array([0.0, 0.4, 1.0]),
			PackedColorArray([Color(0.68, 0.26, 1.0, 0.95), Color(0.26, 0.08, 0.52, 0.65), Color(0.06, 0.02, 0.14, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = _get_soft_puff_texture()
		var m := QuadMesh.new()
		m.size = Vector2(1.05, 1.05)
		m.material = mat
		cpu.mesh = m

	elif burst_id == "burst_nova":
		cpu.amount = _scaled_amount(48, quality_level)
		cpu.lifetime = 0.58
		cpu.particle_flag_align_y = true
		cpu.direction = Vector3(0.0, 1.0, 0.0)
		cpu.spread = 180.0
		cpu.initial_velocity_min = 8.0
		cpu.initial_velocity_max = 15.5
		cpu.gravity = Vector3(0.0, -4.5, 0.0)
		cpu.damping_min = 3.5
		cpu.damping_max = 5.5
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 1.0), Vector2(0.55, 0.8), Vector2(1.0, 0.0)])
		cpu.color_ramp = _make_gradient(
			PackedFloat32Array([0.0, 0.45, 1.0]),
			PackedColorArray([Color(1.0, 1.0, 0.92, 1.0), Color(0.26, 0.98, 1.0, 0.95), Color(1.0, 0.84, 0.22, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.45, 0.98, 1.0)
		mat.emission_energy_multiplier = 2.8
		var m := CylinderMesh.new()
		m.top_radius = 0.02
		m.bottom_radius = 0.13
		m.height = 0.48
		m.radial_segments = 4
		m.material = mat
		cpu.mesh = m

	elif burst_id == "burst_pixel":
		cpu.amount = _scaled_amount(38, quality_level)
		cpu.lifetime = 0.52
		cpu.direction = Vector3(0.0, 0.9, 0.0)
		cpu.spread = 180.0
		cpu.initial_velocity_min = 6.0
		cpu.initial_velocity_max = 13.0
		cpu.gravity = Vector3(0.0, -14.0, 0.0)
		cpu.angular_velocity_min = -320.0
		cpu.angular_velocity_max = 320.0
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 1.0), Vector2(0.65, 0.8), Vector2(1.0, 0.0)])
		cpu.color_initial_ramp = _make_gradient(
			PackedFloat32Array([0.0, 0.5, 1.0]),
			PackedColorArray([Color(0.14, 0.98, 1.0), Color(1.0, 0.18, 0.72), Color(0.95, 0.98, 1.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.18, 0.96, 1.0)
		mat.emission_energy_multiplier = 2.0
		var m := BoxMesh.new()
		m.size = Vector3(0.28, 0.14, 0.18)
		m.material = mat
		cpu.mesh = m

	elif burst_id == "burst_coins":
		cpu.amount = _scaled_amount(34, quality_level)
		cpu.lifetime = 0.68
		cpu.direction = Vector3(0.0, 1.0, 0.0)
		cpu.spread = 54.0
		cpu.initial_velocity_min = 7.5
		cpu.initial_velocity_max = 13.5
		cpu.gravity = Vector3(0.0, -21.0, 0.0)
		cpu.angular_velocity_min = -440.0
		cpu.angular_velocity_max = 440.0
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 1.0), Vector2(0.8, 0.95), Vector2(1.0, 0.0)])
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.86, 0.18)
		mat.metallic = 0.88
		mat.roughness = 0.18
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.78, 0.14)
		mat.emission_energy_multiplier = 1.4
		var m := CylinderMesh.new()
		m.top_radius = 0.21
		m.bottom_radius = 0.21
		m.height = 0.06
		m.radial_segments = 10
		m.material = mat
		cpu.mesh = m

	else:
		# Classic radial crash-test spark shards with fast gravity arc
		cpu.amount = _scaled_amount(34, quality_level)
		cpu.lifetime = 0.52
		cpu.particle_flag_align_y = true
		cpu.direction = Vector3(0.0, 1.0, 0.0)
		cpu.spread = 180.0
		cpu.initial_velocity_min = 5.8
		cpu.initial_velocity_max = 12.2
		cpu.gravity = Vector3(0.0, -16.0, 0.0)
		cpu.scale_amount_curve = _make_curve([Vector2(0.0, 1.0), Vector2(0.65, 0.7), Vector2(1.0, 0.0)])
		cpu.color_ramp = _make_gradient(
			PackedFloat32Array([0.0, 0.55, 1.0]),
			PackedColorArray([Color(1.0, 0.86, 0.28, 1.0), Color(1.0, 0.24, 0.16, 0.95), Color(0.45, 0.06, 0.06, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.30, 0.16)
		mat.emission_energy_multiplier = 2.1
		var m := PrismMesh.new()
		m.size = Vector3(0.22, 0.38, 0.16)
		m.material = mat
		cpu.mesh = m

	if absf(velocity_scale - 1.0) > 0.01:
		cpu.initial_velocity_min *= velocity_scale
		cpu.initial_velocity_max *= velocity_scale
		cpu.gravity *= velocity_scale
		cpu.local_coords = true
	parent.add_child(cpu)
	if cpu.local_coords:
		cpu.position = world_pos
	else:
		cpu.global_position = world_pos
	cpu.finished.connect(cpu.queue_free)
	cpu.emitting = true


static func configure_death_burst(gpu: GPUParticles3D, burst_id: String, quality_level: int = 1) -> void:
	gpu.one_shot = true
	gpu.explosiveness = 0.95

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25

	if burst_id == "burst_confetti":
		# Celebratory multi-color tumbling confetti burst with air drag!
		gpu.amount = _scaled_amount(48, quality_level)
		gpu.lifetime = 0.65
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 155.0
		pm.initial_velocity_min = 5.5
		pm.initial_velocity_max = 11.5
		pm.gravity = Vector3(0.0, -5.2, 0.0)
		pm.damping_min = 3.0
		pm.damping_max = 4.6
		pm.particle_flag_rotate_y = true
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -380.0
		pm.angular_velocity_max = 380.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 1.1), Vector2(0.7, 0.95), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.7, 1.0]),
			PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.9), Color(1.0, 1.0, 1.0, 0.0)])
		)
		pm.color_initial_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0]),
			PackedColorArray([
				Color(1.0, 0.24, 0.54), Color(1.0, 0.84, 0.16),
				Color(0.24, 0.96, 0.56), Color(0.20, 0.88, 1.0), Color(0.86, 0.34, 1.0)
			])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.35, 0.35)
		mat.emission_energy_multiplier = 0.7
		var m := QuadMesh.new()
		m.size = Vector2(0.28, 0.18)
		m.material = mat
		gpu.draw_pass_1 = m

	elif burst_id == "burst_hearts":
		# Floating neon pink/crimson heartbreak shards drifting upward then fading!
		gpu.amount = _scaled_amount(40, quality_level)
		gpu.lifetime = 0.68
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 140.0
		pm.initial_velocity_min = 4.2
		pm.initial_velocity_max = 9.5
		pm.gravity = Vector3(0.0, -3.5, 0.0)
		pm.damping_min = 2.4
		pm.damping_max = 3.8
		pm.particle_flag_rotate_y = true
		pm.angular_velocity_min = -260.0
		pm.angular_velocity_max = 260.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.4), Vector2(0.2, 1.25), Vector2(0.8, 0.95), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.55, 1.0]),
			PackedColorArray([Color(1.0, 0.32, 0.68, 1.0), Color(1.0, 0.14, 0.36, 0.9), Color(1.0, 0.72, 0.86, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.24, 0.56)
		mat.emission_energy_multiplier = 1.9
		var m := PrismMesh.new()
		m.size = Vector3(0.28, 0.28, 0.14)
		m.material = mat
		gpu.draw_pass_1 = m

	elif burst_id == "burst_smoke":
		# Dramatic billowing radial-alpha dark violet phantom smoke cloud!
		gpu.amount = _scaled_amount(34, quality_level)
		gpu.lifetime = 0.72
		pm.direction = Vector3(0.0, 0.6, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 2.2
		pm.initial_velocity_max = 5.6
		pm.gravity = Vector3(0.0, 2.2, 0.0)
		pm.damping_min = 3.2
		pm.damping_max = 4.8
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 0.45), Vector2(0.4, 1.45), Vector2(1.0, 2.2)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.35, 1.0]),
			PackedColorArray([Color(0.64, 0.24, 1.0, 0.92), Color(0.24, 0.08, 0.48, 0.6), Color(0.06, 0.02, 0.14, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = _get_soft_puff_texture()
		var m := QuadMesh.new()
		m.size = Vector2(0.95, 0.95)
		m.material = mat
		gpu.draw_pass_1 = m

	elif burst_id == "burst_nova":
		# Blinding golden-cyan supernova star shards shooting radially at high velocity!
		gpu.amount = _scaled_amount(52, quality_level)
		gpu.lifetime = 0.56
		pm.particle_flag_align_y = true
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 8.5
		pm.initial_velocity_max = 16.0
		pm.gravity = Vector3(0.0, -4.0, 0.0)
		pm.damping_min = 4.0
		pm.damping_max = 6.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 1.45), Vector2(0.5, 0.95), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.4, 1.0]),
			PackedColorArray([Color(1.0, 1.0, 0.92, 1.0), Color(0.26, 0.98, 1.0, 0.95), Color(1.0, 0.84, 0.22, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.45, 0.98, 1.0)
		mat.emission_energy_multiplier = 2.8
		var m := CylinderMesh.new()
		m.top_radius = 0.01
		m.bottom_radius = 0.11
		m.height = 0.44
		m.radial_segments = 4
		m.material = mat
		gpu.draw_pass_1 = m

	elif burst_id == "burst_pixel":
		# Retro glitch shards & elongated digital debris!
		gpu.amount = _scaled_amount(40, quality_level)
		gpu.lifetime = 0.45
		pm.direction = Vector3(0.0, 0.8, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 6.0
		pm.initial_velocity_max = 13.0
		pm.gravity = Vector3(0.0, -14.0, 0.0)
		pm.angular_velocity_min = -320.0
		pm.angular_velocity_max = 320.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 1.25), Vector2(0.6, 0.85), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.65, 1.0]),
			PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.85), Color(1.0, 1.0, 1.0, 0.0)])
		)
		pm.color_initial_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.5, 1.0]),
			PackedColorArray([Color(0.14, 0.98, 1.0), Color(1.0, 0.18, 0.72), Color(0.95, 0.98, 1.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.18, 0.96, 1.0)
		mat.emission_energy_multiplier = 1.8
		var m := BoxMesh.new()
		m.size = Vector3(0.26, 0.11, 0.16)
		m.material = mat
		gpu.draw_pass_1 = m

	elif burst_id == "burst_coins":
		# Spinning metallic brass coin fountain shooting skyward!
		gpu.amount = _scaled_amount(36, quality_level)
		gpu.lifetime = 0.62
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 52.0
		pm.initial_velocity_min = 7.5
		pm.initial_velocity_max = 13.5
		pm.gravity = Vector3(0.0, -22.0, 0.0)
		pm.particle_flag_rotate_y = true
		pm.angular_velocity_min = -460.0
		pm.angular_velocity_max = 460.0
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 1.1), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.84, 0.18)
		mat.metallic = 0.88
		mat.roughness = 0.18
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.78, 0.14)
		mat.emission_energy_multiplier = 1.2
		var m := CylinderMesh.new()
		m.top_radius = 0.18
		m.bottom_radius = 0.18
		m.height = 0.05
		m.radial_segments = 10
		m.material = mat
		gpu.draw_pass_1 = m

	else:
		# Classic radial crash-test spark shards with fast gravity arc
		gpu.amount = _scaled_amount(34, quality_level)
		gpu.lifetime = 0.45
		pm.particle_flag_align_y = true
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 5.5
		pm.initial_velocity_max = 12.0
		pm.gravity = Vector3(0.0, -16.5, 0.0)
		pm.scale_curve = _make_scale_curve([Vector2(0.0, 1.2), Vector2(0.65, 0.7), Vector2(1.0, 0.0)])
		pm.color_ramp = _make_color_ramp(
			PackedFloat32Array([0.0, 0.6, 1.0]),
			PackedColorArray([Color(1.0, 0.82, 0.25, 1.0), Color(1.0, 0.24, 0.16, 0.95), Color(0.45, 0.06, 0.06, 0.0)])
		)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.30, 0.16)
		mat.emission_energy_multiplier = 1.9
		var m := PrismMesh.new()
		m.size = Vector3(0.18, 0.34, 0.14)
		m.material = mat
		gpu.draw_pass_1 = m

	gpu.process_material = pm
