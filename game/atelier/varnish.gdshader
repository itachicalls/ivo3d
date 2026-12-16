shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform float weight = 1.0;
instance uniform float charge = 0.0;
uniform sampler2D strokes : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D original : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 projection = vec4(1.0, 1.0, 0.5, 1.0);
uniform float frequency = 1.0;
varying vec3 point;

float speck(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wash(vec2 p) {
	vec2 i = floor(p), f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(speck(i), speck(i+vec2(1,0)), f.x),
		mix(speck(i+vec2(0,1)), speck(i+vec2(1,1)), f.x), f.y);
}

void vertex() {
	point = VERTEX;
}

void fragment() {
	// Keep marks bound to the carving, even when it travels or turns.
	vec2 paper = (point.xy + point.z * vec2(0.44, 0.77)) * frequency;
	vec2 folded = abs(fract(paper * vec2(0.39, 0.92)) * 2.0 - 1.0);
	vec3 knife = texture(strokes, vec2(0.06, 0.43) + folded * vec2(0.87, 0.41)).rgb;
	float tooth = clamp((knife.r + knife.b) * 4.6 - 0.47, -0.45, 0.62);
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	float finish = round(UV.x);
	float heat = UV.y;
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) { n = -n; }
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.6);
	NORMAL = normalize(n + vec3(tooth * 0.085, (knife.r - knife.b) * 0.23, 0.0));
	float sparkle = 0.0;
	float metal = 0.0;
	float rough = 0.82;
	vec3 light = vec3(0.0);
	if (finish == 1.0) {
		metal = 0.63;
		rough = 0.36;
		light += dye * (0.09 + 0.38 * edge);
	}
	if ((finish >= 2.0 && finish <= 4.0) || finish == 7.0) {
		rough = 0.14;
		metal = 0.22;
		vec3 ray = reflect(-VIEW, n);
		sparkle = pow(max(0.0, dot(ray, normalize(vec3(-0.56, 0.4, 0.74)))), 52.0);
		light += (dye + vec3(0.19, 0.28, 0.31)) * (edge * 0.84 + sparkle * 1.18);
		if (finish == 3.0) {
			light += (dye + vec3(0.05, 0.027, 0.008)) * charge * (1.3 + 1.6 * heat);
		}
		if (finish == 4.0) {
			float height = point.y + 0.018 * sin(point.x * 28.0 + TIME * 2.7) + tooth * 0.034;
			float level = charge * 0.93 + 0.05;
			float crest = exp(-abs(height - level) * 54.0);
			float fill = 1.0 - smoothstep(level - 0.04, level + 0.04, height);
			light += vec3(0.12, 0.69, 0.84) * (0.08 + crest * 1.6 + fill * (0.52 + tooth * 0.54));
			light += vec3(0.94, 0.68, 0.28) * smoothstep(0.86, 1.0, charge);
		}
	}
	if (finish == 5.0 || finish == 7.0) {
		vec2 st = vec2(point.x, -point.y) * projection.xy + projection.zw;
		vec4 art = texture(original, st);
		if (finish == 5.0) {
			if (art.a < 0.41) { discard; }
			dye = art.rgb;
		} else {
			dye = mix(dye, art.rgb, 0.86 * smoothstep(0.35, 0.95, art.a));
			light += dye * (0.15 + charge * 0.33);
		}
	}
	if (finish == 6.0 || finish == 8.0) {
		vec2 p = point.xz;
		float patch = wash(p * .39 + tooth * .11);
		float fleck = wash(p * vec2(1.8,3.4) + 3.0 * patch);
		float drift = patch * .74 + fleck * .26;
		if (finish == 8.0) {
			float root = abs(sin(p.x*.81 + p.y*.39 + 5.3*drift + .12*tooth));
			float moss = smoothstep(.34,.87,drift + tooth*.2);
			dye = mix(dye*vec3(.55,.68,.88),vec3(.074,.122,.089),moss);
			dye += vec3(.09,.049,.076) * (1.-smoothstep(.0,.11,root));
			dye *= .56 + .82 * fleck;
		} else {
			float vein = sin(p.x*2.8 + p.y*4.6 + sin(p.y*2.3) + tooth*.58);
			dye *= .57 + .66*drift + tooth*.21;
			dye += vec3(.07,.042,.019) * smoothstep(.995,1.,vein) * fleck;
			rough = .62;
		}
		// Feathered pools of light between drifts of fallen petals.
		dye *= .52 + .96*smoothstep(.3,.79,drift);
	}
	dye *= 1.0 + tooth * 0.33;
	light += dye * (heat + 0.055);
	if (weight <= 0.58) {
		// The same triangles turn into silverpoint; gaps reveal the void.
		vec3 bary = vec3(UV2, 1.0 - UV2.x - UV2.y);
		vec3 distance_px = bary / max(fwidth(bary), vec3(0.00001));
		if (COLOR.a < 0.25) { distance_px.y = 1000.0; }
		else if (COLOR.a < 0.75) { distance_px.z = 1000.0; }
		float line = min(distance_px.x, min(distance_px.y, distance_px.z));
		float hatch = fract((paper.x - paper.y*0.55) * 16.0 + tooth * 0.22);
		if (line > 0.65 && hatch > 0.08 + weight * 0.48) { discard; }
		float mark = (1.0 - smoothstep(0.0, 0.82, line)) * 0.47 + edge*0.29;
		dye = vec3(0.38, 0.49, 0.63) * (0.18 + mark);
		light = vec3(0.54, 0.74, 0.85) * (0.11 + mark + weight*0.79 + tooth*0.15);
		metal = 0.0;
		rough = 0.96;
	}
	ALBEDO = dye;
	ROUGHNESS = clamp(rough + tooth * 0.13, 0.08, 1.0);
	METALLIC = metal;
	EMISSION = light;
}
