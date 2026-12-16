extends RefCounted
## A small, single-surface sculpting kit. All measurements are in local space.
## UV holds finish and incandescence; UV2 is the drypoint triangle coordinate.

const MATTE = 0
const METAL = 1
const GLASS = 2
const LIVING = 3
const PANE = 4
const PAINT = 5
const GROUND = 6
const PLATE = 7
const SOIL = 8
const CLIFF = 9
const BRASS = Color("bf834b")
const GOLD = Color("f0c27a")
const BARK = Color("513340")
const IRON = Color("393244")
const MILK = Color("f3e6d8")
const ICE = Color("8fe7e0")
const AZURE = Color("318b9d")
const FLAME = Color("ffad3c")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK

var rng := RandomNumberGenerator.new()
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var finishes := PackedVector2Array()
var cuts := PackedVector2Array()


func bake() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = finishes
	data[Mesh.ARRAY_TEX_UV2] = cuts
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return result


func tint(c: Color, variation := 0.09) -> Color:
	var light := rng.randf_range(1.0 - variation, 1.0 + variation)
	return Color(c.r * light, c.g * light, c.b * light)


func tri(a: Vector3, b: Vector3, c: Vector3, paint: Color, finish := MATTE, heat := 0.0,
		na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-20:
		return
	if na == Vector3.ZERO:
		na = n.normalized()
		nb = na
		nc = na
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	normals.append(na)
	normals.append(nb)
	normals.append(nc)
	cuts.append(Vector2.ZERO)
	cuts.append(Vector2.RIGHT)
	cuts.append(Vector2.DOWN)
	var coating := Vector2(finish, heat)
	for i in 3:
		colors.append(paint)
		finishes.append(coating)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color, finish := MATTE, heat := 0.0) -> void:
	# Mark the hidden diagonal of each quad for the silverpoint pass.
	paint.a = 0.0
	tri(a, b, c, paint, finish, heat)
	paint.a = 0.5
	tri(a, c, d, paint, finish, heat)


func sew(a: PackedVector3Array, b: PackedVector3Array, paint: Color, finish := MATTE, heat := 0.0) -> void:
	for i in a.size():
		quad(a[i-1], a[i], b[i], b[i-1], tint(paint, 0.055), finish, heat)


# Share the lighting across a strip, but not the vertices: the memory pass
# needs independent barycentrics and a hidden-diagonal bit for each triangle.
func smooth_strip(a: PackedVector3Array, b: PackedVector3Array,
		na: PackedVector3Array, nb: PackedVector3Array, paint: Color, finish: int, heat: float) -> void:
	for i in a.size():
		paint.a = 0.0
		tri(a[i-1],a[i],b[i],paint,finish,heat,na[i-1],na[i],nb[i])
		paint.a = 0.5
		tri(a[i-1],b[i],b[i-1],paint,finish,heat,na[i-1],nb[i],nb[i-1])


func circle(p: Vector3, u: Vector3, v: Vector3, sides: int, offset := 0.0) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i in sides:
		var a := offset + TAU * i / sides
		row.append(p + u * cos(a) + v * sin(a))
	return row


# Profile points are (height, radius). A return down the inner wall makes
# open forms (the bell's throat, the cage roof) without invisible caps.
func turn(p: Vector3, profile: Array, paint: Color, finish := MATTE, heat := 0.0,
		sides := 24, axis := Y, stretch := 1.0) -> void:
	var u := X if absf(axis.x) < 0.01 else axis.cross(Y).normalized()
	var v := u.cross(axis).normalized()
	var unit := circle(Vector3.ZERO, u, v, sides)
	var prev := PackedVector3Array()
	var prev_n := PackedVector3Array()
	for j in profile.size():
		var point: Vector2 = profile[j]
		var before: Vector2 = profile[maxi(0,j-1)]
		var after: Vector2 = profile[mini(profile.size()-1,j+1)]
		var slope := (after-point).normalized() + (point-before).normalized()
		if point.y == 0.0:
			slope = Vector2(0,1 if after.y > before.y else -1)
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		var center := p + axis*point.x
		for d: Vector3 in unit:
			var along_v := v*d.dot(v)
			row.append(center + (d + along_v*(stretch-1.0))*point.y)
			row_n.append(((d + along_v*(1.0/stretch-1.0))*slope.x - axis*slope.y).normalized())
		if j:
			smooth_strip(prev,row,prev_n,row_n,paint,finish,heat)
		prev = row
		prev_n = row_n


func bead(p: Vector3, radius: Vector3, paint: Color, finish := MATTE, heat := 0.0, sides := 10) -> void:
	var rows := maxi(3, sides >> 1)
	var unit := circle(Vector3.ZERO,X,Z,sides)
	var inverse := Vector3.ONE/radius.abs().max(Vector3.ONE*0.000001)
	var prev := PackedVector3Array()
	var prev_n := PackedVector3Array()
	for j in rows + 1:
		var a := PI * j / rows
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		var wide := sin(a)
		var lift := -Y*cos(a)
		for d: Vector3 in unit:
			var q := lift + d*wide
			row.append(p + q*radius)
			row_n.append((q*inverse).normalized())
		if j:
			smooth_strip(prev,row,prev_n,row_n,paint,finish,heat)
		prev = row
		prev_n = row_n


# Parallel-transport the section so braided roots don't flip on verticals.
func cord(path: PackedVector3Array, r0: float, r1: float, paint: Color,
		finish := MATTE, heat := 0.0, sides := 6, loop := false) -> void:
	var count := path.size()
	var old := PackedVector3Array()
	var first := PackedVector3Array()
	var old_n := PackedVector3Array()
	var first_n := PackedVector3Array()
	var u := X
	for i in count:
		var before := path[i-1] if i > 0 or loop else path[0]
		var after := path[(i+1) % count] if loop or i+1 < count else path[i]
		var tangent := (after - before).normalized()
		if absf(tangent.dot(u)) > 0.99:
			u = Z if absf(tangent.z) < 0.9 else Y
		var v := u.cross(tangent).normalized()
		u = tangent.cross(v)
		var r := lerpf(r0, r1, float(i) / (count-1))
		var row_n := circle(Vector3.ZERO,u,v,sides)
		var row := PackedVector3Array()
		for n: Vector3 in row_n:
			row.append(path[i]+n*r)
		if i:
			smooth_strip(old,row,old_n,row_n,paint,finish,heat)
		else:
			first = row
			first_n = row_n
		old = row
		old_n = row_n
	if loop:
		smooth_strip(old,first,old_n,first_n,paint,finish,heat)
	else:
		for j in sides:
			tri(path[0], first[j], first[j-1], paint, finish, heat)
			tri(path[-1], old[j-1], old[j], paint, finish, heat)


func hoop(p: Vector3, u: Vector3, v: Vector3, r: float, paint: Color,
		finish := METAL, heat := 0.0, count := 28) -> void:
	cord(circle(p, u, v, count), r, r, paint, finish, heat, 6, true)


func slab(p: Vector3, size: Vector3, paint: Color, bevel := 0.01, finish := MATTE) -> void:
	var s := size * 0.5
	var b := minf(bevel, minf(s.x, minf(s.y, s.z)) * 0.85)
	var corners := [Vector3(-1,0,-1), Vector3(1,0,-1), Vector3(1,0,1), Vector3(-1,0,1)]
	var prev := PackedVector3Array()
	for ring: Vector2 in [Vector2(-s.y,b), Vector2(-s.y+b,0), Vector2(s.y-b,0), Vector2(s.y,b)]:
		var row := PackedVector3Array()
		for corner: Vector3 in corners:
			row.append(p + corner * (s-Vector3.ONE*ring.y) + Y*ring.x)
		if prev.is_empty():
			quad(row[3],row[2],row[1],row[0],paint.darkened(0.18),finish)
		else:
			sew(prev, row, paint, finish)
		prev = row
	quad(prev[0],prev[1],prev[2],prev[3],paint,finish)


# Folded leaves and petals. The centre ridge dips, then curls toward the tip.
func leaf(p: Vector3, length: Vector3, across: Vector3, bend: Vector3,
		base: Color, tip: Color, heat := 0.0) -> void:
	var left := p
	var middle := p
	var right := p
	for i in range(1, 8):
		var t := i / 7.0
		var width := pow(sin(PI*t), 0.68) * (0.62 + 0.62*t) if i < 7 else 0.0
		var axis := p + length*t + bend*(t*t - 0.38*sin(t*PI))
		var l := axis - across*width + bend*width*0.26
		var r := axis + across*width + bend*width*0.45
		var col := base.lerp(tip,t)
		quad(left, middle, axis, l, col, MATTE, heat*t)
		quad(middle, right, r, axis, col.lightened(0.055), MATTE, heat*t)
		left = l
		middle = axis
		right = r
