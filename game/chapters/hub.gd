extends Node
## The Conservatory. Both landings lead back to the same hearth. The loom
## owns the upper doors; the lower two are always physically reachable.

const Stitch = preload("res://chapters/home_stitch.gd")
const PROLOGUE := [
	["", "The world lay down, and has not woken.", "field"],
	["", "Its nightmares hang in glass, like lamps.", "keepers"],
	["", "A keeper tends. A keeper does not ask.", "lantern"],
	["", "Tonight, on the east bough, a fruit has cracked.", "crack"],
]
const MAREN := Vector3(-1.85, 0, -4.35)
const COAT := Vector3(-5.6, 0, -1.0)
const DESK := Vector3(5.6, 0, -1.0)
const MURAL := Vector3(-5.7, 0, -8.55)
const LOOM := Vector3(4.4, 0, -8.35)
const WAYS := ["descent", "weir", "ink", "ribs", "salt", "nursery", "canopy"]
const NAMES := ["Glass Orchard", "Drowned Aviary", "Ink Meridian", "City Under the Ribs",
	"Salt Theater", "Nursery of Unfinished Things", "Blind Canopy"]
const BLOOMS := ["orchard_open", "weir_open", "ink_open", "ribs_open", "salt_open", "nursery_open", "canopy_open"]
const DOORS := [
	Vector3(12, 0, -7), Vector3(-12, 0, -7), Vector3(-12, 2, -21), Vector3(-6, 2, -21),
	Vector3(0, 2, -21), Vector3(6, 2, -21), Vector3(12, 2, -21),
]
const OPENING := [
	"The first flower opens.",
	"A second flower opens. No one asked it to.",
	"A third flower. The page under it is still wet.",
	"The flower opens inward. Like a rib.",
	"Salt on the petal. It was rehearsed.",
	"This one was never finished. It opens anyway.",
	"The last flower. It opens toward the eye.",
]
const DENIAL := [
	"", "The Aviary drowned. The weir stair is shut.",
	"The lamp verse has not come home.", "The page is waiting for a hand.",
	"The chapel and the hall of record are not yet quiet.",
	"The scene is still standing.", "The road must be lent. The Draft is waiting.",
]
const MAREN_AFTER := [
	["ending_spoken", "The field is empty.", "Go and be someone."],
	["ending_shared", "The coat is on the hook.", "I put it there."],
	["ending_tended", "She is quiet.", "That is what I asked."],
	["canopy_open", "The last door is open.", "I will not tell you which way to walk."],
	["lend", "You gave a road away.", "She would have liked that."],
	["parry", "You did not say it.", "Good."],
	["quiet", "You saw my hands.", "They are still mine."],
	["sentence", "That stroke.", "I know it."],
	["ink_open", "The page is wet.", "Do not bring it to the fire."],
]
const MAP := [
	["Six buds, and one that has not decided."],
	["The orchard flower opens.", "Aviary. Ink. Ribs. Salt. Nursery. Canopy. Still shut."],
	["The orchard flower is open. The aviary flower is open.", "Ink. Ribs. Salt. Nursery. Canopy. Still shut."],
	["The ink flower is open.", "Ribs. Salt. Nursery. Canopy. Still shut."],
	["The ribs flower is open.", "Salt. Nursery. Canopy. Still shut."],
	["The salt flower is open.", "Nursery. Canopy. Still shut."],
	["The nursery flower is open.", "Canopy. Still shut."],
	["All seven are open.", "The eye is the last room."],
]

var w
var flowers: Array[Node3D] = []
var signs: Array[Label3D] = []
var moths: Array[Node3D] = []
var thread: MeshInstance3D
var beacon: OmniLight3D
var destination := -1
var greeting := true
var pad := false


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func build(s) -> void:
	s.open(21.0, 34.0, 2.0)
	w = s
	s.far_end = Vector3.ZERO
	# One broad slope, no steps to jump or approach from a particular side.
	s.bank(Vector3(0, 0, -2), Vector2(34, 16))
	var rise = s.bank(Vector3(0, 1, -13), Vector2(34, sqrt(40.0)))
	rise.rotation.x = atan2(2.0, 6.0)
	s.bank(Vector3(0, 2, -21), Vector2(34, 10))
	var frame = Stitch.new()
	frame.hall()
	frame.rack(COAT)
	frame.tapestry(MURAL)
	frame.hang(self, "Glasshouse")
	_household()
	s.checkpoint(Vector3(8.85, 0, -6.35))
	_gallery()
	_guide()
	# The prologue has its own camera. If a transition still owns the stage,
	# the first active tick picks up the same beat. Maren waits for the spawn.
	if opens_on_film() and not s.busy():
		_greet()


func opens_on_film() -> bool:
	return not _has("prologue_seen") and _first_waking()


func _has(key: String) -> bool:
	return bool(w.f.get(key, false))


func _household() -> void:
	var keeper = w.actor("maren", MAREN, 2.28)
	keeper.rotation.y = 0.36
	w.ask(keeper, "Listen to Maren", _maren)
	w.light(MAREN + Vector3(0.65, 2.4, 1.4), "ffc58a", 1.6, 5.5)
	w.prop("lantern", MAREN + Vector3(-0.77, 0, 0.13), 0.78)
	var hook := Node3D.new()
	add_child(hook)
	hook.position = COAT
	if not _has("parry"):
		w.prop("coat", COAT + Vector3(0, 0.25, 0.04), 1.84)
	w.ask(hook, "Listen at the hook" if _has("parry") else "Listen to the smaller coat", _coat)
	var desk = w.prop("ink_desk", DESK, 1.38)
	var paper = w.prop("pressed_page" if _has("sentence") else "letter", DESK + Vector3(0, 1.06, 0.36), 0.47)
	paper.rotation_degrees = Vector3(-57, -12, 0)
	w.ask(desk, "Read the page" if _has("sentence") else "Read the pinned letter", _letter)
	w.light(DESK + Vector3(0, 1.7, 0.45), "ffad69", 1.15, 3.8)
	if _has("aviary_sung"):
		var marks = w.prop("footprints", Vector3(-6.7, 0.024, -5.25), 0.66)
		marks.rotation_degrees = Vector3(-90, -13, 0)
		w.ask(marks, "Look at the wet footprints", _footprints)
	var mural = w.prop("mural", MURAL + Vector3.UP * 0.33, 2.56)
	w.ask(mural, "Read the flower mural", _mural, 3.05)
	for i in BLOOMS.size():
		var place := MURAL + Vector3((i - 3) * 0.605, 1.53 + 0.32 * cos(i * 2.47), 0.32)
		var flower = w.prop("flower", place, 0.62)
		flower.visible = _has(BLOOMS[i])
		flowers.append(flower)
		w.prop("seed", place + Vector3(0, 0.12, -0.09), 0.24)
	w.light(MURAL + Vector3(0, 2.0, 1.6), "9ad7ff", 1.55, 4.8)
	var moth = w.actor("loom_moth", LOOM, 2.32)
	moth.rotation.y = -0.35
	w.ask(moth, "Listen to the Loom-Moth", _loom, 3.1)
	w.light(LOOM + Vector3(0, 2.6, 0.85), "d8c2ff", 1.8, 5.0)
	for i in mini(2, int(w.f.get("syllables", 0))):
		w.prop("shard", LOOM + Vector3(-0.74 + 1.48 * i, 0.26, 0.85), 0.49)


func _gallery() -> void:
	for i in WAYS.size():
		var gate: String = "" if i == 0 else BLOOMS[i]
		var door = w.door(DOORS[i], WAYS[i], NAMES[i], false, gate, DENIAL[i])
		if i < 2:
			door.rotation.y = -0.84 if i == 0 else 0.84
		var sign := Label3D.new()
		sign.font = preload("res://assets/fonts/CormorantGaramond-Regular.ttf")
		sign.font_size = 64
		sign.pixel_size = 0.0066
		sign.outline_size = 13
		sign.outline_modulate = Color("220e27")
		sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sign.double_sided = true
		sign.position = DOORS[i] + Vector3.UP * 4.06
		add_child(sign)
		signs.append(sign)
	beacon = w.light(DOORS[0], "ffce7a", 3.0, 6.2)
	var silk = Stitch.new()
	silk.moth()
	var first = silk.hang(self, "LeadingMoth")
	moths.append(first)
	for i in 6:
		var copy = first.duplicate()
		add_child(copy)
		moths.append(copy)


func _coat() -> void:
	w.sound("coat", COAT)
	var line := "A smaller coat. The moths have not eaten it."
	if _has("parry"):
		line = "She is wearing it. The moths are quieter." if int(w.f.get("calmed", 0)) > 0 else "The hook is empty. Maren put it somewhere dark."
	w.say([line], COAT + Vector3.UP)


func _letter() -> void:
	w.sound("letter", DESK)
	var lines := ["The pin went through the last line. The name is gone."]
	if _has("sentence"):
		lines = ["A page in your handwriting. You did not write it.", "The pin is gone."]
	w.say(lines, DESK + Vector3.UP)


func _footprints() -> void:
	w.say(["Wet footprints. Larger than yours. They go down to the weir, and they come back."],
		Vector3(-6.7, 0.1, -5.25))


func _mural() -> void:
	w.say(MAP[_latest() + 1], MURAL + Vector3.UP * 1.6)


func _loom() -> void:
	if _next() >= 2:
		_open_way(_next())
		return
	var line := "Bring me a syllable. I only sew what is given."
	if _has("ending_spoken"):
		line = "The verb is whole. Take it with you."
	elif _has("ending_shared"):
		line = "The verb is in pieces. They still sew."
	elif _has("ending_tended"):
		line = "I left the thread in the needle."
	elif _has("lend"):
		line = "You lent the second leap. I sewed the road."
	elif int(w.f.get("syllables", 0)) >= 2:
		line = "Two syllables. They do not touch. Something goes between."
	elif int(w.f.get("syllables", 0)) > 0:
		line = "One syllable. It is not a name. Not yet."
	w.say([["Loom-Moth", line]], LOOM + Vector3.UP * 1.25)


func _maren() -> void:
	var face := MAREN + Vector3.UP * 1.82
	for pair in MAREN_AFTER:
		if _has(pair[0]):
			w.say([["Maren", pair[1]], ["Maren", pair[2]]], face)
			return
	if _has("aviary_told"):
		if _has("aviary_true"):
			w.say([["Maren", "Ivo."], ["Maren", "Do not sing it here."]], face)
		else:
			w.say([["Maren", "It is quiet now."], ["Maren", "Let it be quiet."]], face)
	elif _has("maren_witnessed"):
		w.say([["Maren", "Ivo."], ["Maren", "The flower will not close."]], face)
	else:
		w.say([["Maren", "The fruit on the east bough is cracked."],
			["Maren", "Where it shines, the dream remembers itself."],
			["Maren", "Come back before the breath turns."]], face)


# One return can contain several beats. Advance only on active ticks and
# commit each completed exchange separately, including the skip path.
func _first_waking() -> bool:
	return not (_has("met_maren") or _has("cinder_following") or _has("maren_witnessed"))


func _greet() -> void:
	var face := MAREN + Vector3.UP * 1.72
	var first := _first_waking()
	if opens_on_film():
		w.say(PROLOGUE, Vector3.INF, _heard.bind("prologue_seen"))
	elif int(w.f.get("deaths", 0)) > 0 and not _has("death_acknowledged"):
		w.say([["Maren", "You have stood here before. The room pretends not to know."]],
			face, _heard.bind("death_acknowledged"))
	elif first:
		w.say([["Maren", "The fruit on the east bough is cracked."],
			["Maren", "Take the lantern. Where it shines, the dream remembers itself."],
			["Maren", "Come back before the breath turns."]], face, _heard.bind("met_maren"))
	elif _has("cinder_following") and not _has("maren_witnessed"):
		w.say([["Maren", "You were to mend the crack."], ["Maren", "Not stand inside it."],
			["Cinder", "You opened me once already."], ["Maren", "That was not—"],
			["Maren", "Ivo."]], face, _open_way.bind(0))
	elif _has("maren_witnessed") and not _has("weir_open"):
		w.say([["Cinder", "The water is singing."], ["Maren", "Nothing sings there. The Aviary drowned."],
			["Cinder", "It sings the lamp verse. It sings it wrong."]], face, _open_way.bind(1))
	elif _has("aviary_sung") and not _has("aviary_told"):
		var lines := [["Maren", "You were gone a long time."]]
		if _has("aviary_true"):
			lines.append_array([["Maren", "What did it sing?"], ["Cinder", "A mother lay down."],
				["Maren", "Stop."], ["Maren", "That is not how it goes."],
				["Cinder", "It is how it went."], "Maren's hem is wet. She has been to the weir."])
		else:
			lines.append_array([["Maren", "It is quiet down there."], ["Maren", "Good."],
				["Maren", "…Good."], "She opens her mouth on a name, and it is not there."])
		lines.append("Two flowers are open. Five buds are still shut.")
		w.say(lines, face, _heard.bind("aviary_told"))
	else:
		greeting = false
		_guide()


func _heard(flag: String) -> void:
	w.set_flag(flag)


func _latest() -> int:
	for i in range(6, -1, -1):
		if _has(BLOOMS[i]):
			return i
	return -1


func _next() -> int:
	if _has("aviary_told") and not _has("ink_open"):
		return 2
	if _has("sentence") and not _has("ribs_open"):
		return 3
	if _has("quiet") and _has("registrar") and not _has("salt_open"):
		return 4
	if _has("parry") and not _has("nursery_open"):
		return 5
	if _has("lend") and _has("draft_done") and not _has("canopy_open"):
		return 6
	return -1


func _open_way(i: int) -> void:
	if _has(BLOOMS[i]) and (i != 0 or _has("maren_witnessed")):
		return
	flowers[i].show()
	w.sound("flower", flowers[i].position)
	var lines := [OPENING[i]]
	if i == 1:
		w.sound("door", DOORS[i])
		lines.append_array([["Maren", "Then go down the weir stair, and bring me what it sings."],
			["Maren", "Bring it to me. Not to her."]])
	w.say(lines, flowers[i].position + Vector3.UP * 0.3, _opened.bind(i))


func _opened(i: int) -> void:
	if i == 0:
		w.f["maren_witnessed"] = true
		w.f["orchard_open"] = true
		w.save()
	else:
		w.set_flag(BLOOMS[i])
	_guide()


# Lay the thread over the incline, passing the loom before the five high doors.
func _point(t: float) -> Vector3:
	var end: Vector3 = DOORS[destination]
	var z := lerpf(-0.85, end.z, t)
	var x := end.x * t
	if destination >= 2:
		x = 1.95 * sin(t * PI) + end.x * smoothstep(0.42, 1.0, t)
	return Vector3(x, 0.034 + clampf((-z - 10.0) / 3.0, 0.0, 2.0), z)


func _guide() -> void:
	var active := maxi(0, maxi(_latest(), _next()))
	for i in WAYS.size():
		var locked := i != 0 and not _has(BLOOMS[i])
		signs[i].text = NAMES[i] + ("\nStill shut" if locked and i != active else "")
		signs[i].modulate = Color("ffe4a1") if i == active else Color("d8cfde", 0.52 if locked else 0.91)
		signs[i].visible = i == active
	if destination == active:
		return
	destination = active
	if thread:
		thread.queue_free()
	for i in moths.size():
		moths[i].position = _point(float(i) / moths.size()) + Vector3.UP * 0.39
	beacon.position = DOORS[active] + Vector3(0, 2.6, 0.88)
	var silk = Stitch.new()
	for i in 2:
		var path := PackedVector3Array()
		for k in 81:
			var p := _point(k / 80.0)
			p.x += (1.0 if i else -1.0) * (0.09 + 0.08 * sin(k * PI / 8.0))
			path.append(p)
		silk.wire(path, 0.025, Color("ffcf76"), 1.35)
	thread = silk.hang(self, "Thread")


func tick(_dt: float) -> void:
	if w.busy():
		return
	if greeting:
		_greet()
		if greeting:
			return
	var feet: Vector3 = w.p.position
	var way := _next()
	# Preserve the previous conversation at the hearth until the keeper
	# reaches the loom's row. Walking straight up the incline never misses it.
	if way >= 2 and (feet.z <= -7.0 or w.near(LOOM, 3.4)) and w.p.is_on_floor():
		_open_way(way)
		return
	for i in signs.size():
		signs[i].visible = i == destination or feet.distance_to(DOORS[i]) < 8.5
		flowers[i].rotation.z = 0.07 * sin(w.time * 1.25 + i * PI)
	for i in moths.size():
		var t := fposmod(float(w.time) * (0.19 if destination < 2 else 0.12) + float(i) / moths.size(), 1.0)
		var pos := _point(t)
		var sway := sin(13.0 * t + i)
		moths[i].position = pos + Vector3(sway * 0.22, 0.38 + 0.21 * sin(t * 21 + i), 0)
		moths[i].rotation.y = Vector3.FORWARD.signed_angle_to((_point(t + 0.01) - pos).normalized(), Vector3.UP)
		moths[i].scale = Vector3(0.76, 0.48 + 0.43 * sin(w.time * 17 + i), 0.76) * clampf(sin(t * PI) * 5.0, 0.01, 1.0)
	if not _has("hint_listen") and w.near(COAT, 3.5):
		w.set_flag("hint_listen")
		w.note("A moth is waiting. Press %s to listen." % ("Y" if pad else "E"))
	elif way >= 2:
		w.hint("Follow the golden moths past the loom  ·  %s" % NAMES[way])
	else:
		var place := "east arch" if destination == 0 else "west arch"
		if destination >= 2:
			place = "upper gallery"
		w.hint("Follow the golden moths to the %s  ·  %s" % [place, NAMES[destination]])
