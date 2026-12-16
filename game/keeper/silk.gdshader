shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D dye : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Pin the panels, their wire edges and the lining to the same continuous
// displacement field. VERTEX is relative to the collar, +Z downwind.
uniform vec4 wind; // elapsed, pace, buoyancy, turning
uniform vec4 fold; // left knee, right knee, raised ward, step

void vertex() {
	float depth = clamp(-VERTEX.y, 0.0, 1.15);
	float free = smoothstep(0.17, 1.1, depth);
	float aft = smoothstep(-0.12, 0.12, VERTEX.z);
	float right = smoothstep(-0.1, 0.1, VERTEX.x);
	float knee = mix(fold.x, fold.y, right);
	float ripple = sin(wind.x * 4.6 + VERTEX.x * 12.0 - depth * 6.2);
	float eddy = sin(wind.x * 7.5 - VERTEX.x * 16.0 - depth * 4.0);
	float drift = wind.y * 0.26 + wind.z * 0.15;
	float wave = (0.012 + wind.y * 0.035 + wind.z * 0.02) * (ripple + 0.45 * eddy);
	float ward = fold.z * (1.0 - right) * smoothstep(0.14, 0.78, depth);
	VERTEX.z += free * (aft * drift + wave) - 0.21 * ward;
	VERTEX.z -= (1.0 - aft) * smoothstep(0.25, 0.61, depth) * (0.055 * wind.y + knee);
	VERTEX.x += free * (0.05 * fold.w + 0.2 * wind.w + 0.028 * ripple);
	VERTEX.x += free * VERTEX.x * (wind.z * 0.46 + wind.y * 0.1) - 0.145 * ward;
	VERTEX.y += free * (aft * drift * 0.54 + wind.z * 0.13 + 0.45 * wave) + 0.27 * ward;
	NORMAL.y += (aft * drift + wave) * free * NORMAL.z;
	NORMAL = normalize(NORMAL);
}

void fragment() {
	vec3 color = texture(dye, UV).rgb;
	ALBEDO = color;
	ROUGHNESS = 0.8;
	SPECULAR = 0.24;
	RIM = 0.21;
	RIM_TINT = 0.55;
	EMISSION = color * 0.115;
}
