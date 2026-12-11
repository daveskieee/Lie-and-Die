shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec4 base_color : source_color = vec4(0.18, 0.24, 0.36, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.68, 0.84, 0.96, 1.0);
uniform float fade_bottom : hint_range(-10.0, 10.0) = -6.0;
uniform float fade_top : hint_range(0.0, 30.0) = 14.0;
uniform float mist_amount : hint_range(0.0, 1.0) = 0.48;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = clamp((v_world_pos.y - fade_bottom) / max(0.01, fade_top - fade_bottom), 0.0, 1.0);
	vec3 col = mix(horizon_color.rgb, base_color.rgb, smoothstep(0.0, 0.85, h));
	col = mix(col, horizon_color.rgb, mist_amount * (1.0 - h * 0.65));
	ALBEDO = col;
}
