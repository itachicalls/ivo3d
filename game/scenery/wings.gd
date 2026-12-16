extends "res://scenery/brush.gd"

## Work in positive X and mirror the completed mesh. The two ranks use
## independent seeds. Keep a clear channel, even on the inside of a curl.
const Brush := preload("res://scenery/brush.gd")
const BARK := Color("412639")
const PLUM := Color("62364c")
const IRON := Color("30223b")
const VERDIGRIS := Color("38525a")
const GOLD := Color("cc9153")
const FIRE := Color("ffba61")
const GLASS := Color("81dace")
const BONE := Color("e4c59e")
const SILVER := Color("bbc9b5")
const ROSE := Color("ac5269")
const SLATE := Color("474664")

var room: String
var pools: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _edge: float
var _side: float
var _air: Brush
var _leaves: Brush
var _mirror: Vector3
var _bottom: float


func grow(id: String, climb: float, edge: float, rise: float, side: float, air: Brush, leaves: Brush, extension := 0.0) -> void:
	var length := climb+extension
	room = id
	_edge = edge
	_side = side
	_air = air
	_leaves = leaves
	_mirror = Vector3(side, 1, 1)
	_bottom = minf(0, rise) - 7.0
	_rng.seed = id.hash() + int(side) * 713
	var pitch := 7.4 if id in ["conservatory", "pear", "glade", "nursery", "canopy"] else 6.4
	# Give the larger wings room to breathe. Widen the span of the
	# arches with the spacing, rather than clipping out distant towers.
	if extension>0:
		pitch = {"descent":11.8,"loft":9.1,"salt":8.65,"ribs":8.2,"ink":7.6}.get(id,pitch)
	var count := ceili((length + 21.0) / pitch) + 1
	for i in count:
		var z := 9.0 - i * pitch + side * 1.73
		var progress := clampf(-z / climb, 0.0, 1.0)
		# Open a view beyond the wings in alternating bays. The river widens
		# at the last crossing, leaving room for its flanking machinery.
		var bay := 2.8 + 2.6*sin(side*1.8-z*0.105)
		if extension>0:
			bay += 6.25*smoothstep(climb-14,climb+9,-z)
		var p := Vector3(edge + 5.9 + bay, progress * rise, z)
		match id:
			"conservatory":
				_arcade(p - X * 1.3, pitch, 6.8, IRON)
				_lamp(p + Vector3(-2.7, _r(2, 4), -2), _r(0.36, 0.68))
				_tree(p + X * 2.5, 0.84)
			"descent", "glade", "tombs", "pear":
				var hero := (i + int(side)) % 4 == 0
				p.z += _r(-1.5, 1.5)
				p.x += -2.1 if hero else _r(-1.2, 2.8)
				_tree(p, _r(1.17, 1.4) if hero else _r(0.69, 1.05), hero)
				if id == "descent" and i % 2 == 0:
					_arcade(p + X * 3.6, pitch, _r(1, 6), SLATE)
				elif id == "tombs":
					_bell(p + Vector3(-2.61, _r(0.3, 2.7), -2.9))
			"bridge":
				_viaduct(p, pitch, i)
			"weir", "nave", "loft", "choir":
				_aviary(p, pitch, i)
			"ink":
				_meridian(p, pitch, i)
			"ribs":
				_archive(p + Vector3(_r(-0.41, 1.47), _r(-1.7, 1.3), _r(-0.6, 0.8)), pitch)
			"salt":
				_theatre(p, pitch, i)
			"nursery":
				_nursery(p + Vector3(_r(-0.9, 2.8), _r(-2.1, 2.1), 0), i)
			"canopy":
				if -z < length-9.0 and _rng.randf() < 0.81:
					_silk(p + X * (progress * 5.0 + _r(-1.2, 3.4)) + Z*_r(-1.4, 1.4), progress)
		if id in ["bridge", "weir", "nave", "loft", "choir", "ribs", "ink"] and _rng.randf() < 0.43:
			_belfry(p + Vector3(_r(8, 21), _r(-1.2, 8.0), _r(-4, 4)))
	if room == "choir":
		_organ(Vector3(edge * 0.74, rise, -length - 13))
	if room == "pear":
		_chapel(Vector3(0, rise, -length - 19))


func _r(low: float, high: float) -> float:
	return _rng.randf_range(low, high)


func _glint(p: Vector3, diameter: float, color: Color) -> void:
	_air.halo(p * Vector3(_side, 1, 1), diameter, color)


func _candle(p: Vector3, s := 1.0) -> void:
	tube([p, p + Y * 0.35*s, p + Y * 0.38*s], [0.11*s, 0.094*s, 0.018*s], BONE)
	var wick := p + Y * 0.51*s
	tube([p+Y*0.37*s,p+Y*0.434*s,p+Y*0.497*s,p+Y*0.6*s,p+Y*0.736*s],
			[0.009*s,0.062*s,0.069*s,0.038*s,0.001],FIRE,7,3.71,1.0)
	_glint(wick, 1.7*s, FIRE)
	pools.append(wick)


func _lamp(p: Vector3, s: float) -> void:
	wire([p + Y * s, p + Y * 14.0], 0.029, GOLD)
	bead(p, s, s * 1.08, Color("ef9557"), 0.6, true, 14)
	for sign_y: float in [-1.0, 1.0]:
		var q := p + Y * sign_y * s
		hoop(q, X * s * 0.39, Z * s * 0.39, 0.042, GOLD)
		bead(q + Y * sign_y * s * 0.18, s * 0.16, s * 0.31, GOLD)
	_glint(p, 5.8*s, FIRE)
	pools.append(p)


func _arcade(p: Vector3, pitch: float, spring: float, tint: Color) -> void:
	var base := Vector3(p.x, _bottom, p.z)
	var top := p + Y * spring
	var spire := top + Y*_r(4.4, 13.7)
	tube([base, p - Y, p, top - Y * 0.6, top, top+Y*0.4, spire-Y*2.8, spire],
		[0.76, 0.69, 0.48, 0.33, 0.53, 0.62, 0.29, 0.034], tint, 12)
	for n in 4:
		var radial := X.rotated(Y, 0.76 + n*PI*0.5)
		wire([base + radial*0.71, p + radial*0.46, top - Y*0.6 + radial*0.31,
			top + radial*0.49], 0.081, tint.lightened(0.1))
	for n in 3:
		hoop(top - Y * (n * 0.22), X * 0.51, Z * 0.51, 0.087, GOLD if n == 1 else tint)
	var mid := top - Z * pitch * 0.5
	for d: float in [-1.0, 1.0]:
		var start := mid + Z * d * pitch * 0.5
		var path := [start, start + Y * 0.94, start + Y * 1.67 - Z*d*0.22,
			start + Y * 2.25 - Z * d * 0.64, mid + Y*2.94 + Z*d*1.86,
			mid + Y * 3.46 + Z * d * 1.07, mid + Y * 4.2]
		tube(path, [0.41, 0.3, 0.27, 0.23, 0.207, 0.18, 0.11], tint, 8)
		wire([start - Y * 2, mid + Z*d*1.45 + Y*0.6, mid + Y*1.16], 0.055, GOLD, 0.07)
	if room == "conservatory":
		hoop(mid + Y * 2.04, Z * 0.91, Y * 0.91, 0.075, GOLD)
		for j in 5:
			var col := mid + Z * (j - 2) * 1.19
			wire([col - Y * 11, col + Y * (3.94 - absf(j - 2) * 1.03)], 0.058, BARK)
		for j in 3:
			var crossbar := mid - Y * (1.8 + j * 3.5)
			wire([crossbar - Z*pitch*0.5, crossbar + Z*pitch*0.5], 0.084, BARK)


## Open lantern towers in the far mist, not another full copy of the wing.
func _belfry(p: Vector3) -> void:
	var tint := VERDIGRIS if room in ["weir", "nave", "loft", "choir"] else SLATE
	var r := _r(1.6, 3.5)
	var sill := p + Y*_r(0.7, 4.3)
	var crown := sill + Y*r*1.55
	tube([Vector3(p.x, _bottom, p.z), sill-Y*0.7, sill, sill+Y*0.23],
		[r*1.18, r*0.86, r*1.11, r*1.08], tint, 10)
	tube([crown, crown+Y*0.28, crown+Y*r*0.7, crown+Y*_r(3.6, 9.1)],
		[r*1.17, r*1.18, r*0.65, 0.03], tint.lerp(IRON, 0.45), 10)
	for j in 8:
		var spoke := X.rotated(Y, j*TAU/8)*r*0.89
		wire([sill+spoke, crown+spoke], 0.14, tint, 0.0, 5)
	if _rng.randf() > 0.36:
		var wick := sill.lerp(crown, 0.51)
		bead(wick, r*0.24, r*0.54, FIRE, 0.84)
		_glint(wick, 3.4*r, FIRE)


func _tree(p: Vector3, scale_factor: float, hero := false) -> void:
	var silver := room == "pear"
	var wood := Color("ae9199") if silver else Color("674052").lerp(BARK, _r(0, 0.7))
	var height := _r(9.0, 15.0) * scale_factor
	var phase := _r(0, TAU)
	var lean := Vector3(_r(-2.4, 1.6), 0, _r(-3.2, 3.2))
	var trunk := PackedVector3Array()
	var sizes := PackedFloat32Array()
	for j in 11:
		var t := j / 10.0
		var a := phase + 5.2*t
		var q := p + Vector3(cos(a)*0.85, lerpf(-2.7, height, t), sin(a*1.33)*1.14)
		q += lean*t + Vector3(_r(-0.23, 0.23), 0.0, _r(-0.24, 0.24))
		trunk.append(q)
		sizes.append((1.42 * pow(1.0 - t, 1.18) + 0.067) * scale_factor * _r(0.89, 1.09))
	tube(trunk, sizes, wood, 16 if hero else 10, 0, -2)
	# Unequal buttresses climb into the cambium, with one thin gilded scar.
	var buttresses := 6 if hero else 4
	for j in buttresses:
		var path := PackedVector3Array()
		var widths := PackedFloat32Array()
		var a := phase + j * TAU / buttresses + _r(-0.2, 0.2)
		var ray := Vector3(cos(a), 0, sin(a))
		var toe := p + ray * _r(2.3, 5.3)
		toe.x = maxf(toe.x, _edge+0.7)
		path.append(Vector3(toe.x, _bottom, toe.z))
		path.append(toe - Y * _r(2.6, 4.3))
		path.append(p + ray * _r(1.7, 2.8) - Y * _r(0.8, 1.6))
		widths.append_array(PackedFloat32Array([0.16, 0.35, 0.64]))
		var twist := _r(-0.09, 0.35)
		for k in range(2, _rng.randi_range(5, 9)):
			var theta := a + twist*k
			path.append(trunk[k] + Vector3(cos(theta), 0, sin(theta)) * sizes[k]*0.83)
			widths.append(sizes[k] * _r(0.23, 0.41))
		widths[-1] = 0.016
		tube(path, widths, wood.lerp(PLUM, _r(0, 0.38)), 7 if hero else 5, 0, -2)
		if j == 1:
			var vein := PackedVector3Array()
			for k in path.size():
				vein.append(path[k] - X * widths[k])
			wire(vein, 0.024, BONE if silver else GOLD, 0.18, 4)
	var leaf := SILVER if silver else Color("619885").lerp(Color("6f627e"), _rng.randf())
	for j in (8 if hero else 6):
		var start := trunk[2 + j]
		var ray := X.rotated(Y, phase + j*2.4)
		if hero and j == 5:
			ray = Vector3(-1, 0, _r(-0.31, 0.31)).normalized()
		var span := 9.2 if hero and j == 5 else _r(3.1, 6.5)
		var tip := start + ray * span + Y * _r(0.93, 4.2)
		# Reach the rim with leaves, not solid boughs. The player can gain
		# substantial height here, and the camera can swing above the banks.
		tip.x = maxf(tip.x, _edge + 0.6 if start.y > p.y+7 else _edge + 1.95)
		var elbow := start.lerp(tip, 0.37) + Y * _r(-0.76, 1.02)
		var joint := elbow.lerp(tip, 0.49) + ray.cross(Y) * _r(-0.78, 0.72)
		joint.x = maxf(joint.x,_edge+0.96)
		var r := minf(sizes[2+j]*0.82, _r(0.26, 0.61))
		tube([start, start.lerp(elbow, 0.46)+Y*0.34, elbow, joint, tip],
			[r, r*0.8, r*0.63, r*0.41, 0.025], wood, 9 if hero else 6, 0, -2)
		for k in (3 if hero else 2):
			var bud := elbow if k == 0 else joint.lerp(tip, (k-1)*0.42)
			var lateral := ray.rotated(Y, _r(0.58, 1.62) * (-1 if k%2 else 1))
			var end := bud + lateral*_r(1.0, 2.4) + Y*_r(0.33, 2.08)
			end.x = maxf(end.x,_edge+0.23)
			var fork := bud.lerp(end, 0.56) + Y*_r(-0.28, 0.45)
			tube([bud, fork, end], [0.114, 0.063, 0.012], wood, 5, 0, -2)
			if hero or k == 0:
				var shoot := fork + ray*_r(0.54, 1.32) + Y*_r(-0.49, 0.71)
				shoot.x = maxf(shoot.x,_edge+0.12)
				tube([fork, shoot], [0.054, 0.008], wood, 4, 0, -2)
				_spray(shoot, 3, leaf)
			_spray(end, 5 if hero else 4, leaf)
		_spray(tip, 4, leaf)
		if (j % 3 == 0 or (silver and j % 2 == 0)) and joint.x > _edge:
			_fruit(joint, _r(0.91, 2.82), _r(0.24, 0.51))
		if (room == "glade" or (room == "tombs" and j % 3 == 0)) and elbow.x > _edge:
			_trailing(elbow, _r(2.6, 5.8))
	_spray(trunk[2] - X*sizes[2], 8, Color("81895e"))
	_spray(trunk[-1], 7, leaf)


func _spray(p: Vector3, count: int, tint: Color) -> void:
	var phase := _r(0, TAU)
	for i in count:
		var ray := X.rotated(Y, phase + 2.4*i)
		var size := _r(0.88, 1.83)
		var tail := ray * size + Y * _r(-1.23, 0.69)
		var hue := tint.lerp(BARK, _r(0.0, 0.4)).lightened(_r(0, 0.14))
		var width := (ray.cross(Y)+Y*_r(-0.84, 0.84)) * size*0.53
		_leaves.frond(p*_mirror, tail*_mirror, width*_mirror, hue, 1, size*0.16, size*0.082)


func _trailing(p: Vector3, drop: float) -> void:
	var points := PackedVector3Array()
	for j in 10:
		var t := j / 9.0
		var q := p + Vector3(sin(t * 7.0) * 0.17, -t * drop, sin(t * 5.0) * 0.33)
		points.append(q)
		var ray := X.rotated(Y, j * 2.4)
		_leaves.frond(q*_mirror, (ray*0.42-Y*0.54)*_mirror, ray.cross(Y)*0.21*_mirror,
			SILVER.lerp(GOLD, t), 2, 0.09, 0.081)
	wire(points, 0.022, Color("8b8057"), 0.08, 4)


func _fruit(start: Vector3, drop: float, r: float) -> void:
	var c := start - Y * drop
	wire([start, c], 0.026, GOLD, 0.15)
	var color := GLASS if _rng.randf() < 0.71 else Color("f4955a")
	if room == "tombs":
		r *= 1.6
		color = Color("c383b2").lerp(GLASS, _rng.randf())
		tube([c-Y*r, c-Y*r*0.81, c-Y*r*0.28, c+Y*r*0.16, c+Y*r, c+Y*r*1.36],
			[0.012, 0.73*r, r, 0.92*r, 0.43*r, 0.01], color, 13, 0.36, -1.0)
	else:
		bead(c, r, r * 1.16, color, 0.65, true, 12)
	_glint(c, 5.3*r, color)
	blade(c+Y*r, Z*r*1.32+Y*r*0.28, X*r*0.31, GOLD, 0.21)


func _bell(p: Vector3) -> void:
	wire([p, p + Y*13], 0.034, GOLD)
	tube([p, p+Y*0.21, p+Y*0.79, p+Y*1.41, p+Y*1.66],
		[0.89, 0.75, 0.57, 0.52, 0.09], Color("845457"), 14)
	hoop(p, X*0.89, Z*0.89, 0.067, GOLD, 0.22)
	bead(p - Y*0.13, 0.14, 0.27, BONE)
	for i in 7:
		var a := i * TAU / 7
		var spoke := Vector3(cos(a), 0, sin(a))
		wire([p+spoke*0.89, p+Y*0.87+spoke*0.59, p+Y*1.58+spoke*0.27], 0.022, GOLD)


func _chapel(p: Vector3) -> void:
	# A ribbed pear silhouette far behind the mirrors, hollow at its heart.
	for j in 5:
		var spoke := X.rotated(Y, j * 0.29)
		var path := [p-Y*8, p+spoke*4.4-Y*5.3, p+spoke*6.1-Y,
			p+spoke*5.2+Y*3, p+spoke*2.66+Y*7, p+spoke*1.84+Y*11, p+Y*14]
		tube(path, [0.3, 0.61, 0.47, 0.42, 0.26, 0.2, 0.11], Color("a38384"), 8)
		wire(path, 0.069, GOLD, 0.54)
	for j in 4:
		var q := p + Vector3(j * 0.51, 0.5, 0)
		bead(q, 0.09, 2.7 - j * 0.53, FIRE, 1.1)
	_glint(p, 9, FIRE)


func _viaduct(p: Vector3, pitch: float, index: int) -> void:
	# Each segment shares its endpoints with the next, even on a slope.
	var a := p + Vector3(2.4*cos(index*0.51+_side), 2.6*sin(index*0.8+_side), 0)
	var b := p + Vector3(2.4*cos((index+1)*0.51+_side), 2.6*sin((index+1)*0.8+_side), -pitch)
	var cap := a + Y*_r(0.94, 2.47)
	tube([Vector3(a.x, _bottom, a.z), a-Y*1.2, a-Y*0.5, a, cap, cap+Y*0.09],
		[1.05, 0.63, 0.72, 0.89, 0.45, 0.012], SLATE, 12)
	hoop(a, X*0.85, Z*0.85, 0.094, GOLD, 0.14)
	var broken := _rng.randf() < 0.3
	var arch := PackedVector3Array()
	var thread := PackedVector3Array()
	for j in (6 if broken else 17):
		var t := j / 16.0
		var q := a.lerp(b, t) + Y * 3.6 * pow(maxf(0, sin(t*PI)), 0.63)
		arch.append(q)
		thread.append(q - X*0.44 - Y*0.19)
	wire(arch, 0.47, SLATE.lerp(BONE, _r(0.0, 0.14)), 0, 10)
	wire(thread, 0.066, GOLD, 0.12, 4)
	if broken or _rng.randf() < 0.38:
		_trailing(arch[-1], _r(3.2, 7.4))
		_spray(arch[-1], 6, Color("808271"))
	if _rng.randf() < 0.31:
		_lamp(arch[arch.size()/2] - Y*1.86, _r(0.38, 0.62))


func _aviary(p: Vector3, pitch: float, index: int) -> void:
	var height := 9.6 if room == "nave" else 5.8
	_arcade(p, pitch, height, VERDIGRIS)
	var sill := p + X*0.5 - Z*pitch*0.5
	if room == "weir":
		sill.y += (index % 4) * 0.82
	var hue := Color("bb5134").lerp(Color("db9955"), _rng.randf())
	if _rng.randf() < (0.31 if room == "loft" else 0.71):
		_lancet(sill, height*_r(0.8, 1.16), hue)
	var cage := p + Vector3(_r(-3.46, -1.26), _r(-2.4, 5.8), _r(-4.1, 0.6))
	if _rng.randf() < 0.68:
		_cage(cage, _r(0.53, 1.16))
	if room == "loft":
		_cage(p + Vector3(-1.2, _r(4.6, 8.8), -4.7), _r(0.89, 1.52))
		_trailing(p + Y*5, _r(3, 8))
	elif room == "nave":
		for j in _rng.randi_range(3, 7):
			var start := p + Vector3(_r(-1.2, -0.35), _r(7, 16), _r(-1.84, -0.31))
			var end := Vector3(start.x - 0.5, _bottom, start.z)
			var w := Z*_r(0.057, 0.24)
			panel(start-w, start+w, end+w*1.4, end-w*1.4, VERDIGRIS.lerp(GLASS, _r(0.04, 0.43)), 0.1, -4.0)
	elif room == "choir":
		_organ(p - X*0.86 + Y*2.5)
	else:
		for j in 6:
			var root := p + Vector3(_r(-2, 0), -5.8, _r(-3.5, 2))
			var tip := Vector3(_r(-1, 1), _r(2.5, 5.9), _r(-1.5, 1.5))
			_leaves.frond(root*_mirror, tip*_mirror, Z*0.73, GLASS, 0, 0.21, 0.29)


func _lancet(p: Vector3, height: float, hue: Color) -> void:
	for i in range(-2, 3):
		var foot := p + Z * (i * 0.61)
		var tip := foot + Y * (height + 1.55 - absf(i) * 0.83)
		var color := hue.lerp(GLASS, 0.65 if abs(i) == 1 else 0.0)
		var w := Z*0.297
		var shoulder := tip - Y*0.69
		panel(foot-w, foot+w, shoulder+w, shoulder-w, color, 0.41, -5)
		panel(shoulder-w, shoulder+w, tip+Z*0.024, tip-Z*0.024, color, 0.52, -5)
		wire([foot-w, shoulder-w, tip, shoulder+w, foot+w], 0.037, IRON, 0, 4)
	hoop(p+Y*height*0.54, Z*1.72, Y*1.72, 0.062, GOLD, 0.18, 22)
	for j in 6:
		var ray := Z.rotated(X, j * TAU / 6.0)
		var petal := p + Y*height*0.54 + ray*0.88
		hoop(petal, ray*0.77, ray.cross(X)*0.36, 0.041, GOLD, 0.16, 10, 4)


func _cage(p: Vector3, radius: float) -> void:
	var crown := p + Y * radius * 2.9
	wire([crown, crown + Y*19], radius * 0.033, GOLD)
	# Alternating planes read as individual links rather than a gold rod.
	for j in 5:
		var axis := X if j % 2 else Z
		hoop(crown + Y * j * 0.38, axis*0.127, Y*0.245, 0.035, GOLD, 0.11, 8, 4)
	for level: float in [0.0, 0.19, 1.84]:
		hoop(p + Y*level*radius, X*radius, Z*radius, 0.061, GOLD, 0.21)
	for j in 14:
		var a := TAU * j / 14
		var ray := X.rotated(Y, a) * radius
		var knee := p + ray + Y * radius * 1.84
		var foot := p + ray
		# Split, outward bowed bars around the opening.
		if j in [6, 7, 8]:
			foot += ray * 0.81 + Y * radius * 0.88
		wire([foot, knee, knee - ray*0.17 + Y*radius*0.48,
			crown + ray*0.49 - Y*radius*0.24, crown], 0.033, GOLD, 0.16)
	tube([p-Y*0.21, p-Y*0.14, p, p+Y*0.019], [0.025, radius, radius, 0.01], VERDIGRIS, 14)
	if _rng.randf() < 0.67:
		_candle(p, 1.39)


func _organ(p: Vector3) -> void:
	for j in 8:
		var q := p + Z * (j - 4) * 0.35
		var top := q + Y * (5.5 + 3.1*cos(j * 0.62))
		tube([q-Y*7, q, q+Y*0.5, top, top+Y*0.1],
			[0.15, 0.11, 0.17, 0.17, 0.21], Color("947147"), 8)
		hoop(top, X*0.19, Z*0.19, 0.03, GOLD, 0.34, 8, 4)
		block(q - X*0.17 + Y*0.73, Vector3(0.04, 0.17, 0.16), IRON)


func _meridian(p: Vector3, pitch: float, index: int) -> void:
	# Low folios follow one copper rule. The back rank climbs like cliffs.
	var ink := Color("2b2a4c")
	for row in 2:
		var q := p + X * (row * 4.9 - 1.85)
		var levels := _rng.randi_range(2, 4) if row == 0 else _rng.randi_range(5, 9)
		if row == 1 and _rng.randf() < 0.24:
			_lancet(q, _r(6.4, 10.4), Color("625888"))
			continue
		for k in 2:
			var post := q + Z * (k * 2 - 1) * pitch * 0.5
			block(post + Y*(levels*0.67-3.4), Vector3(1.43, levels*1.34+6.8, 0.29), ink)
		for k in levels:
			var shelf := q + Y * (k * 1.34 - 2.32)
			block(shelf, Vector3(1.87, 0.18, pitch), SLATE)
			for j in 15:
				if _rng.randf() < 0.15:
					continue
				var spine := shelf + Z * (j-7) * 0.394 - X * _r(0.19, 0.38)
				var height := _r(0.6, 1.16)
				var tone := ink.lerp(SLATE, _rng.randf()).lerp(PLUM, _r(0, 0.45))
				block(spine + Y * height*0.5, Vector3(1.18, height, 0.35), tone, 0.0, _r(-0.08, 0.08))
				if j % 2 == 0:
					block(spine + Y * height*0.71 - X*0.599, Vector3(0.028, 0.044, 0.29), GOLD)
		if row == 0:
			var ledge := q + Y * (levels * 1.34 - 2.32)
			block(ledge, Vector3(1.91, 0.14, pitch), ink)
			_candle(ledge - X*0.7, _r(0.86, 1.53))
	var line := p - X*3.12 - Y*1.13
	wire([line + Z*pitch*0.5, line, line - Z*pitch*0.5], 0.046, Color("e97942"), 1.34)
	for j in _rng.randi_range(1, 4):
		var page := p + Vector3(_r(-3.1, 0.3), _r(1.8, 7.7), _r(-3, 3))
		var a := j * 1.47 + index
		var u := X.rotated(Y, a)*0.48
		var v := Z.rotated(Y, a)*0.33 + Y*0.54
		var paper := SLATE.lerp(BONE, _r(0.18, 0.57))
		panel(page-u, page+u, page+u+v, page-u+v, paper, 0.09, 1.2)
		panel(page-u+v, page+u+v, page+u+v*1.68+Y*0.21, page-u+v*1.68+Y*0.21, paper, 0.15, 1.2)


func _archive(p: Vector3, pitch: float) -> void:
	var vault := [Vector3(p.x, _bottom, p.z), p-X*1.4, p-X*1.71+Y*3.2,
		p-X*1.94+Y*6.1, p-X*2.8+Y*8.2, p-X*4.8+Y*10.3]
	tube(vault, [1.55, 1.2, 0.89, 0.9, 0.65, 0.32], BONE, 12)
	for j in 4:
		var path := PackedVector3Array()
		for k in vault.size():
			var offset := Vector3(-1.0, 0, 0.24*j-0.42) * (1.18 - 0.158*k)
			path.append(vault[k] + offset)
		wire(path, 0.043 if j != 2 else 0.079, ROSE if j != 2 else GOLD, 0.26)
		tube([path[2], path[3]+Z*(j-1.5), path[4]+Z*(j-1.5)*1.9], [0.21, 0.14, 0.018], BONE)
	_lancet(p + X*2.4 - Z*pitch*0.5, 9.1, ROSE)
	for j in 3:
		var stack := p + Z * (-1.48 - 1.52*j) + X * _r(-2.28, 0.67)
		var count := _rng.randi_range(8, 19)
		for k in count:
			var slot := stack + Y * (k * 0.58 - 4.0) - X * (0.41 if _rng.randf() < 0.13 else 0.0)
			block(slot, Vector3(1.54, 0.542, 1.46), IRON.lerp(SLATE, _r(0, 0.34)))
			block(slot - X*0.79, Vector3(0.1, 0.119, 0.39), GOLD, 0.19)
		if j == 1:
			_candle(stack + Y * (count * 0.58 - 4.27), 1.33)
	for j in 3:
		var vein := p - X * (3.1 + j * 0.12) - Y * (1.16 - 0.16*j)
		wire([vein, vein - Z*pitch*0.5 - Y*0.28, vein - Z*pitch], 0.061, ROSE if j else GOLD, 0.59)


func _theatre(p: Vector3, pitch: float, index: int) -> void:
	# A pleated flight of velvet: full at the hem, caught at the waist.
	var waist := _r(1.36, 4.22)
	var phase := _r(0.0, TAU)
	var lobes := _r(4.8, 6.7)
	var dye := Color("542439").lerp(Color("a43758"), _r(0.33, 0.84))
	var offset := _r(-0.59, 0.66)
	# One indexed cloth grid, continuous vertex normals along the folds.
	var first_edge := PackedVector3Array()
	var last_edge := PackedVector3Array()
	for j in 49:
		var t := j / 48.0
		var angle := (t*lobes)*TAU + phase + 0.37*sin(12.0*t+phase)
		var fold := cos(angle)
		for k in 15:
			var y := -6.8 + 1.75*k
			var gather := exp(-pow((y - waist) * 0.31, 2.0))
			var reach := (t - 0.5) * pitch * (1.19 - 0.79*gather) + offset*gather
			var x := -1.9 + fold * (0.34 - gather*0.19) + 1.47*gather
			var q := p + Vector3(x, y, reach)
			if j == 0:
				first_edge.append(q)
			elif j == 48:
				last_edge.append(q)
			var v := vertices.size()
			vertices.append(q)
			normals.append(Vector3(-1.0, -0.28*(y-waist)*gather, -1.62*sin(angle)).normalized())
			pigments.append(dye.darkened(0.17 + 0.14*fold))
			finish.append(Vector2(0.0, -3.0))
			if j > 0 and k > 0:
				_quad(v-16, v-15, v, v-1)
	wire(first_edge, 0.087, GOLD, 0.16)
	wire(last_edge, 0.087, GOLD, 0.16)
	var knot := p - X*0.53 + Y*waist + Z*offset
	for j in 3:
		hoop(knot + Y*j*0.11, X*0.49, Z*1.46, 0.054, GOLD, 0.17)
	var rope := [knot-X*0.49, knot-X*0.9-Y, knot-X*1.2-Y*1.46+Z*0.7]
	wire(rope, 0.087, GOLD)
	tube([rope[2], rope[2]-Y*0.66], [0.081, 0.31], GOLD)
	# Rose garland on the bone of the arch.
	var garland := PackedVector3Array()
	var sag := _r(2.75, 5.19)
	for j in 15:
		var t := j / 14.0
		var q := p + Vector3(-3.1, 8.9 - sin(PI*t)*sag, -t*pitch)
		garland.append(q)
		if j % 3 == 0:
			_rose(q - X*0.21)
		else:
			blade(q, Vector3(-0.61, -0.27, _r(-0.56, 0.56)), Z*0.22, BONE)
	wire(garland, 0.166, BONE, 0.08, 8)
	for j in 9:
		var root := p + Vector3(_r(-3.5, -1.6), -5.9, _r(-3.1, 3.1))
		var tip := root + Vector3(_r(-1.2, 0.7), _r(1.3, 6.1), _r(-1.6, 1.6))
		tube([root, root.lerp(tip, 0.79), tip], [0.32, 0.24, 0.005], BONE.lerp(SLATE, _r(0, 0.57)), 5)
	var light := p - X * 3.48 - Y * 0.78
	for j in 4:
		var globe := light - Z*(j * 1.6)
		bead(globe, 0.129, 0.145, FIRE, 1.44 if index % 2 else 0.72)
		_glint(globe, 1.83, FIRE)
	wire([light, light - Z*pitch], 0.18, IRON)
	pools.append(light)


func _rose(p: Vector3) -> void:
	for j in 12:
		var dir := Z.rotated(X, j*2.4)
		var size := 0.21 + j*0.027
		var q := p + dir*size*0.47
		var petal := PLUM.lerp(ROSE, j / 11.0)
		blade(q, dir*size - X*(0.57 - j*0.032), dir.cross(X)*size*0.87, petal, 0.1, 0.11)
	bead(p - X*0.32, 0.13, 0.13, GOLD, 0.24)


func _nursery(p: Vector3, index: int) -> void:
	var milk := Color("e0c9ac")
	var pencil := Color("655675")
	var back := p + X * 1.52
	# Perspective at a child's height: the chair rail is above the keeper.
	for d: float in [-1.0, 1.0]:
		var foot := back + Z * 2.61*d
		var shoulder := foot + Y*9.5
		tube([foot-Y*8, foot, foot+Y*3.3, foot+Y*4.26, foot+Y*5.2, shoulder],
			[0.37, 0.24, 0.44, 0.29, 0.36, 0.21], milk, 10)
		bead(shoulder, 0.43, 0.68, BONE)
		block(foot - X*2.5 + Y*2.84, Vector3(4.91, 0.27, 0.34), milk)
		block(foot - X*4.88 - Y*2.1, Vector3(0.39, 10, 0.4), milk)
	for k in range(-3, 4):
		var spar := back + Z*0.64*k + Y*2.88
		tube([spar, spar + Y*2.1, spar + Y*3.1, spar + Y*4.4, spar + Y*5.8],
			[0.14, 0.065, 0.16, 0.087, 0.12], milk)
	block(back + Y*8.79, Vector3(0.42, 0.46, 5.13), milk)
	block(back + Y*2.86, Vector3(0.46, 0.42, 5.13), milk)
	if index % 2 == 0:
		for j in 5:
			var drawer := p + Y*(j * 1.53 - 4.2) - X*_r(0.1, 1.41)
			block(drawer, Vector3(3.4, 1.42, 4.8), pencil.lerp(milk, _r(0.2, 0.67)))
			for d: float in [-1.0, 1.0]:
				bead(drawer - X*1.86 + Z*d*1.4, 0.18, 0.17, GOLD)
	var pin := p - X*3.13 + Y*_r(3.5, 7.3)
	wire([pin, pin + Y*12.0], 0.021, pencil)
	hoop(pin, X*1.51, Z*1.51, 0.066, GOLD)
	for j in 6:
		var hook := pin + X.rotated(Y, j*TAU/6.0)*1.51
		var fold := hook - Y*_r(0.66, 3.38)
		wire([hook, fold], 0.019, pencil)
		var axis := X.rotated(Y, _r(0, PI))
		for d: float in [-1.0, 1.0]:
			var spread := axis*d
			blade(fold, spread*0.67 + Y*0.35, spread.cross(Y)*0.34, milk, 0.19, 1.7)
			blade(fold, spread*0.37 - Y*0.43, spread.cross(Y)*0.26, BONE, 0.13, 1.7)
		bead(fold, 0.066, 0.31, pencil)


func _silk(p: Vector3, progress: float) -> void:
	var blue := Color("839ac4")
	var butter := Color("fce2a4")
	var height := lerpf(17.0, 2.8, progress)*_r(0.63, 1.37)
	var twist := _r(2.3, 5.9)*_side
	var lean := Vector3(_r(-1.65, 2.8), 0, _r(-2.3, 2.1))
	var count := _rng.randi_range(3, 6)
	for j in count:
		var filament := PackedVector3Array()
		var radii := PackedFloat32Array()
		var phase := j * TAU/count + _r(-0.4, 0.4)
		var bloom := _r(0.85, 3.1)
		var tip_height := height*_r(0.61, 1.24)
		for k in 21:
			var t := k / 20.0
			var angle := t*twist + phase
			var radius := 0.52 + bloom*t*t
			var q := p + lean*t + Vector3(cos(angle)*radius, lerpf(_bottom-p.y, tip_height, t), sin(angle)*radius)
			filament.append(q)
			radii.append(lerpf(0.46, 0.016, t))
			if q.y > p.y-3.4 and k % 4 == 0:
				var ray := X.rotated(Y, phase + t)
				var end := q + ray*1.42 + Y*_r(0.16, 1.47)
				tube([q, q.lerp(end, 0.58)+Y*0.31, end], [0.07, 0.048, 0.008], butter, 5, 0.18)
				_spray(end, 4, butter.lerp(blue, _r(0.0, 0.35)))
				if j == 1:
					var tear := end - Y*_r(0.87, 2.86)
					wire([end, tear], 0.018, GOLD)
					bead(tear, 0.33, 0.39, blue, 0.54, true, 12)
		tube(filament, radii, butter.lerp(blue, j/7.0), 7, 0.14)
