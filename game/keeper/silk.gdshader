shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D dye : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int surface_kind = 0; // moving silk, tailored cloth, kidskin, porcelain
varying vec3 rest;
varying vec3 grain_normal;
// Pin the panels, their wire edges and the lining to the same continuous
// displacement field. VERTEX is relative to the collar, +Z downwind.
uniform vec4 wind; // elapsed, pace, buoyancy, turning
uniform vec4 fold; // left knee, right knee, raised ward, step
uniform vec4 impact; // local recoil XZ, age in seconds, ember strength
varying float ember;

float drape(inout vec3 pos, inout vec3 normal) {
	vec2 panel = pos.xz;
	float heat = 0.0;
	float depth = clamp(-pos.y, 0.0, 1.15);
	float free = smoothstep(0.17, 1.1, depth);
	float aft = smoothstep(-0.12, 0.12, pos.z);
	float right = smoothstep(-0.1, 0.1, pos.x);
	float knee = mix(fold.x, fold.y, right);
	float ripple = sin(wind.x * 4.6 + pos.x * 12.0 - depth * 6.2);
	float eddy = sin(wind.x * 7.5 - pos.x * 16.0 - depth * 4.0);
	float drift = wind.y * 0.26 + wind.z * 0.15;
	float wave = (0.012 + wind.y * 0.035 + wind.z * 0.02) * (ripple + 0.45 * eddy);
	float ward = fold.z * (1.0 - right) * smoothstep(0.14, 0.78, depth);
	pos.z += free * (aft * drift + wave) - 0.21 * ward;
	pos.z -= (1.0 - aft) * smoothstep(0.25, 0.61, depth) * (0.055 * wind.y + knee);
	pos.x += free * (0.05 * fold.w + 0.2 * wind.w + 0.028 * ripple);
	pos.x += free * pos.x * (wind.z * 0.46 + wind.y * 0.1) - 0.145 * ward;
	pos.y += free * (aft * drift * 0.54 + wind.z * 0.13 + 0.45 * wave) + 0.27 * ward;
	normal.y += (aft * drift + wave) * free * normal.z;
	if (impact.w > 0.0) {
		// One oblique fold travels from the struck shoulder to the far hem.
		// Zero recoil keeps the thread warm but stationary on still pages.
		float motion = length(impact.xy);
		float front = depth + 0.55 * dot(panel, impact.xy) - 2.55 * impact.z;
		float crest = 1.0 - smoothstep(0.0, 0.36, abs(front));
		heat = mix(1.0, crest, motion) * impact.w;
		float billow = free * heat * motion;
		pos.xz -= impact.xy * 0.087 * billow;
		pos.y += 0.063 * billow;
		normal.y += 0.38 * billow * dot(normal.xz, impact.xy);
	}
	normal = normalize(normal);
	return heat;
}

void vertex() {
	rest = VERTEX;
	grain_normal = NORMAL;
	ember = 0.0;
	if (surface_kind == 0) {
		ember = drape(VERTEX, NORMAL);
	}
}

void fragment() {
	vec3 color = texture(dye, UV).rgb;
	// Object-space relief stays attached to each panel, even on narrow
	// seams with stretched UVs. Fade before reaching the Nyquist limit.
	float footprint = max(length(dFdx(rest)), length(dFdy(rest)));
	float detail = 1.0 - smoothstep(0.00018, 0.00056, footprint);
	vec3 slope = vec3(0.0);
	float grain = 0.0;
	if (detail > 0.0) {
		vec3 fiber = rest * vec3(6756.0, 5820.0, 6202.0);
		vec3 falloff = 1.0 - grain_normal * grain_normal;
		if (surface_kind < 2) {
			// Offset warp and weft over two picks, under two picks.
			vec3 phase = fiber + 0.19 * sin(fiber.yzx * 0.24);
			vec3 twill = 0.56 + 0.42 * sin((phase + phase.yzx) * 0.25);
			slope = cos(phase) * twill * falloff * 0.29;
			grain = dot(sin(phase) * twill, falloff) * 0.11;
		} else {
			vec3 pore = sin(fiber.yzx * 1.37 + 1.35 * cos(fiber * 0.61));
			slope = pore * falloff * (surface_kind == 2 ? 0.105 : 0.021);
			grain = dot(pore, falloff) * 0.034;
		}
		slope -= grain_normal * dot(grain_normal, slope);
		vec3 bump = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * slope;
		NORMAL = normalize(NORMAL + bump * detail * (FRONT_FACING ? 1.0 : -1.0));
	}
	grain *= detail;
	ALBEDO = color * (1.0 + grain);
	ROUGHNESS = 0.76 - grain * 0.42;
	SPECULAR = 0.27;
	RIM = 0.18;
	RIM_TINT = 0.64;
	EMISSION = color * 0.065;
	// Pick out the painted gold stitching, leaving the purple silk dark.
	float thread = smoothstep(0.055, 0.31, color.r - color.b);
	EMISSION += vec3(1.0, 0.24, 0.045) * ember * (0.075 + 1.38 * thread);
	if (impact.w > 0.0) {
		// At orbit distance the silhouette reads before any individual stitch.
		float edge = pow(1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.2);
		EMISSION += vec3(1.0, 0.086, 0.038) * impact.w * (0.17 + 1.85 * edge);
	}
	if (surface_kind == 2) {
		ROUGHNESS = 0.53 - grain;
		SPECULAR = 0.36;
		RIM = 0.056;
	} else if (surface_kind == 3) {
		ROUGHNESS = 0.28 - grain * 0.53;
		SPECULAR = 0.46;
		RIM = 0.0;
		CLEARCOAT = 0.41;
		CLEARCOAT_ROUGHNESS = 0.17;
	}
}
