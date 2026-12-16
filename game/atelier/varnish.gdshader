shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform float weight = 1.0;
instance uniform float charge = 0.0;
instance uniform float soften = 0.0;
instance uniform float unfurl = 0.0;
instance uniform vec3 ember = vec3(0.0,1.0,1.0);
instance uniform vec4 footprint = vec4(0.0);
uniform sampler2D strokes : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D original : source_color, filter_linear_mipmap, repeat_disable;
// Linear packed data, not an sRGB painting: RG slope, B value/cavity, A roughness.
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 weather = vec4(0.29,0.34,0.0,0.0);
uniform vec4 projection = vec4(1.0, 1.0, 0.5, 1.0);
uniform float frequency = 1.0;
varying vec3 point;
varying vec3 local_n;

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
	local_n = NORMAL;
	if (UV.x>9.5) {
		float h = UV.y*3.35;
		float flicker = 0.043*sin(ember.x*9.31)+0.027*cos(ember.x*14.1);
		VERTEX.y += UV.y*ember.y*((0.56+flicker)*ember.z-1.0);
		VERTEX.x += h*h*ember.y*0.022*sin(ember.x*7.3-h*2.4);
	}
	if (soften > 0.0) {
		// The whole seal settles as one piece. Limit local sag to the lip:
		// neighbouring columns must never pass through one another.
		float lip = 1.0-smoothstep(0.12,0.47,point.y);
		float flow = soften*lip;
		float fold = 0.5+0.5*cos(36.0*point.x+0.62*sin(13.0*point.x));
		VERTEX.y -= flow*(0.018+0.053*fold);
		VERTEX.x *= 1.0+0.19*flow;
		VERTEX.z += flow*(0.012+0.021*fold);
		VERTEX.y -= 0.74*soften*max(point.y-0.48,0.0);
	}
	if (unfurl > 0.0 && UV.x>6.5 && UV.x<7.5) {
		float seam = smoothstep(0.0,0.18,point.z)*sin(clamp((point.y-0.09)/0.74,0.0,1.0)*3.14159);
		VERTEX.x += smoothstep(-0.035,0.035,point.x)*0.21*unfurl*seam-0.105*unfurl*seam;
		VERTEX.z += 0.029*unfurl*seam;
	}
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
	bool terrain = finish == 6.0 || finish == 8.0 || finish == 9.0;
	bool glass = (finish >= 2.0 && finish <= 4.0) || finish == 7.0;
	// Project on the landing, the cliff's dominant plane, or an oblique
	// plane through a prop. Lift the sampled slope into view space only once.
	vec3 u = vec3(1.0,0.0,0.41);
	vec3 v = vec3(0.0,1.0,0.69);
	vec2 p = point.xz + footprint.zw;
	vec2 coords = vec2(dot(point,u),dot(point,v)) * 0.83;
	if (terrain) {
		u = vec3(1.0,0.0,0.0);
		v = vec3(0.0,0.0,1.0);
		if (finish == 9.0 && abs(local_n.y) < 0.67) {
			u = abs(local_n.x) > abs(local_n.z) ? v : u;
			v = vec3(0.0,1.0,0.0);
		}
		vec3 anchored = point + vec3(footprint.z,0.0,footprint.w);
		coords = vec2(dot(anchored,u),dot(anchored,v)) * weather.x;
	}
	vec4 grain = texture(relief,coords);
	vec2 slope = grain.rg - 0.5;
	float strength = glass ? 0.055 : 0.28;
	float ao = 1.0;
	float shine = 0.48;
	if (terrain) {
		// Break repetitions with a second, differently scaled stratum. Leave
		// the fibres parallel on wood. Rotate the normal components back too.
		vec2 turn = mix(vec2(-coords.y,coords.x),coords,weather.w);
		vec4 detail = texture(relief,turn * 2.37 + vec2(0.41,0.17));
		vec2 fine = detail.rg - 0.5;
		slope += mix(vec2(fine.y,-fine.x),fine,weather.w)*0.37;
		grain.ba = mix(grain.ba,detail.ba,0.22);
		strength = finish == 8.0 ? 1.4 : 1.85;
	}
	mat3 axes = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	vec3 bump = axes * (u*slope.x + v*slope.y) / max(length(axes[0]),0.0001);
	n = normalize(n + (bump - n*dot(n,bump)) * strength);
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.6);
	NORMAL = n;
	float sparkle = 0.0;
	float metal = 0.0;
	float rough = 0.55 + grain.a * 0.36;
	vec3 light = vec3(0.0);
	if (finish == 0.0 || finish == 1.0) {
		ao = 0.69 + 0.31*smoothstep(0.06,0.5,grain.b);
		dye *= 0.79 + 0.41*grain.b;
	}
	if (finish == 1.0) {
		float patina = 1.0 - smoothstep(0.04,0.38,grain.b);
		metal = 0.79 - 0.41*patina;
		rough = 0.175 + 0.28*grain.a + 0.22*patina;
		dye = mix(dye,vec3(0.048,0.101,0.096),patina*0.43);
		light += dye * (0.064 + 0.27 * edge);
	}
	if (glass) {
		rough = 0.082 + grain.a*0.081;
		metal = finish == 4.0 ? 0.63 : 0.065;
		shine = 0.66;
		vec3 ray = reflect(-VIEW, n);
		sparkle = pow(max(0.0, dot(ray, normalize(vec3(-0.56, 0.4, 0.74)))), 91.0);
		float window = smoothstep(0.91,0.997,dot(ray,normalize(vec3(0.62,0.54,0.52))));
		light += vec3(0.81,0.94,1.0) * (sparkle*1.25 + window*0.22);
		light += (dye + vec3(0.19,0.28,0.31)) * edge * 0.58;
		if (finish == 3.0) {
			light += (dye + vec3(0.05, 0.027, 0.008)) * charge * (1.3 + 1.6 * heat);
		}
		if (finish == 4.0) {
			// A silver backing and an arched reflection behind the fill line.
			float arch = abs(point.x + ray.x*0.125 + 0.042*sin(4.0*point.y));
			float streak = 1.0 - smoothstep(0.012,0.053,arch);
			light += vec3(0.13,0.27,0.31)*(streak*0.58 + 0.18*grain.b)*smoothstep(0.18,0.92,point.y);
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
			dye = mix(dye, art.rgb, 0.72 * smoothstep(0.35, 0.95, art.a));
			dye *= 0.85 + 0.23*max(0.0,dot(n,VIEW));
			light += dye * (0.12 + charge * 0.33);
		}
	}
	if (terrain) {
		float patch = wash(p * 0.37 + tooth * 0.055);
		float fleck = wash(p * vec2(1.39,2.21) + 1.6*patch);
		float drift = patch*0.69 + fleck*0.31;
		vec2 margin = footprint.xy - abs(point.xz);
		float lip = min(margin.x,margin.y);
		float rim = 1.0 - smoothstep(0.0,0.47,lip);
		float damp = weather.y * smoothstep(0.29,0.76,drift + (0.6-grain.a)*0.53);
		float cavity = 1.0 - smoothstep(0.035,0.43,grain.b);
		float joint = 1.0 - smoothstep(-0.021,-0.001,point.y);
		ao = (1.0-cavity*0.56) * (1.0-joint*0.34) * (1.0-rim*0.1);
		dye *= (0.59+0.79*grain.b) * (0.69+0.64*drift) * (1.0-0.22*damp);
		rough = mix(grain.a,0.16,damp) + cavity*0.14;
		shine = 0.39 + 0.34*damp;
		if (finish == 8.0) {
			float moss = smoothstep(0.33,0.84,drift + rim*0.16 + (grain.b-0.6)*0.48);
			dye = mix(dye*vec3(0.69,0.73,0.91),vec3(0.068,0.112,0.081)*(0.38+grain.b),moss);
			dye += vec3(0.045,0.033,0.052) * smoothstep(0.78,0.99,grain.b) * fleck;
		} else if (finish == 9.0) {
			ao = (0.8-0.36*cavity) * (0.61 + 0.39*smoothstep(-1.2,0.0,point.y));
			dye *= 0.92 + 0.17*sin(point.y*32.0 + 3.5*patch + grain.b);
		} else if (weather.z > 0.0) {
			// Tarnished parallel brass wires set into the sill, fading at chips.
			float band = min(abs(lip-0.124),abs(lip-0.181));
			float aa = max(fwidth(lip),0.002);
			float wire = (1.0-smoothstep(0.004,0.006+aa,band))*min(1.0,0.014/aa);
			wire *= weather.z * (1.0-joint) * smoothstep(0.17,0.54,grain.b);
			dye = mix(dye,vec3(0.49,0.276,0.092),wire);
			metal = 0.77*wire;
			rough = mix(rough,0.31,wire);
		}
	}
	dye *= 1.0 + tooth * (terrain ? 0.12 : 0.19);
	light += dye * (heat + 0.046) * ao;
	if (finish==10.0) {
		dye = vec3(1.0,0.64,0.18);
		light = vec3(3.4,2.1,0.7)*ember.z;
	}
	if (soften>0.0) {
		float pool = 1.0-smoothstep(0.06,0.59,point.y);
		float glaze = soften*(0.38+0.62*pool);
		dye = mix(dye,vec3(0.64,0.041,0.013),glaze*0.55);
		rough = mix(rough,0.13,smoothstep(0.04,0.66,glaze));
		light += vec3(1.0,0.18,0.028)*glaze*(0.12+edge+0.14*tooth);
	}
	if (weight <= 0.58) {
		// An unfinished weaving, never the triangulation of the cliff.
		// Trace the landing twice; let the threads unravel below its lip.
		vec2 inset = footprint.xy - abs(point.xz);
		float border = min(inset.x, inset.y);
		float stitch = abs(abs(border - 0.105) - 0.064);
		float seam = (1.0-smoothstep(0.012,0.025+min(fwidth(border),0.035),stitch))
				* smoothstep(-0.12,-0.03,point.y);
		// Weave only the top sheet. Seeing the pattern repeated on every
		// buried stone turns a distant crossing into a flickering white slab.
		float weave = 1.17*point.x + 0.09*sin(4.7*point.x);
		float bow = 0.69*point.z + 0.085*sin(4.3*point.z);
		vec2 thread = abs(fract(vec2(weave+bow,weave-bow)+0.5)-0.5);
		float aa = clamp(fwidth(weave)+fwidth(bow),0.002,0.14);
		float knot = 1.0-smoothstep(0.045,0.11,max(thread.x,thread.y));
		float width = 0.016 + 0.17*weight + 0.05*knot;
		float stitch_light = width/(width+0.37*aa);
		float taper = smoothstep(-0.035,0.0,point.y);
		if (seam < 0.32 && min(thread.x,thread.y) > (width + 0.33*aa)*taper) { discard; }
		if (taper < 0.1 && seam < 0.32) { discard; }
		float mark = (0.24*edge + 0.28*taper + 0.13*tooth + 0.23*knot)*max(stitch_light,seam);
		dye = vec3(0.22,0.34,0.51) * (0.19 + mark);
		light = mix(vec3(0.28,0.56,0.65),vec3(0.95,0.74,0.45),seam)
				* (0.065 + mark + weight*0.65 + seam*0.32);
		metal = 0.0;
		rough = 0.96;
		ao = 1.0;
		shine = 0.38;
	}
	ALBEDO = dye;
	ROUGHNESS = clamp(rough + tooth * 0.041, 0.085, 1.0);
	SPECULAR = shine;
	AO = ao;
	AO_LIGHT_AFFECT = 0.42;
	METALLIC = metal;
	EMISSION = light;
}
