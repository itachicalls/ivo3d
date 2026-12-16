shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The rig moves rigid pieces; sample their paint in the original portrait
// coordinates, not the new elbow-, neck- or wing-relative coordinates.
instance uniform vec3 pivot = vec3(0.0);
uniform sampler2D bristle : filter_linear_mipmap, repeat_enable;
uniform vec4 disposition = vec4(0.0); // kept, anticipation, strike, recoil
uniform vec2 beat = vec2(0.0);
uniform vec3 contact = vec3(0.0);
uniform vec3 fracture = vec3(0.0); // light, seconds since contact, separation
uniform vec2 unwrite = vec2(0.0); // amount, ink / salt / graphite
varying vec3 rest;

void vertex() {
	rest = VERTEX + pivot;
}

// Cut a solid mosaic through the bind pose. The two closest seeds agree
// at a fracture line; the nearest also gives each chip its own release time.
vec2 porcelain(vec3 p) {
	vec3 cell = floor(p);
	vec3 local = fract(p);
	vec2 nearest = vec2(10.0);
	float shard = 0.0;
	for (int i = 0; i < 27; i++) {
		vec3 offset = vec3(float(i % 3), float((i / 3) % 3), float(i / 9)) - 1.0;
		vec3 h = fract((cell + offset + 13.17) * vec3(0.1031, 0.11369, 0.13787));
		h += dot(h, h.yzx + 19.19);
		vec3 jitter = fract((h.xxy + h.yzz) * h.zyx);
		vec3 v = offset + 0.17 + jitter * 0.66 - local;
		float d = dot(v, v);
		if (d < nearest.x) {
			nearest = vec2(d, nearest.x);
			shard = jitter.z;
		} else {
			nearest.y = min(nearest.y, d);
		}
	}
	return vec2(nearest.y - nearest.x, shard);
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
	if (unwrite.x > 0.0) {
		// The paper lifts in strips; salt runs from the mask down to the
		// boards. Use the bind pose so the front cannot swim over the hands.
		float height = rest.y + 0.042 * grain.g + 0.089 * fleck.b;
		float page = floor((height + rest.x * 0.09) * 21.0) / 21.0;
		float salt = 0.76 - height*0.58 + 0.47*grain.r + 0.34*tooth.r + 0.23*fleck.b;
		float position = unwrite.y < 0.5 ? page + tooth.r * 0.095 : salt;
		if (unwrite.y>1.5) {
			// The Draft is an erased pencil drawing. Cross-hatching lifts
			// from the whole silhouette, never a cut across the neck.
			float hatch = sin(357.0*(rest.x+rest.y*0.58)+29.0*grain.r);
			float sweep = sin(22.0*rest.y-5.8*rest.x+13.0*rest.z);
			position = 0.45 + 0.61*grain.r + 0.46*tooth.r + 0.14*hatch + 0.074*sweep;
			ALBEDO = mix(ALBEDO,vec3(0.068,0.041,0.103),smoothstep(0.09,0.59,unwrite.x));
			EMISSION *= 1.0-smoothstep(0.12,0.56,unwrite.x)*0.71;
		}
		float remain = position - mix(-0.24, 1.24, unwrite.x);
		if (remain < 0.0) { discard; }
		float torn = 1.0 - smoothstep(0.003, 0.063, remain);
		vec3 paper_edge = unwrite.y < 0.5 ? amber : vec3(0.74, 0.92, 1.0);
		if (unwrite.y > 1.5) {
			ALBEDO *= 1.0 - torn;
			EMISSION *= 1.0 - torn;
		} else {
			EMISSION += paper_edge * torn * 1.69;
		}
	}
	if (fracture.x > 0.0 || fracture.z > 0.0) {
		vec2 chip = porcelain(rest * vec3(6.1, 5.4, 6.1) + 0.067 * grain);
		float aa = clamp(length(fwidth(rest)) * 2.6, 0.006, 0.105);
		float seam = 1.0 - smoothstep(0.018, 0.042 + aa, chip.x);
		float lip = 1.0 - smoothstep(0.04, 0.14 + aa, chip.x);
		// A pearl-white front runs out from the struck side and cools to
		// amber in the fissures. Leave the original paint between them.
		float wave = fracture.y * 7.1 + 0.15 - distance(rest, contact);
		float front = 1.0 - smoothstep(0.0, 0.21, abs(wave));
		float heat = fracture.x * smoothstep(-0.15, 0.04, wave);
		float rim = 0.0;
		if (fracture.z > 0.0) {
			// Open the seams first, then shed uneven, opaque flakes without
			// moving the joints or pushing the portrait into the alpha pass.
			float life = 0.56 * chip.y + 0.20 * clamp(rest.y, 0.0, 1.0)
				+ 0.24 * smoothstep(0.0, 0.36, chip.x) - fracture.z;
			if (life < 0.0 || chip.x < 0.077 * fracture.z) {
				discard;
			}
			rim = 1.0 - smoothstep(0.0, 0.085, life);
		}
		vec3 pearl = vec3(1.0, 0.87, 0.66);
		ALBEDO *= 1.0 - 0.49 * lip * min(heat, 1.0);
		ROUGHNESS = mix(ROUGHNESS, 0.18, lip * min(heat, 1.0));
		EMISSION += mix(amber, pearl, front) * heat * (2.8 * seam + 0.24 * lip)
			+ pearl * (fracture.x * front * (0.17 + 0.41 * edge) + 1.35 * rim);
	}
}
