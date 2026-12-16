extends Node3D
## Visual only. Add to the stage, launch once (also on reuse), then advance
## with the resolved world position. Neither the mesh nor the wake owns time.

enum { LANCET, THORN, PARRY, BRIAR }
const CRYSTAL := preload("res://combat/flight.gdshader")
const WAKE := preload("res://combat/flight_wake.gdshader")
const SAMPLES := 16
const STEP := 1.0 / 90.0
const HONEY := Color("ffab36")
const PEARL := Color("fff8db")
const MINT := Color("46ffce")
const GARNET := Color("540e32")
const ROSE := Color("ff395a")
const BLUSH := Color("ffac91")

static var _cuts := {}
static var _loom: ArrayMesh

var _kind: int
var _gem: MeshInstance3D
var _wake: ShaderMaterial
var _history := PackedVector3Array()
var _age := 0.0
var _partial := 0.0


func _init(kind: int = THORN, size: float = 1.0) -> void:
	_kind = kind
	if not _cuts.has(kind):
		_cuts[kind] = _carve(kind)
	_gem = _piece(_cuts[kind], size)
	if kind == BRIAR:
		return
	if not _loom:
		_loom = _weave()
	_history.resize(SAMPLES)
	_wake = ShaderMaterial.new()
	_wake.shader = WAKE
	_wake.set_shader_parameter(&"thorn", kind == THORN)
	_wake.set_shader_parameter(&"dye", [HONEY, ROSE, MINT][kind])
	var veil := _piece(_loom, size)
	veil.material_override = _wake
	# Vertex positions on the loom are pattern coordinates, not bounds.
	veil.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)


func _piece(mesh: Mesh, size: float) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.scale = Vector3.ONE * size
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func launch(at: Vector3, direction: Vector3) -> void:
	_age = 0.0
	_partial = 0.0
	_history.fill(at)
	_pose(at, direction)
	reset_physics_interpolation()


func advance(at: Vector3, direction: Vector3, dt: float) -> void:
	if dt <= 0.0:
		return
	_age += dt
	if _wake:
		# Fixed-time knots plus the live tip. Even on a long frame the
		# samples lie on the actual segment swept by the encounter.
		_partial += dt
		var count := mini(floori(_partial / STEP), SAMPLES - 1)
		_partial = fmod(_partial, STEP)
		if count > 0:
			for i in range(SAMPLES - 1, 0, -1):
				if i > count:
					_history[i] = _history[i - count]
				else:
					_history[i] = at.lerp(_history[0], (_partial + (i - 1) * STEP) / dt)
		_history[0] = at
	_pose(at, direction)


func _pose(at: Vector3, direction: Vector3) -> void:
	global_position = at
	if not direction.is_zero_approx():
		var axis := direction.normalized()
		var up := Vector3.FORWARD if absf(axis.y) > 0.999 else Vector3.UP
		global_basis = Basis.looking_at(axis, up, true)
	_gem.set_instance_shader_parameter(&"age", _age)
	if _wake:
		_gem.rotation.z = _age * (-4.2 if _kind == THORN else 5.4)
		_wake.set_shader_parameter(&"history", _history)
		_wake.set_shader_parameter(&"clock", Vector2(_age, _partial / STEP))


# Sweep polygonal rings along a spine. Transport the frame around bends
# so even the returning tips of the briars keep unbroken facet ridges.
class Cut:
	var points := PackedVector3Array()
	var paint := PackedColorArray()
	var triangles := PackedInt32Array()

	func curl(knots:Array[Vector3], widths:Array[float], colors:Array[Color]) -> void:
		var path:Array[Vector3] = []
		var radii:Array[float] = []
		var hues:Array[Color] = []
		for i in knots.size()-1:
			for n in 4:
				var u := n*0.25
				path.append(knots[i].cubic_interpolate(knots[i+1],knots[maxi(0,i-1)],
					knots[mini(knots.size()-1,i+2)],u))
				radii.append(lerpf(widths[i],widths[i+1],u))
				hues.append(colors[i].lerp(colors[i+1],u))
		path.append(knots[-1])
		radii.append(widths[-1])
		hues.append(colors[-1])
		stem(path,radii,hues,9)

	func stem(path: Array[Vector3], radii: Array[float], colors: Array[Color], sides := 5) -> void:
		var axis := (path[1] - path[0]).normalized()
		var radial := axis.cross(Vector3.RIGHT if absf(axis.y) > 0.9 else Vector3.UP).normalized()
		for i in path.size():
			var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
			radial = Quaternion(axis, tangent) * radial
			axis = tangent
			var start := points.size()
			for j in sides:
				points.append(path[i] + radial.rotated(axis, TAU * j / sides) * radii[i])
				paint.append(colors[i].srgb_to_linear())
				if i > 0:
					var a := start + j
					var b := start + (j + 1) % sides
					if radii[i - 1] > 0.0:
						triangles.append_array([a - sides, a, b - sides])
					if radii[i] > 0.0:
						triangles.append_array([b - sides, a, b])

	func finish(kind: int) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = paint
		arrays[Mesh.ARRAY_INDEX] = triangles
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var ink := ShaderMaterial.new()
		ink.shader = CRYSTAL
		ink.set_shader_parameter(&"briar", kind == BRIAR)
		ink.set_shader_parameter(&"edge", [HONEY, ROSE, MINT, ROSE][kind])
		mesh.surface_set_material(0, ink)
		return mesh


static func _carve(kind: int) -> ArrayMesh:
	var cut := Cut.new()
	match kind:
		BRIAR:
			_briars(cut)
		THORN:
			_thorn(cut)
		_:
			_lancet(cut, kind == PARRY)
	return cut.finish(kind)


static func _lancet(cut: Cut, parried: bool) -> void:
	var z := Vector3.BACK
	var fire := MINT if parried else HONEY
	var shade := Color("087e70") if parried else Color("b65413")
	cut.stem([-z * 0.67, -z * 0.23, -z * 0.04, z * 0.09, z * 0.49],
		[0.0, 0.066, 0.111, 0.083, 0.0], [fire, shade, fire, PEARL, PEARL], 8)
	# Open gold petals bow away from the waist, then meet along the
	# needle. The empty spaces read as a rosette looking down the shaft.
	for i in 4:
		var r := Vector3.RIGHT.rotated(z, i * TAU / 4.0 + 0.38)
		var s := z.cross(r)
		cut.stem([-z * 0.58, r * 0.14 - z * 0.32 - s * 0.062,
			r * 0.195 - z * 0.14, r * 0.151 + s * 0.055,
			r * 0.064 + z * 0.14 + s * 0.046, z * 0.36],
			[0.0, 0.013, 0.024, 0.019, 0.014, 0.0],
			[fire, HONEY, PEARL, HONEY, fire, PEARL], 4)
		cut.stem([r * 0.09 - z * 0.06, r * 0.18 - z * 0.24,
			r * 0.13 - z * 0.5, -z * 0.83 - s * 0.08],
			[0.0, 0.013, 0.009, 0.0], [PEARL, fire, HONEY, HONEY], 4)


static func _thorn(cut: Cut) -> void:
	var z := Vector3.BACK
	cut.stem([-z * 0.54, -z * 0.15, z * 0.018, z * 0.16, z * 0.45],
		[0.0, 0.112, 0.146, 0.083, 0.0], [ROSE, GARNET, ROSE, GARNET, BLUSH], 6)
	for i in 6:
		var r := Vector3.RIGHT.rotated(z, TAU * i / 6.0)
		var s := z.cross(r)
		var barb := r * (0.31 if i % 2 else 0.24) - z * (0.31 if i % 2 else 0.55)
		var joint := r * 0.153 - z * 0.085
		cut.stem([z * 0.24, r * 0.097 + z * 0.052, joint, barb * 0.79 + s * 0.036, barb],
			[0.0, 0.055, 0.078, 0.032, 0.0], [BLUSH, ROSE, GARNET, ROSE, BLUSH], 4)
		# A fine illuminated cutting edge on the outside of each dark barb.
		cut.stem([z * 0.32, r * 0.157 + z * 0.047, joint + r * 0.076, barb],
			[0.0, 0.014, 0.019, 0.0], [BLUSH, ROSE, BLUSH, ROSE], 4)


static func _briars(cut: Cut) -> void:
	var vine: Array[Vector3] = []
	var widths: Array[float] = []
	var dye: Array[Color] = []
	for i in range(-8, 9):
		vine.append(Vector3(0.13 * i, 0.079 + 0.048 * cos(i * 1.8), 0.06 * sin(i * 1.7)))
		widths.append(0.0 if absi(i) == 8 else 0.083)
		dye.append(ROSE if i % 2 else GARNET)
	cut.stem(vine, widths, dye, 6)
	for i in range(-3, 4):
		var foot := Vector3(i * 0.262, -0.055, -0.012 * i * i)
		var out := Vector3.RIGHT * (1.0 if i >= 0 else -1.0)
		var rise := Vector3.UP * (0.62 - 0.048 * absi(i) - 0.076 * (i % 2))
		var z := Vector3.BACK
		var knee := foot + rise * 0.48 + out * 0.044 - z * 0.087
		var crest := foot + rise + out * 0.113 + z * 0.055
		cut.curl([foot - z * 0.32, foot - z * 0.145 + rise * 0.2, knee,
			foot + rise * 0.83 + out * 0.112 - z * 0.055, crest,
			crest + z * 0.107 - out * 0.033 - rise * 0.04,
			crest + z * 0.19 - out * 0.119 - rise * 0.27],
			[0.0, 0.111, 0.093, 0.064, 0.047, 0.031, 0.0],
			[GARNET, ROSE, GARNET, GARNET, ROSE, ROSE, BLUSH])
		cut.curl([foot, knee - out * 0.055, knee - out * 0.126 + rise * 0.17,
			knee - out * 0.174 + rise * 0.36 + z * 0.131],
			[0.0, 0.057, 0.033, 0.0], [GARNET, GARNET, ROSE, BLUSH])
		cut.stem([foot + z * 0.19, knee + z * 0.088, crest + z * 0.049 - rise * 0.076],
			[0.0, 0.019, 0.0], [ROSE, BLUSH, ROSE], 4)


# One shared draw pattern: ribbon, two filaments, halo, glints. X selects
# the pattern in flight_wake; YZ address the length and width of each strip.
static func _weave() -> ArrayMesh:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for part in 10:
		var steps := 32 if part < 3 else 1
		for i in steps + 1:
			var n := points.size()
			var t := float(i) / steps
			points.append(Vector3(part, t, -1.0))
			points.append(Vector3(part, t, 1.0))
			if i > 0:
				indices.append_array([n - 2, n, n - 1, n - 1, n, n + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
