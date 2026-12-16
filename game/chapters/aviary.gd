extends Node

const Choir = preload("aviary_choir.gd")
const Liquid = preload("res://atelier/liquid.gd")
const WARM = "ffc48a"
const WATER = "71e1d1"
const HOLD = 4.6

var w
var choir
var verger: Node3D
var perch_light: OmniLight3D
var reflections: Array[Dictionary] = []
var chimes: Array[Dictionary] = []
var bell: Node3D
var bell_light: OmniLight3D
var bell_home: Vector3
var bell_pulse := 0.0
var drift := 0.0
var wire: CylinderMesh
var pad := false


func build(s) -> void:
	w = s
	pad = not Input.get_connected_joypads().is_empty()
	match s.room:
		"weir": _weir()
		"nave": _nave()
		"loft": _loft()
		"choir":
			choir = Choir.new()
			choir.build(s, _reflection, _chime)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func _weir() -> void:
	w.open(59, 20)
	w.bank(Vector3(0, 0, -3), Vector2(14, 18))
	w.bank(Vector3(0, 0, -26), Vector2(12, 10))
	w.bank(Vector3(0, 0, -54.5), Vector2(14, 21))
	w.door(Vector3(0, 0, 2), "conservatory", "The Conservatory")
	w.door(Vector3(0, 0, -61), "nave", "The Flooded Nave")
	w.checkpoint(Vector3(0, 0, -2))
	w.checkpoint(Vector3(0, 0, -23))
	w.checkpoint(Vector3(0, 0, -46))

	# The high door is visible on arrival; the return stair is under water
	# until the song ends. It cannot skip the first ascent of the Nave.
	w.bank(Vector3(5.2, 3.9, -3), Vector2(4.6, 8))
	w.door(Vector3(5.2, 3.9, -4), "choir", "The high door", true,
		"aviary_sung", "The high door opens from the choir.")
	if w.f.get("aviary_sung", false):
		w.bank(Vector3(5.2, 1.95, -9), Vector2(3.9, 3.6))
		var tracks = w.prop("footprints", Vector3(1.4, 0.025, -1), 2.6)
		tracks.rotation.x = -PI * 0.5
		w.ask(tracks, "The wet footprints", _footprints)
		w.prop("candle", Vector3(6.65, 1.95, -9), 0.75)

	verger = w.actor("verger", Vector3(-2.2, 0, -6), 2.3)
	w.ask(verger, "The Verger", _speak_verger, 3.0)
	w.light(Vector3(-2.3, 1.7, -5), WARM, 1.25, 5.0)
	_chime(Vector3(2.9, 0.85, -10.3))
	_reflection(-16.5, 9.0)
	w.glint(Vector3(0, 0.8, -14.8))
	w.glint(Vector3(0, 0.8, -18.2))
	w.foe("mask_gull", Vector3(2.6, 3.1, -27.6))
	_chime(Vector3(-3.4, 0.85, -29.4))
	_reflection(-34.25, 6.5)
	_reflection(-40.75, 6.5)
	for z in [-33, -37.5, -42]:
		w.glint(Vector3(0, 0.8, z))
	_bell(Vector3(0, 0.12, -49))
	w.glint(Vector3(0, 2.6, -49))
	w.glint(Vector3(0, 4.2, -49))
	w.foe("heron", Vector3(-1.8, 0, -54))
	_candle_cage(Vector3(2.9, 0, -57),
		"A cage with a candle and no bird. The door is open from the inside.")


func _footprints() -> void:
	w.say(["Wet footprints. Larger than yours. They go down to the weir, and they come back."])


func _speak_verger() -> void:
	w.sound("verger_bell", verger.position)
	var lines: Array
	if w.f.get("aviary_sung", false):
		if w.f.get("aviary_true", false):
			lines = ["It sang a line I had not heard since I had a mouth."]
		else:
			lines = ["It is quieter now. Quiet is not the same as mended."]
	elif not w.f.get("met_verger", false):
		w.set_flag("met_verger")
		lines = [
			"I rang the hours here. Then the weir was opened.",
			"No flood opens a weir from the inside.",
			"I tried to leave by the high door. A gull took my face for the trouble.",
		]
	else:
		lines = [
			"They sing the lamp verse wrong. On purpose. The right words are heavier than water.",
			"If you must put out a window, put out a lie. Leave the song its people.",
		]
	var speech := []
	for line in lines:
		speech.append(["Verger", line])
	w.say(speech, verger.position + Vector3.UP * 1.8)


func _nave() -> void:
	w.open(64, 21, 11.9)
	w.bank(Vector3(0, 0, -0.5), Vector2(12, 13))
	w.door(Vector3(0, 0, 2), "weir", "The Weir Stair", true)
	w.checkpoint(Vector3(0, 0, -3))
	# The stair winds to the right, then doubles back towards the perch.
	_step(-1, 1, -10.4)
	_step(1.8, 2, -15.8)
	_step(3.6, 3, -21.2)
	_step(1.4, 4, -26.6)
	w.foe("mask_gull", Vector3(4.8, 5.7, -21.2))
	w.light(Vector3(1.2, 4.4, -17), WATER, 1.3, 7)

	# A broad landing extends under the hour-bell. Missing the strike
	# puts the keeper back under the dome, with space for a standing leap.
	w.bank(Vector3(-1, 5, -33.9), Vector2(8, 9.8))
	w.checkpoint(Vector3(-1, 5, -31))
	_bell(Vector3(-1, 5.12, -36.5))
	w.glint(Vector3(-1, 7.7, -36.5))
	w.glint(Vector3(-1, 9.3, -36.5))
	w.bank(Vector3(-1.6, 8.95, -42.9), Vector2(9, 6.2))
	w.checkpoint(Vector3(-1, 8.95, -42.3))
	perch_light = _candle_cage(Vector3(-4.5, 8.95, -43.8),
		"A perch worn smooth by one bird. It sat here every hour and was never let out.")
	_step(-0.4, 9.9, -49.25)
	_step(1.1, 10.9, -54.55)
	w.foe("mask_gull", Vector3(-0.8, 13.8, -54.55))
	w.bank(Vector3(0, 11.9, -64), Vector2(13, 12))
	w.glint(Vector3(0, 12.7, -59))
	w.foe("heron", Vector3(2.9, 11.9, -61))
	w.light(Vector3(0, 14.1, -63), WARM, 1.4, 6)
	w.door(Vector3(0, 11.9, -66), "loft", "The Cage Loft")


func _step(x: float, y: float, z: float) -> void:
	w.bank(Vector3(x, y, z), Vector2(6, 4))
	w.glint(Vector3(x, y + 0.8, z))
	w.prop("candle", Vector3(x + (2.55 if x > 0 else -2.55), y, z + 1.45), 0.64)


func _loft() -> void:
	w.open(53, 21)
	w.bank(Vector3(0, 0, -3), Vector2(14, 18))
	w.bank(Vector3(0, 0, -29.5), Vector2(15, 13))
	w.bank(Vector3(0, 0, -49.6), Vector2(14, 18.8))
	w.door(Vector3(0, 0, 2), "nave", "The Flooded Nave", true)
	w.door(Vector3(0, 0, -55), "choir", "The Drowned Choir")
	w.checkpoint(Vector3(0, 0, -2))
	w.checkpoint(Vector3(0, 0, -25))
	w.checkpoint(Vector3(0, 0, -42))
	_candle_cage(Vector3(-2.6, 0, -5.5),
		"Forty cages. Every door is open from the inside. Nothing left by the doors.")
	w.foe("mask_gull", Vector3(2.4, 2.7, -8.5))
	_chime(Vector3(-3.3, 0.85, -10.4))
	_reflection(-14.75, 5.5)
	_reflection(-20.25, 5.5)
	for z in [-14, -17.5, -21]:
		w.glint(Vector3(0, 0.8, z))
	w.bank(Vector3(5.6, 2.6, -27.8), Vector2(4.2, 4.6))
	w.page(2, Vector3(5.6, 2.6, -27.8))
	w.light(Vector3(5, 3.5, -27), WARM, 1.5, 4)
	w.foe("heron", Vector3(-2, 0, -30.5))
	_chime(Vector3(3.5, 0.85, -33.4))
	_bell(Vector3(0, 0.02, -38.1), 1.25)
	w.glint(Vector3(0, 1.6, -38.1))
	w.glint(Vector3(0, 3.2, -38.1))
	w.foe("mask_gull", Vector3(-2.2, 3.1, -46))
	_candle_cage(Vector3(2.5, 0, -49.5),
		"A choir-book, swollen with water. One verse has been cut out with a keeper's knife.")


func _candle_cage(at: Vector3, line: String) -> OmniLight3D:
	var cage = w.prop("cage", at, 2.35)
	cage.rotation.y = -signf(at.x) * 0.48
	w.ask(cage, "The open cage", func(): w.say([line], at + Vector3.UP), 2.85)
	var spill := "86bbc5" if w.f.get("aviary_name_lost", false) else WARM
	return w.light(at + Vector3(0, 0.8, 0.35), spill, 1.1, 4)


# A fine fixed suspension. Only the brass below it swings.
func _hang(at: Vector3) -> void:
	if wire == null:
		wire = CylinderMesh.new()
		wire.top_radius = 0.018
		wire.bottom_radius = 0.018
		wire.height = 9
		wire.radial_segments = 6
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color("b4864b")
		brass.metallic = 0.65
		wire.material = brass
	var cord := MeshInstance3D.new()
	cord.mesh = wire
	cord.position = at + Vector3.UP * 4.5
	w.add_child(cord)


func _chime(at: Vector3) -> void:
	var item = w.prop("chime", at, 1.1)
	_hang(at + Vector3.UP * 1.05)
	var chime := {"item": item, "at": at, "cool": 0.0}
	chimes.append(chime)
	w.hit(item, _strike_chime.bind(chime))


func _strike_chime(kind: String, chime: Dictionary) -> void:
	w.sound("fruit", chime.at)
	if chime.cool <= 0:
		w.p.soot = minf(1, w.p.soot + 0.4)
		chime.cool = 5.0
	if kind == "strike" and not w.p.is_on_floor() and w.p.position.y > chime.at.y:
		w.p.bounce()


func _reflection(z: float, depth: float) -> void:
	var center := Vector3(0, 0, z)
	var floor_piece = w.bank(center, Vector2(6.6, depth), true)
	var cage = w.prop("cage", center + Vector3.UP * 4.25, 3.15)
	_hang(center + Vector3.UP * 7.35)
	var mirror = w.prop("cage", center + Vector3.DOWN * 0.3, 2.8)
	mirror.rotation.x = PI
	var target := Node3D.new()
	target.position = center + Vector3.UP * 0.55
	w.add_child(target)
	var rain := Liquid.new()
	w.add_child(rain)
	rain.prepare()
	reflections.append({
		"floor": floor_piece, "target": target, "reach": depth * 0.5 + 3.8,
		"cage": cage, "mirror": mirror, "held": 0.0, "charge": 0.0,
		"rain":rain, "phase":fposmod(z*0.241,1.0),
		"flame": w.light(center + Vector3.UP * 5.05, WARM, 1.1, 4.5),
		"pool": w.light(center + Vector3.UP * 0.5, WATER, 0.2, 4.4),
	})


func _water(dt: float, lantern: String) -> void:
	for r in reflections:
		var at: Vector3 = r.target.position
		var lit: bool = w.lit(r.target, r.reach)
		if r.held > 0:
			r.held = move_toward(r.held, HOLD if lit else 0.0, dt * (2.0 if lit else 1.0))
			if r.held <= 0:
				w.sound("thaw", at)
			elif r.held < 1.3 and w.near(at, 4.5):
				w.hint("The reflection is thawing. Hold %s on it again." % lantern, r.held / 1.3)
		else:
			var rate := 1.0 / 0.45 if lit else 0.8
			r.charge = move_toward(r.charge, 1.0 if lit else 0.0, dt * rate)
			if r.charge >= 1:
				r.held = HOLD
				r.charge = 0.0
				w.sound("freeze", at)
			elif w.near(at, r.reach):
				if w.p.soot <= 0.02:
					w.hint("Lower the lantern and let it refill.")
				else:
					w.hint("Face the reflection. Hold %s until the water holds." % lantern, r.charge)
		# Never cross the collision threshold before a full charge.
		w.art.remember(r.floor, 1.0 if r.held > 0 else r.charge * 0.57)
		var lent: float = 1.0 if r.held > 0 else r.charge
		var flash := 0.5 + 0.5 * sin(w.time * 19.0) if r.held > 0 and r.held < 1.3 else 1.0
		r.flame.light_energy = (1.2 - 0.9 * lent)*(1.0+0.064*sin(w.time*11.32+at.z))
		r.pool.light_energy = 0.18 + 1.55 * lent * flash
		var sway := sin(w.time * 1.32 + at.z) * 0.08 * (1.0 - lent)
		r.cage.rotation.z = sway
		r.cage.position.x = sin(sway) * 3.15
		r.mirror.position.x = r.cage.position.x
		r.mirror.rotation.z = -sway
		# The same light that arrests the reflection also arrests the
		# drop in midair. No visual shortcut changes the floor threshold.
		r.cage.get_node("carving/Wickfire").draft = 1.0-0.49*lent
		r.mirror.get_node("carving/Wickfire").draft = 0.75+0.48*lent
		r.phase = fposmod(r.phase+dt*(1-lent)*0.39,1.0)
		var point: Vector3 = r.cage.position+Vector3(0.29,0,0.34)
		r.rain.sample(point,Vector3(point.x,0.03,point.z),r.phase,0.097,1.14)


func _bell(at: Vector3, travel := 0.0) -> void:
	bell_home = at
	drift = travel
	bell = w.prop("bell", at, 1.24)
	bell_light = w.light(at + Vector3.UP, WATER, 0.95, 4.4)
	w.hit(bell, _ring_bell)


func _above_bell() -> bool:
	var offset: Vector3 = w.p.position - bell.position
	return not w.p.is_on_floor() and offset.y > 0.52 and offset.y < 2.8 \
		and Vector2(offset.x, offset.z).length() < 1.95


func _downstroke(kind: String) -> void:
	if kind == "strike" and _above_bell():
		_ring_bell(kind)


func _ring_bell(kind: String) -> void:
	if bell_pulse > 0.94:
		return
	bell_pulse = 1.0
	w.sound("bell_ring", bell.position)
	if kind == "strike" and _above_bell():
		w.p.bounce(13.75 if w.room == "nave" else 11.75)


func _sway_bell(dt: float, strike: String) -> void:
	# A downward blow directly over the dome has no horizontal facing.
	# Bind to the active keeper even if Stage spawns them after build.
	if not w.p.struck.is_connected(_downstroke):
		w.p.struck.connect(_downstroke)
	bell_pulse = maxf(0.0, bell_pulse - dt * 1.45)
	var swing := bell_pulse * sin((1.0 - bell_pulse) * 12.0)
	bell.position.x = bell_home.x + drift * sin(w.time * TAU / 6.4)
	bell.position.y = bell_home.y + 0.075 * sin(w.time * 1.7) - swing * 0.15
	bell.rotation.z = swing * 0.26
	bell_light.position = bell.position + Vector3.UP
	bell_light.light_energy = 0.95 + 2.1 * bell_pulse
	if perch_light and not w.f.get("aviary_name_lost", false):
		perch_light.light_energy = 1.1 + 3.6 * bell_pulse
	if w.near(bell.position, 4.8):
		w.hint("Jump over the bell. Strike with %s in the air, then leap again." % strike)


func _whisper(key: String, text: String) -> void:
	if not w.f.get(key, false):
		w.set_flag(key)
		w.note(text, 4.4)


func tick(dt: float) -> void:
	var lantern := "RT" if pad else "X"
	var strike := "X" if pad else "F"
	_water(dt, lantern)
	if bell:
		_sway_bell(dt, strike)
	for c in chimes:
		c.cool = maxf(0, c.cool - dt)
		var tilt := 0.36 * sin(c.cool * 15) * maxf(0, c.cool - 4)
		c.item.rotation.z = tilt
		c.item.position.x = c.at.x + sin(tilt)
		if c.cool <= 0 and w.near(c.at, 2.7):
			w.hint("Strike the chime with %s to refill the lantern." % strike)
	var z: float = w.p.position.z
	match w.room:
		"weir":
			verger.rotation.y = atan2(w.p.position.x - verger.position.x, z - verger.position.z)
			if z < -8 and z > -12:
				_whisper("hint_reflect", "Hold %s on a reflection. The water remembers it." % lantern)
			elif z < -20 and z > -24:
				_whisper("hint_gull", "A gull falls on the light. Raise the cloak with %s, or step aside. It is slow to rise." % ("LT" if pad else "Q"))
			elif z < -44 and z > -48:
				_whisper("hint_bell", "A drowned bell. Strike down on it with %s, in the air, and it lifts you." % strike)
			elif z < -50 and z > -53:
				_whisper("hint_heron", "The heron's neck is a drawn bow. Light holds it where it stands.")
		"nave":
			if z < -29 and z > -35:
				_whisper("hint_bell_climb", "The next ledge is past a leap. The bell is between. Strike down on it with %s, then let the moths lift you." % strike)
		"loft":
			if z < -50 and not w.f.get("aviary_sung", false):
				_whisper("hint_song", "Past this door it is singing. Listen to each window before you choose.")
		"choir":
			choir.tick(dt, pad)
