shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 side_color : source_color = vec4(0.45, 0.34, 0.24, 1.0);
uniform vec4 top_color : source_color = vec4(0.24, 0.72, 0.30, 1.0);
uniform vec4 accent_color : source_color = vec4(0.18, 0.14, 0.10, 1.0);
uniform vec4 emissive_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emissive_strength : hint_range(0.0, 3.0) = 0.0;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.08;
uniform float roughness_val : hint_range(0.05, 1.0) = 0.72;
uniform float pattern_scale : hint_range(0.2, 4.0) = 1.0;
uniform int style_mode = 0; // 0=stone/brick, 1=metal/panel, 2=crystal/ice, 3=cyber/grid

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	float top_mask = smoothstep(0.45, 0.78, n.y);
	float bottom_mask = smoothstep(-0.35, -0.75, n.y);

	vec2 uv_xy = v_world_pos.xy * pattern_scale;
	vec2 uv_xz = v_world_pos.xz * pattern_scale;
	vec2 sample_uv = mix(uv_xy, uv_xz, top_mask);

	float n1 = value_noise(sample_uv * 2.2);
	float n2 = value_noise(sample_uv * 6.5);
	float micro = (n1 * 0.65 + n2 * 0.35) - 0.5;

	float seam = 0.0;
	float glow_line = 0.0;

	if (style_mode == 0) {
		// Stylized bevelled stone / masonry blocks
		vec2 b_uv = uv_xy * vec2(0.65, 1.15);
		float row = floor(b_uv.y);
		b_uv.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(b_uv);
		float edge_x = min(f.x, 1.0 - f.x);
		float edge_y = min(f.y, 1.0 - f.y);
		seam = 1.0 - smoothstep(0.03, 0.08, min(edge_x, edge_y));
	} else if (style_mode == 1) {
		// Industrial bolted metal plates
		vec2 p_uv = fract(uv_xy * 0.55);
		float border = min(min(p_uv.x, 1.0 - p_uv.x), min(p_uv.y, 1.0 - p_uv.y));
		seam = 1.0 - smoothstep(0.02, 0.055, border);
		vec2 corner = abs(p_uv - vec2(0.5)) - vec2(0.38);
		float rivet = 1.0 - smoothstep(0.03, 0.06, length(max(corner, 0.0)));
		micro += rivet * 0.14;
	} else if (style_mode == 2) {
		// Faceted crystal / ice strata
		float facet = abs(sin((sample_uv.x + sample_uv.y * 0.7) * 3.2) * cos((sample_uv.x * 0.6 - sample_uv.y) * 2.6));
		micro += (facet - 0.5) * 0.25;
		glow_line = smoothstep(0.84, 0.96, facet);
	} else {
		// Cyber / neon circuit grid
		vec2 g_uv = fract(uv_xy * 0.8);
		float line = min(min(g_uv.x, 1.0 - g_uv.x), min(g_uv.y, 1.0 - g_uv.y));
		glow_line = 1.0 - smoothstep(0.02, 0.055, line);
		seam = glow_line * 0.5;
	}

	vec3 base_side = mix(side_color.rgb, accent_color.rgb, seam * 0.55);
	base_side *= (1.0 + micro * 0.16);
	base_side *= mix(1.0, 0.62, bottom_mask);

	vec3 base_top = top_color.rgb * (1.0 + micro * 0.14);
	// Subtle rim sheen on top edge
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(base_side, base_top, top_mask);
	col += top_color.rgb * rim * 0.10;

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	METALLIC = mix(metallic_val, metallic_val * 0.5, top_mask);
	ROUGHNESS = clamp(roughness_val - micro * 0.12 + seam * 0.15, 0.08, 0.96);

	float pulse = 0.85 + 0.15 * sin(TIME * 2.5 + v_world_pos.x * 0.4);
	vec3 em = emissive_color.rgb * emissive_strength * (top_mask * 0.55 + glow_line * 0.95) * pulse;
	EMISSION = em;
}
