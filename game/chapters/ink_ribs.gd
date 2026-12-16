extends Node

const Writing = preload("archive_writing.gd")
const Registrar = preload("archive_registrar.gd")
const Liquid = preload("res://atelier/liquid.gd")
const DESK := Vector3(-3.4, 0, -7)
const LIBRARIAN := Vector3(-3.2, 0, -42)
const LETTER := Vector3(0, 0, -49)
const CABINET := Vector3(3.1, 0, -5)
const CHAPEL := Vector3(-3.2, 0, -11)
const HANDS := [
	["", "A memory, playing without her permission.", "hands"],
	["", "The mask first. Then the cloak. The lantern last, to keep the word in.", "hands"],
	["", "She did not make a mouth.", "hands"],
]

var w
var writing: Writing
var registrar: Registrar
var chimes: Array[Dictionary] = []
var candles: Array[OmniLight3D] = []
var flames: Array[Node3D] = []
var leak: Liquid
var relight := -1.0
var librarian: Node3D
var raft: StaticBody3D
var furniture: Array[MeshInstance3D] = []


func build(s) -> void:
	w = s
	var length := 64.0 if s.room == "ink" else 80.0
	s.open(length, 20)
	writing = Writing.new(w)
	match s.room:
		"ink": _ink()
		"ribs": _ribs()
	# These are ways home, not the gates to the next flower. In particular
	# a keeper who passed the chapel can still leave by the hall of record.
	s.door(Vector3(0, 0, 2), "conservatory", "The Conservatory")
	s.door(Vector3(0, 0, -length - 2), "conservatory", "The Conservatory")


func attack(kind: String) -> void:
	if kind == "sentence" and w.f.get("sentence", false):
		writing.write()


func tick(dt: float) -> void:
	if dt <= 0:
		return
	writing.tick(dt)
	_ring(dt)
	var depth: float = -w.p.global_position.z
	if w.room == "ink":
		leak.sample(Vector3(-0.328,0.344,0.311),Vector3(-0.352,-0.009,0.352),
				fposmod(w.time*0.55,1),0.027,0.162)
		_clear_view(dt)
		_read(dt, depth)
	else:
		_file(dt, depth)


func _whisper(key: String, text: String) -> void:
	if not w.f.get(key, false):
		w.set_flag(key)
		w.note(text, 4.6)


func _cinder(at: Vector3, line: String) -> void:
	var key: String = "cinder_said_" + w.room
	if not w.f.get("cinder_following", false) or w.f.get(key, false):
		return
	# A single ember marks the stretch where she offers to speak. The
	# travelling figure itself belongs to the stage, not to the chapter.
	var ember = w.prop("candle", at, 0.58)
	w.ask(ember, "Cinder", func():
		w.forget(ember)
		w.set_flag(key)
		w.say([["Cinder", line]])
	, 3.0)


func _chime(at: Vector3) -> void:
	var item = w.prop("chime", at, 1.0)
	var stem = w.prop("vine", at + Vector3.UP * 0.97, 9.0)
	stem.scale = Vector3(0.32, 1, 0.32)
	var chime := {"item": item, "at": at, "cool": 0.0, "sway": 0.0}
	chimes.append(chime)
	w.hit(item, _strike_chime.bind(chime))


func _strike_chime(kind: String, chime: Dictionary) -> void:
	w.sound("fruit", chime.at)
	chime.sway = 1.0
	if chime.cool <= 0.0:
		w.p.soot = minf(1.0, w.p.soot + 0.4)
		chime.cool = 5.0
	if kind == "strike" and not w.p.is_on_floor() and w.p.global_position.y > chime.at.y:
		w.p.bounce()


func _ring(dt: float) -> void:
	for chime in chimes:
		chime.cool = maxf(0.0, chime.cool - dt)
		chime.sway = maxf(0.0, chime.sway - dt)
		var tilt: float = sin(chime.sway * 16.0) * 0.38 * chime.sway
		chime.item.rotation.z = tilt
		chime.item.position = chime.at + Vector3(sin(tilt), 1.0 - cos(tilt), 0)
		w.art.charge(chime.item, 1.0 - chime.cool / 5.0)
		if w.near(chime.at, 2.5) and chime.cool <= 0.0:
			w.hint("Strike the chime with F to refill the lantern.")


func _clear_view(dt: float) -> void:
	# Keep the desk readable as an object of attention, but see through it
	# when the camera retreats behind it during an encounter.
	var eye: Vector3 = w.p.camera.global_position
	var waist: Vector3 = w.p.position + Vector3.UP * 0.76
	for piece in furniture:
		if piece.transparency == 0 and eye.distance_squared_to(piece.global_position)>144:
			continue
		var bounds := piece.get_aabb()
		var blocked := bounds.intersects_segment(piece.to_local(eye),piece.to_local(waist)) != null
		piece.transparency = move_toward(piece.transparency,0.87 if blocked else 0.0,dt*5.4)


func _ink() -> void:
	w.bank(Vector3(0, 0, -5), Vector2(16, 22))
	w.bank(Vector3(0, 0, -43.5), Vector2(16, 17))
	w.bank(Vector3(0, 0, -64), Vector2(14, 12))
	w.checkpoint(Vector3(0, 0, -2.5))
	w.checkpoint(Vector3(0, 0, -37))
	for at: Vector3 in [Vector3(6, 0, -1), Vector3(-6, 0, -10), Vector3(6, 0, -37),
			Vector3(-5.6, 0, -48), Vector3(5.5, 0, -65)]:
		var books = w.prop("book_stack", at, 2.25)
		books.rotation.y = -signf(at.x) * 0.68
		furniture.append(books.get_node("carving"))
	var desk = w.prop("ink_desk", DESK, 1.6)
	desk.rotation.y = 0.5
	furniture.append(desk.get_node("carving"))
	leak = Liquid.new()
	furniture.back().add_child(leak)
	leak.prepare(Color("e38842"))
	var ink := Liquid.glass(furniture.back(),Color("71332b"))
	ink.position = Vector3(-0.352,-0.024,0.352)
	ink.scale = Vector3(0.18,0.011,0.13)
	w.ask(desk, "The little desk", _desk)
	_cinder(Vector3(0.85, 0, -9.6), "She read to me from this. She always stopped before the end.")
	_chime(Vector3(-2.1, 0.75, -13.7))
	w.foe("ink_blot", Vector3(2.5, 0, -6), "ink_blot_door")
	# Keep the v1 encounter key and outcome, including already quieted desks.
	w.foe("quillback", Vector3(-4.5, 0, -12), "ink_blot_desk")
	w.foe("ink_blot", Vector3(3.4, 0, -14), "ink_blot_lip")

	writing.stroke(Vector3(-0.6, 0, -19.75), Vector2(5, 4))
	writing.stroke(Vector3(0.4, 0.8, -25.5), Vector2(5, 4))
	writing.stroke(Vector3(-0.3, 0, -31.25), Vector2(5, 4))
	writing.join_banks(-16, -17.75, 0, 0)
	writing.join_banks(-21.75, -23.5, 0, 0.8)
	writing.join_banks(-27.5, -29.25, 0.8, 0)
	writing.join_banks(-33.25, -35, 0, 0)
	writing.stroke(Vector3(6, 2.9, -26.6), Vector2(3.6, 4))
	w.page(3, Vector3(6, 2.9, -26.6))
	for at: Vector3 in [Vector3(0, 0.75, -19.75), Vector3(0, 1.55, -25.5),
			Vector3(2.4, 2, -25.5), Vector3(4, 3.6, -26), Vector3(0, 0.75, -31.25)]:
		w.glint(at)
	w.foe("ink_moth", Vector3(-2.8, 1.9, -20), "ink_moth_first")
	w.foe("ink_moth", Vector3(2.7, 2.5, -25), "ink_moth_high")
	w.foe("ink_moth", Vector3(-2.2, 2.1, -32), "ink_moth_last")

	w.foe("ink_blot", Vector3(4.3, 0, -39), "ink_blot_books")
	w.foe("ink_blot", Vector3(-4.8, 0, -39), "ink_blot_far")
	librarian = w.actor("quill_librarian", LIBRARIAN, 2.95)
	w.ask(librarian, "The Quill-Librarian", _librarian, 2.9)
	_chime(Vector3(3.4, 0.75, -42))
	w.foe("margin_hound", Vector3(1.7, 0, -45.5), "ink_hound")
	var page = w.prop("letter", LETTER, 1.72)
	w.ask(page, "The wet page", _sentence, 2.7)
	# Candlelight runs back upstream, from the letter to the smallest chair.
	for at: Vector3 in [LETTER + Vector3(1.35, 0, 0.1), LIBRARIAN + Vector3(-1.5, 0, 0),
			DESK + Vector3(1.5, 0, 0)]:
		var lamp = w.prop("candle_ink", at, 1.25)
		flames.append(lamp.get_node("carving/Wickfire"))
		var energy := 2.15 if w.f.get("sentence", false) else 1.05
		candles.append(w.light(at + Vector3(0, 1.35, 0.35), "ffab65", energy, 5))
	for z in [-15.5, -35.5, -51.5, -58.5]:
		for side in [-1, 1]:
			w.prop("candle_ink", Vector3(side * 2.4, 0, z), 0.68)
	w.light(Vector3(0, 1.5, -59), "ff9b62", 1.6, 5.0)


func _desk() -> void:
	w.say([
		"A desk, and a chair too small for whoever wrote here.",
		"The ink was spilled on purpose.",
	], DESK + Vector3.UP)


func _librarian() -> void:
	var lines := [
		["Quill-Librarian", "We keep what she crossed out. It is most of her."],
		["Quill-Librarian", "The page at the end is not ours. It was waiting for a hand like the one that wrote it."],
	]
	if w.f.get("sentence", false):
		lines = [
			["Quill-Librarian", "You write like her."],
			["Quill-Librarian", "Do not tell the tall one. She already knows."],
		]
	w.say(lines, LIBRARIAN + Vector3.UP * 2.1)


func _sentence() -> void:
	if not w.f.get("sentence", false):
		w.f.syllables = int(w.f.get("syllables", 0)) + 1
		w.set_flag("sentence")
		w.sound("shard_take", LETTER)
		relight = 0.0
	w.say([
		"The stroke is yours. It was always yours.",
		"A sentence will hold, if you write it with the moths.",
	], LETTER + Vector3.UP)


func _read(dt: float, depth: float) -> void:
	if relight >= 0.0:
		relight += dt
		for i in candles.size():
			var phase := relight - i * 0.32
			candles[i].light_energy = 1.05 + 2.55 * smoothstep(0, 0.22, phase) - 1.45 * smoothstep(0.22, 0.94, phase)
			flames[i].draft = 1.0+0.58*sin(PI*smoothstep(0,0.94,phase))
		if relight > 1.6:
			relight = -1.0
	var offset: Vector3 = w.p.global_position - LIBRARIAN
	librarian.rotation.y = lerp_angle(librarian.rotation.y, atan2(offset.x, offset.z), minf(1, dt * 5))
	if depth > 3 and depth < 7:
		_whisper("hint_blot", "A wet animal. Hold X and it may walk with you.")
	elif depth > 12 and depth < 18:
		_whisper("hint_sentence", "Hold X and the line remembers it is a floor. With the verb, Shift writes one of your own.")
	elif depth > 19 and depth < 26:
		_whisper("hint_moth", "A moth of the page. Hold X and the candles go quiet.")
	if depth > 14 and depth < 36:
		w.hint("Hold X along the line, or leap between the wet strokes.")
	elif depth > 47 and depth < 61:
		if w.f.get("sentence", false):
			w.hint("Sentence · At the edge, dash with Shift and keep walking.")
		else:
			w.hint("Listen to the wet page by the candles.")


func _ribs() -> void:
	w.bank(Vector3(0, 0, -8), Vector2(16, 28))
	w.bank(Vector3(0, 0, -38), Vector2(16, 16))
	w.bank(Vector3(0, 0, -70), Vector2(16, 32))
	w.checkpoint(Vector3(0, 0, -2.5))
	w.checkpoint(Vector3(0, 0, -32))
	w.checkpoint(Vector3(0, 0, -56.5))
	var drawer = w.prop("ribs_cabinet", CABINET, 3.45)
	drawer.rotation.y = -0.62
	w.light(CABINET + Vector3(-0.6, 2, 1), "ffb29f", 1.1, 4)
	w.ask(drawer, "The open drawer", _cabinet)
	w.prop("arch", CHAPEL + Vector3.FORWARD * 0.7, 4.6)
	var memory = w.actor("maren", CHAPEL, 2.65)
	memory.rotation.y = 0.44
	w.ask(memory, "The chapel of memory", _chapel, 3.1)
	for side in [-1, 1]:
		w.prop("candle", CHAPEL + Vector3(side * 1.45, 0, 0.25), 1.1)
	w.light(CHAPEL + Vector3(0, 2.8, 1), "ffd1a8", 2.5, 6)
	_cinder(Vector3(0.95, 0, -14), "It is warm in here. Like being held too hard.")
	w.foe("auditor", Vector3(0.5, 0, -18.8), "ribs_first_auditor")
	_chime(Vector3(-3, 0.75, -20))
	w.bank(Vector3(0, 0.65, -26), Vector2(4.6, 3.6))
	for z in [-24.9, -26, -27.1]:
		w.glint(Vector3(0, 1.4, z))

	w.foe("auditor", Vector3(-0.4, 0, -39), "ribs_second_auditor")
	w.bank(Vector3(3.8, 1.35, -34), Vector2(3.7, 3.4))
	w.bank(Vector3(6, 3.3, -38.6), Vector2(3.7, 3.8))
	w.page(4, Vector3(6, 3.3, -38.6))
	w.prop("candle", Vector3(7, 3.3, -39.6), 0.7)
	w.glint(Vector3(3.8, 2.1, -34))
	w.glint(Vector3(5, 3.9, -36.7))
	w.glint(Vector3(0, 0.8, -42))
	w.glint(Vector3(0, 0.8, -44))
	raft = w.bank(Vector3(0, 0.48, -50), Vector2(4.8, 3.8))
	_chime(Vector3(2.7, 0.75, -57.5))
	registrar = Registrar.new(w)


func _cabinet() -> void:
	w.say([
		"A drawer, left open. One shoe, the size of a hand.",
		"It is filed under weather.",
	], CABINET + Vector3.UP * 1.4)


func _chapel() -> void:
	var lines: Array = [
		"Younger hands. She builds a mask.",
		"She closes her hand on a word and will not open it.",
		"The cloak, held, and the feet kept slow. That is how a smudge is not filed.",
	]
	if not w.f.get("quiet", false):
		w.sound("span", CHAPEL)
		w.f.quiet = true
		w.f.ribs_seen = true
	if not w.f.get("hands_seen", false):
		lines.append_array(HANDS)
		w.f.hands_seen = true
	w.save()
	w.say(lines, CHAPEL + Vector3.UP * 1.65)


func _file(dt: float, depth: float) -> void:
	# StaticBody3D supplies its surface velocity to CharacterBody3D, so a
	# keeper standing still rides the drift without repositioning the player.
	var next_z: float = -50.0 + 0.85 * sin(w.time * TAU / 5.0)
	raft.constant_linear_velocity = Vector3.BACK * ((next_z - raft.position.z) / dt)
	raft.position.z = next_z
	if depth > 10 and depth < 16 and w.f.get("quiet", false):
		_whisper("hint_quiet", "Hold Q and walk slowly. What was not written is not seen.")
	elif depth > 12 and depth < 16 and not w.f.get("quiet", false):
		w.hint("A chapel waits beside the candles.")
	elif depth > 55 and depth < 61 and not w.f.get("registrar", false):
		if not w.f.get("hint_seals", false) and w.p.is_on_floor() and w.p.velocity.length() <= 6.1:
			w.f.met_ribs = true
			w.sound("letter", Vector3(0, 1, -62))
			_whisper("hint_seals", "Three seals hold the record shut. Break one, or melt it, while the eye is elsewhere.")
	elif depth > 77:
		if not w.f.get("quiet", false):
			_whisper("hint_ribs_door", "The door is filed shut. Something behind you has not been seen.")
			w.hint("The chapel is behind you. The way home is open.")
		elif not w.f.get("registrar", false):
			w.hint("The record is still sealed. The way home is open.")
	registrar.tick(dt)
