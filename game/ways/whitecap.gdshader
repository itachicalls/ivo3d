shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;

uniform sampler2D current : filter_linear_mipmap, repeat_enable;
instance uniform float flow_time = 0.0;
varying vec3 crest;

void vertex() {
	float x = VERTEX.x;
	float t = flow_time;
	float phase = x*2.82 + t*4.0;
	float wave = sin(phase)*0.6+cos(x*5.73-t*6.1)*0.24+sin(x*13.3+t*8.1)*0.16;
	float roll = smoothstep(-0.27,0.5,VERTEX.y);
	VERTEX.y += wave*(0.063+0.151*roll);
	VERTEX.z += 0.096*sin(phase*0.74)+0.068*roll*cos(x*7.1-t*4.7);
	if (UV2.x>1.3) {
		float spray = fract(x*3.4 + t*2.65);
		VERTEX.y += 0.28*4.0*spray*(1.0-spray) - 0.147;
		VERTEX.z += spray*0.26;
	}
	crest = VERTEX;
}

void fragment() {
	vec2 uv = vec2(crest.x,crest.z-crest.y*0.95);
	vec4 a = texture(current,uv*vec2(0.34,0.56)+vec2(0.1,-0.41)*flow_time);
	vec4 b = texture(current,uv*vec2(0.71,0.81)+a.rg*0.37+vec2(-0.15,-0.69)*flow_time);
	float ripple = mix(a.b,b.r,0.38);
	float foam = smoothstep(0.37,0.68,crest.y*0.75+ripple*0.47);
	foam = max(smoothstep(0.5,1.0,UV2.x),foam);
	vec3 n = normalize(NORMAL+(a.rgb+b.grb-1.0)*0.43);
	if (dot(n,VIEW)<0.0) { n = -n; }
	NORMAL = n;
	float rim = pow(1.0-max(0.0,dot(n,VIEW)),2.4);
	vec3 water = mix(vec3(0.018,0.107,0.195),vec3(0.105,0.46,0.48),ripple);
	vec3 hue = mix(water,vec3(0.61,0.96,0.93),foam);
	ALBEDO = hue*0.62;
	ROUGHNESS = 0.15+foam*0.28;
	SPECULAR = 0.71;
	EMISSION = hue*(0.21+foam*0.61+rim*0.36);
	ALPHA = smoothstep(-0.36,0.17,crest.y)*(0.47+0.41*foam+0.11*rim);
}
