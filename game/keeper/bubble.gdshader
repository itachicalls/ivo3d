shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;

uniform float radiance = 1.0;
uniform float opacity = 1.0;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

void fragment() {
	// Small variations in wall thickness catch moving highlights. Fresnel
	// for crown glass (n ~ 1.52), longer absorption path at the rim.
	float wave = sin(rest.y * 163.0 + 1.7 * sin(rest.x * 57.0) + rest.z * 29.0);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(0.0, 0.013 * wave, 0.0));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 0.043 + 0.957 * pow(1.0 - facing, 5.0);
	float thickness = 1.0 - exp(-0.145 / max(facing, 0.09));
	vec3 tint = vec3(0.057, 0.47, 0.42);
	ALBEDO = tint * thickness;
	ROUGHNESS = 0.105 + 0.018 * wave;
	SPECULAR = 0.53;
	CLEARCOAT = 0.68;
	CLEARCOAT_ROUGHNESS = 0.095;
	EMISSION = tint * (0.22 + 0.54 * radiance) + vec3(1.0, 0.38, 0.043) * pow(facing, 6.0) * radiance;
	ALPHA = min(0.92, thickness + 0.68 * fresnel) * opacity;
}
