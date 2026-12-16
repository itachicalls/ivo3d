shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

// Sampled in the same clock as the flame's light and the wax below.
instance uniform vec4 fire = vec4(0.0, 1.0, 0.0, 0.0);
varying float height;
varying float envelope;

void vertex() {
	float h = clamp(VERTEX.y,0.0,1.0);
	float t = fire.x;
	float side = sin(t*7.3-h*3.6)+0.47*sin(t*16.11-h*5.38);
	float tip = h*h;
	float breath = 0.096*sin(t*9.31)+0.053*cos(t*14.1);
	height = h;
	envelope = UV2.x;
	VERTEX.y *= (0.94+breath*h)*fire.y;
	VERTEX.xz *= 0.88+fire.y*0.12+0.12*side*h;
	VERTEX.xz += tip*vec2(side*0.128+fire.z,0.086*cos(t*6.28-h*3.5)+fire.w);
}

void fragment() {
	float facing = max(dot(normalize(NORMAL),VIEW),0.0);
	float column = pow(facing,0.8);
	float h = height;
	float base = 1.0-smoothstep(0.01,0.19,h);
	float hot = column*(1.0-smoothstep(0.16,0.71,h));
	vec3 ember = mix(vec3(1.75,0.185,0.018),vec3(3.41,1.88,0.39),hot);
	ember = mix(ember,vec3(0.17,0.38,1.33),base*0.94);
	float edge = smoothstep(0.0,0.16,h)*(1.0-smoothstep(0.6,1.0,h));
	if (envelope>0.5) {
		ALBEDO = vec3(1.84,0.47,0.12);
		ALPHA = 0.19*edge*column*column;
	} else {
		ALBEDO = ember;
		ALPHA = (0.37+0.39*column)*smoothstep(0.0,0.06,h)*(1.0-smoothstep(0.71,1.0,h));
	}
}
