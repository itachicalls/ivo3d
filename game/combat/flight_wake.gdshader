shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, skip_vertex_transform;

uniform vec3 history[16];
uniform vec2 clock; // encounter age, fraction of a sample since the last knot
uniform vec4 dye : source_color;
uniform bool thorn;
varying flat int part;
varying vec2 brush;
varying float ink;

// The distance from the live tip to knot one varies each tick. Account for
// it here so strands and sparks glide continuously past the fixed knots.
vec3 path(float t) {
	float span = clamp(t, 0.0, 1.0) * 14.0;
	float index = span < clock.y ? span / max(clock.y, 0.00001) : span + 1.0 - clock.y;
	int i = min(int(index), 14);
	return mix(history[i], history[i + 1], index - float(i)) - history[0];
}

void vertex() {
	part = int(VERTEX.x);
	float t = VERTEX.y;
	float across = VERTEX.z;
	float age = clock.x;
	float size = length(MODELVIEW_MATRIX[0].xyz);
	vec3 origin = MODELVIEW_MATRIX[3].xyz;
	mat3 view = mat3(VIEW_MATRIX);
	mat3 frame = mat3(MODELVIEW_MATRIX);
	brush = vec2(t * 2.0 - 1.0, across);
	if (part < 3) {
		// Extrude in view space, normal to each segment, not to the
		// current shot heading. Fold away when looking up the barrel.
		vec3 p = origin + view * path(t);
		vec3 tangent = view * (path(t - 0.036) - path(t + 0.036));
		vec3 side = cross(tangent, -p / max(length(p), 0.001));
		float span = length(side);
		side /= max(span, 0.0001);
		float taper = 1.0 - t;
		ink = smoothstep(0.002, 0.052, span) * taper;
		float width = (thorn ? 0.182 : 0.149) * (0.12 + 0.88 * taper);
		if (part != 0) {
			float phase = t * (thorn ? 13.0 : 6.5) - age * (thorn ? 13.0 : 6.0) + PI * float(part);
			float lift = sin(PI * t) * (thorn ? 0.196 : 0.157);
			p += frame * vec3(cos(phase), sin(phase), 0.0) * lift;
			width = 0.022 * (0.35 + taper);
			ink *= smoothstep(0.03, 0.23, t) * (thorn ? 0.46 : 0.96);
		}
		VERTEX = p + side * across * width * size;
	} else if (part == 3) {
		// Local penumbra, independent of environment bloom.
		float pulse = sin(13.0 * age);
		ink = 0.38 + 0.045 * pulse;
		VERTEX = origin + vec3(brush, 0.0) * size * (0.53 + 0.02 * pulse);
	} else {
		// Tiny, individually phased pin-lights escaping the flutes.
		float id = float(part - 4);
		float u = fract(age * (thorn ? 2.6 : 2.1) + id / 6.0);
		float a = id * 2.4 + age * (thorn ? -8.0 : 5.4) + u * (thorn ? 7.6 : 2.5);
		float radius = (thorn ? 0.203 : 0.113) + u * 0.155;
		vec3 orbit = vec3(cos(a) * radius, sin(a) * radius, 0.11 - u * 0.17);
		vec3 p = origin + view * path(u * 0.83) + frame * orbit;
		ink = sin(u * PI) * (thorn ? 1.15 : 0.85);
		float extent = 0.052 + 0.049 * pow(0.5 + 0.5 * sin(a * 1.7), 4.0);
		VERTEX = p + vec3(brush * vec2(0.72, 1.0), 0.0) * extent * size;
	}
}

void fragment() {
	vec3 color = dye.rgb;
	float weight;
	if (part < 3) {
		float d = abs(brush.y);
		float silk = 1.0 - smoothstep(0.0, 1.0, d);
		float thread = 1.0 - smoothstep(0.0, 0.26, d);
		weight = part == 0 ? 0.39 * silk * silk + 0.52 * thread : silk;
		color += vec3(0.44, 0.34, 0.21) * thread * (thorn ? 0.38 : 1.0);
	} else if (part == 3) {
		weight = pow(max(0.0, 1.0 - length(brush)), 2.6);
	} else {
		vec2 q = abs(brush);
		float rays = min(q.x, q.y) * 4.0 + max(q.x, q.y);
		float d = length(q);
		weight = 0.46 * (1.0 - smoothstep(0.0, 1.0, d)) + max(0.0, 1.0 - rays);
		color += vec3(0.92, 0.69, 0.46) * (1.0 - smoothstep(0.0, 0.37, d));
	}
	ALBEDO = color;
	ALPHA = clamp(ink * weight, 0.0, 1.0);
}
