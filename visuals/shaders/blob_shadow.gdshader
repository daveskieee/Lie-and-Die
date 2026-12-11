shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float opacity : hint_range(0.0, 1.0) = 0.58;

void fragment() {
	vec2 d = UV * 2.0 - vec2(1.0);
	float r = length(d);
	float alpha = smoothstep(1.0, 0.15, r) * opacity;
	ALBEDO = vec3(0.02, 0.03, 0.05);
	ALPHA = alpha;
}
