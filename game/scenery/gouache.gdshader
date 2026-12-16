shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_disable;
uniform bool wings = true;
uniform float channel = 0.0;
varying vec3 point;

// Each stroke carries its own light and compliance in UV2. Negative
// compliance is reserved for enamel, so fruit and leaves share one batch.
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = max(UV2.y, 0.0);
	float phase = dot(point, vec3(0.25, 0.65, 0.43));
	VERTEX.xz += wind * vec2(sin(TIME * 0.86 + phase), cos(TIME * 0.69 + phase)) * 0.093;
}

void fragment() {
	// Camera can orbit beyond the lip. Cut away only the near wing, never
	// put a wall between the lens and the keeper.
	float lateral = abs(CAMERA_POSITION_WORLD.x);
	bool orbiting_in = lateral > channel && abs(point.x) < lateral;
	if (wings && length(VERTEX) < (orbiting_in ? 7.9 : 1.4)) {
		discard;
	}
	vec2 uv = point.xz * vec2(0.072, 0.089) + point.y * vec2(0.045, 0.20);
	vec2 tooth_uv = abs(fract(uv) * 2.0 - 1.0);
	vec3 brush = texture(ground, 0.09 + tooth_uv * 0.82).rgb;
	float tooth = dot(sqrt(brush), vec3(0.45, 0.48, 0.23));
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	float edge = pow(max(0.0, 1.0 - abs(dot(NORMAL, VIEW))), 3.0);
	ALBEDO = pigment * (0.73 + tooth * 0.63);
	ROUGHNESS = 0.84 - tooth * 0.21;
	SPECULAR = 0.28;
	EMISSION = pigment * (UV2.x + edge * 0.16);
	if (UV2.y < -0.5) {
		float pulse = 0.85 + 0.15 * sin(TIME * 1.4);
		float seed = pow(max(0.0, dot(NORMAL, VIEW)), 14.0);
		float sweep = dot(NORMAL, vec3(-0.65, 0.6, 0.45)) + 0.08 * sin(TIME);
		ROUGHNESS = 0.18;
		SPECULAR = 0.75;
		ALBEDO *= 0.35;
		EMISSION *= 0.43 * pulse + tooth * 0.51;
		EMISSION += pigment * (1.4 * edge + 0.25 * tooth);
		EMISSION += vec3(1.0, 0.54, 0.14) * seed * pulse * 1.7;
		EMISSION += vec3(0.84, 0.92, 1.0) * smoothstep(0.968, 1.0, sweep);
	}
}
