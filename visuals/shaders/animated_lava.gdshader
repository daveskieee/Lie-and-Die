shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 deep_color : source_color = vec4(0.45, 0.05, 0.02, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.88, 0.35, 1.0);
uniform float speed : hint_range(0.1, 3.0) = 0.75;
uniform float wave_amp : hint_range(0.0, 0.4) = 0.12;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (NORMAL.y > 0.3) {
		float w = sin(wp.x * 0.85 + TIME * 2.2) * cos(wp.z * 0.9 - TIME * 1.7);
		VERTEX.y += w * wave_amp;
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * 0.45 + vec2(TIME * speed * 0.4, -TIME * speed * 0.25);
	float v1 = sin(p.x * 2.3 + sin(p.y * 1.9 + TIME * speed));
	float v2 = cos(p.y * 2.7 - sin(p.x * 1.7 - TIME * speed * 1.3));
	float heat = clamp((v1 + v2) * 0.25 + 0.5, 0.0, 1.0);

	vec3 col = mix(deep_color.rgb, hot_color.rgb, smoothstep(0.25, 0.72, heat));
	col = mix(col, core_color.rgb, smoothstep(0.75, 0.96, heat));

	ALBEDO = col;
	ROUGHNESS = 0.25;
	EMISSION = col * (1.2 + heat * 1.4);
}
