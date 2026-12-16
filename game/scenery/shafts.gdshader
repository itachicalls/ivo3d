shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;
uniform vec3 axis;
uniform float density;
varying float seed;

// The whole cluster shares one sun axis and one draw. Only its cross
// section turns toward the camera, so it stays anchored through an orbit.
void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - VERTEX;
	vec3 across = cross(axis, to_eye);
	across *= inversesqrt(max(dot(across, across), 0.0001));
	seed = VERTEX.z * 0.17 + VERTEX.x * 0.53;
	VERTEX += axis * UV2.y * (UV.y - 0.5);
	VERTEX += across * (UV.x - 0.5) * UV2.x * (1.35 - UV.y*0.69);
}

void fragment() {
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 opaque = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float separation = VERTEX.z - opaque.z / max(0.00001, opaque.w);
	float fade = smoothstep(0.0, 2.1, separation) * smoothstep(1.9, 6.0, -VERTEX.z);
	fade *= 1.0 - smoothstep(18.0, 41.0, -VERTEX.z);
	float cone = 1.0 - smoothstep(0.0, 0.5, abs(UV.x - 0.5));
	cone *= smoothstep(0.0, 0.42, UV.y) * (1.0-smoothstep(0.76, 1.0, UV.y));
	vec2 flow = vec2(seed + UV.x*0.36, UV.y*0.081 + TIME*0.018);
	float mist = texture(cloud, flow).b;
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ALPHA = density * cone * fade * (0.58 + 0.83*mist);
}
