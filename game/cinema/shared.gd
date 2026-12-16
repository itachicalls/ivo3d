extends Node3D
## A single current: out of the glass, down through the orchard, in through
## the house. All motion, including the wind in the cloth, uses the film clock.

const Brush = preload("res://scenery/brush.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("e4a75c")
const BARK := Color("523342")
const WICK := Color("ffe1a0")
const HOOK := Vector3(-1.77, 2.04, 0.42)
const EYE := Vector3(0, 5.45, -9)

var film
var take: String
var keeper
var cinder: Node3D
var moths: Array[Node3D] = []
var doors: Array[Node3D] = []
var motes := MultiMesh.new()
var spill: OmniLight3D
var paint := ShaderMaterial.new()
var iris := ShaderMaterial.new()
var wool := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var sounded := -1

# Brush stores sRGB dyes and local incandescence. Distinguish metal by its
# warm dye; keep the grain in object space as each casement turns.
const SURFACE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float breath;
uniform bool cloth;
varying vec3 p;
void vertex() {
	p = VERTEX;
	if (cloth) {
		float hem = smoothstep(0.0, 1.45, -p.y);
		VERTEX.x -= hem * (breath + .024*sin(2.3*clock + p.y*3.0));
		VERTEX.z += hem * (.04 + breath) * (.59 + .34*sin(14.*p.x + clock*3. + p.y*4.));
	} else {
		VERTEX.x += max(0., UV2.y) * .11*sin(clock*1.7 + p.x*1.4 + p.z + p.y);
	}
}
void fragment() {
	vec2 coord = p.xy + p.z * vec2(.15, .77);
	vec4 g = texture(grain, coord * (cloth ? vec2(4., 5.) : vec2(.85,.27)));
	float brass = smoothstep(.16,.29,COLOR.g-COLOR.b)*smoothstep(.49,.82,COLOR.r);
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW) < 0.) n = -n;
	NORMAL = normalize(n + vec3(g.rg-.5,0.) * (cloth ? .14 : .11));
	float rim = pow(1.-clamp(dot(n,VIEW),0.,1.), 3.);
	// Subpixel thread and pin triangles extrapolate past their vertex
	// colours at MSAA sample edges. Keep those out of the HDR bloom.
	vec3 pigment = pow(clamp(COLOR.rgb, vec3(0.), vec3(1.)),vec3(2.2));
	ALBEDO = pigment * (.51 + .85*g.b);
	METALLIC = brass*.67;
	ROUGHNESS = (cloth ? .78 : .59) + .13*g.a - brass*.33;
	SPECULAR = .18 + .23 * brass;
	EMISSION = pigment*(clamp(UV2.x,0.,3.) + rim*(cloth ? .74 : .08));
}
"""


func build(s, key: String) -> void:
	film = s
	take = key
	rng.seed = 4812
	paint.shader = Shader.new()
	paint.shader.code = SURFACE
	paint.set_shader_parameter("grain", preload("res://atelier/heartwood.png"))
	s.environment.glow_enabled = s.fine
	s.environment.glow_intensity = 0.88
	s.environment.glow_bloom = 0.04
	s.sky("151631", "975674", "55384f", 0.032, 0.86)
	s.key("ffcb88", 2.8, Vector3(3, 4, -5))
	s.fill("adc4ff", 0.56)
	match key:
		"end_moths":
			keeper = s.keeper(Vector3(-0.87, 0, 0), -1.94)
			spill = s.light(Vector3.ZERO, "ffae47", 1.3, 2.8)
			_grove(-1.9, -4.1, true)
			_meadow(0.0, 1.5, 2.7, 1.35)
			_flock(17)
			_sparks(410)
		"end_rain":
			s.sky("161939", "764663", "453758", 0.031)
			keeper = s.keeper(Vector3(-0.84, 0, 0), -0.49)
			cinder = s.actor("cinder", Vector3(0.79, 0.12, -0.2), 1.26, PI + 0.57)
			s.light(Vector3(0.31, 1.52, 0.63), "ffb260", 0.83, 1.86)
			_grove(0, -2.5, true)
			_meadow(0.0, 2.0, 21.0, 7.0)
			s.prop("arch", Vector3(0, 0, -12), 3.35)
			_make_eye()
			spill = s.light(Vector3(0, 3, -2), "ffbf5e", 0.0, 8.0)
			_flock(9)
			_sparks(540)
		"end_door":
			s.sky("7797c7", "ffbf6a", "a35a52", 0.013, 1.14)
			s.key("ffce8d", 3.8, Vector3(0.44, 1.31, -5))
			s.fill("aaa5e6", 0.37)
			s.environment.fog_light_energy = 0.49
			_house()
			_coat()
			_grove(-0.11, -6.0, false)
			_meadow(-0.08, -0.15, 27, 9)
			keeper = s.keeper(Vector3(-0.27, 0, -0.39), -0.1)
			cinder = s.actor("cinder", Vector3(0.57, 0.02, -0.54), 1.21, PI - 0.08)
			spill = s.light(Vector3(-1.12, 1.84, 0.91), "ffba72", 0.6, 2.5, true)
			_flock(2)
			_sparks(180)


func sample(dt: float, t: float, beat: int, age: float) -> void:
	paint.set_shader_parameter("clock", t)
	match take:
		"end_moths": _scatter(dt, t)
		"end_rain": _orchard(dt, t, beat, age)
		"end_door": _threshold(dt, t, beat, age)


func _cue(beat: int, id: String) -> void:
	if sounded != beat:
		film.cue(id)
		sounded = beat


func _flock(count: int) -> void:
	# Preserve the articulated cast's scallops, ribs and eyespots, but let
	# the pigment in the wings carry the colour of the released lantern.
	var pollen := ShaderMaterial.new()
	pollen.shader = Shader.new()
	pollen.shader.code = """
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec3 dye = clamp(COLOR.rgb,vec3(0.),vec3(1.));
	vec3 gold = vec3(1.,.49,.083) * (.18 + 2.3*dye.r) + vec3(.1,.18,.31)*dye.b;
	ALBEDO = gold;
	EMISSION = gold * (.61 + 1.4*dye.g + .33*abs(dot(VIEW,NORMAL)));
	ROUGHNESS = .38;
}
"""
	for i in count:
		var h := 0.215 if i == 0 else rng.randf_range(0.066, 0.146)
		var moth: Node3D = film.actor("moth_small", Vector3.ZERO, h)
		for part in moth.find_children("*", "MeshInstance3D", true, false):
			part.material_override = pollen
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moths.append(moth)


func _fly(i: int, p: Vector3, t: float, size := 1.0) -> void:
	var a := i * 2.4 + t * (2.65 + i * 0.072)
	var moth := moths[i]
	moth.visible = size > 0.012
	moth.scale = Vector3.ONE * maxf(0.01, size)
	moth.position = p + size * Vector3(0.065 * cos(a), 0.067 * sin(1.39 * a), 0.12 * sin(a))
	moth.rotation = Vector3(-0.29 + 0.32 * sin(a), 0.72 * cos(0.71 * a), 0.42 * cos(a))


func _sparks(count: int) -> void:
	var drop := SphereMesh.new()
	drop.radius = 1
	drop.height = 2
	drop.radial_segments = 6
	drop.rings = 3
	var ember: StandardMaterial3D = film.dye("ffb659", 0.42, 0.0, 3.6)
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = ember
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.mesh = drop
	motes.instance_count = count
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = motes
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)


func _spark(i: int, p: Vector3, radius: float, stretch := 1.0) -> void:
	var axes := Basis.IDENTITY.scaled(Vector3(1, stretch, 1) * maxf(0.00012, radius))
	motes.set_instance_transform(i, Transform3D(axes, p))


func _stream(origin: Vector3, f: float, phase: float, t: float) -> Vector3:
	var branch := 1.0 if sin(phase) > 0 else -1.0
	var spread := sin(f * PI * 0.83)
	return origin + Vector3(2.89 * f + 0.27 * spread * cos(phase),
		0.26 * sin(f * 6.2) + spread * (0.59 * branch + 0.3 * sin(phase + 1.5 * t)),
		spread * sin(phase * 3.6) - 1.8 * f * f)


func _scatter(dt: float, t: float) -> void:
	var pull := smoothstep(0, 3.6, t)
	keeper.perform(dt, "offer", 0.27 + 0.73 * smoothstep(0.08, 1.33, t))
	var source := to_local(keeper.lamp_position())
	if t > 0.72:
		_cue(0, "flutter")
	var burst := smoothstep(0.41, 1.23, t) - smoothstep(1.34, 3.42, t)
	spill.position = source + X * (0.09 + 0.8 * pull) + Z * 0.22
	spill.light_energy = 0.24 + 0.86 * burst + 0.04 * sin(4.5 * t)
	for i in moths.size():
		var flight := smoothstep(0.64 + i * 0.084, 2.37 + i * 0.077, t)
		var fraction := (0.88 - 0.045 * i) * flight
		var spot := _stream(source, fraction, 0.54 + i * 2.4, t)
		spot.z += flight * (1.02 if i == 0 else 0.62 * sin(i * 1.8))
		_fly(i, spot, t, smoothstep(0.0, 0.24, flight))
	for i in motes.instance_count:
		var f := fposmod(i * 0.618 + t * 0.45, 1.0)
		var front := smoothstep(0.38, 2.27, t)
		var p := _stream(source, f, i * 7.3, t)
		var light := smoothstep(f, f + 0.14, front) * sin(f * PI)
		_spark(i, p, light * (0.005 + 0.003 * cos(i + t * 6)))
	film.look(Vector3(0.37 - 0.65 * pull, 1.16 + 0.23 * pull, 2.22 + pull * 1.27),
		Vector3(-0.54 + 0.96 * pull, 1.0 + 0.15 * pull, 0), 36.0, 0.0, 0.19)


func _make_eye() -> void:
	# A bowed almond. Lift the upper rim off the lower one; sample the
	# radial fibres in the opened surface so the iris never stretches.
	var lens := Brush.new()
	var crown := Brush.new()
	for j in 6:
		var strand := PackedVector3Array()
		for i in 81:
			var u := i / 40.0 - 1.0
			strand.append(Vector3((4.36 + 0.23 * j) * u, (1.91 + j * 0.24) * (1.0 - u*u), -0.28 * j))
		crown.wire(strand, 0.019 if j % 2 else 0.045, GOLD, 0.32 + j * 0.11)
		for i in range(2, 80, 4):
			crown.bead(strand[i], 0.044, 0.059, WICK, 1.43)
	film.place(crown.bake(), paint, EYE)
	for i in 96:
		var a := i / 48.0 - 1.0
		var b := (i + 1) / 48.0 - 1.0
		for j in 24:
			var y := j / 12.0 - 1
			var high := (j + 1) / 12.0 - 1
			lens.panel(Vector3(a,y,0), Vector3(a,high,0), Vector3(b,high,0), Vector3(b,y,0), WICK)
	iris.shader = Shader.new()
	iris.shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float lifted;
uniform float gaze;
varying vec2 point;
varying float height;
void vertex() {
	height = VERTEX.y;
	float curve = 1. - VERTEX.x*VERTEX.x;
	VERTEX.x *= 4.36;
	VERTEX.y = curve * (-1.28 + (height+1.) * (.041 + 1.49*lifted));
	VERTEX.z = curve * .91 - .16*VERTEX.y*VERTEX.y;
	point = VERTEX.xy;
}
void fragment() {
	vec2 d = (point-vec2(gaze,.27)) / 1.45;
	float r = length(d);
	float a = atan(d.y,d.x);
	float rays = .48 + .21*sin(93.*a + 4.*r) + .18*cos(151.*a - 8.*r) + .13*sin(283.*a);
	float fibre = .45 + .3*sin(34.*a + rays*4.) + .25*cos(61.*a - 14.*r);
	vec3 c = mix(vec3(.015,.066,.12),vec3(.11,.64,.61),rays*fibre*1.6);
	c = mix(c, vec3(1.38,.6,.09)*(.34+rays), smoothstep(.0,.23,.48-r+.24*fibre));
	c *= smoothstep(.28,.32,r) * (1.-smoothstep(.8,.98,r));
	c += vec3(1.38,.76,.25)*smoothstep(.97,1.05,r);
	c *= (1. - .85*pow(abs(height),2.)) * (1.-.43*smoothstep(.85,2.5,r));
	c += vec3(4.,3.,1.9)*(1.-smoothstep(.071,.086,length(d-vec2(-.19,.23))));
	c += vec3(1.,.71,.5)*(1.-smoothstep(.015,.038,length(d-vec2(-.29,.13))));
	c += vec3(2.,1.,.27)*smoothstep(.91,.99,abs(height));
	ALBEDO = c;
}
"""
	var eye: MeshInstance3D = film.place(lens.bake(), iris, EYE)
	eye.custom_aabb = AABB(Vector3(-5, -2, -1), Vector3(10, 4, 3))
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _orchard(dt: float, t: float, beat: int, age: float) -> void:
	var drift := smoothstep(0, 3.55, age)
	var wake := smoothstep(0.33, 1.92, age) if beat else 0.0
	var release := smoothstep(0.24, 2.32, age)
	if beat == 0:
		keeper.perform(dt, "receive", release * (1.0 - 0.65 * smoothstep(2.36, 3.57, age)))
		film.cast.gesture(cinder, "reach", release * (1.0 - 0.63 * smoothstep(2.14, 3.46, age)))
		film.look(Vector3(-0.47 + drift * 0.9, 1.38, 2.92 + 0.41 * drift),
			Vector3(0, 1.07 + drift * 0.26, -0.31), 32, 3.27, 0.31)
	else:
		keeper.perform(dt, "offer", 0.21 + release * 0.69)
		film.cast.gesture(cinder, "release", 0.23 + release * 0.76)
		film.look(Vector3(0.14 - 0.23 * drift, 0.51 + drift * 0.18, 4.8 - 0.37 * drift),
			Vector3(0, 2.34 + 0.27 * drift, -4.5), 40, 7.3 + 2.9 * wake, 0.035)
		if age > 0.59:
			_cue(1, "bell_ring")
	iris.set_shader_parameter("lifted", wake)
	iris.set_shader_parameter("gaze", 0.31 * (1.0 - drift) + 0.038 * sin(t * 1.7))
	spill.light_energy = 0.69 + 0.29 * sin(t * 1.81) + 6.8 * wake
	for i in moths.size():
		var f := smoothstep(0.16 + i * 0.12, 2.64 + i * 0.115, age) if not beat else 1.0
		var p := Vector3(-0.44 + f * (0.72 + 0.36 * sin(i * 1.2)), 0.97 + f * (0.4 + 0.35 * cos(i * 3.4)), -0.68)
		p += Vector3(0.14 * sin(i), 0.22 * cos(i), 0.31 * sin(i * 1.7)) * (1 - f)
		p.y += 0.58 * sin(PI * f)
		p += Vector3(sin(i * 2.4) * 2.7, 0.74 + sin(i), -2.1 - i * 0.24) * wake
		_fly(i, p, t, 0.7 + 0.22 * cos(i))
	for i in motes.instance_count:
		var fall := fposmod(i * 0.734 + t * (0.47 + 0.12 * cos(i)), 1.0)
		var x := sin(i * 23.87) * (0.41 + 3.26 * fposmod(i * 0.71, 1.0))
		var p := Vector3(x * (0.68 + fall * 0.7), 4.54 + 0.05 * x*x - fall * 4.63, -8.34 + fall * (4.72 + 3.69 * cos(i)))
		var strength := smoothstep(fall, fall + 0.14, wake) * sin(PI * fall)
		_spark(i, p, strength * (0.016 + 0.009 * cos(i * 4.5)), 1.44 + 8.2 * pow(sin(i), 4))


func _grove(y: float, z: float, lit: bool) -> void:
	var wood := Brush.new()
	for side: float in [-1.0, 1.0]:
		for j in 7:
			var foot := Vector3(side * rng.randf_range(3.6, 5.2), y - 0.34, z - j * 3.4)
			var bend := foot + Vector3(side * 0.31, 2.39, 0.45)
			var fork := bend + Vector3(-side * 0.68, 1.27, -0.69)
			wood.tube([foot, foot + Y, bend, fork, fork + Y * 2.3], [0.83, 0.48, 0.39, 0.32, 0.06], BARK, 14, 0, -2)
			for k in 8:
				var ray := X.rotated(Y, k * 2.4 + j)
				var start := bend.lerp(fork, k / 7.0)
				var tip := start + ray * rng.randf_range(1.38, 3.64) + Y * rng.randf_range(1.8, 4.2)
				var elbow := start.lerp(tip, 0.6) + ray * 0.69
				# Let the two rows frame the opening, even from the low lens.
				if take != "end_moths":
					tip.x = side * maxf(2.85, absf(tip.x))
					elbow.x = side * maxf(2.68, absf(elbow.x))
				wood.tube([start, elbow, tip], [0.19, 0.091, 0.008], BARK, 9, 0, -2)
				for m in 4:
					var bud := elbow.lerp(tip, m / 4.0)
					var tuft := bud + X.rotated(Y, m * 2.4 + k) * 0.96 + Y * 0.54
					if take != "end_moths":
						tuft.x = side * maxf(2.82, absf(tuft.x))
					wood.tube([bud, tuft], [0.042, 0.009], BARK)
					for l in 12:
						var axis := X.rotated(Y, l * 2.4 + k)
						var c := Color("65785a").lerp(Color("d7a65a"), rng.randf())
						wood.blade(tuft, axis * 0.63 + Y * sin(l * 7.0) * 0.58, axis.cross(Y) * 0.13, c, 0.1)
				if lit and k % 2 == 0:
					var b := elbow - Y * rng.randf_range(0.77, 2.31)
					wood.wire([elbow, b], 0.011, GOLD)
					wood.bead(b, 0.15, 0.24, Color("73dbdc") if k == 4 else GOLD, 2.85, true, 14)
					wood.hoop(b, X * 0.19, Y * 0.29, 0.012, GOLD, 0.51)
	film.place(wood.bake(), paint, Vector3.ZERO)


func _meadow(y: float, front: float, depth: float, width: float) -> void:
	var field := Brush.new()
	var center := Vector3(-0.86 if depth < 3 else 0.0, y, front - depth * 0.5)
	field.block(center - Y * 0.15, Vector3(width * 2, 0.3, depth), Color("47443c"))
	for i in (530 if depth < 3 else 3300):
		var p := center + Vector3(rng.randf_range(-width, width), 0, rng.randf_range(-depth, depth) * 0.5)
		if absf(p.x) < 1.09 and p.z > -3 and depth > 3:
			continue
		if depth < 3 and p.distance_to(center) < 0.49:
			continue
		var tint := Color("617867").lerp(Color("edc27b"), rng.randf())
		var reach := rng.randf_range(0.12, 0.37)
		for j in 3:
			var d := X.rotated(Y, j * 2.4 + i)
			field.blade(p, (d * 0.63 + Y) * reach, d.cross(Y) * 0.019, tint, 0.12, 0.57)
		if i % 9 == 0:
			field.bead(p + Y * reach, 0.033, 0.04, WICK, 0.92)
	film.place(field.bake(), paint, Vector3.ZERO)


func _house() -> void:
	var room := Brush.new()
	var oak := Color("724134")
	for i in range(-16, 17):
		var p := Vector3(i * 0.246, -0.051, 2.4)
		room.block(p, Vector3(0.242, 0.1, 6.65), oak.darkened(rng.randf_range(0, 0.34)))
		for z: float in [0.19, 1.98, 3.76]:
			room.bead(p + Z * (z - p.z) + Y * 0.05, 0.008, 0.003, GOLD)
	for side: float in [-1.0, 1.0]:
		var jamb := X * 1.08 * side
		room.block(jamb + Vector3(side * 1.65, 1.44, -0.08), Vector3(3.3, 3.1, 0.24), Color("543244"))
		for n in 9:
			var foot := jamb + X * side * (0.22 + n * 0.32) + Z*0.04
			room.wire([foot, foot + Y*2.45], 0.021, BARK, 0, 10)
		# Ivy enters over the lintel. Smaller new leaves reach furthest
		# past the cornice and catch the breeze from the two open doors.
		for n in 6:
			var root := jamb + X * side * (0.18 + n * 0.19) + Y * 2.68 + Z * 0.23
			var stem := PackedVector3Array()
			for j in 14:
				var u := j / 13.0
				var length := 0.72 + 0.28*cos(n*1.6) + side * 0.22
				var p := root + Vector3(0.085*sin(7*u+n), -u*length, 0.055*cos(8*u+n))
				stem.append(p)
				var axis := X * (-1 if j%2 else 1)
				room.blade(p, (axis*0.147 - Y*0.136 + Z*0.062) * (1.0-u*0.58),
					(axis - Y*0.7).cross(Z)*0.043, Color("788053").lerp(GOLD, u*0.64), 0.05, 0.27)
			room.wire(stem, 0.005, BARK)
		for y: float in [0.13, 0.81, 2.39]:
			room.block(jamb + Vector3(side * 1.65, y, 0.08), Vector3(3.3, 0.103, 0.083), BARK)
			room.wire([jamb + Y * y + Z * 0.13, jamb + Vector3(side * 3.3, y, 0.13)], 0.009, GOLD)
		for j in 3:
			var base := jamb + X * side * 0.056 * j + Z * (0.16 - j * 0.039)
			room.wire([base, base + Y * 2.51], 0.052, oak if j != 1 else GOLD, 0, 12)
		var leaf := Brush.new()
		for x: float in [0.059, 0.536, 1.007]:
			var w := 0.052 if x == 0.536 else 0.116
			leaf.block(Vector3(-side*x, 1.23, 0), Vector3(w, 2.44, 0.088), oak)
			leaf.wire([Vector3(-side*x, 0, 0.05), Vector3(-side*x, 2.44, 0.05)], 0.009, GOLD)
		for y: float in [0.8, 1.36, 1.89, 2.4]:
			leaf.block(Vector3(-side * 0.534, y, 0), Vector3(1.06, 0.079, 0.078), oak)
		leaf.block(Vector3(-side*0.534, 0.42, 0), Vector3(1.04, 0.82, 0.056), BARK)
		var center := Vector3(-side*0.534, 0.42, 0.048)
		leaf.hoop(center, X * 0.29, Y * 0.21, 0.011, GOLD, 0.13, 40)
		for i in 8:
			var axis := X.rotated(Z, i * PI / 4.0)
			var ray := axis * Vector3(0.139, 0.102, 1)
			leaf.hoop(center + ray, ray, axis.cross(Z)*0.034, 0.006, GOLD, 0.13, 20)
		leaf.bead(center, 0.024, 0.024, GOLD)
		leaf.bead(Vector3(-side*0.999, 1.03, 0.096), 0.069, 0.066, GOLD, 0.15, false, 18)
		doors.append(film.place(leaf.bake(), paint, jamb))
	room.block(Y * 2.95, Vector3(2.31, 1, 0.28), BARK)
	room.block(Y * 2.51 + Z * 0.18, Vector3(2.5, 0.14, 0.16), oak)
	room.wire([HOOK - Z * 0.39, HOOK - Y * 0.06, HOOK + Z * 0.06 + Y * 0.06], 0.031, GOLD, 0.11, 14)
	room.bead(HOOK + Z * 0.06 + Y * 0.06, 0.052, 0.056, GOLD, 0.14, false, 16)
	film.place(room.bake(), paint, Vector3.ZERO)


func _fold(a: float, v: float) -> Vector3:
	var shoulder := smoothstep(0, 0.14, v)
	var flare := smoothstep(0.29, 1, v)
	var width := 0.091 + 0.193 * shoulder - 0.065 * smoothstep(0.14, 0.35, v) + 0.16 * flare
	var ripple := sin(a * 10 + v * 3.1) + 0.46 * sin(a * 19 - v * 4)
	return Vector3(width * sin(a), -0.094 - 1.44 * v + flare * 0.024 * sin(6*a),
		cos(a) * (0.096 + 0.063*shoulder + 0.063*flare + (0.009 + 0.021*flare) * ripple))


func _coat() -> void:
	var coat := Brush.new()
	var velvet := Color("343047")
	var piping: Array[PackedVector3Array] = []
	# Cut two separate front edges; pipe the hem and the rolled lapels.
	for j in 37:
		var v := j / 36.0
		var row := PackedVector3Array()
		for i in 97:
			var a := lerpf(0.07, TAU - 0.07, i / 96.0)
			var p := _fold(a, v)
			row.append(p)
			var n := (_fold(a, v - 0.004) - _fold(a, v + 0.004)).cross(_fold(a - 0.002, v) - _fold(a + 0.002, v))
			coat.vertices.append(p)
			coat.normals.append(n.normalized())
			coat.pigments.append(velvet.lerp(Color("383f58"), 0.5 + 0.5 * cos(a * 10 + v * 3.1)))
			coat.finish.append(Vector2.ZERO)
			if j and i:
				var k := coat.vertices.size() - 1
				coat._quad(k - 98, k - 97, k, k - 1)
		if j in [0, 35, 36]:
			piping.append(row)
	for row in piping:
		coat.wire(row, 0.005, GOLD, 0.12)
	coat.hoop(-Y * 0.077, X * 0.043, Y * 0.062, 0.012, BARK)
	for side: float in [-1.0, 1.0]:
		var s := X * side
		coat.tube([s*0.13 - Y*0.23, s*0.272 - Y*0.35, s*0.316 - Y*0.58,
			s*0.36 - Y*0.91 + Z*0.036, s*0.38 - Y*1.11 + Z*0.075],
			[0.104, 0.119, 0.106, 0.079, 0.099], velvet, 26, 0.0, -2)
		for h in [1.063, 1.093]:
			coat.hoop(s*0.38 - Y*h + Z*0.075, X*0.097, Z*0.097, 0.006, GOLD, 0.08, 24)
		var trim := PackedVector3Array()
		for j in 41:
			var v := j / 40.0
			trim.append(_fold(side * 0.07, v))
		coat.wire(trim, 0.006, GOLD, 0.11)
		coat.blade(s*0.081 - Y*0.118 + Z*0.15, -s*0.061 - Y*0.49 + Z*0.077, X*0.069, Color("514765"), 0.03, 0)
		for i in 6:
			var p := _fold(side * (0.52 + 0.28 * (i % 2)), 0.19 + i * 0.14 + side*0.041) + Z*0.024
			for wing: float in [-1.0, 1.0]:
				coat.blade(p, Vector3(0.061*wing, 0.032, 0.029), Y*0.02, GOLD, 0.21)
				coat.blade(p, Vector3(0.041*wing, -0.028, 0.018), Y*0.016, GOLD, 0.14)
				coat.bead(p + Vector3(0.039*wing, 0.021, 0.028), 0.006, 0.006, BARK)
				coat.wire([p, p + Vector3(0, 0.027, 0.01), p + Vector3(0.014*wing, 0.043, 0.016)], 0.0018, GOLD)
			coat.bead(p, 0.006, 0.032, WICK, 0.26)
	wool = paint.duplicate()
	wool.set_shader_parameter("cloth", true)
	wool.set_shader_parameter("grain", preload("res://cast/bristle.png"))
	film.place(coat.bake(), wool, HOOK)


func _threshold(dt: float, t: float, beat: int, age: float) -> void:
	var move := smoothstep(0, 3.56, age)
	var gust := smoothstep(0.18, 1.65, age) - smoothstep(1.71, 3.42, age)
	wool.set_shader_parameter("clock", t)
	wool.set_shader_parameter("breath", 0.09 * gust + 0.017 * sin(t * 1.82))
	spill.light_energy = 0.58 + 0.24 * gust + 0.074 * sin(2.1*t)
	for i in 2:
		var open := smoothstep(0.17 + i * 0.16, 2.55 - i * 0.26, age) if beat else 0.0
		doors[i].rotation.y = (1.0 if i else -1.0) * (0.31 + open * 1.01 + sin(t * 1.67 + i) * 0.023)
	keeper.perform(dt, "offer", 0.26 * gust if beat else 0.0)
	film.cast.gesture(cinder, "listen", 0.19 + 0.57 * gust)
	for i in 2:
		var lift := smoothstep(0.44 + 0.71 * i, 3.54 + 0.18 * i, age)
		var start := HOOK + Vector3(0.13 - i * 0.32, -0.71 - i * 0.25, 0.29)
		var p := start.lerp(Vector3(-0.55, 1.93 + i*0.31, 0.97), lift)
		if beat:
			p = Vector3(-0.55, 1.93 + i*0.31, 0.97).lerp(Vector3(0.47 - i*0.89, 2.17, -4.0 - i), lift)
		_fly(i, p, t, 0.64)
	for i in motes.instance_count:
		var f := fposmod(i * 0.7127 + t * 0.139, 1.0)
		var p := Vector3(1.25 - 3.82*f, 1.35 + 1.1*sin(i*2.71) + 0.19*cos(t*1.95 + i), 0.95 + 1.19*sin(i*0.71))
		_spark(i, p, (0.0024 + 0.0017*sin(i*4.1+t)) * sin(f*PI))
	if beat == 0:
		if age > 0.61:
			_cue(0, "coat")
		film.look(Vector3(-1.11 + 0.14*move, 1.44, 1.78 + 0.78*move),
			Vector3(-1.63 + 0.43*move, 1.23 + 0.24*move, 0.56), 34, 0, 0.3)
	else:
		if age > 0.29:
			_cue(1, "door")
		film.look(Vector3(-0.86 + 0.64*move, 1.27 - 0.22*move, 4.66 - 0.52*move),
			Vector3(-0.58 + 0.23*move, 1.18, 0), 36.0, 4.6, 0.076)
