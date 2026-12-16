shader_type spatial;
render_mode cull_disabled, fog_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://scenery/horizon.gdshaderinc"

uniform sampler2D wash : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color;
uniform bool flooded;
uniform bool copper;
varying vec3 position;

void vertex() {
	position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 fold(vec2 p) {
	return 0.07 + 0.86 * abs(fract(p * 0.5) * 2.0 - 1.0);
}

void fragment() {
	vec3 ray = normalize(position - CAMERA_POSITION_WORLD);
	vec2 p = position.xz;
	float t = TIME * 0.024;
	vec2 flow = vec2(t, -t * 0.51);
	vec2 drift = vec2(sin(p.y * 0.33 + t), cos(p.x * 0.28 - t)) * 0.083;
	vec2 uv1 = fold(p * vec2(0.035, 0.063) + flow + drift);
	vec2 uv2 = fold(p.yx * vec2(0.062, 0.102) - flow * 0.8 - drift.yx);
	vec4 under = texture(wash, uv1);
	vec4 over = texture(wash, uv2);
	if (!flooded) {
		under.a *= 1.0 - smoothstep(0.12, 0.445, length(uv1 - 0.5));
		over.a *= 1.0 - smoothstep(0.13, 0.435, length(uv2 - 0.5));
	}
	float tide = under.b * under.a * 0.8 + over.r * over.a;
	float veil = smoothstep(0.02, 0.51, tide);
	vec3 paint = mix(deep, air * 1.16, veil);
	float distance_fade = smoothstep(17.0, 52.0, distance(CAMERA_POSITION_WORLD.xz, p));
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	if (flooded) {
		// Low-amplitude capillaries riding a slower crossing swell. The
		// renderer reflects visible columns, cages and moving actors; sky
		// radiance fills the disoccluded and off-screen parts of the pool.
		float wave = texture(ripples, p*vec2(0.052, 0.16) + flow).b - 0.5;
		float tear = texture(ripples, p.yx*vec2(0.11, 0.081) - flow*0.66).b - 0.5;
		vec2 slope = vec2(wave*0.067, tear*0.13) + drift*0.11;
		NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(slope.x, 1.0, slope.y));
		float near_pool = 1.0-distance_fade;
		SPECULAR = 0.39 * near_pool;
		ROUGHNESS = mix(0.22, 0.38, clamp(tide, 0.0, 1.0));
		ALBEDO = deep * 0.49 * near_pool;
		paint = deep * 0.65 + under.rgb * 0.19 + over.rgb * 0.11;
	} else if (copper) {
		float stroke = abs(p.x - 1.7 * sin(p.y * 0.33) - sin(p.y + tide) * 0.44);
		paint += vec3(0.51, 0.115, 0.041) * exp(-stroke * 2.8) * (0.2 + veil);
	}
	EMISSION = mix(paint, painted_horizon(ray), distance_fade);
}
