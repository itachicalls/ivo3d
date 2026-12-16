extends Node3D
## From the sleeping valley down to a single flaw in the glass.
## All motion, including the wind in the meadow, follows the Set's clock.

const Brush := preload("res://scenery/brush.gd")
const Liquid := preload("res://atelier/liquid.gd")
const GRAIN := preload("res://atelier/heartwood.png")
const RELIEF := preload("res://scenery/relief.png")
const LEAVES := preload("res://scenery/herbarium.png")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BARK := Color("685064")
const GOLD := Color("e4ad60")

var film
var take: String
var rng := RandomNumberGenerator.new()
var finishes: Dictionary = {}
var clocked: Array[ShaderMaterial] = []
var hero
var maren: Node3D
var moth: Node3D
var practical: OmniLight3D
var pods: Array[Node3D] = []
var captives: Array[Node3D] = []
var shards: Array[MeshInstance3D] = []
var splinter_origins := PackedVector3Array()
var sounded := false
var sap: Liquid
var pool: MeshInstance3D
var touch := Vector3.ZERO
var struck := false


func build(s, key: String) -> void:
	film = s
	take = key
	rng.seed = 54763
	var env: Environment = film.environment
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.tonemap_exposure = 0.87
	env.glow_intensity = 0.67
	env.glow_strength = 0.94
	env.glow_hdr_threshold = 1.12
	film.sky("211931", "c07979", "644575" if key == "field" else "47346a", 0.032)
	env.fog_sky_affect = 0.0
	env.sky.sky_material = _paint("sky", DUSK, {"clouds": RELIEF, "valley": key=="field"})
	film.fill("a2adea", 0.33)
	film.key("ffcca1", 1.9, Vector3(2, 3, -6))
	_paint("wood", CARVING, {"grain": GRAIN})
	_paint("leaves", FOLIAGE, {"leaves": LEAVES}, true)
	_paint("dust", POLLEN, {}, true)
	if key == "lantern":
		_glasshouse()
	else:
		_orchard()
		match key:
			"field":
				moth = film.actor("moth_small", Vector3.ZERO, 0.19)
				practical = film.light(Vector3.ZERO, "ffc879", 0.7, 1.8)
			"keepers":
				_bough(Vector3(-0.89, 2.86, 0.25), 1.0)
				_fruit(Vector3(-0.89, 2.86, 0.25), 1.27, true)
				_fruit(Vector3(1.27, 3.32, -1.31), 1.11, false)
				hero = film.keeper(Vector3(0.49, 0.15, -0.78), PI - 1.2)
				film.light(Vector3(1.34, 2.4, -1.2), "69ffec", 1.35, 3.0)
			"crack":
				env.fog_light_color = Color("453264")
				env.fog_density = 0.082
				film.key("aed7ff", 1.65, Vector3(-4, 4, 1))
				_bough(Vector3(0, 2.78, 0), 0.84)
				_fruit(Vector3(0, 2.78, 0), 1.32, false)
				_break_glass()
	_pollen()


func sample(dt: float, t: float, _beat: int, _age: float) -> void:
	for mat in clocked:
		mat.set_shader_parameter("clock", t)
	var u := smoothstep(-0.4, 3.65, t)
	var drift := sin(t * 0.81)
	var eye: Vector3
	match take:
		"field":
			# A moth lifts out of the seed heads as the wind rolls down the aisle.
			var flight := smoothstep(-0.14, 3.64, t)
			moth.position = Vector3(-1.08 + 2.43 * flight + 0.46 * sin(t * 1.8),
				0.62 + 1.79 * flight + 0.17 * sin(t * 4.26), 3.52 - 12.7 * flight + drift)
			moth.rotation = Vector3(0.38, 2.74 + 0.57 * drift, 0.31 * cos(t * 2.4))
			practical.position = moth.position + Y * 0.12
			eye = Vector3(-0.42 + 0.74 * u, 0.93 + 1.16 * u, 6.12 - 1.53 * u)
			film.look(eye, Vector3(0.32, 1.26, -13), 39, 2.7 + u * 7.6, 0.055 - 0.039 * u)
			_cue(t, 0.48, "flutter")
		"keepers":
			var lift := smoothstep(0.24, 2.58, t)
			hero.perform(dt, "offer", 0.19 + lift * 0.81 - 0.1 * smoothstep(2.63, 3.63, t))
			_swing(t, 0.14 * sin(lift * PI))
			eye = Vector3(-0.64 + u * 1.03, 1.42 + u * 0.4, 3.63 - u * 0.48)
			film.look(eye, Vector3(-0.11, 1.73, -0.18), 36, 3.76 - 0.51 * u, 0.086)
			_cue(t, 1.54, "glint")
		"lantern":
			var lift := smoothstep(-0.17, 2.12, t)
			var settle := smoothstep(2.36, 3.56, t)
			hero.perform(dt, "offer", 0.43 + lift * 0.57 - settle * 0.063)
			film.cast.gesture(maren, "offer", 0.14 + smoothstep(0.76, 2.68, t) * 0.68 - 0.19 * settle)
			var flame := to_local(hero.lamp_position())
			practical.position = flame + Vector3(0, 0.06, 0.16)
			practical.light_energy = 0.19 + 0.27 * sin(PI * lift) + 0.026 * sin(t * 11)
			eye = Vector3(-0.31 + 0.53 * u, 1.12 + 0.22 * u, 2.39 - 0.42 * u)
			film.look(eye, Vector3(0, 1.18 + 0.13 * lift, 0.13), 37, eye.distance_to(flame.lerp(Y * 1.45, 0.47)), 0.104)
			_cue(t, 1.83, "seed")
		"crack":
			var impact := maxf(t - 1.37, 0.0)
			var shock := sin(impact * 13.0) * exp(-impact * 2.7)
			_swing(t, 0.047 * shock)
			_splinters(t)
			# The lens follows a single bead out of the fracture. Pull focus
			# through the suspended chips to the reflection in the catchment.
			var u_drop := (t-1.42)/2.42
			var start := pods[0].transform*_skin(0.994,0,0.006)
			sap.sample(start,touch,u_drop,0.064,0.46)
			pool.set_instance_shader_parameter("basin",clampf((u_drop-0.66)/0.34,0,1))
			var follow := smoothstep(1.58,3.12,t)
			var bead: Vector3 = sap.drop.position if sap.drop.visible else touch
			var center := Vector3(0.04,1.87,0.07).lerp(bead,smoothstep(1.43,2.38,t))
			center = center.lerp(touch,smoothstep(0.6,0.66,u_drop))
			center.y += 0.07*smoothstep(0.66,0.85,u_drop)
			eye = Vector3(0.39 - 0.59 * u, 1.85 + 0.17 * u, 2.83 - 0.46 * u)
			eye = eye.lerp(touch+Vector3(-0.35,0.56,1.16),follow)
			# The translucent drop does not write depth. Stop down as it
			# comes clear of the fruit so its edge stays sharp in free fall.
			film.look(eye,center,39-4*follow,eye.distance_to(center),0.095-0.081*follow)
			_cue(t, 1.37, "glass_fall")
			if u_drop>=0.66 and not struck:
				struck = true
				film.cue("glint")


func _cue(t: float, at: float, sound: String) -> void:
	if not sounded and t >= at:
		sounded = true
		film.cue(sound)


func _paint(label: String, code: String, params: Dictionary, animate := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code
	for k in params:
		mat.set_shader_parameter(k, params[k])
	if animate:
		clocked.append(mat)
	finishes[label] = mat
	return mat


func _show(parent: Node3D, mesh: Mesh, finish: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = finishes[finish]
	if finish not in ["wood", "leaves"]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece


func _pollen() -> void:
	var mist := Brush.new()
	for i in 350:
		var p := Vector3(rng.randf_range(-5, 5), rng.randf_range(0.15, 4.9), rng.randf_range(-6, 1.58))
		mist.halo(p, rng.randf_range(0.008, 0.041), Color("ffc176"), rng.randf() * TAU)
	_show(self, mist.bake(), "dust").extra_cull_margin = 1.0


func _ground(x: float, z: float) -> float:
	return 0.29 * cos(0.56 * x - 0.38 * z) + 0.15 * sin(0.76 * z + x) + 0.004 * x * x


func _orchard() -> void:
	# Instance one fully branched tree down both banks. Keep the stagger and
	# canopy rotations independent so the tunnel opens up toward the sunset.
	var wood := Brush.new()
	var crown := Brush.new()
	var sparks := Brush.new()
	wood.tube([-Y * 0.31, Y * 0.42, Vector3(-0.2, 1.28, 0.1), Vector3(0.13, 2.15, 0), Y * 3.29],
		[0.74, 0.43, 0.32, 0.25, 0.083], BARK, 14, 0, -2)
	for j in 11:
		var axis := X.rotated(Y, j * 2.4)
		var spread := axis.cross(Y)
		wood.tube([axis*0.56, Y*0.51+axis*0.39, Vector3(-0.2,1.28,0.1)+axis*0.307,
			Vector3(0.13,2.15,0)+axis*0.21, Y*2.9+axis*0.08],
			[0.17,0.088,0.047,0.079,0.008], BARK.darkened(0.28), 7, 0, -2)
		var elbow := axis * rng.randf_range(0.54, 1.04) + Y * (2.12 + j * 0.109)
		var tip := elbow + axis * rng.randf_range(0.62, 1.42) + Y * rng.randf_range(0.88, 1.72)
		wood.tube([Vector3(0, 1.68 + j * 0.1, 0), elbow, tip - Y * 0.63, tip],
			[0.216, 0.141, 0.077, 0.014], BARK, 9, 0, -2)
		wood.tube([Y * 0.68, axis * 0.57 + Y * 0.18, axis * 1.46 - Y * 0.27],
			[0.26, 0.19, 0.01], BARK, 8, 0, -2)
		for k in 6:
			var twig := tip + spread * rng.randf_range(-0.97, 0.97) + Y * rng.randf_range(-0.35, 1.08)
			wood.tube([elbow, twig.lerp(elbow, 0.48) + spread * 0.23, twig], [0.064, 0.041, 0.006], BARK)
			_spray(crown, twig, 0.94, 14)
		if j % 3 != 2:
			var knot := tip - Y * 0.63
			var p := knot - Y * rng.randf_range(0.48, 1.02)
			var tint := Color("ffac49") if j % 3 else Color("60e4e1")
			wood.wire([knot, p], 0.014, BARK)
			var path := PackedVector3Array()
			var radii := PackedFloat32Array()
			for k in 13:
				var f := 0.5 - 0.5*cos(k*PI/12)
				path.append(p+Y*(0.25-0.45*f))
				radii.append(0.002+0.44*_radius(f))
			wood.tube(path,radii,tint,14,1.87 if take=="field" else 0.89)
			wood.hoop(p+Y*0.239,X*0.043,Z*0.043,0.014,GOLD,0.074)
			sparks.halo(p, 0.71, tint, -1.0)
	var trunk := wood.bake()
	var sprays := crown.bake()
	var lights := sparks.bake()
	for side: float in [-1.0, 1.0]:
		for row in 2:
			for i in (10 if take == "field" else 5):
				var z := -3.8 - i * 5.36 - row * 1.8 + rng.randf_range(-0.86, 0.86)
				var x := side * (4.81 + row * 5.68 + rng.randf_range(-0.41, 0.41))
				if take != "field":
					x -= side * 1.74
				var tree := Node3D.new()
				add_child(tree)
				tree.position = Vector3(x, _ground(x, z), z)
				tree.rotation.y = rng.randf() * TAU
				tree.scale = Vector3.ONE * rng.randf_range(0.91, 1.22)
				_show(tree, trunk, "wood")
				_show(tree, sprays, "leaves")
				_show(tree, lights, "dust")
				if i < 3 and not row:
					film.light(tree.position + Vector3(-side, 1.94, 0.4), "ffb570", 1.45, 3.8)
	_meadow()


func _spray(batch: Brush, p: Vector3, length: float, count: int) -> void:
	for k in count:
		var axis := X.rotated(Y, rng.randf() * TAU)
		var stem := (axis + Y * rng.randf_range(-0.88, 0.85)) * length * rng.randf_range(0.55, 1.14)
		var width := axis.cross(Y).rotated(axis, rng.randf_range(-1.16, 1.16))
		var dye := Color("78bec1").lerp(Color("e6ba95"), rng.randf())
		batch.frond(p, stem, width * length * 0.43, dye, 1, length * 0.21, length * 0.106)


func _meadow() -> void:
	var land := Brush.new()
	for j in 41:
		for k in 36:
			var x := (k - 18) * 1.5
			var z := 7.5 - j * 1.5
			var a := Vector3(x, _ground(x, z), z)
			var b := Vector3(x, _ground(x, z-1.5), z-1.5)
			var c := Vector3(x+1.5, _ground(x+1.5, z-1.5), z-1.5)
			var d := Vector3(x+1.5, _ground(x+1.5, z), z)
			land.panel(a, b, c, d, Color("635775"))
	_show(self, land.bake(), "wood")
	# Each patch has several ribbons, curved at the knee and narrow at the ear.
	var sheaf := Brush.new()
	for j in 24:
		var root := Vector3(rng.randf()-0.5, -0.11, rng.randf()-0.5)
		var h := rng.randf_range(0.4, 0.84)
		var tint := Color("71949e").lerp(Color("f7d9a5"), rng.randf() * 0.76)
		var axis := X.rotated(Y, rng.randf() * TAU)
		var neck := root + Y * (0.72 * h) + axis * 0.105
		sheaf.blade(root, neck - root, axis.cross(Y) * 0.026, tint, 0, h)
		sheaf.blade(neck, Y * (0.32*h) + axis * 0.09, X * 0.013, tint.lightened(0.3), 1, h)
	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.mesh = sheaf.bake()
	grass.instance_count = (3350 if film.fine else 1650) if take == "field" else 930
	for i in grass.instance_count:
		var z := 6.5 - 37.0 * pow(rng.randf(), 1.84)
		var x := rng.randf_range(-1, 1) * clampf(5.8 - z * 0.68, 2.1, 16.0)
		if take=="crack":
			# Leave a physical clearing for the bowl and the dipping lens.
			# Preserve the seed sequence so the surrounding orchard matches.
			var offset := Vector2(x+0.13,z-0.64)
			if offset.length()<2.17:
				offset = offset.normalized()*(2.17+offset.length()*0.54)
				x = offset.x-0.13
				z = offset.y+0.64
		var size := rng.randf_range(0.78, 1.29) + maxf(-z, 0.0)*0.024
		var mat := Basis(Y, rng.randf()*TAU).scaled(Vector3(size, _stalk_height(x, z), size))
		grass.set_instance_transform(i, Transform3D(mat, Vector3(x, _ground(x, z), z)))
	var bank := MultiMeshInstance3D.new()
	bank.multimesh = grass
	bank.material_override = _paint("grass", REEDS, {}, true)
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)


func _stalk_height(x: float, z: float) -> float:
	return rng.randf_range(0.84, 1.19) * (0.71 + 0.34 * smoothstep(0.0, 3.0, absf(x - sin(z * 0.63))))


func _bough(anchor: Vector3, size: float) -> void:
	var limb := Brush.new()
	var leaves := Brush.new()
	var arm := Node3D.new()
	add_child(arm)
	arm.position = anchor
	arm.scale = Vector3.ONE * size
	var spine := [Vector3(-1.66,-3.6,0.02),Vector3(-1.43,-2.15,-0.37),
		Vector3(-1.21,-1.34,-0.24),Vector3(-1.38,-0.75,-0.16),Vector3(-0.98,-0.25,-0.04),
		Vector3(-0.37,0.02,0.04),Vector3(0.56,0.08,-0.07),Vector3(1.28,0.32,-0.17),
		Vector3(2.17,0.22,-0.34)]
	# Interpolate the cambium and its raised ridges along the same curved spine.
	for k in 19:
		var path := PackedVector3Array()
		var sizes := PackedFloat32Array()
		for i in 65:
			var j := mini(i/8,7)
			var f := i/8.0
			var v: Vector3 = spine[j].cubic_interpolate(spine[j+1],spine[maxi(j-1,0)],spine[mini(j+2,8)],f-j)
			var radius := 0.092 + 0.016 * (8-f) + 0.19 * (1.0 - smoothstep(0, 4, f))
			var tangent: Vector3 = spine[mini(j+1,8)] - spine[maxi(j-1,0)]
			tangent = tangent.lerp(spine[mini(j+2,8)] - spine[j],f-j)
			var offset := Z.rotated(tangent.normalized(), k * 2.4 + f * 0.63 + sin(f*4+k)*0.11)
			path.append(v + offset * radius * (0.0 if k == 0 else 0.96))
			sizes.append(radius * (1.0 if k == 0 else rng.randf_range(0.095,0.21)))
		limb.tube(path, sizes, BARK.darkened(rng.randf()*0.51), 12)
	for j in 9:
		var knot: Vector3 = spine[4 + j % 5]
		var twig := knot + Vector3(rng.randf_range(-0.54, 0.62), rng.randf_range(-0.22,0.35), -0.39)
		limb.tube([knot, twig + Y*0.16, twig], [0.06,0.034,0.01], BARK)
		_spray(leaves, twig, 0.41, 7)
	_show(arm, limb.bake(), "wood")
	_show(arm, leaves.bake(), "leaves")


# Parameter v measures distance down the fruit from its neck to the blossom scar.
func _radius(v: float) -> float:
	return sqrt(maxf(v*(1.0-v), 0.0)) * (0.32 + 0.39 * smoothstep(0.03, 0.62, v))


func _skin(v: float, angle: float, extra := 0.0) -> Vector3:
	return -Y * (0.196 + v) + Z.rotated(Y, angle) * (_radius(v) + extra)


func _fruit(at: Vector3, size: float, amber: bool) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = at
	pivot.scale = Vector3.ONE * size
	pods.append(pivot)
	var glass := Brush.new()
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for j in 81:
		var v := 0.5 - cos(PI*j/80) * 0.5
		path.append(-Y * (0.196 + v))
		radii.append(maxf(0.001, _radius(v)))
	glass.tube(path, radii, Color.WHITE, 80)
	var color := Color("ff9c41") if amber else Color("3fdad9")
	var label := "shell%d" % pods.size()
	_paint(label, CRYSTAL, {"tint": color, "grain": RELIEF, "flawed": take == "crack"}, true)
	var shell := glass.bake()
	_show(pivot, shell, label)
	# The rear wall writes real depth behind the moth. Otherwise the lens
	# focuses clear glass at the distance of the trees behind it.
	var lining := "lining%d" % pods.size()
	_paint(lining, AMALGAM, {"tint": color, "grain": RELIEF, "flawed": take=="crack"}, true)
	_show(pivot, shell, lining)
	# Gold sepals, a curling pedicel and minute trapped bubbles.
	var stem := Brush.new()
	stem.tube([Y*0.05, Vector3(-0.037,-0.113,-0.015), -Y*0.215], [0.025,0.014,0.036], BARK, 14)
	for j in 3:
		var r := 0.033 + j*0.012
		stem.hoop(-Y * (0.174+j*0.016), X*r, Z*r, 0.007, GOLD, 0.16, 32)
	for j in 10:
		var angle := TAU*j/10
		var petal := PackedVector3Array()
		var width := PackedFloat32Array()
		for i in 13:
			var f := i / 12.0
			petal.append(_skin(0.013 + f*(0.074 + 0.038*(j%2)), angle + 0.23 * sin(f*PI), 0.003))
			width.append(0.012 * (1.0 - f) + 0.001)
		stem.tube(petal, width, GOLD, 8, 0.055)
	for j in 135:
		var p := _skin(rng.randf_range(0.08,0.95), rng.randf()*TAU, -rng.randf_range(0.012,0.095))
		var r := rng.randf_range(0.0009,0.0044)
		stem.bead(p, r, r, Color("ffdf9a"), rng.randf_range(0.34,3.2), true, 5)
	_show(pivot, stem.bake(), "wood")
	var captive: Node3D = film.actor("moth_small", Vector3.ZERO, 0.147 if take == "crack" else 0.204)
	captive.reparent(pivot, false)
	captives.append(captive)
	var candle: OmniLight3D = film.light(Vector3.ZERO, "ffae4b" if amber or take == "crack" else "5bfdff", 0.7, 2.6)
	candle.reparent(pivot, false)
	candle.position = Vector3(-0.04,-0.83,-0.19)
	if pods.size() == 1:
		practical = candle


func _swing(t: float, kick: float) -> void:
	for j in pods.size():
		var pivot := pods[j]
		pivot.rotation.z = 0.044 * sin(t*1.76 + j*2.1) + kick
		pivot.rotation.x = 0.028 * cos(t*1.21 + j)
		var captive := captives[j]
		var angle := t*2.04 + j*PI
		var dart := sin(PI*smoothstep(0.38,2.21,t))
		var x := 0.143 + 0.032*cos(angle) if take=="crack" else 0.106*cos(angle)
		captive.position = Vector3(x,-0.91+0.072*sin(t*3.6+j)+0.21*dart,0.079 + 0.053*sin(angle))
		captive.rotation = Vector3(0.13,0.84*sin(angle),0.26*cos(angle))
	practical.light_energy = 0.62 + 0.18 * sin(t*3.6) + 1.1 * sin(PI*smoothstep(0.64,2.75,t))


func _break_glass() -> void:
	touch = Vector3(0.012,_ground(0,0.18)+0.087,0.18)
	sap = Liquid.new()
	add_child(sap)
	sap.prepare(Liquid.SAP)
	pool = Liquid.glass(self,Color(0.64,0.29,0.114,0.91))
	pool.position = touch-Y*0.054
	pool.scale = Vector3(0.58,0.048,0.47)
	pool.sorting_offset = -0.32
	var rim := Brush.new()
	for i in 22:
		_sepal(rim,i)
	rim.hoop(touch-Y*0.037,X*0.51,Z*0.42,0.025,Color("592c37"),0.0,96,10)
	rim.hoop(touch-Y*0.016,X*0.506,Z*0.424,0.008,GOLD,0.19,96,8)
	rim.hoop(touch-Y*0.031,X*0.535,Z*0.448,0.004,GOLD,0.21,96)
	_show(self,rim.bake(),"wood")
	film.light(touch+Vector3(0.24,0.36,-0.1),"ff9948",0.43,1.11)
	var fissure := Brush.new()
	var angle := -0.28
	for j in 48:
		var v := 0.032 + 0.02 * j
		var turn := lerpf(angle, -0.24+0.38*v, 0.12) + rng.randf_range(-0.109,0.092)
		_seam(fissure, v, angle, v+0.02, turn, rng.randf_range(0.002,0.0054))
		if j >= 28:
			splinter_origins.append(_skin(v,angle))
		if j % 7 == 2:
			var a := angle
			var side := 1.0 if j % 2 else -1.0
			for k in 6:
				var b := a + side * rng.randf_range(0.01,0.131)
				_seam(fissure, v+k*0.014, a, v+(k+1)*0.014, b, 0.002 * (1.0 - k/6.0))
				a = b
		angle = turn
	_paint("fracture", FRACTURE, {}, true)
	_show(pods[0], fissure.bake(), "fracture")
	for j in splinter_origins.size():
		var chip := Brush.new()
		var w := rng.randf_range(0.007, 0.021)
		chip.tube([-Y*w, Vector3.ZERO, Y*2.5*w], [0.0001,w,0.0001], Color("ffcc70"), 4, 3.4)
		shards.append(_show(pods[0], chip.bake(), "wood"))


func _sepal(rim: Brush, index: int) -> void:
	# The catchment is a carved flower. Curve each leaf both ways, with
	# one engraved gold rib leading back to the continuous lip.
	var ray := X.rotated(Y,index*TAU/22)
	var across := ray.cross(Y)
	var root := touch+ray*Vector3(0.509,0,0.421)-Y*0.037
	var reach := ray*(0.238+0.046*cos(8.61*index))+Y*(0.062-0.047*ray.z+0.026*sin(index*1.7))
	var vein := PackedVector3Array()
	var bronze := Color("6e3541") if index%2 else Color("9f5131")
	for i in 13:
		var t := i/12.0
		var curl := sin(PI*t)
		var axis := root+reach*t+Y*(0.064*curl*t)+across*0.022*curl
		var span := 0.005+0.109*pow(maxf(0.0,sin(PI*(0.18+t*0.82))),0.65)
		var normal := across.cross(reach+Y*(0.064*(curl+t*PI*cos(PI*t)))).normalized()
		vein.append(axis+normal*0.003)
		for j in 7:
			var s := (j-3)/3.0
			var n := rim.vertices.size()
			rim.vertices.append(axis+span*s*(across+normal*s*0.26))
			rim.normals.append((normal-across*s*0.52).normalized())
			rim.pigments.append(bronze.lerp(GOLD,0.37*pow(absf(s),5)+t*0.23))
			rim.finish.append(Vector2(0.08+0.12*t,0))
			if i and j:
				rim.indices.append_array(PackedInt32Array([n-8,n-1,n,n-8,n,n-7]))
	rim.wire(vein,0.0024,GOLD,0.36)
	rim.bead(vein[-1],0.008,0.009,GOLD,0.49,false,10)


func _seam(batch: Brush, v: float, a: float, end: float, b: float, width: float) -> void:
	var p := _skin(v,a,0.003)
	var q := _skin(end,b,0.003)
	batch.wire([p,q], width*1.58, Color("2b112c"))
	batch.wire([p+Z*width*1.49,q+Z*width*1.49], width*0.64, Color("ffb744"), 1.0)


func _splinters(t: float) -> void:
	for i in shards.size():
		var age := t - 1.64 - i * 0.039
		var chip := shards[i]
		chip.visible = age >= 0 and age < 0.92
		if not chip.visible:
			continue
		chip.position = splinter_origins[i] + Vector3(sin(i*53.7)*0.29, 0.13, 0.31)*age - Y*age*age*1.53
		chip.rotation = Vector3(i + 5*age, i*2 + 3*age, i*7 - 9*age)
		chip.scale = Vector3.ONE * (1.0 - smoothstep(0.63, 0.95, age))


func _glasshouse() -> void:
	hero = film.keeper(Vector3(0.59,0,0.1), PI-1.06)
	maren = film.actor("maren", Vector3(-0.59,0,-0.06), 1.94, 1.24)
	film.key("b4c7ff", 2.04, Vector3(-4,4,-5))
	film.fill("aca3d4", 0.35)
	practical = film.light(Vector3.ZERO, "ffc269", 0.52, 1.36)
	film.light(Vector3(-1.65,1.92,0.8), "ffa271", 0.65, 2.86)
	var frame := Brush.new()
	var garden := Brush.new()
	for j in range(-5, 6):
		var p := Vector3(j*1.83, 0, -3.86)
		frame.tube([p,p+Y*0.72,p+Y*0.86,p+Y*2.92,p+Y*3.08,p+Y*4.5],
			[0.18,0.18,0.093,0.092,0.14,0.155], BARK, 16)
		frame.wire([p+X*0.915,p+X*0.915+Y*3.94], 0.023, BARK)
		for k in 3:
			var path := PackedVector3Array()
			for i in 33:
				var a := i*PI/32
				path.append(p + Vector3(0.915-(0.91-0.054*k)*cos(a),2.19+(1.38-0.09*k)*sin(a),0))
			frame.wire(path, 0.033 if k==0 else 0.012, GOLD if k==1 else BARK)
		_spray(garden, p + Vector3(0.73,1.01,-0.41), 1.32, 19)
		_spray(garden, p + Vector3(-0.02,2.83,-0.21), 0.98, 12)
		var lamp := p + Vector3(0.42, rng.randf_range(1.24,2.56), 1.07)
		frame.wire([lamp, lamp + Y*2.78],0.009,GOLD)
		frame.bead(lamp,0.108,0.156,Color("ffa947"),4.3,true,16)
		frame.hoop(lamp, Y*0.19, X*0.14, 0.014, GOLD, 0, 26)
		if abs(j)<3:
			film.light(lamp, "ff9d48", 0.77, 2.14)
	for h in [0.72,1.04,2.34,3.88]:
		frame.wire([Vector3(-10,h,-3.86),Vector3(10,h,-3.86)],0.039,BARK)
	_show(self, frame.bake(), "wood")
	_show(self, garden.bake(), "leaves")


const DUSK := """
shader_type sky;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform bool valley;
void sky() {
	vec3 d = EYEDIR;
	float h = max(0., d.y);
	vec2 uv = d.xz / (0.24+h);
	float cloud = texture(clouds, uv*0.27).g*0.66 + texture(clouds, uv*0.76).b*0.34;
	float r = length(d-vec3(0.067,0.063,-0.996));
	vec3 dusk = mix(vec3(0.39,0.092,0.14),vec3(0.014,0.008,0.05),smoothstep(0.,0.28,h+cloud*0.15));
	dusk += vec3(0.23,0.064,0.11)*smoothstep(0.44,0.89,cloud);
	if (valley) {
		dusk += vec3(1.,0.51,0.21)*(exp(-r*9.)*0.82 + exp(-r*32.)*2. + (1.-smoothstep(0.023,0.025,r))*6.);
	} else {
		dusk = dusk*0.18+vec3(0.012,0.009,0.043);
	}
	COLOR = dusk*mix(0.24,1.,smoothstep(-0.18,0.01,d.y));
}
"""

const CARVING := """
shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = (p.xy+p.z*vec2(0.36,0.73))*0.86;
	vec4 bark = texture(grain,uv)*0.7 + texture(grain,uv*3.13)*0.3;
	vec3 n = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(bark.rg-0.5,0.);
	NORMAL = normalize(NORMAL + (n-NORMAL*dot(n,NORMAL))*1.32);
	vec3 pigment = pow(COLOR.rgb,vec3(2.2));
	bool gilt = COLOR.r > 0.71;
	ALBEDO = pigment*(0.24 + 1.12*bark.b);
	ROUGHNESS = gilt ? 0.29 : 0.55+0.36*bark.a;
	METALLIC = gilt ? 0.72 : 0.;
	EMISSION = pigment*UV2.x*(0.64+pow(max(0.,dot(VIEW,NORMAL)),3.));
}
"""

const FOLIAGE := """
shader_type spatial;
render_mode cull_disabled;
uniform float clock;
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_disable;
void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind = sin(p.x*1.2+p.z*0.62-clock*1.8);
	VERTEX += UV2.x*UV2.y*vec3(wind,0.37*cos(p.z+clock*2.3),0.32*wind);
}
void fragment() {
	vec4 leaf = texture(leaves,UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.31;
	ALBEDO = leaf.rgb*pow(COLOR.rgb,vec3(2.2))*(0.42+0.61*UV2.x);
	BACKLIGHT = ALBEDO*0.81;
	ROUGHNESS = 0.62;
}
"""

const REEDS := """
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform float clock;
varying float glint;
void vertex() {
	float h = clamp((VERTEX.y-MODEL_MATRIX[3].y)*1.7,0.,1.1);
	float wave = sin(dot(VERTEX.xz,vec2(1.2,0.83))-clock*2.4);
	float front = exp(-pow(abs(VERTEX.z+16.-clock*6.3)*0.34,2.));
	float sway = 0.17+0.13*wave + 0.23*front + 0.046*sin(VERTEX.x*6.-clock*3.);
	VERTEX.x += h*h*sway;
	VERTEX.y -= h*sway*0.28;
	NORMAL = normalize(NORMAL*0.54+vec3(-sway,0.83,0.12));
	glint = h*(0.44+0.28*wave+front);
}
void fragment() {
	vec3 blade = pow(COLOR.rgb,vec3(2.2));
	ALBEDO = blade*(0.24+glint*0.48);
	BACKLIGHT = blade*(0.26+glint*0.71);
	ROUGHNESS = 0.65;
	EMISSION = vec3(0.99,0.58,0.29)*UV2.x*glint*glint*0.53;
}
"""

const POLLEN := """
shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float clock;
void vertex() {
	float seed = UV2.y;
	if (seed>0.) {
		VERTEX += 0.28*vec3(sin(seed*11.+clock),sin(seed+clock*0.71),cos(clock*0.76+seed));
	}
	vec3 view = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	view.xy += (UV*2.-1.)*UV2.x;
	POSITION = PROJECTION_MATRIX*vec4(view,1.);
}
void fragment() {
	vec2 u = UV*2.-1.;
	float d = dot(u,u);
	float shine = UV2.y<0. ? 0.39*exp(-d*6.) : (0.53+0.43*sin(clock*1.17+UV2.y*4.))*(exp(-d*12.)+4.*exp(-d*125.));
	ALBEDO = pow(COLOR.rgb,vec3(2.2))*shine;
	ALPHA = 1.;
}
"""

const AMALGAM := """
shader_type spatial;
render_mode cull_front,unshaded;
uniform float clock;
uniform bool flawed;
uniform vec3 tint : source_color;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() { p=VERTEX; }
void fragment() {
	float heat = flawed ? smoothstep(0.66,1.68,clock) : 0.;
	float core = length(p.xy+vec2(0.042,0.852));
	float grit = texture(grain,p.xy*1.47).b + texture(grain,p.xy*5.3).g*0.27;
	vec3 flame = mix(tint,vec3(1.,0.32,0.015),heat);
	ALBEDO = (tint*0.048+flame*exp(-core*10.)*(3.7+sin(clock*2.76)))*grit;
}
"""

const CRYSTAL := """
shader_type spatial;
render_mode depth_draw_never;
uniform float clock;
uniform bool flawed;
uniform vec3 tint : source_color;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() { p=VERTEX; }
void fragment() {
	vec2 uv = p.xy+vec2(0.47,0.16)*p.z;
	vec3 grain_a = texture(grain,uv*2.31).rgb;
	vec3 ripple = grain_a*0.76+texture(grain,uv*8.32).rgb*0.24;
	vec3 warp = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(ripple-0.5);
	NORMAL = normalize(NORMAL+warp*0.22);
	float face = max(0.,dot(VIEW,NORMAL));
	float edge = pow(1.-face,2.2);
	float pulse = 1.+0.19*sin(clock*2.69)+0.12*cos(clock*4.21);
	float heat = flawed ? smoothstep(0.66,1.68,clock) : 0.;
	float core = exp(-length(p.xy+vec2(-0.035,0.81))*6.);
	vec3 shine = mix(tint,vec3(1.,0.36,0.046),heat*smoothstep(0.0,0.66,core));
	vec3 reflect_dir = reflect(-VIEW,NORMAL);
	float window = pow(max(0.,dot(reflect_dir,normalize(vec3(-0.78,0.57,0.16)))),27.);
	float strip = smoothstep(0.04,0.06,abs(reflect_dir.x+0.8));
	ALBEDO = tint*(0.08+0.13*ripple.b);
	ROUGHNESS = 0.089+0.09*ripple.r;
	CLEARCOAT = 0.82;
	CLEARCOAT_ROUGHNESS = 0.11;
	float lip = pow(1.-face,7.);
	EMISSION = shine*(0.12+0.63*edge+core*1.2*pulse)*(0.13+ripple.b) + vec3(1.3,1.6,1.9)*(window*(0.18+strip)+lip*0.64);
	ALPHA = min(0.97,0.13+0.29*ripple.b+0.62*edge+0.42*window);
}
"""

const FRACTURE := """
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock;
varying float depth;
void vertex() { depth=-VERTEX.y-0.196; }
void fragment() {
	float limit = 0.12+0.27*smoothstep(0.22,1.13,clock)+0.61*smoothstep(1.33,1.86,clock);
	if (depth>limit) { discard; }
	float hot = exp(-abs(limit-depth)*19.)+exp(-abs(clock-1.65)*4.);
	ALBEDO = pow(COLOR.rgb,vec3(2.2))*(1.+UV2.x*(3.1+sin(clock*3.)+hot*14.));
}
"""
