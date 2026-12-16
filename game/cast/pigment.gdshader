shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Each piece stores its rest pivot in portrait space. This keeps leaning and
// painted marks continuous at the base of articulated heads, arms and wings.
instance uniform vec3 pivot = vec3(0.0);
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
uniform vec4 disposition = vec4(0.0); // kept, anticipation, strike, recoil
uniform vec2 beat = vec2(0.0);
varying vec3 rest;

void vertex() {
	rest = VERTEX + pivot;
	float upper = smoothstep(0.03, 0.93, rest.y);
	float recoil = disposition.w * sin(beat.x * 32.0);
	VERTEX.z += upper * (-0.092 * disposition.y + 0.141 * disposition.z - 0.075 * disposition.w);
	VERTEX.x += upper * (0.003 * beat.y + 0.024 * recoil);
}

void fragment() {
	// Vertex paint is authored in linear colour. UV channels are independent
	// enamel heat and metallic leaf weights, not a projected character image.
	vec2 paper = rest.xy * vec2(2.1, 1.35) + rest.z * vec2(1.74, -0.55);
	vec3 grain = texture(bristle, paper).rgb - 0.5;
	vec3 tooth = texture(bristle, rest.zy * vec2(1.55, 2.2) - rest.x * 1.26).rgb - 0.5;
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	n = normalize(n + vec3(grain.y, tooth.y, grain.z) * 0.19);
	NORMAL = n;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.8);
	float polish = clamp(UV.y, 0.0, 1.0);
	float fire = max(0.0, UV.x);
	vec3 dye = COLOR.rgb * (1.0 + grain.r * 0.5 + tooth.r * 0.28);
	vec3 moon = vec3(0.27, 0.46, 0.69);
	vec3 amber = vec3(1.0, 0.46, 0.13);
	vec3 river = vec3(0.25, 0.98, 0.78);
	float gold = disposition.y * (0.71 + 0.23 * sin(beat.x * 13.0)) + disposition.z;
	vec3 accents = river * disposition.x * 0.51 + amber * gold;
	float flutter = 0.96 + 0.12 * beat.y + 0.058 * sin(beat.x * 9.0 + rest.y * 28.0);
	vec3 lamp = mix(dye, river, disposition.x * 0.68) * fire * flutter;
	ALBEDO = dye;
	METALLIC = polish * 0.76;
	ROUGHNESS = clamp(0.82 - polish * 0.71 + grain.g * 0.21, 0.15, 0.94);
	SPECULAR = 0.31 + polish * 0.29;
	EMISSION = dye * (0.21 + polish * 0.12) + lamp
		+ edge * (moon * 0.16 + dye * (0.22 + polish * 0.41))
		+ accents * (0.039 + edge * 0.73 + min(fire, 1.0) * 0.32)
		+ disposition.w * vec3(0.63, 0.125, 0.107) * (0.35 + edge);
}
