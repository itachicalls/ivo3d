extends RefCounted

## Indexed strokes; one ArrayMesh surface per wing, not one object per leaf.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var pigments := PackedColorArray()
var finish := PackedVector2Array()
var indices := PackedInt32Array()
var corners := PackedVector2Array()


func bake() -> ArrayMesh:
	if indices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = pigments
	arrays[Mesh.ARRAY_TEX_UV2] = finish
	arrays[Mesh.ARRAY_INDEX] = indices
	if not corners.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _quad(a: int, b: int, c: int, d: int) -> void:
	indices.append(a)
	indices.append(b)
	indices.append(c)
	indices.append(a)
	indices.append(c)
	indices.append(d)


func halo(p: Vector3, size: float, color: Color, drift := 0.0) -> void:
	var start := vertices.size()
	for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		corners.append(uv)
		vertices.append(p)
		normals.append(Y)
		pigments.append(color)
		finish.append(Vector2(size, drift))
	_quad(start, start + 1, start + 2, start + 3)


func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color,
		glow := 0.0, wind := 0.0) -> void:
	var start := vertices.size()
	var normal := (d - a).cross(b - a).normalized()
	for p in [a, b, c, d]:
		vertices.append(p)
		normals.append(normal)
		pigments.append(color)
		finish.append(Vector2(glow, wind))
	_quad(start, start + 1, start + 2, start + 3)


func block(center: Vector3, size: Vector3, color: Color, glow := 0.0, tilt := 0.0) -> void:
	var u := X * size.x * 0.5
	var v := Y.rotated(X, tilt) * size.y * 0.5
	var w := Z.rotated(X, tilt) * size.z * 0.5
	for side: float in [-1.0, 1.0]:
		var a := center + side * u
		var b := center + side * v
		var c := center + side * w
		panel(a-v-w*side, a-v+w*side, a+v+w*side, a+v-w*side, color, glow)
		panel(b-u*side-w, b+u*side-w, b+u*side+w, b-u*side+w, color, glow)
		panel(c-u-v*side, c-u+v*side, c+u+v*side, c+u-v*side, color, glow)


func blade(base: Vector3, reach: Vector3, width: Vector3, color: Color,
		glow := 0.0, wind := 0.5) -> void:
	# Small solid petals, metal inlays and the foreground grafts. Ease the
	# profile around a curved spine instead of folding four planar diamonds.
	var ridge := width.cross(reach).normalized()
	var across := width.normalized()
	var axis := reach.normalized()
	for t: float in [0.0, 0.29, 0.64, 0.87, 1.0]:
		var arc := sin(PI * t)
		var p := base + reach*t + ridge * width.length() * arc * 0.46
		var spread := width * (0.036 + 0.94 * pow(maxf(arc, 0.0), 0.64))
		var i := vertices.size()
		for side: float in [-1.0, 1.0]:
			vertices.append(p + spread*side)
			normals.append((ridge + across*side*0.57 + axis*(t-0.5)*0.66).normalized())
			pigments.append(color.darkened((1.0-t)*0.22))
			finish.append(Vector2(glow, wind*t))
		if t > 0:
			_quad(i-2, i, i+1, i-1)


## For a foliage-only batch. Bend each frond along its midrib; independent
## tip and edge normals keep the broad faces from catching light as cards.
func frond(base: Vector3, reach: Vector3, width: Vector3, hue: Color,
		cell: int, bow: float, sway: float) -> void:
	var ridge := width.cross(reach).normalized()
	if ridge.y < 0.0:
		ridge = -ridge
	var axis := width.normalized()
	var origin := Vector2(cell % 2, cell >> 1)
	for t: float in [0.0, 0.5, 1.0]:
		var i := vertices.size()
		var p := base + reach*t + Y*(bow if t == 0.5 else 0.0)
		var n := ridge + Y*0.34 + reach.normalized()*(t-0.5)*0.7
		for sign_x: float in [-1.0, 1.0]:
			vertices.append(p + width*sign_x)
			normals.append((n + axis*sign_x*0.52).normalized())
			pigments.append(hue)
			corners.append((origin + Vector2(0.5 + sign_x*0.499, 0.999-0.998*t))*0.5)
			finish.append(Vector2(t, sway))
		if t > 0:
			_quad(i-2, i, i+1, i-1)


## Sweep a tapered cross-section along a transported frame. No sudden
## quarter-turns where a vine doubles back or a cage bar curves into a hoop.
func tube(points: Variant, profile: Variant, color: Color,
		sides := 7, glow := 0.0, wind := 0.0) -> void:
	var path := PackedVector3Array(points)
	var radii := PackedFloat32Array(profile)
	assert(path.size() == radii.size() and path.size() > 1)
	# Smooth substantial tapering limbs, including the foreground grafts
	# which are built by chapter code with the same brush.
	if (wind == 0.0 and radii[0] >= 0.18 and radii[-1] < radii[0]*0.37
			and path.size() >= 3 and color.r-color.g > 0.08 and color.b > color.g):
		wind = -2.0
	if wind == -2.0 and sides >= 6 and path.size() >= 3 and radii[0] >= 0.12:
		var smooth := PackedVector3Array()
		var sizes := PackedFloat32Array()
		for j in path.size()-1:
			smooth.append(path[j])
			sizes.append(radii[j])
			var a := path[maxi(0, j-1)]
			var b := path[j]
			var c := path[j+1]
			var d := path[mini(path.size()-1, j+2)]
			smooth.append(b.cubic_interpolate(c, a, d, 0.5))
			sizes.append((radii[j] + radii[j+1]) * 0.5)
		smooth.append(path[-1])
		sizes.append(radii[-1])
		path = smooth
		radii = sizes
	var axis := (path[1] - path[0]).normalized()
	var u := X if absf(axis.x) < 0.87 else Z
	var stride := TAU / sides
	var cs := cos(stride)
	var sn := sin(stride)
	for i in path.size():
		var start := vertices.size()
		var prev := maxi(i - 1, 0)
		var next := mini(i + 1, path.size() - 1)
		axis = (path[next] - path[prev]).normalized()
		var v := axis.cross(u).normalized()
		if v.length_squared() < 0.5:
			v = axis.cross(Y if absf(axis.y) < 0.87 else X).normalized()
		u = v.cross(axis).normalized()
		var slope := (radii[prev] - radii[next]) / maxf(path[next].distance_to(path[prev]), 0.001)
		var fx := Vector2(glow, wind * float(i) / (path.size() - 1) if wind > 0.0 else wind)
		var spoke := u
		var perp := v
		for j in sides:
			vertices.append(path[i] + spoke * radii[i])
			normals.append((spoke + axis * slope).normalized())
			pigments.append(color)
			finish.append(fx)
			if i > 0:
				var a := start + j
				var b := start + (j + 1) % sides
				_quad(a - sides, a, b, b - sides)
			var old := spoke
			spoke = spoke * cs + perp * sn
			perp = perp * cs - old * sn


func wire(path: Variant, radius: float, color: Color, glow := 0.0, sides := 5) -> void:
	var radii := PackedFloat32Array()
	radii.resize(path.size())
	radii.fill(radius)
	tube(path, radii, color, sides, glow)


func hoop(center: Vector3, u: Vector3, v: Vector3, radius: float, color: Color,
		glow := 0.0, steps := 16, sides := 5) -> void:
	var path := PackedVector3Array()
	for j in steps + 1:
		var a := TAU * j / steps
		path.append(center + u * cos(a) + v * sin(a))
	wire(path, radius, color, glow, sides)


func bead(p: Vector3, radius: float, height: float, color: Color, glow := 0.0,
		enamel := false, sides := 8) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var rings := maxi(4, sides / 2)
	for i in rings + 1:
		var a := PI * i / rings
		path.append(p - Y * cos(a) * height)
		radii.append(radius * maxf(sin(a), 0.001))
	tube(path, radii, color, sides, glow, -1.0 if enamel else 0.0)
