extends Node
## The Blind Canopy. The pressure at the eye is the country's own breath.
## Neither mercy nor the ending choice depends on the way up.

const Stitch = preload("res://chapters/home_stitch.gd")
const Swing = preload("res://chapters/grove_swing.gd")
const STRIDE := 5.5
const STEP := 1.2
const DEPTH := 3.4
const HIGH := STEP * 18
const BENDS := [0.0, 1.1, 2.4, 3.6, 4.0, 2.5, 1.0, -0.5, -2.0,
	-1.0, 0.5, 2.0, 3.5, 2.0, 0.5, -1.0, -2.0, -1.0, 0.0]
const TURN := Vector3(-6.65, 0, -4.35)
const SWING := Vector3(6.35, 0, -4.5)
const EYE := Vector3(0, HIGH, -174.5)
const LEAF := Vector3(-9.6, 11.6, -49)
const SPOKEN := [
	["", "The voice comes home to the throat.", "end_voice"],
	["", "Lark.", "end_voice"],
	["", "Dawn, which none of them have seen.", "end_dawn"],
	["", "It comes as a kindness. The lamps go out one at a time.", "end_dawn"],
	["", "Two children, in a field with no lamps in it.", "end_children"],
	["", "The coat is folded on the grass. No sound of wings.", "end_children"],
	["", "One of them was a word. Now there is the rest to learn.", "end_children"],
]
const SHARED := [
	["", "The name is broken into moths.", "end_moths"],
	["", "No throat has the whole of it.", "end_rain"],
	["", "She opens only her eyes. Light rains.", "end_rain"],
	["", "The breath goes on, and it is nobody's.", "end_door"],
	["", "The coat is on the hook. The door is open onto real air.", "end_door"],
]
const TENDED := [
	["", "You turn before the eye opens.", "turn"],
	["", "The crack closes. She stays inside the glass.", "end_glass"],
	["", "She does not forgive you. She does not stop loving the smell of the story.", "end_glass"],
	["", "The lamps are lit. Every one of them.", "end_keeper"],
	["", "A keeper tends. A keeper does not ask.", "end_keeper"],
]

var w
var roots: Dictionary = {}
var walking := false
var joins: Array[StaticBody3D] = []
var spools: Array[Node3D] = []
var gusts: Array[Node3D] = []
var ring
var seat: Node3D
var pear: Node3D
var offered := false
var closing := false
var pad := false
var eye:Node3D
var breath := preload("res://chapters/held_breath.gd").new()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func build(s) -> void:
	s.open(109.0, 25.0, HIGH)
	w = s
	# The two doors are always safe exits. The left-hand fruit is a
	# separate, deliberate act, never an area on the way back to the hall.
	s.bank(Vector3(0, 0, -0.35), Vector2(18, 12.7))
	s.door(Vector3(-2.85, 0, 2), "conservatory", "Return to the Conservatory")
	s.checkpoint(Vector3(0, 0, -2.25))
	_foot()
	_climb()
	_summit()
	_set_walking(bool(s.f.get("canopy_silk", false)))


func _foot() -> void:
	seat = w.prop("canopy_swing", SWING + Vector3.UP * 0.42, 5.2)
	w.ask(seat, "Listen at the empty swing", _swing, 2.75)
	var cord = Stitch.new()
	for side: float in [-1.0, 1.0]:
		var high := SWING + Vector3(side * 0.68, 5.5, 0)
		cord.wire([high, high + Vector3(side * 0.15, 26, 0)], 0.028, Stitch.GOLD, 0.36)
	cord.wire([TURN + Vector3(-0.14, 2.74, 0), TURN + Vector3(-0.24, 24, 0)], 0.021, Stitch.GOLD)
	cord.hang(self, "SwingSilk")
	pear = w.prop("fruit_dark", TURN + Vector3.UP * 0.38, 2.45)
	w.light(TURN + Vector3(0, 1.6, 0.9), "e79788", 1.4, 4.35)
	if not _ended():
		_offer_turn()
	_spool(Vector3(2.65, 0, -4.45))


func _swing() -> void:
	w.say(["A swing. The ropes go up past where you can see.",
		"It is still moving. Nobody has been on it for an age."], SWING + Vector3.UP)


func _root(i: int) -> Vector3:
	return Vector3(BENDS[i], STEP * i, -5.0 - STRIDE * i)


func _climb() -> void:
	for i in range(1, 18):
		var at := _root(i)
		var width := 6.2 if i % 4 == 0 else 4.8
		var center := at
		# A level east branch carries the pendulum's two perches. Keep
		# both well outside the catching distance of the ordinary climb.
		if i == 12 or i == 16:
			var west := at.x - width * 0.5
			width = 11.0 - west
			center.x = (11.0 + west) * 0.5
			# Even holding forward through the dismount travels ~3.2 m.
			var out := 1.0 if i == 12 else -1.0
			w.bank(Vector3(8.7, at.y, at.z + out * 3.4), Vector2(4.6, DEPTH))
		roots[i] = w.bank(center, Vector2(width, DEPTH))
		if i % 4 == 0:
			w.checkpoint(at)
			_spool(at + Vector3(-2.27, 0, 0.16))
		if i in [1, 2, 3, 10, 13, 15, 17]:
			w.glint(at + Vector3.UP * 0.8)
	var watcher = w.actor("borrower", _root(4) + Vector3(2.07, 0, -0.42), 1.3)
	watcher.rotation.y = -0.78
	w.ask(watcher, "Listen to the small one", _watcher, 2.15)
	w.bank(LEAF, Vector2(3.6, 3.8))
	w.page(7, LEAF)
	w.light(LEAF + Vector3.UP * 1.5, "fff4bb", 1.3, 4.3)
	# Two independent fields. Neither extends over a checkpoint.
	for i in [6, 14]:
		var gust = Stitch.new()
		gust.weather()
		gusts.append(gust.hang(self, "Breath", _root(i) + Vector3.UP * 1.3))
	ring = Swing.new(w, Vector3(8.7, 12 * STEP, -71), Vector3(8.7, 16 * STEP, -93), true)
	var crown = Stitch.new()
	crown.tube([Vector3(6, 7, 0), Vector3(3, 2, 0), Vector3.ZERO, Vector3(-2, -0.5, 0),
		Vector3(-4, 0.26, 0)], [0.58, 0.4, 0.24, 0.09, 0.016], Stitch.WICK, 9, 0.24)
	crown.hang(self, "PendulumRoot", ring.crown)


func _watcher() -> void:
	w.say(["One of the small ones. It made it this far.",
		"It does not want what you have. It wants to see how it ends."],
		_root(4) + Vector3(2.07, 0.95, -0.42))


func _summit() -> void:
	# The near lip coincides with the eighteenth step.
	w.bank(Vector3(0, HIGH, -109.3), Vector2(18, 14))
	_spool(Vector3(-3.2, HIGH, -113))
	w.bank(EYE + Vector3.BACK*1.2, Vector2(18, 14))
	var painting = Stitch.new()
	painting.closed_eye()
	eye = painting.hang(self, "Eye", EYE)
	w.light(EYE + Vector3(0, 1.85, 0.87), "f0e2b0", 2.1, 7.5)
	add_child(breath)
	breath.place(w,EYE,eye,_choose)
	offer_eye()
	w.door(EYE + Vector3(6.7, 0, 1.5), "conservatory", "Return to the Conservatory")

func offer_eye() -> void:
	w.forget(eye)
	w.ask(eye, "Listen to the eye  ·  The Held Breath", _listen, 3.35)

func retry() -> void:
	breath.stop()


# The alternative walk uses the very same roots, page, watcher and eye.
# It stitches only the gaps, parks the moving roots and stills the wind.
func _spool(at: Vector3) -> void:
	var spool = w.prop("flower", at, 1.05)
	spools.append(spool)
	w.light(at + Vector3.UP * 0.78, "95dce3", 0.68, 2.6)


func _toggle_walk() -> void:
	_set_walking(not walking)
	w.set_flag("canopy_silk", walking)
	w.sound("flutter")
	w.note("Silk joins the roots. The air is still." if walking else "The roots drift apart again.")


func _set_walking(active: bool) -> void:
	walking = active
	for spool in spools:
		w.forget(spool)
		w.ask(spool, "Release the walking path" if walking else "Weave a walking path  ·  No jumps or wind",
			_toggle_walk, 1.85)
	for join in joins:
		join.queue_free()
	joins.clear()
	if not walking:
		return
	for i in [9, 11]:
		roots[i].position = _root(i)
	var gap := STRIDE - DEPTH
	for i in 18:
		var mid := _root(i).lerp(_root(i + 1), 0.5)
		var join = w.bank(mid, Vector2(3.65, Vector2(gap, STEP).length()))
		join.rotation.x = atan2(STEP, gap)
		joins.append(join)
	var side = w.bank(Vector3(-6.45, 10.6, -49), Vector2(Vector2(2.7, 2).length(), 3))
	side.rotation.z = -atan2(2.0, 2.7)
	joins.append(side)


func _drift(i: int, offset: Vector3) -> void:
	var root: StaticBody3D = roots[i]
	var local: Vector3 = w.p.position - root.position
	var goal := _root(i) + offset
	# Banks are StaticBody3Ds. Only carry a keeper actually standing on the
	# old rectangle; preserve the velocity of a leap or a fall past its edge.
	if w.p.is_on_floor() and absf(local.y) < 0.08 and absf(local.x) <= 2.48 and absf(local.z) <= 1.78:
		w.p.position += goal - root.position
	root.position = goal


func _weather(feet: Vector3) -> void:
	for j in 2:
		var center := _root(6 + j * 8)
		var t := fposmod(float(w.time) + j * 1.85, 5.6)
		var gather := smoothstep(0.0, 0.85, t)
		var pulse := smoothstep(0.88, 1.26, t) * (1.0 - smoothstep(2.28, 2.78, t))
		gusts[j].visible = not walking and t < 2.8
		gusts[j].position = center + Vector3(-5.0 + 11.0 * smoothstep(0.85, 2.78, t), 1.28, 0)
		gusts[j].scale.x = 0.26 + 0.74 * gather
		if walking or ring.riding or absf(feet.z - center.z) > 8.45 or absf(feet.x - center.x) > 6.8:
			continue
		# Keeper consumes push next step and sheds it under the cloak.
		w.p.push += Vector3.RIGHT * pulse * (3.25 + 0.42 * j)
		if t < 0.88:
			w.hint("The wind gathers. Raise the cloak.")
		elif t < 2.78:
			w.hint("Hold the cloak against the wind.")
		else:
			w.hint("Leap in the lull.")


func _ended() -> bool:
	return w.f.get("ending_spoken", false) or w.f.get("ending_shared", false) or w.f.get("ending_tended", false)


func _offer_turn() -> void:
	offered = false
	w.forget(pear)
	w.ask(pear, "Listen at the crack", _warning, 2.15)


func _warning() -> void:
	w.say(["Turn away, and the glass closes. She is not asked."], TURN + Vector3.UP, _offer_light)


func _offer_light() -> void:
	offered = true
	w.forget(pear)
	w.beam(pear, "Seal Cinder in glass  ·  End the story", 2.3, _turn, 3.0)
	w.note("Hold the lantern on the fruit to seal her. Step away to leave it open.", 4.5)


func _turn() -> void:
	if not offered or closing or _ended() or not w.p.is_on_floor():
		return
	w.sound("coat")
	_finale("tended", TENDED)


func _listen() -> void:
	if closing:
		return
	w.say(["The eye is shut. It is listening."], EYE + Vector3.UP, breath.begin)


func _choose() -> void:
	var shared := int(w.f.get("calmed", 0)) >= 4 and int(w.f.get("syllables", 0)) >= 2
	for verb in ["sentence", "quiet", "parry", "lend"]:
		shared = shared and bool(w.f.get(verb, false))
	if shared:
		w.sound("flutter")
		_finale("shared", SHARED)
	else:
		w.sound("birth")
		_finale("spoken", SPOKEN)


func _finale(which: String, sequence: Array) -> void:
	if closing:
		return
	closing = true
	w.say(sequence, Vector3.INF, _curtain.bind(which))


func _curtain(which: String) -> void:
	w.finish(which)


func _whisper(key: String, line: String) -> void:
	if not w.f.get(key, false):
		w.set_flag(key)
		w.note(line, 4.5)


func tick(dt: float) -> void:
	if closing or w.busy():
		return
	var feet: Vector3 = w.p.position
	var angle := (0.20 if w.f.get("double_swing",false) and not w.g.book.options.reduced_motion else 0.052) * sin(float(w.time) * TAU / 4.6)
	seat.rotation.x = angle
	seat.position = SWING + Vector3.UP * 5.62 - seat.basis.y * 5.2
	if offered and not w.near(TURN, 3.15):
		_offer_turn()
	if not walking:
		_drift(9, Vector3.RIGHT * 1.03 * sin(float(w.time) * TAU / 5.0))
		_drift(11, Vector3.UP * 0.23 * sin(float(w.time) * TAU / 4.2))
	_weather(feet)
	ring.tick(w, dt, "A" if pad else "Space", feet.x > 6.35)
	if ring.riding:
		return
	# The upper roots are far above the room's ordinary revision plane.
	# A miss should cost one jump, not the whole long fall to ground level.
	var height := clampf((-feet.z - 5.0) / STRIDE, 0.0, 18.0) * STEP
	if feet.y < height - 5.8 and w.p.velocity.y < 0:
		w.revise()
		return
	if breath.active:
		breath.tick(dt)
		return
	if feet.z > -7.0 and w.p.is_on_floor():
		if w.f.get("cinder_following", false) and not w.f.get("cinder_said_canopy", false):
			w.say([["Cinder", "If you say it, will I still be here?"]], Vector3.INF, _cinder_heard)
			return
		if not _ended() and not offered and w.near(TURN, 4.1):
			_whisper("hint_tend", "Turn away, and the glass closes. She is not asked.")
		elif not walking:
			w.hint("Climb the roots, or ask the flower on the right for a walking path.")
	elif feet.z < -23 and feet.z > -31 and not walking:
		_whisper("hint_gust", "Her attention is weather. Hold %s and the cloak sheds it. Leap in the lull." % ("LT" if pad else "Q"))
	elif feet.z < -68 and feet.z > -73 and feet.x < 6.35 and w.f.get("pendulum", false):
		w.hint("The gold ring on the right carries you over the last wind.")
	elif feet.z < EYE.z + 8.0 and feet.y > HIGH - 1.5:
		_whisper("hint_eye", "Listen, and the voice comes home. Or, if the world has been quieted, listen and let it go.")


func _cinder_heard() -> void:
	w.set_flag("cinder_said_canopy")
