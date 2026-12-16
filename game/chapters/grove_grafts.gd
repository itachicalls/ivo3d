extends "res://scenery/brush.gd"

## One non-colliding mesh for the orchard's foreground joinery. The trees
## root below the banks, leaving their entire landing surface free.
const GOLD := Color("dfac63")
const SILVER := Color("c9d4c4")
const GLASS := Color("8fe7e0")
const BARK := Color("563749")
const RIND := Color("856176")
const MOSS := Color("80a18d")


func hang(s, room: String) -> void:
	var piece := MeshInstance3D.new()
	piece.name = "Grafts"
	piece.mesh = bake()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenery/gouache.gdshader")
	mat.set_shader_parameter("ground", load("res://assets/paintings/backgrounds/%s.png" % room))
	mat.set_shader_parameter("channel", 5.0)
	piece.material_override = mat
	s.add_child(piece)


func bough(knot: Vector3, trunk_x: float, foot_y: float) -> void:
	var side := signf(trunk_x - knot.x)
	var base := Vector3(trunk_x, foot_y, knot.z)
	var elbow := Vector3(trunk_x + side, knot.y + 1.3, knot.z - 0.75)
	var limb := [base - Y * 10, base - X * side * 0.37, base + Y * 2.2 + Z * 0.4,
		elbow, elbow.lerp(knot, 0.42) + Y * 0.57, knot, knot - X * side * 1.4 + Y * 0.45]
	tube(limb, [1.03, 0.73, 0.48, 0.45, 0.34, 0.19, 0.014], BARK, 10)
	for k in 4:
		var twist := PackedVector3Array()
		for j in 21:
			var t := j / 20.0
			var angle := k * PI * 0.5 + t * 8.4
			var p: Vector3 = limb[1].lerp(limb[2], t * 2) if t < 0.5 else limb[2].lerp(elbow, 2 * t - 1)
			twist.append(p + (X * sin(angle) + Z * cos(angle)) * (0.71 - 0.27 * t))
		wire(twist, 0.064 if k else 0.026, RIND if k else GOLD, 0.08)
	for i in range(3, 6):
		var branch: Vector3 = limb[i]
		var tip := branch + Vector3(side * (i - 3.7), 1.3, (i % 2 - 0.5) * 3.0)
		tube([branch, tip.lerp(branch, 0.45) + Y * 0.26, tip], [0.2, 0.1, 0.012], RIND)
		for j in 13:
			var radial := X.rotated(Y, j * 2.4 + i)
			var reach := radial * (0.65 + j * 0.038) + Y * (0.28 - 0.08 * j)
			blade(tip, reach, radial.cross(Y) * 0.18, SILVER if j % 4 == 0 else MOSS, 0.1)
		if i < 5:
			var end := tip - Y * (2.35 + i * 0.24)
			wire([tip, end], 0.024, GOLD)
			bead(end, 0.22, 0.33, GLASS, 0.65, true)
	for i in range(-1, 2):
		hoop(knot + X * 0.09 * i, Y * 0.23, Z * 0.23, 0.023, GOLD, 0.16)


func pendant(top: Vector3, side: float, floor_y: float) -> void:
	var knot := top + Y * 4.65
	bough(knot, side, floor_y)
	wire([top, knot], 0.026, GOLD, 0.16)
	for i in 3:
		bead(top + Y * (0.15 + 0.23 * i), 0.069, 0.091, GLASS, 0.52, true)


func cradle(at: Vector3, side: float) -> void:
	# The roots of the optional ledges emerge from below the walking plane.
	var butt := at + X * side * 2.7 - Y * 7.4
	for j in range(-2, 3):
		var lip := at + Z * j * 0.8 - Y * 0.65
		var path := [butt + Z * j * 0.45, lip + X * side * 2 - Y * 1.57,
			lip - Y * 0.12, lip - X * side * 2 - Y * 0.2]
		tube(path, [0.56, 0.4, 0.24, 0.03], BARK if j % 2 else RIND)
		wire(path, 0.042, GOLD)
		bead(path[3], 0.072, 0.12, GOLD, 0.6, true)


func inlay(at: Vector3, radius: float, count: int) -> void:
	var p := at + Y * 0.018
	for r: float in [radius, radius - 0.15]:
		hoop(p, X * r, Z * r, 0.024, GOLD, 0.22, count * 6)
	for i in count:
		var axis := X.rotated(Y, TAU * i / count)
		var across := axis.cross(Y)
		var point := p + axis * radius
		wire([point, point + axis * 0.21 + across * 0.12, point + axis * 0.48,
			point + axis * 0.21 - across * 0.12, point], 0.021, GOLD, 0.18)
		bead(point + axis * 0.22, 0.055, 0.035, GLASS, 0.8, true)


func memorial(at: Vector3, height: float, scratched: bool) -> void:
	inlay(at, 1.12, 7)
	var p := at + Y * (0.46 + height * 0.31) + Z * (height * 0.265)
	if scratched:
		for i in range(-2, 3):
			var mark := p + Y * i * 0.086
			wire([mark - X * 0.36 - Y * 0.14, mark + Z * 0.04,
				mark + X * (0.44 - 0.062 * i) + Y * 0.16], 0.019, SILVER, 0.42)
	else:
		for side: float in [-1.0, 1.0]:
			hoop(p + X * 0.12 * side, X * 0.114, Y * 0.19 + X * side * 0.095, 0.025, GOLD, 0.55)
		wire([p - Y * 0.19, p + Y * 0.19], 0.022, GOLD, 0.4)


func altar(at: Vector3) -> void:
	inlay(at, 1.29, 9)
	tube([at, at + Y * 0.12, at + Y * 0.22, at + Y * 0.62, at + Y * 0.78, at + Y * 0.84],
		[0.74, 0.71, 0.38, 0.31, 0.66, 0.01], RIND, 12)
	for h: float in [0.11, 0.77]:
		hoop(at + Y * h, X * 0.68, Z * 0.68, 0.04, GOLD, 0.15, 24)
	for i in 12:
		var axis := X.rotated(Y, TAU * i / 12)
		blade(at + Y * 0.22 + axis * 0.36, Y * 0.7 + axis * 0.41,
			axis.cross(Y) * 0.14, SILVER, 0.13, 0.0)
