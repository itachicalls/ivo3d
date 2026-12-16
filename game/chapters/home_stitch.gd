extends "res://scenery/brush.gd"
## The same gold wire runs through the house and the last roots. Batch each
## rigid piece separately so a moving ribbon never rebuilds its geometry.

const GOLD := Color("eba958")
const WICK := Color("ffe5a4")
const BRONZE := Color("705044")
const LACQUER := Color("41263d")


func hang(parent: Node, title: String, at := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = title
	item.mesh = bake()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenery/gouache.gdshader")
	paint.set_shader_parameter("ground", preload("res://assets/paintings/props/ground_conservatory.png"))
	paint.set_shader_parameter("wings", false)
	item.material_override = paint
	item.position = at
	parent.add_child(item)
	return item


func rosette(p: Vector3, r: float) -> void:
	for n in 2:
		var span := r - n * 0.095
		hoop(p, X * span, Z * span, 0.017, BRONZE if n else GOLD, 0.16, 64)
	for i in 7:
		var axis := Z.rotated(Y, i * TAU / 7)
		var side := axis.cross(Y)
		hoop(p + axis * r * 0.48, axis * r * 0.39, side * r * 0.15, 0.014, BRONZE)
		blade(p + axis * r * 0.5, axis * r * 0.33, side * r * 0.073, GOLD, 0.14, 0.0)


func hall() -> void:
	rosette(Y * 0.016, 2.27)
	# The house's poles carry the glass. Nothing tall between the entrance
	# and the frame of the next flower, even at the bottom of the incline.
	for z: float in [3.5, -9.5, -19.5]:
		var base := 2.0 if z < -16.0 else 0.0
		var span := PackedVector3Array()
		for i in 41:
			var t := (i - 20) / 20.0
			var crown := Vector3(t * 16.4, 12.5 - t * t * 5.2, z)
			span.append(crown)
			if i in [3, 8, 15, 25, 32, 37]:
				var lamp := crown - Y * (1.4 + 1.55 * absf(t) + 0.6 * sin(i * 9.0))
				wire([crown, lamp], 0.018, GOLD)
				bead(lamp, 0.23, 0.42, WICK if i % 2 else Color("88d4d1"), 1.2, true, 12)
				hoop(lamp, X * 0.32, Y * 0.53, 0.021, GOLD, 0.24, 24)
		wire(span, 0.105, LACQUER, 0.0, 8)
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(16.4 * side, base, z)
			var apex := Vector3(foot.x, 7.3, z)
			tube([foot, foot + Y * 0.54, foot + Y * 0.7, apex - Y, apex],
				[0.49, 0.43, 0.23, 0.19, 0.43], LACQUER, 10)
			for level: float in [0.13, 0.52, 0.68]:
				hoop(foot + Y * level, X * 0.45, Z * 0.45, 0.043, GOLD)
			for k in 21:
				var ray := X.rotated(Y, k * 2.4)
				var tip := ray * (0.6 + 0.38 * sin(k)) + Y * (0.5 + 0.42 * cos(k * 3.4))
				blade(foot + ray * 0.31, tip, ray.cross(Y) * 0.14,
					Color("98a98a") if k % 3 else Color("a26576"), 0.05, 0.86)


func rack(p: Vector3) -> void:
	var crown := p + Y * 2.05
	var post := p - Z * 0.095
	tube([post, post + Y * 0.14, post + Y * 0.28, crown - Z * 0.095],
		[0.38, 0.27, 0.07, 0.06], LACQUER, 10)
	wire([crown - Z * 0.095, crown - Y * 0.09, crown + Z * 0.16, crown + Z * 0.18 + Y * 0.11],
		0.042, GOLD)
	bead(crown + Z * 0.18 + Y * 0.11, 0.072, 0.09, WICK, 0.37)


func tapestry(p: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var foot := p + X * side * 2.51
		wire([foot, foot + Y * 3.08], 0.07, LACQUER, 0.0, 8)
		bead(foot + Y * 3.08, 0.125, 0.21, GOLD)
		for i in 4:
			var drop := foot + X * side * 0.063 * i
			wire([drop + Y * 2.94, drop + Y * (1.3 + i * 0.21)], 0.024, GOLD, 0.28)
	wire([p - X * 2.67 + Y * 2.9, p + X * 2.67 + Y * 2.9], 0.055, GOLD)


func moth() -> void:
	for sign_x: float in [-1.0, 1.0]:
		blade(Vector3.ZERO, Vector3(0.2 * sign_x, 0.09, -0.11), Z * 0.078, WICK, 2.2, 0.0)
		blade(Z * 0.05, Vector3(0.145 * sign_x, 0.06, 0.09), Z * 0.052, GOLD, 1.5, 0.0)
	bead(Vector3.ZERO, 0.037, 0.046, WICK, 2.5)


func weather() -> void:
	# A shoal of hair-fine curls. The whole shoal moves with the gust.
	for i in 45:
		var p := Vector3(10.0 * sin(i * 13.8), 1.5 * cos(i * 2.4), fposmod(i * 5.3, 15.0) - 7.5)
		p.y -= p.z * 1.2 / 5.5
		var path := PackedVector3Array()
		for j in 10:
			var d := j * 0.21
			path.append(p + Vector3(d, 0.13 * sin(i + d * 2.3), 0.25 * d))
		tube(path, [0.001, 0.006, 0.009, 0.011, 0.014, 0.016, 0.02, 0.023, 0.014, 0.002],
			Color("89bddb") if i % 3 else WICK, 4, 1.4)
		blade(path[-1], X * 0.41 + Y * 0.14, Y * 0.058, WICK, 1.8, 0.0)


func closed_eye() -> void:
	# The lake lies over the roots. The line of the eyelid and its reflection
	# join at both corners; the gold thread is unbroken until the paintings.
	var lid := PackedVector3Array()
	var reflection := PackedVector3Array()
	var sky := Color("344265")
	var lake := Color("171a3c")
	for i in 65:
		var t := (i - 32) / 32.0
		var depth := 1.0 - t * t
		var wave := Vector3(5.6 * t, 1.65 - 1.38 * depth, -0.65 + 1.2 * depth)
		lid.append(wave)
		reflection.append(Vector3(5.6 * t, 0.03, 3.3 * depth - 0.65))
		if i > 0:
			var a := reflection[i - 1]
			var b := reflection[i]
			panel(a, b, Vector3(b.x, 0.03, -1.2 * depth - 0.65), Vector3(a.x, 0.03, -1.2 * (1.0 - pow(t - 1.0 / 32.0, 2)) - 0.65), lake, 0.19)
			panel(lid[i - 1], wave, b, a, sky.lerp(lake, depth), 0.28)
		if i % 2 == 0:
			var end := Vector3(t * 0.53, -0.22 - absf(t) * 0.27, 0.49)
			blade(wave, end, X * 0.088, lake, 0.08, 0.0)
			bead(wave + Y * 0.08, 0.035, 0.049, WICK, 1.54)
	wire(lid, 0.075, GOLD, 1.22, 8)
	wire(reflection, 0.034, WICK, 0.46)
	for i in 5:
		var radius := 1.0 + i * 0.55
		hoop(Y * 0.044 + Z * 0.56, X * radius, Z * radius * 0.43, 0.013, Color("838eba"), 0.55, 48)
	# Seven concentric broken strands lift the silhouette against the sky.
	for i in 7:
		var arc := PackedVector3Array()
		for j in 57:
			var a := PI * j / 56.0
			arc.append(Vector3((5.6 + 0.23 * i) * cos(a), 1.65 + (1.05 + 0.53 * i) * sin(a), -0.69 - i * 0.29))
		wire(arc, 0.029 if i % 3 else 0.057, GOLD if i % 3 else sky, 0.26)
		bead(arc[18 + i * 4], 0.105, 0.22, WICK, 1.1, true)
