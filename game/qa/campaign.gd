extends "res://qa/grove.gd"

## --headless --fixed-fps 60 --quit-after 65000 --script res://qa/campaign.gd -- --qa --campaign
## One fresh title-to-credits game. Only the menu needs discrete key events;
## all other controls are polled actions, issued between physics steps.
const Ascent = preload("res://qa/ascent.gd")
const HOME := "conservatory"
var errors := Ascent.Errors.new()
var route: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--qa" not in args or "--campaign" not in args or "--tour" in args:
		printerr("CAMPAIGN requires -- --qa --campaign without --tour")
		quit(2)
		return
	OS.add_logger(errors)
	_run.call_deferred()


func _process(_dt: float) -> bool:
	if not errors.first.is_empty():
		_fail(errors.first)
	elif Engine.get_physics_frames() > deadline or Engine.get_process_frames() >= 64000:
		_fail("timeout")
	elif is_instance_valid(g) and g.stage:
		if g.mode == "revision" or g.profile.flags.deaths != 0:
			_fail("unexpected revision")
		if route.is_empty() or route.back() != g.stage.room:
			route.append(g.stage.room)
			print("CAMPAIGN ", g.stage.room, " tick=", Engine.get_physics_frames())
	return false


func _fail(reason: String) -> void:
	if failed:
		return
	failed = true
	printerr("CAMPAIGN FAIL: ", phase, ": ", reason, " tick=", Engine.get_physics_frames())
	if is_instance_valid(g) and g.stage:
		printerr(g.stage.room, " ", g.mode, " feet=", g.p.position, " velocity=", g.p.velocity,
			" hp=", g.hp, " soot=", g.p.soot, " prompt=", g.stage.prompt, " deaths=", g.profile.flags.deaths)
	quit(1)


func _require(keys: Array) -> void:
	for key in keys:
		if not g.profile.flags.get(key, false):
			_fail("missing " + key)
			return
	print("CAMPAIGN confirmed ", keys)


func _enter_key() -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func _run() -> void:
	seed(314159)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var menu = g.book._menu
	if not g.qa or g.profile.path != "user://qa-%s.json" % OS.get_process_id() or g.saved or g.mode != "title":
		_fail("expected a fresh isolated QA title")
		return
	if not menu.is_visible_in_tree() or menu._rows.keys()[menu._index] != "new":
		_fail("Begin not selected")
		return
	_start("Begin")
	await _enter_key()
	await _orchard()
	await _aviary()
	await _choir()
	await _ink()
	await _ribs()
	await _salt()
	await _nursery()
	await _canopy()
	await _finish()


func _orchard() -> void:
	await _greeting()
	_require(["prologue_seen", "met_maren"])
	await _door(Vector3(11.5, 0, -7), "descent")
	await _descent(false)
	await _glade(false)
	await _tombs()
	await _bring_cinder()
	await _walk(Vector3(0, 0, -52))
	await _thorn(0, true)
	await _door(Vector3(0, 0, 1), "glade", true)
	await _glade(true)
	await _descent(true)
	await _greeting()
	_require(["mantis_defeated", "moth_burst", "cinder_following", "orchard_open", "weir_open"])


# Flood's launch timings, using Crossing's existing steering and landing loop.
func _burst(at: Vector3) -> void:
	Input.action_press("jump")
	for frame in 23:
		_steer(at - g.p.position)
		if frame == 22:
			Input.action_release("jump")
		await process_frame
	await _walk(at, true)


func _freeze(index: int) -> void:
	_start("freeze %s reflection %d" % [g.stage.room, index], 120)
	var r: Dictionary = g.stage.chapter.reflections[index]
	Input.action_press("guard")
	Input.action_press("lantern")
	while r.held <= 0:
		await process_frame
	Input.action_release("lantern")
	Input.action_release("guard")
	if r.floor.collision_layer != 1:
		_fail("missing frozen floor")
	await process_frame


func _pogo(at: Vector3, climb: bool) -> void:
	_start("bell in " + g.stage.room)
	Input.action_press("jump")
	if not climb:
		_steer(at - g.p.position)
	for frame in (20 if climb else 30):
		await process_frame
	Input.action_release("jump")
	Input.action_press("strike")
	_steer(at - g.p.position)
	await process_frame
	Input.action_release("strike")
	if g.stage.chapter.bell_pulse <= 0 or g.p.velocity.y < 10:
		_fail("missed bell bounce")
		return
	print("CAMPAIGN ", phase, " launch=", g.p.velocity.y)
	if climb:
		while g.p.velocity.y > 0.5:
			await process_frame
	await _walk(at, climb)


func _water(steps: Array, first := 0) -> void:
	# Freeze from each waypoint except the destination. Walking back through
	# the Choir visits the same reflections in descending index order.
	var direction := 1 if steps[1] > steps[0] else -1
	for i in steps.size():
		await _walk(Vector3(0, 0, -steps[i]))
		if i < steps.size() - 1:
			await _freeze(first + direction * i)


func _aviary() -> void:
	await _door(Vector3(-11.5, 0, -7), "weir")
	await _water([10, 29, 35.5, 46])
	await _door(Vector3(0, 0, -60), "nave")
	await _walk(Vector3(-1, 0, -6))
	for step in [Vector3(-1, 1, -10.4), Vector3(1.8, 2, -15.8),
			Vector3(3.6, 3, -21.2), Vector3(1.4, 4, -26.6), Vector3(-1, 5, -31)]:
		await _burst(step)
	await _walk(Vector3(-1, 5, -36.5))
	await _pogo(Vector3(-1, 8.95, -42.3), true)
	await _walk(Vector3(-0.4, 8.95, -44.7))
	await _burst(Vector3(-0.4, 9.9, -49.25))
	await _burst(Vector3(1.1, 10.9, -54.55))
	await _burst(Vector3(0, 11.9, -59))
	await _door(Vector3(0, 11.9, -65), "loft")
	await _water([10, 15.5, 25])
	await _walk(Vector3(0, 0, -35.2))
	await _pogo(Vector3(0, 0, -42), false)
	await _door(Vector3(0, 0, -54), "choir")


func _face(direction: Vector3) -> void:
	_start("turn lantern toward " + str(direction))
	Input.action_press("look_right")
	while g.p.camera.heading.dot(direction) < 0.999:
		await process_frame
	Input.action_release("look_right")


func _hold_light(key: String) -> void:
	_start("light " + key)
	Input.action_press("guard")
	Input.action_press("lantern")
	while not g.profile.flags.get(key, false):
		await process_frame
	Input.action_release("lantern")
	Input.action_release("guard")
	await process_frame


func _choir() -> void:
	var choir = g.stage.chapter.choir
	await _walk(Vector3(-3.8, 0, -6.6))
	await _listen("Lamp")
	await _dialogue(1)
	await _water([9.5, 23.5])
	var name_ledge := Vector3(4.6, 1.1, -24.4)
	await _walk(name_ledge, true)
	await _listen("Name")
	await _dialogue(2)
	await _water([25.5, 30, 39.5], 1)
	await _walk(Vector3(-4.6, 0.85, -41.3), true)
	await _listen("Keeper")
	await _dialogue(1)
	_require(["choir_heard_lamp", "choir_heard_name", "choir_heard_keeper"])
	# Re-cross the water to put out the Name on its own ledge.
	await _face(Vector3.BACK)
	await _water([38.5, 34, 24], 2)
	await _walk(name_ledge, true)
	await _face(Vector3.FORWARD)
	await _hold_light("choir_dark_name")
	await _dialogue(1)
	_require(["choir_dark_name", "aviary_sung", "aviary_name_lost", "pendulum"])
	await _water([25.5, 30, -choir.ring.a.z], 1)
	_start("catch and release pendulum")
	Input.action_press("jump")
	while not choir.ring.riding:
		await process_frame
	Input.action_release("jump")
	while choir.ring.phase < 1.0:
		await process_frame
	Input.action_press("jump")
	await process_frame
	Input.action_release("jump")
	while not g.p.is_on_floor():
		await process_frame
	print("CAMPAIGN pendulum landed ", g.p.position)
	await _home(Vector3(0, 3.9, -62))
	_require(["aviary_told"])


func _home(at: Vector3) -> void:
	# A homecoming may open dialogue on the first grounded frame.
	await _walk(at)
	if g.stage.crossing:
		_start("cross "+g.stage.room,3700)
		await preload("res://qa/way_driver.gd").new().cross(g,_fail)
	await _listen("return to " + HOME)
	await _greeting()


func _gallery(room: String) -> void:
	var hub = g.stage.chapter
	var door: Vector3 = hub.DOORS[hub.WAYS.find(room)]
	_start("approach the Loom-Moth for " + room)
	while g.mode == "play":
		_steer(hub.LOOM - g.p.position)
		await process_frame
	_steer(Vector3.ZERO)
	await _dialogue(1)
	_require([room + "_open"])
	if room == "canopy":
		# Cinder also speaks on arrival, before control returns.
		await _walk(door)
		await _listen("enter Canopy")
		await _dialogue(1)
		_require(["seen_canopy", "cinder_said_canopy"])
	else:
		await _door(door, room)


# Ascent's running takeoffs: keep the stick down between waypoints.
func _advance(depth: float, x := 0.0) -> void:
	_start("reach depth %.2f" % depth, 500)
	while -g.p.position.z < depth:
		_steer(Vector3(x - g.p.position.x, 0, -depth - g.p.position.z).normalized())
		await process_frame
	if not g.p.is_on_floor():
		_fail("not grounded at waypoint")


func _leap(depth: float, height: float) -> void:
	await _advance(depth)
	_start("jump to height %.2f" % height)
	Input.action_press("jump")
	await process_frame
	while not g.p.is_on_floor():
		await process_frame
	Input.action_release("jump")
	if absf(g.p.position.y - height) > 0.08:
		_fail("wrong landing height")


func _ink() -> void:
	await _gallery("ink")
	var writing = g.stage.chapter.writing
	await _advance(14)
	Input.action_press("lantern")
	for seam in writing.joins:
		await _advance(-seam.body.position.z)
		if seam.wet <= 0 or not seam.body.collision_layer:
			_fail("missed wet ink")
	await _advance(35.5)
	Input.action_release("lantern")
	await _walk(Vector3(0, 0, -48.5))
	await _listen("wet page")
	await _dialogue(2)
	_require(["sentence"])
	await _advance(51.4)
	Input.action_press("dash")
	await process_frame
	Input.action_release("dash")
	await _advance(55)
	if writing.written.size() != 1 or writing.written[0].life <= 0:
		_fail("missing Sentence over gap")
	await _home(Vector3(0, 0, -65))


func _ribs() -> void:
	await _gallery("ribs")
	await _walk(Vector3(-3.2, 0, -10.5))
	await _listen("chapel")
	await _dialogue(6)
	_require(["quiet", "hands_seen"])
	await _walk(Vector3(0, 0, -15))
	Input.action_press("guard")
	await _advance(17)
	if not g.p.guarding or g.p.velocity.length() >= 1.6:
		_fail("Quiet did not slow the guarded approach")
	Input.action_release("guard")
	await _leap(21.4, 0.65)
	await _leap(27.2, 0)
	await _leap(45.4, 0.48)
	await _leap(50.7, 0)
	await _walk(Vector3(0, 0, -56.5))
	var registrar = g.stage.chapter.registrar
	for i in 3:
		await _walk(registrar.CABINETS[i] + Vector3.BACK * 1.5)
		await _hold_light("ribs_seal_%d" % i)
	if registrar.melted != 3:
		_fail("expected three melted seals")
	_require(["registrar", "registrar_kept"])
	await _home(Vector3(0, 0, -81))


func _duet() -> void:
	var duet = g.stage.chapter.duet
	await _walk(duet.home + Vector3.BACK * 1.8)
	_start("catch " + g.stage.room, 1000)
	while not duet.done:
		if duet.state == "dash":
			Input.action_press("guard")
		else:
			Input.action_release("guard")
		if duet.state in ["dash", "winded"]:
			Input.action_press("lantern")
		else:
			Input.action_release("lantern")
		await process_frame
	Input.action_release("lantern")
	Input.action_release("guard")
	if duet.salt:
		await _dialogue(1)
		_require(["parry", "rehearsal_kept"])
	else:
		_require(["draft_done", "draft_kept", "nursery_settled"])
	await _home(Vector3(0, 0, -61.5))


func _salt() -> void:
	await _gallery("salt")
	await _leap(16.4, 0.95)
	await _leap(22.2, 0)
	await _leap(32.2, 0)
	await _duet()


func _nursery() -> void:
	await _gallery("nursery")
	await _walk(Vector3(-1.45, 0, -14.6))
	await _listen("borrower")
	await _dialogue(2)
	_require(["lend", "lent_burst"])
	await _walk(Vector3(0, 0, -38.2))
	if not g.stage.chapter.road or not g.profile.flags.lent_burst:
		_fail("missing lent road or burst returned early")
	await _duet()
	if g.profile.flags.lent_burst:
		_fail("burst not restored")


func _canopy() -> void:
	await _gallery("canopy")
	var canopy = g.stage.chapter
	Input.action_press("walk")
	await _walk(Vector3(2.65, 0, -4.45))
	await _listen("weave a walking path")
	_require(["canopy_silk"])
	await _advance(5.5, 1.0)
	for i in range(1, 19):
		await _advance(5.0 + canopy.STRIDE * i, canopy.BENDS[i])
		if absf(g.p.position.y - canopy.STEP * i) > 0.1:
			_fail("missed root %d" % i)
	for d in [117,133,149,164]:
		await _advance(d)
	await _walk(canopy.EYE + Vector3.BACK)
	Input.action_release("walk")
	if g.profile.anchor != 4 or not "Listen to the eye" in g.stage.prompt:
		_fail("missed summit eye")
	await _listen("summit eye")
	_start("Held Breath and returning voice", 5800)
	var driver = preload("res://qa/breath_driver.gd").new()
	while g.mode != "credits":
		driver.step(g)
		await process_frame
	driver.release()
	if driver.seen != [0,1,2,3] or g.profile.flags.get("breath_phase")!=3:
		_fail("summit fight incomplete")


func _finish() -> void:
	_start("read Spoken credits")
	var menu = g.book._menu
	if not menu.is_visible_in_tree() or menu._home != "end" or menu._ending != "spoken" or menu._page != "music":
		_fail("missing Spoken music credits")
		return
	await _enter_key()
	if menu._page != "credits":
		_fail("missing sound and lettering credits")
		return
	for room in g.ROOMS:
		if not route.has(room):
			_fail("never entered " + room)
	for room in g.CARDS:
		if not g.profile.flags.get("seen_" + room, false):
			_fail("missed chapter " + room)
	var flags: Dictionary = g.profile.flags
	_require(["moth_burst", "pendulum", "sentence", "quiet", "parry", "lend", "ending_spoken"])
	if g.mode != "credits" or g.profile.endings != ["spoken"] or flags.deaths != 0 or not g.saved:
		_fail("expected saved Spoken credits without revision")
	if failed:
		return
	print("CAMPAIGN route: ", " -> ".join(route))
	print("CAMPAIGN ", g.ROOMS.size(), " rooms, ", g.CARDS.size(), " regions, ", route.size() - 1, " door crossings")
	var ticks := Engine.get_physics_frames()
	_start("shutdown")
	g.queue_free()
	g = null
	for mix in 6:
		await process_frame
		OS.delay_msec(20)
	OS.remove_logger(errors)
	if not failed and errors.first.is_empty():
		print("CAMPAIGN PASS: Begin -> Spoken credits; deaths=", flags.deaths, " calmed=", flags.calmed,
			" shattered=", flags.shattered, " syllables=", flags.syllables, " ticks=", ticks)
		quit(0)
	else:
		_fail(errors.first)
