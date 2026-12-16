shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform bool weathered = false;
uniform bool damp = false;
uniform bool wings = true;
uniform float channel = 0.0;
varying vec3 point;

// UV2.x carries local incandescence. UV2.y is flexibility, or a negative
// material ID for enamel, bark, velvet, spillwater and cathedral glass.
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = max(UV2.y, 0.0);
	float phase = dot(point, vec3(0.25, 0.65, 0.43));
	if (abs(UV2.x-3.71)<0.005) {
		VERTEX.x += wind*wind*0.052*sin(TIME*7.3+phase-2.0*wind);
		VERTEX.y += wind*0.031*(sin(TIME*9.3+phase)+0.48*sin(TIME*13.7+phase));
	} else {
		VERTEX.xz += wind * vec2(sin(TIME * 0.86 + phase), cos(TIME * 0.69 + phase)) * 0.093;
	}
}

// Surface gradient of a scalar height field in view space. No tangent
// seams, including at the branch crotches and on the mirrored wing.
vec3 embossed(vec3 p, vec3 n, float height) {
	vec3 dx = dFdx(p);
	vec3 dy = dFdy(p);
	vec3 tx = cross(dy, n);
	vec3 ty = cross(n, dx);
	float area = dot(dx, tx);
	vec3 slope = tx*dFdx(height) + ty*dFdy(height);
	return normalize(n - sign(area)*slope / max(abs(area), 0.00001));
}

void fragment() {
	// Camera can orbit beyond the lip. Cut away only the near wing, never
	// put a wall between the lens and the keeper.
	float lateral = abs(CAMERA_POSITION_WORLD.x);
	bool orbiting_in = lateral > channel && abs(point.x) < lateral;
	if (wings && length(VERTEX) < (orbiting_in ? 7.9 : 1.4)) {
		discard;
	}
	vec2 uv = point.xz * vec2(0.072, 0.089) + point.y * vec2(0.045, 0.20);
	vec2 tooth_uv = abs(fract(uv) * 2.0 - 1.0);
	vec3 brush = texture(ground, 0.09 + tooth_uv * 0.82).rgb;
	float tooth = dot(sqrt(max(brush, vec3(0.0))), vec3(0.45, 0.48, 0.23));
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	vec2 plane = point.zy + point.x * vec2(0.73, -0.24);
	bool bark = abs(UV2.y + 2.0) < 0.25;
	float metal = smoothstep(0.07, 0.21, COLOR.g-COLOR.b) * smoothstep(0.45, 0.76, COLOR.r);
	vec3 grain = vec3(0.5);
	float patina = 0.5;
	if (weathered) {
		vec2 grain_uv = plane * (bark ? vec2(0.36, 0.23) : vec2(0.43));
		grain = texture(relief, grain_uv).rgb;
		patina = texture(relief, plane*0.114 + point.xz*0.061).b;
	} else if (bark) {
		// Chapter grafts bind only their original painting.
		float groove = 0.5 + 0.5*sin(plane.x*43.0 + sin(point.y*1.3) + tooth*9.0);
		grain.rg = vec2(groove, groove*0.46 + 0.27);
	}
	float amplitude = (bark ? 0.058 : 0.013) * (1.0 - smoothstep(9.0, 36.0, length(VERTEX)));
	NORMAL = embossed(VERTEX, NORMAL, amplitude * (bark ? grain.r : grain.b));
	float edge = pow(max(0.0, 1.0 - abs(dot(NORMAL, VIEW))), 3.0);
	float weather = 0.49 + tooth*0.35 + patina*0.31 + grain.b*0.44;
	ALBEDO = pigment * weather;
	ROUGHNESS = clamp((damp ? 0.43 : 0.72) - metal*0.28 + (grain.b-0.5)*0.29, 0.25, 0.93);
	METALLIC = metal*0.71;
	SPECULAR = 0.34;
	AO = 0.78 + 0.22*patina;
	EMISSION = pigment * (UV2.x + edge * 0.055);
	if (abs(UV2.x-3.71)<0.005) {
		float glow = 1.0+0.12*sin(TIME*10.1+point.z*1.6);
		EMISSION = mix(vec3(3.6,2.5,1.17),vec3(1.7,0.26,0.05),UV2.y)*glow;
	}
	if (UV2.y < -4.5) {
		// Fine leadwork in the mullions behind the open rose tracery.
		vec2 grid = point.zy * vec2(2.3, 1.54);
		vec2 seam = abs(fract(vec2(grid.x + grid.y, grid.y - grid.x)) - 0.5);
		float pane = smoothstep(0.018, 0.091, min(seam.x, seam.y));
		pane = mix(pane, 0.87, smoothstep(12.0, 26.0, length(VERTEX)));
		ALBEDO *= 0.16 * pane;
		EMISSION *= pane * (0.44 + 1.12*patina + grain.b*0.42);
		ROUGHNESS = 0.26;
		METALLIC = 0.0;
	} else if (UV2.y < -3.5) {
		float veil = texture(relief, vec2(point.z*0.45, point.y*0.065 + TIME*0.34)).r;
		ALBEDO *= 0.33 + veil;
		EMISSION += vec3(0.08, 0.21, 0.23)*smoothstep(0.46, 0.85, veil);
		ROUGHNESS = 0.27;
	} else if (UV2.y < -2.5) {
		ALBEDO *= mix(vec3(0.71, 0.51, 0.68), vec3(1.23, 0.91, 0.84), patina);
		ROUGHNESS = 0.88;
		SPECULAR = 0.14;
		EMISSION += pigment * edge * (0.52 + grain.b*0.43);
	} else if (bark) {
		float lichen = smoothstep(0.64, 0.92, patina*0.7 + grain.g*0.3);
		ALBEDO = mix(pigment, vec3(0.158, 0.21, 0.149), lichen*0.64) * (0.28 + grain.g*1.42);
		ROUGHNESS = 0.71 + 0.21*grain.g;
		AO = 0.44 + 0.56*grain.r;
		SPECULAR = 0.2;
	} else if (UV2.y < -0.5) {
		float pulse = 0.85 + 0.15 * sin(TIME * 1.4);
		float seed = pow(max(0.0, dot(NORMAL, VIEW)), 14.0);
		ROUGHNESS = 0.19 + 0.09 * grain.b;
		METALLIC = 0.08;
		SPECULAR = 0.57;
		ALBEDO *= 0.35;
		EMISSION *= 0.43 * pulse + tooth * 0.51;
		EMISSION += pigment * (0.81 * edge + 0.25 * tooth);
		EMISSION += vec3(1.0, 0.54, 0.14) * seed * pulse * 0.83;
	}
}
