// Both the pool and the sky resolve to this composition on the horizon.
// The source pictures are stage flats, not equirectangular photographs.
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sky_oil : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 air : source_color;
uniform float waterline;
uniform float tall;
uniform float exposure;
uniform bool canopy;

vec3 painted_horizon(vec3 ray) {
	float a = atan(ray.x, -ray.z) / PI;
	float elevation = asin(clamp(ray.y, -1.0, 1.0));
	// Four alternating sky panels meet edge to edge, including behind Ivo.
	float sx = abs(fract(a + 0.25) * 2.0 - 1.0);
	float sy = clamp(0.74 - elevation * 0.59, 0.055, 0.96);
	vec3 clouds = texture(sky_oil, vec2(0.05 + 0.9 * sx, sy)).rgb;
	float panel = 0.5 + atan(ray.x, abs(ray.z)) * mix(0.45, 0.64, tall);
	float v = waterline - elevation * mix(0.66, 0.26, tall);
	vec2 uv = vec2(panel, v);
	float frame = smoothstep(0.0, 0.10, min(uv.x, 1.0 - uv.x));
	frame *= smoothstep(0.05, 0.19, v) * (1.0 - smoothstep(0.81, 0.95, v));
	// Only one closed eye. Other views open onto the tree of light.
	if (canopy) {
		frame *= 1.0 - smoothstep(0.25, 0.34, abs(a));
	}
	vec3 oil = texture(plate, clamp(uv, vec2(0.055), vec2(0.945))).rgb;
	vec3 horizon = mix(clouds * 0.74, oil, frame) * exposure;
	horizon = mix(horizon, air, 0.09 + 0.91 * smoothstep(0.08, 0.47, -elevation));
	return mix(horizon, air * 0.64, smoothstep(0.88, 1.53, elevation));
}
