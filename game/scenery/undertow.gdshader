shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://scenery/horizon.gdshaderinc"

uniform sampler2D wash : source_color, filter_linear_mipmap, repeat_disable;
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
	if (flooded) {
		float wave = sin(p.y * 15.0 + over.g * 25.0 + TIME * 1.5);
		float tear = sin(p.y * 43.0 + p.x + under.b * 11.0 - TIME * 2.2);
		vec2 distortion = vec2(wave + tear * 0.37, tear) * (0.006 + tide * 0.034);
		float bearing = atan(ray.x, abs(ray.z)) * 0.45;
		vec2 mirror = vec2(bearing + 0.5, waterline + ray.y * 0.52);
		vec3 image = texture(plate, clamp(mirror + distortion, vec2(0.06), vec2(0.94))).rgb;
		paint = deep + image * (0.56 + wave * 0.15) + under.rgb * 0.17 + over.rgb * 0.09;
		paint += vec3(0.24, 0.73, 0.64) * smoothstep(1.65, 1.99, wave + tear) * tide;
	} else if (copper) {
		float stroke = abs(p.x - 1.7 * sin(p.y * 0.33) - sin(p.y + tide) * 0.44);
		paint += vec3(0.51, 0.115, 0.041) * exp(-stroke * 2.8) * (0.2 + veil);
	}
	float distance_fade = smoothstep(17.0, 52.0, distance(CAMERA_POSITION_WORLD.xz, p));
	ALBEDO = mix(paint, painted_horizon(ray), distance_fade);
}
