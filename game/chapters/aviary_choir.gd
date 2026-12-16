extends RefCounted

const Swing = preload("grove_swing.gd")
const Signs = preload("res://combat/signs.gd")
const LINES = {
	"lamp": "The fruit are tombs for nightmares.",
	"name": "Sleep, Starling. I will keep the lamps.",
	"keeper": "A keeper only tends. A keeper never asks.",
}
const PERCH = Vector3(0, 5.9, -24.8)
const BREAST = PERCH + Vector3.UP * 2.5
const RING = Vector3(0, 0, -42.5)
const LANDING = Vector3(0, 3.9, -54.2)
const VERSE := [
	["Chorister", "A mother lay down, and would not wake.", "verse"],
	["Chorister", "Her griefs hang in glass. They have learned to breathe.", "verse"],
	["Chorister", "And one of them is not a grief. One of them is a—", "verse"],
	["", "The water closes over the last word.", "verse"],
]

var w
var ring
var windows := {}
var chorister: Node3D
var ember: OmniLight3D
var signs := Signs.new()
var warning: Node3D
var calls := 0
var wind: Array[Node3D] = []
var direction := 1.0
var aim := Vector3.ZERO
var turn := 0
var phase := "sing"
var left := 3.0
var pressure := 0
var over := false
var deaths := 0
var pad := false
var guard := "Q"


func build(s, reflection: Callable, chime: Callable) -> void:
	w = s
	s.open(61, 22, 3.9)
	over = bool(s.f.get("aviary_sung", false))
	deaths = int(s.f.get("deaths", 0))
	s.bank(Vector3(0, 0, -2.5), Vector2(16, 17))
	s.bank(Vector3(0, 0, -23.5), Vector2(16, 7))
	s.bank(Vector3(4.6, 1.1, -23.5), Vector2(5.6, 6.5))
	s.bank(Vector3(0, 0, -40.5), Vector2(16, 7))
	s.bank(Vector3(-4.6, 0.85, -40.5), Vector2(5.6, 6.5))
	s.bank(Vector3(0, 3.9, -59.85), Vector2(17, 14.3))
	s.door(Vector3(0, 0, 2), "loft", "The Cage Loft", true)
	s.door(Vector3(0, 3.9, -63), "conservatory", "The Conservatory", false,
		"aviary_sung", "The door is listening.")
	s.door(Vector3(5.5, 3.9, -63), "weir", "The Weir Stair", false,
		"aviary_sung", "The door is listening.")
	s.checkpoint(Vector3(0, 0, -2))
	s.checkpoint(Vector3(0, 0, -23.5))
	s.checkpoint(Vector3(0, 0, -38.6))
	reflection.call(-15.5, 9.0)
	reflection.call(-29.5, 5.0)
	reflection.call(-34.5, 5.0)
	chime.call(Vector3(3.4, 0.85, -9.1))
	chime.call(Vector3(-3.8, 0.85, -23.5))
	chime.call(Vector3(3.8, 0.85, -39.5))
	s.glint(Vector3(0, 0.8, -15.5))
	s.glint(Vector3(0, 0.8, -32))
	s.glint(Vector3(0, 1.2, -42.5))
	_window("lamp", Vector3(-3.8, 0, -7.5))
	_window("name", Vector3(4.6, 1.1, -25.3))
	_window("keeper", Vector3(-4.6, 0.85, -42.2))
	_bind_windows()

	chorister = s.actor("chorister", PERCH, 6.2)
	s.bank(PERCH, Vector2(4.5, 2.1))
	ember = s.light(BREAST, "ff9a6a", 2.0, 10)
	s.add_child(signs)
	warning = signs.tell()
	for i in 18:
		var fleck := signs.gust(PERCH)
		fleck.scale = Vector3(0.16, 0.13, 1.7 + 0.6 * (i % 3))
		fleck.hide()
		wind.append(fleck)
	ring = Swing.new(s, RING, LANDING, true)
	s.light(Vector3(0, 6, -61), "75dbc8", 1.5, 6)
	if over:
		_leave_perch(true)
	elif _dark("lamp") or _dark("keeper"):
		pressure = 1


func _window(kind: String, at: Vector3) -> void:
	var pane = w.prop("pane_" + kind, at, 3.7)
	pane.rotation.y = -signf(at.x) * 0.48
	var light = w.light(at + Vector3.UP * 1.65, "ffbd77", 1.65, 5.4)
	windows[kind] = {"pane": pane, "light": light}


func _dark(kind: String) -> bool:
	if over:
		return kind != "name" or not w.f.get("aviary_true", false)
	return bool(w.f.get("choir_dark_" + kind, false))


func _unheard() -> Array[String]:
	var pending: Array[String] = []
	for kind in LINES:
		if not w.f.get("choir_heard_" + kind, false):
			pending.append(kind)
	return pending


func _bind_windows() -> void:
	# Hearing is distinct from choosing. No sustained-light binding exists
	# until the last reading finishes, including Cinder's answer.
	var ready := _unheard().is_empty()
	for kind in windows:
		var pane: Node3D = windows[kind].pane
		w.forget(pane)
		if _dark(kind):
			windows[kind].light.light_energy = 0.0
			var surface := pane.get_node_or_null("carving") as MeshInstance3D
			if surface:
				surface.set_instance_shader_parameter("weight", 0.0)
			continue
		var label: String = kind.capitalize()
		var action := "Hear again" if w.f.get("choir_heard_" + kind, false) else "Listen"
		w.ask(pane, action + "  ·  " + label, _listen.bind(kind), 2.9)
		if ready and not over:
			w.beam(pane, "Put out the " + label + " forever", 1.6, _put_out.bind(kind), 3.25)


func _listen(kind: String) -> void:
	if _dark(kind):
		return
	var at: Vector3 = windows[kind].pane.position
	w.sound("pane_listen", at)
	var lines := [[kind.capitalize(), LINES[kind]]]
	if kind == "name" and w.f.get("cinder_following", false):
		lines.append(["Cinder", "That one is not mine. It is near mine."])
	w.say(lines, at + Vector3.UP * 1.8, _heard.bind(kind))


func _heard(kind: String) -> void:
	if over:
		return
	if not w.f.get("choir_heard_" + kind, false):
		w.set_flag("choir_heard_" + kind)
		_bind_windows()
	var remaining := _unheard()
	if remaining.is_empty():
		w.note("Face a window and hold %s to put out its line. It does not come back." % ("RT" if pad else "X"), 5.0)
	else:
		w.note("Still singing unheard: %s. Listen with %s." % [", ".join(remaining), "Y" if pad else "E"], 4)


func _put_out(kind: String) -> void:
	if over or _dark(kind) or not _unheard().is_empty():
		return
	# Both cutaways and their saved outcomes start on permanent stone.
	var at: Vector3 = windows[kind].pane.position
	if not w.p.is_on_floor() or absf(w.p.position.y - at.y) > 0.2:
		w.note("Stand on the window's own ledge to put it out.")
		return
	w.f["choir_dark_" + kind] = true
	w.sound("pane_dark", at)
	signs.burst(at + Vector3.UP, Signs.GOLD, 1.8)
	if kind == "name":
		_end_song(false)
	elif _dark("lamp") and _dark("keeper"):
		_end_song(true)
	else:
		pressure = 1
		w.save()
		_bind_windows()
		if phase == "sing":
			left = minf(left, 0.9)
		w.sound("chor_cry", BREAST)
		w.note("The song grows louder. Hold %s against the wind." % guard)


func _end_song(true_verse: bool) -> void:
	over = true
	# One save before dialogue: a skipped panel or a reload must leave
	# exactly one outcome, a usable ring and both return doors open.
	w.f.aviary_true = true_verse
	w.f.aviary_name_lost = not true_verse
	w.f.aviary_sung = true
	w.f.pendulum = true
	w.save()
	_bind_windows()
	_clear_attacks()
	w.foes.quiet_all()
	_leave_perch(false)
	var audio = w.get_tree().get_first_node_in_group("ivo_audio")
	if audio:
		audio.hush(5.0)
		audio.region("choir", w.f)
	if true_verse:
		w.sound("thaw")
		w.say(VERSE, BREAST, _pendulum)
	else:
		w.say(["A name goes out of the song."], BREAST, _pendulum)


func _pendulum() -> void:
	w.sound("ring_catch")
	signs.burst(ring.grip.position, Signs.GOLD, 2.1)
	w.note("Lantern Pendulum  ·  Leap to grasp a ring of gold. Leap again to let go.", 6)


func _leave_perch(settled: bool) -> void:
	ember.hide()
	w.resolve_scene("chorister",chorister,w.f.get("aviary_true",false),settled)


func _clear_attacks() -> void:
	left = 3.0
	phase = "sing"
	w.p.push = Vector3.ZERO
	warning.hide()
	for fleck in wind:
		fleck.hide()


func tick(dt: float, using_pad: bool) -> void:
	pad = using_pad
	guard = "LT" if pad else "Q"
	signs.tick(dt)
	ring.tick(w, dt, "A" if pad else "Space", over)
	if over:
		return
	if deaths != int(w.f.get("deaths", 0)):
		deaths = int(w.f.get("deaths", 0))
		_clear_attacks()
		w.cast.mood(chorister, "idle")
	var feet: Vector3 = w.p.position
	if feet.z < -3 and feet.z > -9 and not w.f.get("hint_pane", false):
		w.set_flag("hint_pane")
		w.note("Listen with %s to all three windows. Light held on a window puts its line out of the song. It does not come back." % ("Y" if pad else "E"), 6)
	if feet.z > -2 or feet.y < -1.0:
		if phase != "sing":
			_clear_attacks()
			w.cast.mood(chorister, "idle")
		return
	chorister.rotation.y = lerp_angle(chorister.rotation.y,
		atan2(feet.x - PERCH.x, feet.z - PERCH.z), 1.0 - exp(-3.4 * dt))
	ember.light_energy = 2 + pressure + sin(w.time * 4) * 0.45
	var remaining := _unheard()
	if feet.z < -41 and absf(feet.x) < 2.0:
		if not remaining.is_empty():
			w.hint("The high door waits. Listen to the " + " and the ".join(remaining) + ".")
		else:
			w.hint("The high door waits. Face a window and hold %s to put it out." % ("RT" if pad else "X"))
	for kind in windows:
		if not _dark(kind):
			var pane: Node3D = windows[kind].pane
			var gutter := 0.0
			if remaining.is_empty() and w.lit(pane, 3.25):
				gutter = 0.65 + 0.55 * sin(w.time * 32)
			windows[kind].light.light_energy = 1.7 + 0.12 * sin(w.time * 1.6) - gutter
	left -= dt
	match phase:
		"sing":
			if left <= 0:
				_wind_up(feet)
		"shards":
			w.hint("Glass is falling. Step aside or raise the cloak with %s." % guard)
			signs.warning(warning, aim + Vector3.UP * 0.06, Vector3.FORWARD, 1.0 - left, 1.1)
			if left <= 0:
				_sing_glass()
				_rest()
		"breath":
			w.hint("The wings open. Hold %s against the wind." % guard)
			if left <= 0:
				phase = "gust"
				left = 1.7 + 0.3 * pressure
				w.sound("chor_gust", BREAST)
		"gust":
			w.hint("Hold %s. The cloak sheds the wind." % guard)
			_gust(feet)
			if left <= 0:
				_rest()
		"call":
			if left <= 0:
				_call_gull(feet)
				_rest()


func _wind_up(feet: Vector3) -> void:
	turn += 1
	left = 1.0
	w.cast.mood(chorister, "wind")
	match turn % 4:
		2:
			phase = "breath"
			direction = 1.0 if feet.x >= 0 else -1.0
			w.sound("chor_cry", BREAST)
			w.note("Hold %s against the wind." % guard, 2.6)
		0:
			phase = "call"
			w.sound("gull_cry", BREAST)
		_:
			phase = "shards"
			aim = feet
			w.sound("chor_song", BREAST)


func _rest() -> void:
	phase = "sing"
	left = 2.7 - pressure * 0.55
	w.cast.mood(chorister, "idle")
	warning.hide()
	for fleck in wind:
		fleck.hide()


func _gust(feet: Vector3) -> void:
	# Keeper consumes this once next frame and attenuates it under guard.
	w.p.push += Vector3.RIGHT * direction * (2.05 + 0.45 * pressure)
	for i in wind.size():
		var fleck := wind[i]
		var sweep := fposmod(w.time * 13.0 + 3.23 * i, 18.0) - 9.0
		fleck.position = Vector3(direction * sweep, 0.38 + (i % 5) * 0.55, feet.z + (i % 7) - 4)
		fleck.rotation.y = direction * PI / 2
		fleck.show()


func _sing_glass() -> void:
	w.sound("chor_shard", BREAST)
	# The glass condenses above the marked stone. Combat owns its swept
	# collisions, cloak response, parry and cleanup when the song stops.
	var from := aim + Vector3.UP * 5.0 + aim.direction_to(BREAST) * Vector3(2.5, 0, 2.5)
	signs.burst(from, Signs.ROSE, 0.8)
	# Keep a centre shard even when the fourth voice joins the fan.
	for spread in [0, -1, 1, 2 if aim.x < 0 else -2].slice(0, 3 + pressure):
		var goal := aim + Vector3(spread, 0.8, 0)
		w.foes.fire(from, goal - from, false)


func _call_gull(feet: Vector3) -> void:
	# Stable slots prevent farming the same bird or summoning a flock
	# behind a distracted reader. A second voice joins after the first lie.
	if calls < 1 + pressure:
		var at := feet + Vector3(-3 if feet.x > 0 else 3, 3.2, -3)
		w.foe("mask_gull", at, "choir_gull_%d" % calls)
		calls += 1
