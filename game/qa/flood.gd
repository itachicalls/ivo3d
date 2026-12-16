extends SceneTree

## --fixed-fps 60 --script res://qa/flood.gd -- --qa --flood
## Two starts at the Weir door. After each start only Input drives the keeper.
var g
var phase := "setup"
var deadline := 600
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not ("--qa" in args and "--flood" in args):
		push_error("FLOOD requires -- --qa --flood")
		quit(2)
		return
	_run.call_deferred()


func _process(_delta: float) -> bool:
	# Fail stalled coroutines before --quit-after can exit successfully.
	if Engine.get_physics_frames() > deadline:
		_fail("timeout")
	return false


func _start(label: String, budget := 360) -> void:
	phase = label
	deadline = Engine.get_physics_frames() + budget


func _fail(reason: String) -> void:
	if failed:
		return
	failed = true
	push_error("FLOOD FAIL: %s: %s at tick %d" % [phase, reason, Engine.get_physics_frames()])
	if g and g.get("stage"):
		print("room=", g.stage.room, " mode=", g.mode, " feet=", g.p.position,
			" velocity=", g.p.velocity, " hp=", g.hp, " soot=", g.p.soot,
			" checkpoint=", g.profile.anchor, " hint=", g.stage.prompt)
	quit(1)


func _weir_start() -> void:
	g.profile.begin()
	g.profile.flags.moth_burst = true
	g.profile.flags.cinder_following = true
	g.travel("weir")
	await _arrive("weir")


func _run() -> void:
	seed(314159)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await _weir_start()
	await _partial_fall()

	await _move(Vector3(0, 0, -10))
	await _freeze(0)
	await _move(Vector3(0, 0, -16.5))
	await _move(Vector3(0, 0, -29))
	await _freeze(1)
	await _move(Vector3(0, 0, -35.5))
	await _freeze(2)
	await _move(Vector3(0, 0, -40.75))
	await _move(Vector3(0, 0, -46))
	await _door(Vector3(0, 0, -60), "nave")

	await _move(Vector3(-1, 0, -6))
	for step in [Vector3(-1, 1, -10.4), Vector3(1.8, 2, -15.8),
			Vector3(3.6, 3, -21.2), Vector3(1.4, 4, -26.6), Vector3(-1, 5, -31)]:
		await _move(step, true)
	await _move(Vector3(-1, 5, -36.5))
	await _pogo(Vector3(-1, 8.95, -42.3), true)
	if g.profile.anchor != 2:
		_fail("missed the perch checkpoint")
		return
	await _move(Vector3(-0.4, 8.95, -44.7))
	await _move(Vector3(-0.4, 9.9, -49.25), true)
	await _move(Vector3(1.1, 10.9, -54.55), true)
	await _move(Vector3(0, 11.9, -59), true)
	await _door(Vector3(0, 11.9, -65), "loft")

	await _move(Vector3(0, 0, -10))
	await _freeze(0)
	await _move(Vector3(0, 0, -15.5))
	await _freeze(1)
	await _move(Vector3(0, 0, -20.25))
	await _move(Vector3(0, 0, -25))
	await _move(Vector3(0, 0, -35.2))
	await _pogo(Vector3(0, 0, -42), false)
	await _door(Vector3(0, 0, -54), "choir")
	if g.profile.flags.deaths != 1:
		_fail("expected only the deliberate partial-charge fall")
		return
	print("FLOOD reached Choir in ", Engine.get_physics_frames(), " ticks; one deliberate fall")

	# Separate experiment: try the same late burst over both unlit gaps.
	await _weir_start()
	await _probe_gap(-12, -21)
	if g.mode == "revision":
		await _arrive("weir")
		await _move(Vector3(0, 0, -10))
		await _freeze(0)
	await _move(Vector3(0, 0, -23))
	await _probe_gap(-31, -44)
	if g.mode != "revision" or g.profile.anchor != 1:
		_fail("expected the longer gap to require a reflection")
		return
	await _arrive("weir")
	if g.p.position.distance_to(Vector3(0, 0, -23)) > 0.1:
		_fail("wrong middle checkpoint recovery")
		return
	if failed:
		return
	g.queue_free()
	await process_frame
	for mix in 6:
		OS.delay_msec(20)
		await process_frame
	print("FLOOD PASS: Weir -> Nave -> Loft -> Choir")
	quit(0)


func _arrive(room: String) -> void:
	_start("enter " + room)
	while g.mode != "play" or g.stage.room != room or g.stage.time == 0 or not g.p.is_on_floor():
		await process_frame
	if not g.stage.cinder:
		_fail("missing Cinder")
	print("FLOOD entered ", room, " at ", g.p.position, " hp=", g.hp)


func _door(at: Vector3, room: String) -> void:
	await _move(at)
	if g.stage.room=="loft":
		_start("cross the tide mill",3300)
		await preload("res://qa/way_driver.gd").new().cross(g,_fail)
	_start("open " + room)
	Input.action_press("listen")
	await process_frame
	Input.action_release("listen")
	await _arrive(room)


func _steer(offset: Vector3) -> void:
	var forward: Vector3 = g.p.camera.heading
	var stick := Vector2(offset.dot(forward.cross(Vector3.UP)), offset.dot(forward))
	for action in ["left", "right", "forward", "back"]:
		Input.action_release(action)
	if stick.length() < 0.06:
		return
	stick = stick.limit_length(1.0) * 0.8 + stick.normalized() * 0.2
	if stick.x:
		Input.action_press("right" if stick.x > 0 else "left", absf(stick.x))
	if stick.y:
		Input.action_press("forward" if stick.y > 0 else "back", absf(stick.y))


func _move(at: Vector3, leap := false) -> void:
	_start(("jump to " if leap else "walk to ") + str(at))
	if leap:
		Input.action_press("jump")
		for tick in 23:
			_steer(at - g.p.position)
			if tick == 22:
				Input.action_release("jump")
			await process_frame
		Input.action_press("jump")
	await _land(at)


func _land(at: Vector3) -> void:
	while true:
		if g.mode != "play":
			_fail("unexpected " + g.mode)
			return
		var offset: Vector3 = at - g.p.position
		if offset.length() < 0.16 and g.p.is_on_floor() and g.p.velocity.length() < 1:
			break
		_steer(offset)
		await process_frame
	_steer(Vector3.ZERO)
	Input.action_release("jump")
	await process_frame


func _partial_fall() -> void:
	await _move(Vector3(0, 0, -10))
	_start("walk onto a partially charged reflection")
	var r: Dictionary = g.stage.chapter.reflections[0]
	Input.action_press("lantern")
	for tick in 18:
		await process_frame
	Input.action_release("lantern")
	if r.charge <= 0 or r.held > 0 or r.floor.collision_layer != 0:
		_fail("expected partial charge without collision")
		return
	_steer(Vector3.FORWARD)
	while g.mode == "play":
		await process_frame
	_steer(Vector3.ZERO)
	if g.mode != "revision" or g.p.position.y >= g.stage.low or g.profile.anchor != 0:
		_fail("expected a fall at the first gap")
		return
	await _arrive("weir")
	if g.profile.flags.deaths != 1 or g.p.position.distance_to(Vector3(0, 0, -2)) > 0.1:
		_fail("wrong checkpoint recovery")
	print("FLOOD partial charge stayed non-solid; checkpoint recovered")


func _freeze(index: int) -> void:
	_start("freeze %s reflection %d" % [g.stage.room, index + 1], 120)
	var r: Dictionary = g.stage.chapter.reflections[index]
	Input.action_press("guard")
	Input.action_press("lantern")
	while r.held <= 0 and g.mode == "play":
		if r.floor.collision_layer != 0:
			_fail("water became solid before full charge")
			return
		await process_frame
	Input.action_release("lantern")
	Input.action_release("guard")
	if g.mode != "play" or r.floor.collision_layer != 1:
		_fail("missing frozen floor")
	print("FLOOD ", phase, " at ", g.p.position)
	await process_frame


func _pogo(at: Vector3, climb: bool) -> void:
	_start(g.stage.room + " bell to " + str(at))
	Input.action_press("jump")
	if not climb:
		_steer(at - g.p.position)
	for tick in (20 if climb else 30):
		await process_frame
	Input.action_release("jump")
	Input.action_press("strike")
	_steer(at - g.p.position)
	await process_frame
	Input.action_release("strike")
	if g.stage.chapter.bell_pulse <= 0 or g.p.velocity.y < 10:
		_fail("air strike did not bounce")
		return
	print("FLOOD ", phase, " launch=", g.p.velocity.y)
	if climb:
		while g.p.velocity.y > 0.5:
			await process_frame
		Input.action_press("jump")
		await process_frame
		if g.p.velocity.y < 7:
			_fail("no moth burst after pogo")
			return
	await _land(at)
	print("FLOOD landed ", g.p.position)


func _probe_gap(edge: float, bank: float) -> void:
	_start("unlit Weir running jump at z=" + str(edge))
	_steer(Vector3.FORWARD)
	# Jump just inside coyote time; burst near the end of the descent.
	while g.p.position.z > edge - 0.35:
		await process_frame
	var takeoff: Vector3 = g.p.position
	Input.action_press("jump")
	for tick in 43:
		if tick == 42:
			Input.action_release("jump")
		await process_frame
		if tick == 0 and g.p.velocity.y < 7:
			_fail("missed running jump")
			return
	Input.action_press("jump")
	await process_frame
	if g.p.velocity.y < 7:
		_fail("missed late burst")
		return
	while g.mode == "play" and not g.p.is_on_floor():
		await process_frame
	Input.action_release("jump")
	_steer(Vector3.ZERO)
	for r in g.stage.chapter.reflections:
		if r.target.position.z < edge and r.floor.collision_layer != 0:
			_fail("probe floor unexpectedly solid")
			return
	if g.mode == "play" and g.p.position.z <= bank + 0.2:
		print("FLOOD BYPASS: unlit Weir gap from ", takeoff, " to ", g.p.position)
	elif g.mode == "revision" and g.p.position.y < g.stage.low:
		print("FLOOD unlit running jump fell from ", takeoff)
	else:
		_fail("inconclusive jump probe")
