extends SceneTree

## Run at --fixed-fps 60 with -- --qa --crossing. Drive between physics ticks:
## action_press during process_frame is visible to the game's next physics step.
var g
var phase := "setup"
var deadline := 600
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not ("--qa" in args and "--crossing" in args):
		push_error("CROSSING requires -- --qa --crossing")
		quit(2)
		return
	_run.call_deferred()


func _process(_delta: float) -> bool:
	# Independent of the coroutine: script errors or stalled interactions must
	# fail before --quit-after can terminate the process with a success code.
	if not failed and Engine.get_physics_frames() > deadline:
		_fail("timeout")
	return false


func _start(label: String, budget := 300) -> void:
	phase = label
	deadline = Engine.get_physics_frames() + budget


func _fail(reason: String) -> void:
	if failed:
		return
	failed = true
	push_error("CROSSING FAIL: %s: %s at tick %d" % [phase, reason, Engine.get_physics_frames()])
	if g and g.get("stage"):
		print("room=", g.stage.room, " mode=", g.mode, " feet=", g.p.position,
			" hp=", g.hp, " soot=", g.p.soot, " hint=", g.stage.prompt)
	quit(1)


func _run() -> void:
	seed(314159)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.profile.begin()
	g.profile.flags.moth_burst = true
	g.travel("bridge")
	await _arrive("bridge")
	await _fall()

	for i in 3:
		var span: Dictionary = g.stage.chapter.spans[i]
		await _walk(span.seed.position + Vector3.BACK * 1.1)
		await _shine(i, false)
		await _walk(span.body.position)
		if i == 0:
			await _pause(span)
		await _walk(span.body.position + Vector3.FORWARD * 7.0)
		print("CROSSING outbound span ", i + 1)
	await _walk(Vector3(0, 0, -57))
	await _listen("pear door")
	await _arrive("pear")

	await _walk(Vector3(-6, 0, -12.9))
	await _shine(0, true)
	# Take both 1.25 m steps to the high glass with held jumps.
	await _walk(Vector3(5.8, 0, -13.4))
	await _walk(Vector3(5.8, 1.25, -18.8), true)
	await _walk(Vector3(5.8, 2.5, -21.9), true)
	await _shine(1, true)
	await _walk(Vector3(-4.6, 0, -29.9))
	await _shine(2, true)
	if g.stage.chapter.count != 3 or not g.stage.chapter.core or g.stage.cinder:
		_fail("expected an opened Pear before birth")
		return
	await _walk(Vector3(0, 0, -20))
	await _listen("ask the seed")
	await _dialogue(4)
	if not g.stage.cinder or not g.profile.flags.get("cinder_following", false):
		_fail("Cinder did not emerge")
		return
	print("CROSSING birth")
	await _walk(Vector3(0, 0, 1))
	await _listen("bridge door")
	await _arrive("bridge")

	for i in [2, 1, 0]:
		var span: Dictionary = g.stage.chapter.spans[i]
		if not span.solid or not g.stage.cinder:
			_fail("missing return span %d or companion" % (i + 1))
			return
		await _walk(span.body.position + Vector3.FORWARD * 6.5)
		await _walk(span.body.position)
		await _walk(span.seed.position)
		print("CROSSING return span ", i + 1)
	await _walk(Vector3(0, 0, 1))
	await _listen("Tomb Row door")
	await _arrive("tombs")
	if not g.stage.cinder or not g.profile.backward or g.profile.flags.deaths != 1:
		_fail("expected Cinder, reverse entry and only the deliberate fall")
		return
	if not failed:
		var ticks := Engine.get_physics_frames()
		# The dummy audio driver still mixes in real time under --fixed-fps.
		# Let it retire the scene's stopped streams before engine shutdown.
		g.queue_free()
		await process_frame
		for mix in 6:
			OS.delay_msec(20)
			await process_frame
		print("CROSSING PASS: Bridge -> Pear -> Bridge -> Tombs in ", ticks, " ticks")
		quit(0)


func _arrive(room: String) -> void:
	_start("enter " + room)
	# CharacterBody3D retains the previous room's floor result until it moves.
	while g.mode != "play" or g.stage.room != room or g.stage.time == 0 or not g.p.is_on_floor():
		await process_frame
	print("CROSSING entered ", room, " at ", g.p.position)


func _steer(offset: Vector3) -> void:
	var forward: Vector3 = g.p.camera.heading
	var stick := Vector2(offset.dot(forward.cross(Vector3.UP)), offset.dot(forward))
	# Ease off in the last metre, compensating for the stick's radial dead zone.
	if stick.length() > 0.06:
		stick = stick.limit_length(1.0) * 0.8 + stick.normalized() * 0.2
	else:
		stick = Vector2.ZERO
	Input.action_release("left")
	Input.action_release("right")
	Input.action_release("forward")
	Input.action_release("back")
	if stick.x:
		Input.action_press("right" if stick.x > 0 else "left", absf(stick.x))
	if stick.y:
		Input.action_press("forward" if stick.y > 0 else "back", absf(stick.y))


func _walk(at: Vector3, jump := false) -> void:
	_start("reach %s" % at, 420)
	if jump:
		Input.action_press("jump")
	while true:
		if g.mode != "play":
			_fail("unexpected " + g.mode)
			break
		var offset: Vector3 = at - g.p.position
		if offset.length() < 0.16 and g.p.is_on_floor() and g.p.velocity.length() < 1.0:
			break
		_steer(offset)
		await process_frame
	_steer(Vector3.ZERO)
	Input.action_release("jump")
	await process_frame


func _fall() -> void:
	_start("fall through unlit span")
	_steer(Vector3(-1, 0, -8))
	while g.mode == "play":
		await process_frame
	_steer(Vector3.ZERO)
	if g.mode != "revision" or g.p.position.y >= g.stage.low or g.profile.anchor != 0:
		_fail("expected a fall after touching the first checkpoint")
		return
	await _arrive("bridge")
	if g.profile.flags.deaths != 1 or g.p.position.distance_to(Vector3(-1, 0, -2)) > 0.1 or g.hp != 4:
		_fail("checkpoint recovery")
		return
	print("CROSSING fall and checkpoint recovery")


func _shine(index: int, mirror: bool) -> void:
	_start("light %s %d" % ["mirror" if mirror else "span", index + 1])
	var chapter = g.stage.chapter
	var key := "glass_%d" % index
	Input.action_press("guard")
	Input.action_press("lantern")
	while g.mode == "play":
		await process_frame
		var lit: bool = g.profile.flags.get(key, false) if mirror else chapter.spans[index].solid
		if lit:
			break
	Input.action_release("lantern")
	Input.action_release("guard")
	if g.mode != "play":
		_fail("unexpected " + g.mode)
	elif mirror:
		print("CROSSING mirror ", index + 1, " at ", g.p.position)
	await process_frame


func _pause(span: Dictionary) -> void:
	_start("pause on first lit span")
	Input.action_press("pause")
	await process_frame
	Input.action_release("pause")
	var life: float = span.life
	var feet: Vector3 = g.p.position
	_steer(Vector3.FORWARD)
	for tick in 30:
		await process_frame
	_steer(Vector3.ZERO)
	if g.mode != "pause" or span.life != life or g.p.position != feet:
		_fail("pause did not freeze the span and player")
		return
	# Folio listens for discrete key events, not polled Input actions.
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	while g.mode != "play" or span.life >= life:
		await process_frame
	print("CROSSING pause and resume")


func _listen(label: String) -> void:
	_start(label)
	Input.action_press("listen")
	await process_frame
	Input.action_release("listen")
	await process_frame


func _dialogue(lines: int) -> void:
	for i in lines:
		_start("birth line %d" % (i + 1))
		while g.mode != "speech" or g.elapsed < 0.25:
			await process_frame
		await _listen(phase)
	while g.mode != "play":
		await process_frame
