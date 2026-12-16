shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// UV2 stores the shard index and the stroke type. Animate all pieces in a
// single draw from the same explicit clock as the actors, never shader TIME.
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float progress = 0.0;
varying float fade;
varying float white;

void vertex() {
	float i = UV2.x;
	float seed = fract(i * 0.61803399);
	float lifetime = 0.68 + 0.32 * seed;
	float u = clamp(progress / lifetime, 0.0, 1.0);
	float angle = i * 2.399963 + u * (0.64 - seed);
	vec3 ray = vec3(cos(angle),0.,sin(angle));
	vec3 tangent = vec3(-ray.z,0.,ray.x);
	float range = (0.54 + 0.51 * fract(i * 0.357 + 0.21));
	float travel = (1.0 - (1.0-u)*(1.0-u)) * range;
	vec3 p = VERTEX;
	white = COLOR.r;
	fade = 1.0 - smoothstep(0.27,1.0,u);
	if (UV2.y < 0.5) {
		// Spinning flecks of porcelain, with a short luminous seam behind.
		float arc = sin(u * 3.141593);
		float drop = 1.36*(seed - 0.40) * arc - 0.24*u*u;
		float roll = i + u * 8.0;
		vec3 crosswise = cos(roll)*tangent + sin(roll)*vec3(0.,1.,0.);
		float shrink = 1.0 - u*u;
		VERTEX = ray*(travel + p.x * shrink) + crosswise*p.y*shrink
			+ vec3(0.,drop,0.) + cross(ray,crosswise)*p.z*shrink;
		fade *= 0.45 + 0.75 * abs(cos(roll));
	} else if (UV2.y < 1.5) {
		// Fast, tapering rays. Keep a hole in the centre to see the hit.
		float tail = smoothstep(0.0,0.57,u);
		float head = 0.15 + 0.95 * smoothstep(0.0,0.58,u);
		VERTEX = ray*mix(tail,head,p.x)*range + tangent*p.z*(1.0-u)
			+ vec3(0.,(seed-0.5)*travel*0.85*p.x,0.);
		fade *= 1.0 - smoothstep(0.18,0.58,u);
	} else {
		// Calligraphic arcs, with gaps rather than a solid outline.
		float t = min(1.0,progress*1.84);
		VERTEX = p * (0.06 + 0.84 * t*(2.0-t));
		fade = (1.0-smoothstep(0.12,0.54,progress))*0.87;
	}
}

void fragment() {
	ALBEDO = mix(tint.rgb, vec3(1.0,0.91,0.74),white*0.52) * 1.67;
	ALPHA = clamp(fade,0.,1.);
}
