shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D herbarium : source_color, filter_linear_mipmap, repeat_disable;
uniform float channel;
varying vec3 rest;

void vertex() {
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Slow travelling fronts carry whole sprays. A shorter wave turns the
	// outer leaflets over; the stem stays planted at UV2.x == 0.
	float t = TIME * 1.07;
	float gust = sin(t + dot(rest.xz, vec2(0.44, 0.27)));
	float ripple = sin(dot(rest, vec3(1.6, 2.7, 1.85)) - 2.8*t);
	float bend = UV2.x * UV2.y;
	VERTEX += vec3(gust + 0.24*ripple, 0.19*ripple, 0.36*gust - 0.26*ripple) * bend;
	NORMAL = normalize(NORMAL + vec3(ripple, gust, -ripple) * bend * 0.58);
}

void fragment() {
	float distance_to_eye = length(VERTEX);
	float lateral = abs(CAMERA_POSITION_WORLD.x);
	bool outside = channel > 0.0 && lateral > channel && abs(rest.x) < lateral;
	vec4 leaf = texture(herbarium, UV);
	// Keep cutouts depth-writing and shadow casting. Transmission comes from
	// the key light through the blade, not an unsorted stack of alpha quads.
	ALPHA = leaf.a * smoothstep(outside ? 7.0 : 0.5, outside ? 8.0 : 1.1, distance_to_eye);
	ALPHA_SCISSOR_THRESHOLD = mix(0.41, 0.23, smoothstep(4.0, 25.0, distance_to_eye));
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	float tip = smoothstep(0.0, 0.88, UV2.x);
	ALBEDO = leaf.rgb * pigment * (0.44 + tip * 0.87);
	ROUGHNESS = 0.48 + 0.27 * (1.0-leaf.g);
	SPECULAR = 0.24;
	AO = 0.38 + 0.62 * tip;
	BACKLIGHT = ALBEDO * vec3(0.92, 1.06, 0.68) * (0.21 + 0.69 * tip);
	EMISSION = ALBEDO * (0.045 + 0.085 * tip);
}
