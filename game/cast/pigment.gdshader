shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The rig moves rigid pieces; sample their paint in the original portrait
// coordinates, not the new elbow-, neck- or wing-relative coordinates.
instance uniform vec3 pivot = vec3(0.0);
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
uniform vec4 disposition = vec4(0.0); // kept, anticipation, strike, recoil
uniform vec2 beat = vec2(0.0);
varying vec3 rest;

void vertex() {
	rest = VERTEX + pivot;
}

void fragment() {
	// Vertex paint is authored in linear colour. UV channels are independent
	// enamel heat and metallic leaf weights, not a projected character image.
	vec2 paper = rest.xy * vec2(2.1, 1.35) + rest.z * vec2(1.74, -0.55);
	vec3 grain = texture(bristle, paper).rgb - 0.5;
	vec3 tooth = texture(bristle, rest.zy * vec2(1.55, 2.2) - rest.x * 1.26).rgb - 0.5;
	vec3 fleck = texture(bristle, rest.xz * vec2(6.4, 5.2) + rest.y * vec2(-2.3, 4.7)).rgb - 0.5;
	float polish = clamp(UV.y, 0.0, 1.0);
	float fire = max(0.0, UV.x);
	float leaf = smoothstep(0.14, 0.83, polish);
	// Green encodes the edge of a bristle, blue is stippling. Perturb in
	// the piece's tangent frame so the relief travels with the surface.
	vec2 slope = vec2(grain.g, tooth.g) + 0.35 * vec2(fleck.g, fleck.b);
	vec3 n = normalize(NORMAL + (TANGENT * slope.x + BINORMAL * slope.y) * mix(0.49, 0.24, leaf));
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	NORMAL = n;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.8);
	float pigment = grain.r * 0.43 + tooth.r * 0.25 + fleck.r * 0.13;
	float wear = smoothstep(0.07, 0.26, tooth.b - grain.r + fleck.g * 0.48);
	vec3 dye = COLOR.rgb * (1.0 + pigment * (1.0 - 0.52 * leaf));
	dye *= mix(vec3(1.0), vec3(0.79, 0.88, 0.89), wear * leaf);
	vec3 moon = vec3(0.27, 0.46, 0.69);
	vec3 amber = vec3(1.0, 0.46, 0.13);
	vec3 river = vec3(0.25, 0.98, 0.78);
	float gold = disposition.y * (0.78 + 0.11 * sin(beat.x * 13.0)) + disposition.z;
	vec3 accents = river * disposition.x * 0.51 + amber * gold;
	float flutter = 0.98 + 0.058 * beat.y + 0.041 * sin(beat.x * 9.0 + rest.y * 28.0);
	vec3 lamp = mix(dye, river, disposition.x * 0.68) * fire * flutter;
	ALBEDO = dye;
	METALLIC = polish * (0.89 - 0.26 * wear);
	ROUGHNESS = clamp(mix(0.79, 0.24, leaf) + 0.31 * grain.b + 0.19 * tooth.r
		+ 0.22 * wear * leaf - 0.095 * min(fire, 1.0), 0.18, 0.93);
	SPECULAR = 0.36 + 0.18 * polish;
	EMISSION = dye * (0.16 + polish * 0.12) + lamp
		+ edge * (moon * 0.11 + dye * (0.23 + polish * 0.33))
		+ accents * (0.039 + edge * 0.73 + min(fire, 1.0) * 0.32)
		+ disposition.w * vec3(0.63, 0.125, 0.107) * (0.35 + edge);
}
