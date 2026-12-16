shader_type spatial;
render_mode unshaded, cull_disabled;

uniform bool briar;
uniform vec4 edge : source_color;
instance uniform float age = 0.0;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	if (briar) {
		// Rootlets are anchored. Pass the old pulse across the crown in a wave.
		float beat = (1.1 - age) * 35.0 + rest.x * 5.5;
		float tip = smoothstep(0.05, 0.53, rest.y);
		VERTEX.y *= 1.0 + 0.23 * sin(beat);
		VERTEX.z += tip * (0.072 * cos(beat) + 0.032 * sin(rest.x * 14.0));
		VERTEX.x += tip * 0.044 * sin(beat * 0.5);
	}
}

void fragment() {
	// Flat cut planes, lit independently of room lighting. Keep the deep
	// facets intact and let a narrow reflection travel along the ridges.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n *= sign(dot(n, VIEW));
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.2);
	float light = dot(n, vec3(-0.48, 0.79, 0.38));
	float glint = pow(max(0.0, dot(n, vec3(-0.34, 0.55, 0.76))), 22.0);
	float place = briar ? rest.y - abs(rest.x) * 0.23 : rest.z;
	float sweep = smoothstep(0.88, 1.0, cos(place * 7.5 - age * 16.0));
	vec3 tint = COLOR.rgb;
	float fire = max(tint.r, tint.g);
	vec3 planes = tint * (1.23 + light * 0.68 + fire * 0.7);
	vec3 reflection = mix(edge.rgb, vec3(1.0), 0.68) * glint * (0.5 + sweep);
	float tip = briar ? smoothstep(0.06,0.55,rest.y) : 1.0;
	ALBEDO = planes * mix(0.32,1.0,tip) + reflection
		+ edge.rgb * (rim * 0.76 + sweep * fire * 0.62) * mix(0.12,1.0,tip);
}
