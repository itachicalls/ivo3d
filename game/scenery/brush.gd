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
	var start := vertices.size()
	var ridge := width.cross(reach).normalized()
	var mid := base + reach * 0.43
	var tip := base + reach
	var fold := mid + ridge * width.length() * 0.58
	for p: Vector3 in [base, mid - width, tip, mid + width, fold]:
		vertices.append(p)
		normals.append((ridge + (p - mid).normalized() * 0.45).normalized())
		pigments.append(color.lightened(0.11) if p == fold else color)
		finish.append(Vector2(glow, wind if p == tip else (0.0 if p == base else wind * 0.4)))
	for j in 4:
		indices.append(start + j)
		indices.append(start + (j + 1) % 4)
		indices.append(start + 4)


## Sweep a tapered cross-section along a transported frame. No sudden
## quarter-turns where a vine doubles back or a cage bar curves into a hoop.
func tube(points: Variant, profile: Variant, color: Color,
		sides := 7, glow := 0.0, wind := 0.0) -> void:
	var path := PackedVector3Array(points)
	var radii := PackedFloat32Array(profile)
	assert(path.size() == radii.size() and path.size() > 1)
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
