extends RefCounted

## The three heavy strokes already bear weight. The hairlines joining them
## need the lantern. Sentence lays down a separate, short-lived line.
const INK := preload("res://assets/paintings/props/ink_stroke.png")
const LIFE := 2.4
const LENGTH := 8.2
const WIDTH := 2.45

var w
var joins: Array[Dictionary] = []
var written: Array[Dictionary] = []


func _init(stage) -> void:
	w = stage


func _paint(body: StaticBody3D, size: Vector2, along: bool) -> MeshInstance3D:
	var page := PlaneMesh.new()
	page.size = Vector2(size.y, size.x) if along else size
	var dye := StandardMaterial3D.new()
	dye.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dye.albedo_texture = INK
	dye.emission_enabled = true
	dye.emission_texture = INK
	dye.emission = Color("ff9f53")
	dye.emission_energy_multiplier = 1.45
	page.material = dye
	var mark := MeshInstance3D.new()
	mark.mesh = page
	mark.position.y = 0.023
	mark.rotation.y = PI * 0.5 if along else 0.0
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mark)
	return mark


func stroke(at: Vector3, size: Vector2) -> void:
	_paint(w.bank(at, size), size, false)


func join_banks(near_z: float, far_z: float, low: float, high: float) -> void:
	var rise := high - low
	var run := near_z - far_z
	var size := Vector2(2.6, Vector2(run, rise).length())
	var at := Vector3(0, (low + high) * 0.5, (near_z + far_z) * 0.5)
	var body: StaticBody3D = w.bank(at, size, true)
	body.rotation.x = atan2(rise, run)
	var mark := _paint(body, size, true)
	mark.hide()
	joins.append({"body": body, "mark": mark, "wet": 0.0})


func write() -> void:
	var feet: Vector3 = w.p.global_position
	var heading: Vector3 = w.p.facing
	heading.y = 0.0
	if heading.is_zero_approx():
		return
	heading = heading.normalized()
	# A grounded dash covers 4.6 m. Leave enough paper ahead to run out
	# the last steps, and a little behind the heel for a dash on the lip.
	var at := feet + heading * (LENGTH * 0.5 - 0.45)
	at.y -= 0.012
	var line: Dictionary = {}
	for candidate in written:
		if candidate.life <= 0.0:
			line = candidate
			break
	if line.is_empty():
		# At most four lines overlap at the keeper's 0.74 s cooldown.
		var size := Vector2(WIDTH, LENGTH)
		var body: StaticBody3D = w.bank(at, size, true)
		line = {"body": body, "mark": _paint(body, size, true), "life": 0.0}
		written.append(line)
	line.life = LIFE
	line.body.position = at
	line.body.rotation.y = atan2(-heading.x, -heading.z)
	line.body.show()
	line.body.reset_physics_interpolation()
	line.mark.transparency = 0.0
	w.art.remember(line.body, 1.0)


func tick(dt: float) -> void:
	for seam in joins:
		var wet: float = seam.wet
		var lit: bool = w.lit(seam.body, 5.4)
		var next := 3.8 if lit else maxf(0.0, wet - dt)
		if next > 0.0 and wet <= 0.0:
			w.sound("span", seam.body.position)
		if (next > 0.0) != (wet > 0.0):
			w.art.remember(seam.body, 1.0 if next > 0.0 else 0.0)
			seam.mark.visible = next > 0.0
		seam.mark.transparency = 1.0 - smoothstep(0.0, 0.8, next)
		seam.wet = next
	for line in written:
		if line.life <= 0.0:
			continue
		line.life -= dt
		line.mark.transparency = 1.0 - smoothstep(0.0, 0.65, line.life)
		if line.life <= 0.0:
			w.art.remember(line.body, 0.0)
			line.body.hide()
