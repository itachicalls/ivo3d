extends Node

## Both flowers open onto the hall. Only the loom decides what opens next.
const Duet = preload("stage_duet.gd")
const INK = preload("res://assets/paintings/props/ink_stroke.png")
const MARK := Vector3(0, 0, -48)
const ROAD_START := -17.0
const ROAD_END := -36.0
const PARRY := "Keep the lantern lit and raise the cloak. Catch the line. Do not answer it."
const LEND := "Listen. What you lend is gone until the room is done. That is the point."
const DRAFT := "She is not a foe either. Hold the cloak when she reaches for you, then hold the lantern on her."

var w
var salt: bool
var duet: Duet
var cinder_offer: Node3D
var asker: Node3D
var road: StaticBody3D
var strokes: Array[MeshInstance3D] = []
var writing := 0.0
var last_line := ""
var focus_at: Vector3


func build(s) -> void:
	w = s
	salt = s.room == "salt"
	s.open(60.0, 20.0)
	s.bank(Vector3(0, 0, -6), Vector2(15, 22))
	s.bank(Vector3(0, 0, -50.5), Vector2(16, 29))
	s.checkpoint(Vector3(0, 0, -2))
	s.checkpoint(Vector3(0, 0, -38.2))
	s.door(Vector3(0, 0, 2), "conservatory", "The Conservatory")
	if salt:
		_wings()
	else:
		_nursery()
	duet = Duet.new()
	add_child(duet)
	duet.resolved.connect(_resolve)
	duet.place(w, MARK)
	if duet.done:
		_aftermath()


func _wings() -> void:
	var rack = w.prop("salt_rack", Vector3(-3.6, 0, -6), 2.7)
	rack.rotation.y = 0.54
	w.light(rack.position + Vector3(0.6, 2.2, 0.9), "f0a14a", 1.4, 4.2)
	w.ask(rack, "The costume rack", func():
		w.say([
			"Five small cloaks. Each one nearer to finished.",
			"The sixth hanger is empty. You are wearing it.",
		], rack.position + Vector3.UP * 1.4))
	# A stepping stone in the first cut, then a running leap over the second.
	w.bank(Vector3(0, 0.95, -21), Vector2(4.6, 3.6))
	w.bank(Vector3(0, 0, -28.9), Vector2(14, 7.8))
	for at in [Vector3(1.4, 0, -9), Vector3(-1, 0, -14), Vector3(-1.4, 0, -29)]:
		w.foe("salt_mannequin", at)
	for i in range(-1, 2):
		w.glint(Vector3(0, 2.15 - absf(i) * 0.22, -21 + i * 1.25))
	for z in [-33.6, -35.0]:
		w.glint(Vector3(0, 1.8, z))
	_page_shelf(Vector3(3.5, 1.2, -26.6), Vector3(5.3, 2.45, -30.6), 5)

	var ghost = w.prop("salt_ghostlight", Vector3(-2.8, 0, -40), 3.2)
	w.light(ghost.position + Vector3.UP * 2.6, "ffd9a0", 2.8, 5.5)
	w.ask(ghost, "The ghost light", func():
		w.say([
			"A lamp left burning on an empty stage.",
			"So the ones who never went on can find their marks.",
		], ghost.position + Vector3.UP * 2.1))
	# The overhead isolate is aimed at four fifths of the room's length.
	for side in [-1, 1]:
		for i in 7:
			var angle := 0.48 + i * 0.36
			var foot := MARK + Vector3(side * sin(angle), 0, cos(angle)) * 6.25
			w.prop("candle", foot, 0.35 + 0.12 * (i % 2))
			if i == 3:
				w.light(foot + Vector3.UP * 0.6, "ffac58", 1.8, 4.0)
	w.door(Vector3(0, 0, -62), "conservatory", "The Conservatory",
			false, "parry", "The scene is still standing.")


func _nursery() -> void:
	var crib = w.prop("nursery_crib", Vector3(-3.3, 0, -5), 2.9)
	crib.rotation.y = 0.6
	w.light(crib.position + Vector3.UP * 2.3, "f0d0a0", 1.7, 4.4)
	w.ask(crib, "The crib", func():
		w.say([
			"A crib. The mobile is moths, cut from a page.",
			"It was wound once. It is still turning.",
		], crib.position + Vector3.UP * 2))
	w.foe("borrower", Vector3(-0.6, 0, -9))
	_page_shelf(Vector3(3.5, 1.2, -10), Vector3(5.3, 2.45, -14), 6)
	asker = w.actor("borrower", Vector3(-1.45, 0, -15.4), 1.48)
	w.light(asker.position + Vector3.UP * 1.65, "ffd99d", 1.8, 3.4)
	w.ask(asker, "The one who asks", func():
		w.say([
			"It takes the second leap.",
			"For a while, the air will not hold you. The road will.",
		], asker.position + Vector3.UP, _lend))
	# Lend lasts. Its cost only lasts for the visit on which it was paid.
	if w.f.get("lend", false):
		_make_road(false)
	var horse = w.prop("nursery_horse", Vector3(3.2, 0, -56.8), 2.3)
	horse.rotation.y = -0.52
	w.light(horse.position + Vector3.UP * 2.0, "f0d0a0", 1.45, 4.2)
	w.ask(horse, "The rocking horse", func():
		w.say([
			"A horse with no face yet.",
			"Someone put the brush down at evening, and it is still evening.",
		], horse.position + Vector3.UP * 1.3))
	_nursery_gate()
	w.door(Vector3(0, 0, -62), "conservatory", "The Conservatory",
			false, "nursery_settled", "The road must be given and the Draft settled.")


func _page_shelf(lower: Vector3, upper: Vector3, index: int) -> void:
	# Both are below the 1.55 m single-leap apex, including on the walk back.
	w.bank(lower, Vector2(3.2, 3))
	w.bank(upper, Vector2(3.3, 3.1))
	w.page(index, upper)


func _nursery_gate() -> void:
	w.f["nursery_settled"] = w.f.get("lend", false) and w.f.get("draft_done", false)


func _lend() -> void:
	if w.f.get("lent_burst", false):
		return
	w.f["lent_burst"] = true
	w.f["lend"] = true
	_nursery_gate()
	_make_road(true)
	w.sound("span", asker.position)
	w.save()


func _make_road(animate: bool) -> void:
	if road:
		return
	# The whole surface bears weight immediately; only the handwriting lags.
	var length := ROAD_START - ROAD_END
	road = w.bank(Vector3(0, 0, ROAD_START - length * 0.5), Vector2(4.6, length))
	road.add_to_group("lent_path")
	for i in 3:
		var z := ROAD_START - (i + 0.5) * length / 3.0
		var ink := _ink(Vector3(0, 0, z), Vector2(length / 3.0 + 0.8, 4.4))
		ink.rotation.y = PI * (0.5 if i != 1 else -0.5)
		ink.transparency = 1.0 if animate else 0.0
		strokes.append(ink)
	writing = 0.0 if animate else 1.1


func _ink(at: Vector3, extent: Vector2) -> MeshInstance3D:
	var paper := PlaneMesh.new()
	paper.size = extent
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = INK
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color("675573")
	paper.material = paint
	var mark := MeshInstance3D.new()
	mark.mesh = paper
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = at + Vector3.UP * 0.018
	add_child(mark)
	return mark


func _resolve(kept: bool) -> void:
	# Set the outcome before either XP grant can save the run.
	if salt:
		w.f["parry"] = true
		w.f["rehearsal_kept"] = kept
		last_line = "The scene breaks. The mouth was never yours."
	else:
		w.f["draft_done"] = true
		w.f["draft_kept"] = kept
		_nursery_gate()
		if not kept:
			last_line = "A smudge of graphite where she stood. It is still warm."
	focus_at = duet.body.position + Vector3.UP * (1.2 if salt else 0.1)
	_aftermath()
	w.xp(6 if salt else 8)
	w.reward(kept)


func _aftermath() -> void:
	if salt:
		return
	if w.f.get("draft_kept", false):
		w.ask(duet.body, "The Draft", _ask_draft, 3.0)
	else:
		var smudge := _ink(duet.body.position, Vector2(3.5, 2.3))
		smudge.rotation.y = -0.4


func _ask_draft() -> void:
	if not w.f.get("cinder_kind", false):
		w.set_flag("cinder_kind")
	w.say([
		["The Draft", "Why was she allowed to finish?"],
		["The Draft", "There is no answer that will do."],
		["The Draft", "Leave me the road. I will stand where I choose."],
	], duet.body.position + Vector3.UP * 1.8)


func _offer_cinder() -> void:
	if not w.f.get("cinder_following", false) or w.f.get("cinder_said_" + w.room, false):
		return
	if not cinder_offer:
		# Main owns the walking child. Only her pending listen follows us here.
		cinder_offer = Node3D.new()
		add_child(cinder_offer)
		w.ask(cinder_offer, "Cinder", _ask_cinder)
	# E prompts outrank combat hints. Keep the offer pending, but let the
	# attack tells and the Draft's short recovery take the foreground.
	# Leave the footlights and the winding key free of a competing prompt.
	cinder_offer.visible = (not w.crossing or w.crossing.distance() < -4.8) and (
			duet.done or w.p.global_position.distance_to(MARK) > 8.0)
	cinder_offer.position = w.p.global_position - w.p.facing * 1.25


func _ask_cinder() -> void:
	w.forget(cinder_offer)
	w.set_flag("cinder_said_" + w.room)
	var line := "That one has your face. It does not have your quiet." if salt else \
			"They look like me. Nobody finished them."
	w.say([["Cinder", line]], cinder_offer.position + Vector3.UP)


func tick(dt: float) -> void:
	var feet: Vector3 = w.p.global_position
	if not salt:
		if road and writing < 1.1:
			writing = minf(1.1, writing + dt)
			for i in strokes.size():
				strokes[i].transparency = 1.0 - smoothstep(0.25 * i, 0.25 * i + 0.6, writing)
		if not road and feet.z < -10 and feet.z > ROAD_START and w.p.is_on_floor():
			if not w.f.get("hint_lend", false):
				w.set_flag("hint_lend")
				w.note(LEND, 4.0)
			w.hint(LEND)
	# Never stop a jump to deliver the closing line, even on a thrown hit.
	if w.p.is_on_floor() and not last_line.is_empty():
		var line := last_line
		last_line = ""
		w.say([line], focus_at)
		return
	var on_far_bank: bool = w.p.is_on_floor() and feet.z < ROAD_END - 0.8
	if on_far_bank or cinder_offer:
		_offer_cinder()
	if on_far_bank and not duet.done and not w.f.get("met_" + w.room, false):
		w.set_flag("met_" + w.room)
		w.sound("coat" if salt else "wick_voice", duet.body.position)
		w.note(PARRY if salt else DRAFT, 4.0)
	duet.tick(dt)
