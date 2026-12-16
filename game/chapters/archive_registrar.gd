extends RefCounted

## The eye follows a line through the three cabinets. Only during notice
## can it leave that line. When the stamp starts falling the target is fixed.
enum State { SWEEP, DWELL, NOTICE, STAMP, LIFT, FOLDED }
const CABINETS := [Vector3(-3, 0, -62), Vector3(3, 0, -67), Vector3(-3, 0, -72)]
const AISLE := [Vector3(0, 0, -59), Vector3(-2, 0, -61), Vector3(2, 0, -66),
		Vector3(-2, 0, -71), Vector3(0, 0, -73.5)]
# Keep the clerk's coat out of the return door's camera line.
const CLERK := Vector3(2.8, 0, -76)
const POOL := 2.18
const DIE := 1.52
const NOTICE := 0.62
const FALL := 0.26
const RECOVER := 1.1
const GOLD := Color("ffcf77")
const RED := Color("ff5545")

var w
var clerk: Node3D
var seals: Array[Dictionary] = []
var opened := 0
var melted := 0
var state := State.SWEEP
var gaze: Vector3 = AISLE[-1]
var destination := AISLE.size() - 2
var direction := -1
var remaining := 0.0
var bow := 0.0
var lurch := 0.0

var cone: MeshInstance3D
var ring: MeshInstance3D
var beam_dye: StandardMaterial3D
var ring_dye: StandardMaterial3D
var pool: OmniLight3D
var eye: OmniLight3D
var stamp: Node3D


func _init(stage) -> void:
	w = stage
	clerk = w.actor("registrar", CLERK, 5.9)
	w.light(CLERK + Vector3(0, 3.2, 1.6), "ffb1a1", 1.5, 6)
	var closed: bool = w.f.get("registrar", false)
	for i in CABINETS.size():
		_cabinet(i, closed)
	if closed:
		state = State.FOLDED
		bow = 1.0
		_pose()
		return
	_lamp()
	_pose()


func _cabinet(index: int, closed: bool) -> void:
	var at: Vector3 = CABINETS[index]
	var yaw := -signf(at.x) * 0.62
	var normal := Vector3.BACK.rotated(Vector3.UP, yaw)
	var cabinet = w.prop("ribs_cabinet", at, 4.3)
	cabinet.rotation.y = yaw
	var key := "ribs_seal_%d" % index
	var result: String = w.f.get(key, "")
	if closed or not result.is_empty():
		opened += 1
		if result == "melted":
			melted += 1
		return
	var wax = w.prop("wax_seal", at + normal * 0.38 + Vector3.UP * 0.52, 2.65)
	wax.rotation.y = yaw
	var glow = w.light(at + normal * 0.96 + Vector3.UP * 1.3, "ff7260", 1.3, 3.7)
	var seal := {"key": key, "wax": wax, "glow": glow, "hp": 2, "sway": 0.0}
	seals.append(seal)
	w.hit(wax, _strike.bind(seal))
	w.beam(wax, "Melt the wax", 1.25, _open.bind(seal, true))


func _strike(kind: String, seal: Dictionary) -> void:
	if kind not in ["strike", "throw"] or seal.hp <= 0:
		return
	w.sound("clang", seal.wax.position)
	seal.hp -= 1
	if seal.hp == 0:
		_open(seal, false)
	else:
		seal.sway = 0.55
		w.note("The wax cracks. One more blow.", 1.5)


func _open(seal: Dictionary, by_light: bool) -> void:
	if state == State.FOLDED or not seal.wax.visible:
		return
	seal.hp = 0
	w.forget(seal.wax)
	seal.wax.hide()
	seal.glow.hide()
	w.sound("calm" if by_light else "shatter", seal.wax.position)
	w.f[seal.key] = "melted" if by_light else "broken"
	opened += 1
	if by_light:
		melted += 1
	lurch = 0.5
	if opened < CABINETS.size():
		w.save()
		w.note("Two seals remain." if opened == 1 else "One seal remains.")
		return
	# Save the last choice, the bow and its reward together. A revisit
	# restores the empty cabinets, never a second award or a pending stamp.
	state = State.FOLDED
	w.f.registrar = true
	w.f.registrar_kept = melted >= 2
	w.xp(6)
	w.reward(melted >= 2)
	w.sound("gate", CLERK)
	w.sound("bell", CLERK)
	w.note("The record is closed. It has no line for you.", 4.2)
	_pose()


func _mark(shape: Mesh, dye: StandardMaterial3D) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = dye
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mesh)
	return mesh


func _lamp() -> void:
	var shape := CylinderMesh.new()
	shape.height = 1.0
	shape.top_radius = 0.08
	shape.bottom_radius = POOL
	shape.cap_bottom = false
	shape.cap_top = false
	beam_dye = StandardMaterial3D.new()
	beam_dye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_dye.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_dye.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_dye.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone = _mark(shape, beam_dye)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.955
	rim.outer_radius = 1.0
	ring_dye = StandardMaterial3D.new()
	ring_dye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring = _mark(rim, ring_dye)
	eye = w.light(CLERK, "ffcf77", 2.8, 3.8)
	pool = w.light(gaze, "ffcf77", 3.6, 4.4)
	stamp = w.prop("stamp", gaze, 5.35)
	# A solid brass platen beneath the tall painted handle makes the
	# committed footprint legible even from the side or above.
	var face := CylinderMesh.new()
	face.top_radius = DIE * 0.82
	face.bottom_radius = DIE
	face.height = 0.24
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("a35337")
	brass.metallic = 0.72
	brass.roughness = 0.38
	var platen := MeshInstance3D.new()
	platen.mesh = face
	platen.material_override = brass
	platen.position.y = 0.12
	stamp.add_child(platen)
	stamp.hide()


func _quiet(keeper) -> bool:
	return w.f.get("quiet", false) and keeper.guarding and keeper.velocity.length() < 1.6


func reads(keeper) -> bool:
	if state == State.FOLDED or _quiet(keeper):
		return false
	var delta: Vector3 = keeper.global_position - gaze
	return delta.y >= -0.55 and delta.y < 3.0 and Vector2(delta.x, delta.z).length() <= POOL


func _sweep(dt: float) -> void:
	if state == State.SWEEP:
		var target: Vector3 = AISLE[destination]
		gaze = gaze.move_toward(target, dt * (2.85 + opened * 0.92))
		if gaze.is_equal_approx(target):
			if destination == 0 or destination == AISLE.size() - 1:
				direction *= -1
				state = State.DWELL
				remaining = 0.7
			destination += direction
	elif remaining <= 0.0:
		state = State.SWEEP
	if reads(w.p):
		state = State.NOTICE
		remaining = NOTICE
		w.sound("pear_groan", gaze)


func _follow(dt: float) -> void:
	if _quiet(w.p):
		state = State.SWEEP
		return
	var at: Vector3 = w.p.global_position
	var target := Vector3(clampf(at.x, -5, 5), 0, clampf(at.z, -74, -58))
	gaze = gaze.move_toward(target, dt * 5.6)
	w.hint("The lamp has found you. Step aside.")
	if remaining <= 0.0:
		state = State.STAMP
		remaining = FALL
		w.sound("mantis_swing", gaze)


func _stamp_down() -> void:
	state = State.LIFT
	remaining = RECOVER
	lurch = 0.4
	w.sound("clang", gaze)
	w.sound("land", gaze)
	var delta: Vector3 = w.p.global_position - gaze
	if Vector2(delta.x, delta.z).length() <= DIE and delta.y > -0.55 and delta.y < 1.9:
		w.hurt(gaze + Vector3.UP * 1.2)


func tick(dt: float) -> void:
	if bow >= 1.0:
		return
	remaining -= dt
	lurch = maxf(0, lurch - dt)
	for seal in seals:
		if seal.hp <= 0:
			continue
		seal.sway = maxf(0.0, seal.sway - dt)
		var tilt: float = sin(seal.sway * 26) * seal.sway * 0.44
		seal.wax.rotation.z = tilt + (0.16 if seal.hp == 1 else 0.0)
		seal.glow.light_energy = 2.4 if w.lit(seal.wax) else 1.2 + sin(w.time * 2.6) * 0.12
		if w.near(seal.wax.position, 4.3):
			w.hint("Hold X to melt the wax, or strike twice with F.")
	match state:
		State.SWEEP, State.DWELL: _sweep(dt)
		State.NOTICE: _follow(dt)
		State.STAMP:
			if remaining <= 0.0:
				_stamp_down()
		State.LIFT:
			if remaining <= 0.0:
				state = State.SWEEP
		State.FOLDED:
			bow = minf(1.0, bow + dt * 0.8)
	_pose()


func _pose() -> void:
	var rest := smoothstep(0, 1, bow)
	clerk.rotation.x = 0.64 * rest + sin(lurch * 16.0) * lurch * 0.105
	clerk.rotation.y = atan2(gaze.x - CLERK.x, gaze.z - CLERK.z) * (1.0 - rest)
	if state == State.FOLDED:
		if cone:
			for node in [cone, ring, eye, pool, stamp]:
				node.hide()
		return
	var charge := 0.0
	if state == State.NOTICE:
		charge = 1.0 - remaining / NOTICE
	elif state == State.STAMP or state == State.LIFT:
		charge = 1.0
	var color := GOLD.lerp(RED, clampf(charge * 2.0, 0, 1))
	eye.light_color = color
	pool.light_color = color
	eye.position = clerk.transform * Vector3(0, 5.15, 0.64)
	pool.position = gaze + Vector3.UP * 1.1
	ring_dye.albedo_color = color
	beam_dye.albedo_color = Color(color, 0.08 + charge * 0.075)
	var radius := lerpf(POOL, DIE, charge)
	ring.position = gaze + Vector3.UP * 0.045
	ring.scale = Vector3(radius, 1, radius)
	# Shear the cone along its axis: the bottom circle stays flat on the
	# floor and coincides with the gameplay disc even at grazing angles.
	var span := eye.position - gaze
	var scale_factor := radius / POOL
	cone.transform = Transform3D(Basis(Vector3.RIGHT * scale_factor, span, Vector3.BACK * scale_factor),
			gaze + span * 0.5)
	stamp.visible = state == State.STAMP or state == State.LIFT
	if state == State.STAMP:
		var t := 1.0 - remaining / FALL
		stamp.position = gaze + Vector3.UP * (8.0 * (1.0 - t * t))
	elif state == State.LIFT:
		stamp.position = gaze + Vector3.UP * (8.0 * smoothstep(0.35, 1.0, 1.0 - remaining / RECOVER))
