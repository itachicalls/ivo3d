shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying float pulse;

void vertex() {
	float phase = dot(VERTEX, vec3(3.41, 1.37, 0.58));
	float t = TIME * 0.6;
	vec3 center = VERTEX + UV2.y * vec3(
		sin(phase + t * 0.51), sin(t + phase * 1.5), cos(phase + t * 0.7)
	);
	VERTEX = center + (UV - 0.5).x * INV_VIEW_MATRIX[0].xyz * UV2.x
					+ (UV - 0.5).y * INV_VIEW_MATRIX[1].xyz * UV2.x;
	pulse = UV2.y > 0.0 ? 0.6 + 0.4 * sin(t * 2.1 + phase) : 0.9 + 0.1 * sin(t * 2.33);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float halo = pow(max(0.0, 1.0 - r), 3.0);
	float fade = smoothstep(1.5, 4.0, length(VERTEX));
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (UV2.y > 0.0 ? 1.1 : 0.22);
	ALPHA = halo * fade * pulse * 0.32;
}
