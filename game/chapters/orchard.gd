extends Node

const Grafts = preload("grove_grafts.gd")
const Swing = preload("grove_swing.gd")
const Stitch = preload("home_stitch.gd")
const UP := Vector3.UP
const AMBER := "f0c27a"
const GLASS := "8fe7e0"
const TERRACE := 2.2
const SHRINE := Vector3(0.65, 0, -60)
const MANTIS := Vector3(0, 0, -45)

var w
var grafts := Grafts.new()
var swings: Array[Swing] = []
var chimes: Array[Dictionary] = []
var hedges: Array[Dictionary] = []
var hearts: Array[OmniLight3D] = []
var span: StaticBody3D
var arch_stone: MeshInstance3D
var invitation: Node3D
var span_grace := 0.0
var gate: StaticBody3D
var grille: Array[Node3D] = []
var moths: Array[Node3D] = []
var shrine_light: OmniLight3D
var into_cloak := 0.0
var pad := false
var next_whisper := 0.0


func build(s) -> void:
	w = s
	pad = not Input.get_connected_joypads().is_empty()
	match s.room:
		"descent": _descent()
		"glade": _glade()
		"tombs": _tombs()
	grafts.hang(s, s.room)
	grafts = null


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


# Positive distances into the picture. The intervals double as a ledger
# of takeoffs, clear gaps, and the space to slow down on the other side.
func _bank(start: float, end: float, x: float, y: float, width: float) -> void:
	w.bank(Vector3(x, y, -(start + end) * 0.5), Vector2(width, end - start))


func _descent() -> void:
	w.open(84, 19, -1.6)
	_bank(-6, 13, 0, 0, 12)
	_bank(13, 22, -1, 0, 10)
	_bank(6, 10, -4.4, 1.1, 3.5)
	_bank(24.45, 32, 0.8, -0.65, 8)
	span = w.bank(Vector3(0, -0.65, -35.8), Vector2(5.6, 7.6), true)
	_bank(39.6, 59, 1, -0.65, 12)
	_bank(54, 59, -3.4, 0.12, 4.2)
	_bank(61.25, 67, -1.45, -1.25, 7.5)
	_bank(69.35, 90, 0, -1.6, 13)
	w.door(Vector3(0, 0, 2), "conservatory", "The Conservatory")
	w.door(Vector3(0, -1.6, -86), "glade", "Wickling Glade")
	w.checkpoint(Vector3(0, 0, -18.5))
	w.checkpoint(Vector3(0, -0.65, -28))
	w.checkpoint(Vector3(0, -0.65, -42))
	w.checkpoint(Vector3(0, -0.65, -56.5))
	w.checkpoint(Vector3(0, -1.6, -71.5))
	grafts.cradle(Vector3(-4.4, 1.1, -8), -1)
	_chime(Vector3(0.95, 0.77, -8.8), 7.2)
	w.foe("snuff_beetle", Vector3(-2.4, 0, -14.5))
	# The arch and the stone are the same drawing. Its two lanterns
	# answer in unison, whichever way the keeper walks into the light.
	var arch = w.prop("arch", span.position, 6.6)
	arch.scale.x = 1.62
	arch_stone = arch.get_node_or_null(^"carving")
	for side: float in [-1.0, 1.0]:
		var mark := span.position + Vector3(side * 2.1, 2.6, 0)
		w.prop("lantern", mark, 0.93)
		hearts.append(w.light(mark + UP * 0.32, GLASS, 0.24, 5.5))
	w.foe("husk_moth", Vector3(5, -0.65, -46))
	w.foe("wickling", Vector3(-0.6, -0.65, -51))
	_chime(Vector3(-2.75, -0.47, -64), -6.6)
	w.foe("wickling", Vector3(3.5, -1.6, -74))
	w.foe("wickling", Vector3(-2, -1.6, -78))
	for at: Vector3 in [Vector3(-3.65, 1.88, -7), Vector3(-4.5, 1.88, -9),
			Vector3(0, 1.74, -23.2), Vector3(0, 0.15, -35.8),
			Vector3(-2.35, 0.92, -55), Vector3(-3, 0.92, -57.4),
			Vector3(-0.65, 0.95, -60.2), Vector3(-0.9, -0.45, -64), Vector3(0, 0.56, -68.2)]:
		w.glint(at)
	if w.f.get("cinder_following", false) and not w.f.get("cinder_said_story", false):
		invitation = _moth()
		invitation.hide()
		w.ask(invitation, "Cinder", _home)


func _home() -> void:
	w.forget(invitation)
	invitation.queue_free()
	invitation = null
	w.set_flag("cinder_said_story")
	w.say([["Cinder", "You smell like the story."]])


func _glade() -> void:
	w.open(100, 23)
	_bank(-6, 15, 0, 0, 14)
	_bank(15, 25, -1, 0, 13)
	_bank(18, 23, -5.25, 1.1, 4.8)
	_bank(25, 32, 0, 0, 6)
	_bank(32, 39, 1.15, 0, 7)
	_bank(49, 59, 0, 0, 9)
	_bank(69, 78, -1.4, 0, 9)
	_bank(78, 90, 0, 0, 15)
	_bank(82, 89, 4, 1.1, 5)
	_bank(82.5, 88, 8.8, 3.35, 4.6)
	_bank(90, 95, -0.6, 0, 6)
	_bank(95, 106, 0, 0, 12)
	w.door(Vector3(0, 0, 2), "descent", "The Descent", true)
	w.door(Vector3(0, 0, -102), "tombs", "Tomb Row")
	w.checkpoint(Vector3(1.15, 0, -34.6))
	w.checkpoint(Vector3(0, 0, -54))
	w.checkpoint(Vector3(-1.4, 0, -73))
	w.foe("wickling", Vector3(1.7, 0, -8))
	w.foe("wickling", Vector3(-1.4, 0, -16))
	w.foe("husk_moth", Vector3(-5.4, 1.1, -21))
	_chime(Vector3(-4.35, 1.86, -20.5), -8.8)
	_thorns(Vector3(0, 0, -28.5))
	_swing(Vector3(1.15, 0, -37.8), Vector3(1.15, 0, -50.2), 7.1)
	_swing(Vector3(-1.4, 0, -57.8), Vector3(-1.4, 0, -70.2), -8.3)
	w.foe("wickling", Vector3(1.6, 0, -77))
	w.foe("snuff_beetle", Vector3(-4, 0, -81))
	w.foe("wickling", Vector3(-1, 0, -86))
	# An aerial chime strike reaches this root now; moths reach it later.
	_chime(Vector3(5.05, 1.86, -85.2), 12.5, true)
	grafts.cradle(Vector3(8.8, 3.35, -85.25), 1)
	w.page(1, Vector3(8.8, 3.35, -85.25))
	w.light(Vector3(8.8, 4.7, -85), AMBER, 1.8, 5.4)
	_thorns(Vector3(-0.6, 0, -92.5))
	for at: Vector3 in [Vector3(-3.6, 1.94, -19), Vector3(-4.8, 2.1, -20.5),
			Vector3(-6, 1.94, -22), Vector3(1.15, 0.8, -37), Vector3(1.15, 0.6, -44),
			Vector3(0.8, 0.8, -51.8), Vector3(-1, 0.8, -56.4), Vector3(-1.4, 0.6, -64),
			Vector3(-1.4, 0.8, -70.6), Vector3(2.4, 1.9, -83.5),
			Vector3(4.4, 1.9, -85.2), Vector3(6.85, 4.15, -85.2)]:
		w.glint(at)


func _tombs() -> void:
	w.open(84, 34, TERRACE)
	_bank(-6, 21, 0, 0, 13)
	_bank(21, 27, 1, 0, 6)
	_bank(27, 37, 0.5, 0, 11)
	_bank(37, 53, 0, 0, 16)
	_bank(53, 65, 0, 0, 9)
	_bank(65, 90, 0, TERRACE, 11)
	_bank(70, 76, -5.8, 3.35, 4.6)
	_bank(70, 78, 13.3, 7.1, 6.6)
	w.door(Vector3(0, 0, 2), "glade", "Wickling Glade", true)
	w.door(Vector3(0, TERRACE, -86), "bridge", "The Bridge That Forgets", false,
		"moth_burst", "The moths are waiting below the terrace.")
	w.checkpoint(Vector3(0, 0, -3))
	w.checkpoint(Vector3(0, 0, -18.6))
	w.checkpoint(Vector3(0, 0, -35.4))
	w.checkpoint(Vector3(0, TERRACE, -68))
	_tomb(Vector3(4.25, 0, -4.2), 2.83, false)
	_tomb(Vector3(-3.15, 0, -9.4), 3.45, true)
	_tomb(Vector3(4.25, 0, -16.5), 2.44, false)
	w.foe("wickling", Vector3(1.25, 0, -13))
	_chime(Vector3(-1.6, 0.76, -16.6), -8)
	_thorns(Vector3(1, 0, -24))
	w.foe("snuff_beetle", Vector3(2.75, 0, -30))
	grafts.inlay(MANTIS, 5.82, 16)
	grafts.inlay(MANTIS, 1.73, 8)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var bell := MANTIS + Vector3(side * 7.45, 1.7 + absf(i - 1) * 0.78, (i - 1) * 5.8)
			w.prop("bell", bell, 1.8)
			grafts.pendant(bell + UP * 1.75, 10.6 * side, 0)
	w.foe("mantis", MANTIS, "mantis_defeated")
	_bell_gate()
	w.foe("husk_moth", Vector3(-3.1, 0, -57.25))
	_shrine()
	grafts.cradle(Vector3(-5.8, 3.35, -73), -1)
	grafts.cradle(Vector3(13.3, 7.1, -74), 1)
	_syllable("shard_tombs", Vector3(-5.8, 3.35, -73))
	_syllable("shard_high", Vector3(13.3, 7.1, -74))
	_swing(Vector3(4, TERRACE, -74), Vector3(11.2, 7.1, -74), 17.9, true)
	w.foe("wickling", Vector3(-1.75, TERRACE, -80.4))
	for at: Vector3 in [Vector3(1, 1.97, -23.1), Vector3(1, 2.12, -24),
			Vector3(1, 1.97, -24.9), Vector3(0, 1.76, -64.1), Vector3(0, 3, -65.9),
			Vector3(-2, 3, -71.3), Vector3(-4.1, 4.15, -72.3), Vector3(3.45, 3, -74)]:
		w.glint(at)


func _tomb(at: Vector3, height: float, dark: bool) -> void:
	grafts.memorial(at, height, dark)
	var base := at + UP * 0.46
	grafts.pendant(base + UP * (height - 0.08), signf(at.x) * 8.75, 0)
	var fruit = w.prop("fruit_dark" if dark else "fruit", base, height)
	hearts.append(w.light(base + UP + Vector3.BACK * 0.82, "ff9465" if dark else GLASS, 1.1, 4.3))
	if dark:
		w.ask(fruit, "The scratched fruit", func():
			w.say(["The keeper's mark is scratched away. Something inside is counting."], base + UP)
		, 3.35)


func _bell_gate() -> void:
	var closed: bool = not w.f.get("mantis_defeated", false)
	gate = StaticBody3D.new()
	gate.position = Vector3(0, 0, -54.55)
	gate.collision_layer = 1 if closed else 0
	var box := BoxShape3D.new()
	box.size = Vector3(17, 6.5, 0.75)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	gate.add_child(shape)
	w.add_child(gate)
	for i in range(-3, 4):
		var bar = w.prop("gate", gate.position + Vector3.RIGHT * i * 1.58, 4.7 + absf(i) * 0.53)
		grille.append(bar)
		bar.scale.y = 1.0 if closed else 0.045
	if not closed:
		_folded_bell()


func _folded_bell() -> void:
	w.prop("bell", MANTIS, 1.18)
	w.light(MANTIS + UP * 1.25, AMBER, 1.15, 4.1)


func _moth() -> MeshInstance3D:
	# The same gold moths that traced the way out of the hall.
	var silk := Stitch.new()
	silk.moth()
	return silk.hang(self, "CloakMoth", SHRINE + UP * 1.65)


func _shrine() -> void:
	grafts.altar(SHRINE)
	var stone = w.prop("flower", SHRINE + UP * 0.84, 0.9)
	stone.rotation.x = -PI * 0.5
	stone.position.z += 0.45
	w.ask(stone, "The moths", _receive, 3.05)
	shrine_light = w.light(SHRINE + UP * 1.55, "d8c2ff", 2.1, 5.5)
	if not w.f.get("moth_burst", false):
		for i in 3:
			moths.append(_moth())


func _receive() -> void:
	if w.f.get("moth_burst", false):
		w.say(["They are already in the cloak."], SHRINE + UP)
	elif not w.f.get("mantis_defeated", false):
		w.say(["The bell has not fallen."])
	else:
		w.set_flag("moth_burst")
		w.sound("burst", SHRINE)
		w.sound("flutter", SHRINE)
		w.say(["They go into the cloak. The air will hold you a second time."], SHRINE + UP * 1.55)


func _syllable(key: String, at: Vector3) -> void:
	var mark = w.prop("flower", at, 0.54)
	var shard = w.prop("shard", at + UP * 0.68, 0.74)
	var lamp = w.light(at + UP * 1.16, AMBER, 2.4, 4.4)
	shard.visible = not w.f.get(key, false)
	lamp.visible = shard.visible
	w.ask(mark, "The amber flower", func():
		if w.f.get(key, false):
			w.say(["The loom already holds it."], at + UP)
			return
		if key == "shard_high" and not w.f.get("pendulum", false):
			w.note("The ring has not answered the lantern.")
			return
		if w.p.global_position.y < at.y - 0.2:
			w.note("Leap onto the root.")
			return
		w.f["syllables"] = int(w.f.get("syllables", 0)) + 1
		w.set_flag(key)
		w.sound("shard_take", at)
		shard.hide()
		lamp.hide()
		w.say(["A second syllable. Higher than the first." if key == "shard_high" else
			"A syllable, still warm."], at + UP)
	, 2.12)


func _swing(a: Vector3, b: Vector3, trunk_x: float, ring := false) -> void:
	var rope := Swing.new(w, a, b, ring)
	swings.append(rope)
	grafts.bough(rope.crown, trunk_x, a.y)
	grafts.inlay(a, 0.66, 5)
	grafts.inlay(b, 0.66, 5)


func _chime(at: Vector3, trunk_x: float, page_root := false) -> void:
	var glass = w.prop("chime", at, 1.07)
	grafts.pendant(at + UP * 1.02, trunk_x, at.y - 0.76)
	var chime := {"node": glass, "at": at, "last": -6.0, "fed": -6.0, "root": page_root,
		"pool": w.light(at + UP * 0.32, AMBER, 1.1, 4.1)}
	chimes.append(chime)
	if w.f.get("cinder_following", false):
		hearts.append(chime.pool)
	w.hit(glass, _ring.bind(chime), 2.78)


func _ring(kind: String, chime: Dictionary) -> void:
	if w.time - chime.last < 0.06:
		return
	w.sound("fruit", chime.at)
	chime.last = w.time
	if w.time - chime.fed >= 5.0:
		w.p.soot = minf(1.0, w.p.soot + 0.4)
		chime.fed = w.time
	if kind == "strike" and not w.p.is_on_floor() and w.p.global_position.y > chime.at.y - 0.3:
		w.p.bounce(10.55)


func _downstroke(kind: String) -> void:
	# Directly above the fruit there is no horizontal facing to aim with.
	if kind != "strike" or w.p.is_on_floor():
		return
	for c in chimes:
		var gap: Vector3 = w.p.global_position - c.at
		if gap.y > 0 and gap.y < 2.1 and Vector2(gap.x, gap.z).length() < 1.34:
			_ring(kind, c)


func _thorns(at: Vector3) -> void:
	var hedge := {"at": at, "open": -1.0, "shoots": [], "buds": []}
	hedges.append(hedge)
	for i in range(-2, 3):
		var shoot = w.prop("gate", at + Vector3.RIGHT * i * 1.24, 1.86 + absf(i) * 0.19)
		shoot.scale.x = 1.64
		shoot.rotation.z = -i * 0.08
		hedge.shoots.append(shoot)
		if i % 2 == 0:
			# Hide the beam target (and its prompt) while the roots are down.
			var bud := Node3D.new()
			bud.position = shoot.position + UP * 0.64
			add_child(bud)
			hedge.buds.append(bud)
			w.beam(bud, "Hold the lantern on the thorns.", 0.62, _withdraw.bind(hedge), 4.65)


func _withdraw(hedge: Dictionary) -> void:
	if hedge.open <= w.time:
		w.sound("thaw", hedge.at)
	hedge.open = w.time + 4.0


func tick(dt: float) -> void:
	var d: float = -w.p.global_position.z
	var jump := "A" if pad else "Space"
	var lantern := "RT" if pad else "X"
	var strike := "X" if pad else "F"
	if not w.p.struck.is_connected(_downstroke):
		w.p.struck.connect(_downstroke)
	_breathe()
	_chimes(strike)
	_brambles(dt, lantern)
	if w.busy():
		return
	match w.room:
		"descent": _crossing(dt, d, lantern)
		"glade", "tombs":
			var free := true
			for rope in swings:
				if rope.riding:
					free = false
			for rope in swings:
				rope.tick(w, dt, jump, free)
				if rope.riding:
					free = false
			if w.room == "tombs":
				_bell_garden(dt, d, jump)
	if w.p.is_on_floor():
		_teach(d, jump, lantern, strike)


func _breathe() -> void:
	if not w.f.get("cinder_following", false):
		return
	var pulse := pow(maxf(0.0, sin(w.time * 4.4)), 3.0)
	for light in hearts:
		light.light_energy = 1.12 + 1.45 * pulse


func _crossing(dt: float, d: float, lantern: String) -> void:
	var p: Vector3 = w.p.global_position
	var inside := absf(p.x) <= 2.95 and d >= 32.0 and d <= 39.6
	var approach := absf(p.x) < 4.5 and d > 27.4 and d < 44.2
	var toward: bool = w.p.facing.z * signf(d - 35.8) > 0.3
	var lit: bool = w.f.get("cinder_following", false) or (
		w.p.aiming and p.y > -0.73 and (inside or (approach and toward)))
	if lit:
		if span_grace <= 0.0:
			w.sound("span", span.position)
		span_grace = 0.42
	else:
		span_grace = maxf(0.0, span_grace - dt)
	w.art.remember(span, 1.0 if span_grace > 0.0 else 0.0)
	if arch_stone:
		arch_stone.set_instance_shader_parameter(&"weight", 1.0 if span_grace > 0.0 else 0.0)
	if not w.f.get("cinder_following", false):
		for lamp in hearts:
			lamp.light_energy = 2.25 if lit else 0.24
		if approach:
			# At lantern pace, a metre of stone takes about .074 oil.
			var distance := 3.8 + absf(d - 35.8)
			if w.p.soot < 0.074 * distance and not inside:
				w.hint("Let the lantern rest. The light will come back.")
			else:
				w.hint("Face the arch. Hold %s as you walk across." % lantern)
	elif d >= 2 and d < 17:
		w.hint("The Conservatory is through the arch at the head of the path.")
	if invitation:
		invitation.visible = d >= 2.0 and d <= 16.0
		invitation.position = p - w.p.facing * 1.1 + UP * (1.4 + 0.16 * sin(w.time * 3.1))
		invitation.scale.y = 0.66 + 0.52 * sin(w.time * 18)


func _chimes(strike: String) -> void:
	for c in chimes:
		var age: float = w.time - c.last
		var sway := sin(8.0 * age) * exp(-1.5 * age) * 0.47 + 0.026 * sin(w.time * 1.1)
		c.node.rotation.z = sway
		c.node.position = c.at + UP * 1.02 - UP.rotated(Vector3.BACK, sway) * 1.02
		if not w.f.get("cinder_following", false):
			c.pool.light_energy = 0.32 + 0.8 * clampf((w.time - c.fed) / 5.0, 0, 1) + 2.6 * exp(-age * 3.0)
		if w.near(c.at, 3.25):
			if c.root:
				w.hint("Leap above the chime. Strike with %s in the air to reach the page." % strike)
			else:
				w.hint("Press %s to ring it." % strike)


func _brambles(dt: float, lantern: String) -> void:
	for hedge in hedges:
		var at: Vector3 = hedge.at
		var p: Vector3 = w.p.global_position - at
		var touching := absf(p.z) < 0.59 and absf(p.x) < 3.27 and p.y > -0.32 and p.y < 1.32
		var open: bool = hedge.open > w.time
		for bud: Node3D in hedge.buds:
			bud.visible = not open
		for shoot: Node3D in hedge.shoots:
			shoot.scale.y = move_toward(shoot.scale.y, 0.09 if open else 1.0, dt * 4.5)
		if open:
			if touching:
				hedge.open = maxf(hedge.open, w.time + 0.45)
		elif touching:
			w.hurt(at + Vector3.RIGHT * p.x)
		elif absf(p.z) < 5.8 and absf(p.x) < 4.0:
			w.hint("Hold %s on the thorns until they draw back." % lantern)


func _bell_garden(dt: float, d: float, jump: String) -> void:
	if w.f.get("mantis_defeated", false):
		if gate.collision_layer != 0:
			gate.collision_layer = 0
			w.sound("gate", gate.position)
			_folded_bell()
		for bar in grille:
			bar.scale.y = move_toward(bar.scale.y, 0.045, dt * 1.25)
	elif d > 49:
		w.hint("The bell holds the gate shut.")
	var given: bool = w.f.get("moth_burst", false)
	if given:
		into_cloak = minf(1.0, into_cloak + dt / 0.55)
	shrine_light.light_energy = (2.1 + 0.34 * sin(w.time * 3.0)) * (1.0 - into_cloak)
	for i in moths.size():
		var angle: float = w.time * 1.45 + i * TAU / 3.0
		var pos := SHRINE + Vector3(cos(angle) * 0.73, 1.65 + sin(1.8 * angle) * 0.28, sin(angle) * 0.62)
		moths[i].position = pos.lerp(w.p.global_position + UP, into_cloak * into_cloak)
		moths[i].rotation.y = angle
		moths[i].scale.y = 0.72 + 0.58 * sin(18.0 * w.time + i)
		moths[i].visible = into_cloak < 1.0
	if d > 55.0 and d < 65.0 and w.f.get("mantis_defeated", false):
		if not given:
			w.hint("Listen to the moths on the stone.")
		elif d > 61.0:
			w.hint("Hold %s to leap. Near the top, press and hold it again." % jump)


func _whisper(key: String, line: String) -> void:
	if w.time < next_whisper or w.f.get(key, false):
		return
	next_whisper = w.time + 1.15
	w.set_flag(key)
	w.note(line, 3.6)


func _teach(d: float, jump: String, lantern: String, strike: String) -> void:
	var guard := "LT" if pad else "Q"
	match w.room:
		"descent":
			if w.f.get("cinder_following", false):
				return
			if d < 4:
				_whisper("hint_grove", "Move with the left stick. Turn with the right. Follow the glints." if pad else
					"Move with WASD. Turn with the mouse. Follow the glints.")
			elif d < 10:
				_whisper("hint_strike", "Press %s. This fruit rings." % strike)
			elif d < 16:
				_whisper("hint_armour", "Armour. The cloak turns it over, or come down on it from above.")
			elif d < 22.3:
				_whisper("hint_leap", "Leap with %s, and hold it. The cloak carries you across." % jump)
				w.hint("Run to the lip. Hold %s to leap across." % jump)
			elif d < 32:
				_whisper("hint_hold", "Hold %s. The light changes what it touches." % lantern)
			elif d > 39 and d < 46:
				_whisper("hint_light", "Hold %s on them. Light quiets them." % lantern)
			elif d >= 46 and d < 54:
				_whisper("hint_guard", "Hold %s. The cloak catches a blow. %s throws a shard of light." % [
					guard, "B" if pad else "R"])
			elif d >= 54 and d < 70:
				w.hint("Leap to the root, then to the far bank. Hold %s." % jump)
		"glade":
			if d > 19 and d < 28:
				_whisper("hint_thorns", "Hold %s on the thorns until they draw back." % lantern)
			elif d > 30 and d < 39:
				_whisper("hint_vine", "The vine swings onto the edge. Leap into it with %s. It will catch you. Leap again to let go." % jump)
		"tombs":
			if d > 34 and d < 45 and not w.f.get("mantis_defeated", false):
				_whisper("hint_mantis", "This one does not quiet. Hold %s to catch the blow, or strike." % guard)
			elif d > 57 and d < 65 and w.f.get("moth_burst", false):
				_whisper("hint_burst", "While you are in the air, press %s. The moths lift you a second time." % jump)
			elif d > 68 and d < 78 and w.f.get("pendulum", false):
				_whisper("hint_high_ring", "Leap near a ring of gold. The lantern will catch it. Leap again to let go.")
