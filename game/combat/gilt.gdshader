shader_type spatial;
render_mode cull_disabled;

instance uniform vec2 gleam = vec2(0.0);
varying float point;

void vertex() {
	point = VERTEX.x + VERTEX.y * 0.84;
}

void fragment() {
	vec3 ink = pow(COLOR.rgb, vec3(2.2));
	float orbit = abs(point - 0.7 * sin(1.62 * gleam.x));
	float flash = 1.0 - smoothstep(0.0, 0.079, orbit);
	float edge = pow(1.0 - abs(dot(NORMAL,VIEW)), 3.0);
	ALBEDO = ink;
	METALLIC = 0.57;
	ROUGHNESS = 0.26;
	EMISSION = ink * UV2.x * (0.79 + flash + 0.62 * gleam.y)
		+ vec3(1.0,0.76,0.4) * (0.28 * edge + 0.35 * flash);
}
