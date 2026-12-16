shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform vec4 bath : source_color = vec4(0.47,0.82,0.91,1.0);
instance uniform float age = -1.0;
instance uniform float tension = 0.0;
instance uniform float basin = -1.0;
varying vec2 pool_uv;

void vertex() {
	pool_uv = VERTEX.xz;
	if (tension > 0.0) {
		float neck = VERTEX.y * tension;
		VERTEX.xz *= 1.0 - 0.48 * neck;
		NORMAL.y += 0.35 * tension * (1.0 - VERTEX.y*VERTEX.y);
	}
	// UV2.x separates the waves, crown, spray and rebounding centre.
	// They are one mesh and one draw even in the large fall splash.
	if (age >= 0.0) {
		float u = clamp(age, 0.0, 1.0);
		float id = UV2.x;
		if (id < 2.0) {
			float phase = clamp((u-0.12*id)/(1.0-0.12*id),0.0,1.0);
			vec3 axis = vec3(VERTEX.x,0.0,VERTEX.z);
			axis = normalize(axis);
			float a = atan(axis.z,axis.x);
			float r = 0.12 + sqrt(phase) * (0.91-id*0.24 + 0.014*sin(a*5.0+u*2.0) + 0.01*sin(a*11.0-u*5.0));
			VERTEX = axis*r + (VERTEX-axis)*(1.0-smoothstep(0.29,1.0,phase));
			VERTEX.y += 0.007;
		} else if (id < 3.0) {
			float phase = min(u*1.87, 1.0);
			VERTEX.xz *= 0.34 + phase;
			VERTEX.y *= 4.0*phase*(1.0-phase);
			VERTEX.y -= 0.035*smoothstep(0.87,1.0,phase);
		} else if (id < 4.0) {
			float phase = clamp(u*(1.25+fract(id)),0.0,1.0);
			VERTEX.xz *= 0.16 + phase;
			VERTEX.y *= 4.0*phase*(1.0-phase);
			VERTEX.y -= 0.041*smoothstep(0.96,1.0,phase);
		} else if (id < 5.5) {
			float push = smoothstep(0.25,0.46,u)*(1.0-smoothstep(0.46,0.68,u));
			VERTEX.y = mix(-0.04,VERTEX.y,push);
			VERTEX.xz *= push;
		} else {
			float t = clamp((u-0.30)/0.53,0.0,1.0);
			VERTEX *= sin(3.14159*t);
			VERTEX.y += 1.18*t*(1.0-t)-0.02;
			VERTEX.x += t*0.076;
		}
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW) < 0.0) { n = -n; }
	float caustic = 0.0;
	if (basin >= 0.0) {
		// The lower half of a translucent lens must not sort over its
		// surface. Keep both sides only on the thin sheet of the splash.
		if (!FRONT_FACING) { discard; }
		// A reflected line of the bough bends across the amber meniscus.
		float r = length(pool_uv);
		float wave = 36.0*r-46.0*basin+0.5*sin(pool_uv.x*11.0);
		float spread = smoothstep(0.0,0.07,basin) * exp(-5.0*abs(r-sqrt(basin)*0.79));
		mat3 axes = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
		vec3 slope = normalize(axes[0])*pool_uv.x+normalize(axes[2])*pool_uv.y;
		n = normalize(n + slope*sin(wave)*spread*0.45);
		caustic = pow(0.5+0.5*cos(19.0*pool_uv.x+4.5*sin(5.5*pool_uv.y)+spread*sin(wave)),11.0)
			* (0.065 + 0.18*spread) + spread*0.14;
	}
	NORMAL = n;
	float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),2.27);
	vec3 reflected = reflect(-VIEW,n);
	float window = pow(max(0.0,dot(reflected,normalize(vec3(-0.49,0.53,0.71)))),23.0);
	float sun = pow(max(0.0,dot(reflected,normalize(vec3(0.34,0.61,0.73)))),79.0);
	float life = 1.0-smoothstep(0.52,1.0,age);
	float sheen = 1.0;
	if (age>=0.0) {
		if (UV2.x < 1.5) {
			sheen = 0.56 + 0.19*sin(24.0*pool_uv.x+9.0*pool_uv.y+age*7.0);
		} else if (UV2.x<2.4) {
			sheen = (0.09+0.42*UV2.y)*(1.0-smoothstep(0.38,0.53,age));
		} else if (UV2.x<3.0) {
			sheen = 1.0-smoothstep(0.32,0.53,age);
		}
	}
	ALBEDO = bath.rgb*(basin>=0.0 ? 0.31 : 0.48);
	ROUGHNESS = 0.115;
	METALLIC = 0.13;
	SPECULAR = 0.71;
	EMISSION = (bath.rgb*(0.24+0.83*rim+0.18*reflected.y) +
		vec3(0.92,0.97,1.0)*(0.22*rim+window+1.8*sun) + vec3(1.0,0.57,0.18)*caustic)*life;
	ALPHA = life * sheen * min(1.0, bath.a+0.32*rim+0.56*window+sun);
}
