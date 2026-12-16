shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform float radiance = 1.0;

void fragment() {
	// Keep the centre clear, even with the omni inside the blown glass.
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 reflection = reflect(-VIEW, NORMAL);
	float glint = pow(max(0.0, dot(reflection, normalize(vec3(-0.65, 0.58, 0.5)))), 42.0);
	vec3 pool = mix(vec3(1.0, 0.34, 0.036), vec3(0.065, 0.55, 0.47), smoothstep(0.03, 0.42, rim));
	ALBEDO = pool * (0.37 + radiance * 0.73) + glint * vec3(1.7, 2.0, 1.8);
	ALPHA = clamp(0.19 + rim * 0.72 + glint * 0.57, 0.0, 0.92);
}
