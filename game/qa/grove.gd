extends "res://qa/crossing.gd"

## --fixed-fps 60 --quit-after 30000 --script res://qa/grove.gd -- --qa --grove
## Reuse Crossing's stick, action and timeout helpers, not its starting profile.
## After New Game, all travel, combat and progression are through player input.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not ("--qa" in args and "--grove" in args):
		push_error("GROVE requires -- --qa --grove")
		quit(2)
		return
	_run.call_deferred()


func _fail(reason: String) -> void:
	if failed:
		return
	failed = true
	push_error("GROVE FAIL: %s: %s at tick %d" % [phase, reason, Engine.get_physics_frames()])
	if g and g.get("stage"):
		print("room=", g.stage.room, " mode=", g.mode, " feet=", g.p.position,
			" hp=", g.hp, " soot=", g.p.soot, " hint=", g.stage.prompt)
	quit(1)


func _run() -> void:
	seed(314159)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.command("new")
	await _greeting()
	await _door(Vector3(11.5, 0, -7), "descent")
	await _descent(false)
	await _glade(false)
	await _tombs()
	await _bring_cinder()
	if not g.stage.cinder or g.stage.chapter.gate.collision_layer != 0:
		_fail("missing companion or closed bell gate on return")
		return
	await _walk(Vector3(0, 0, -52))
	await _thorn(0, true)
	await _door(Vector3(0, 0, 1), "glade", true)
	await _glade(true)
	await _descent(true)
	await _greeting()
	if not g.stage.cinder or not g.profile.flags.get("orchard_open", false) or g.profile.flags.deaths != 0:
		_fail("expected Cinder, first flower and no revisions")
		return
	if not failed:
		var ticks := Engine.get_physics_frames()
		g.queue_free()
		await process_frame
		for mix in 6:
			OS.delay_msec(20)
			await process_frame
		print("GROVE PASS: Conservatory -> Descent -> Glade -> Tombs -> Bridge -> Pear",
			" and back with Cinder, zero deaths in ", ticks, " ticks")
		quit(0)


func _greeting() -> void:
	# Maren chains conversations across brief returns to play.
	_start("Conservatory greeting", 900)
	while not g.stage or g.stage.room != "conservatory" or g.stage.chapter.greeting:
		if g.mode == "speech" and g.elapsed > 0.25:
			Input.action_press("listen")
			await process_frame
			Input.action_release("listen")
		await process_frame
	print("GROVE Conservatory greeting complete, Cinder=", g.stage.cinder != null)


func _door(at: Vector3, room: String, reverse := false) -> void:
	await _walk(at)
	if not reverse and g.stage.room in ["descent","loft"]:
		_start("cross "+g.stage.room,3300)
		await preload("res://qa/way_driver.gd").new().cross(g,_fail)
	await _listen("door to " + room)
	_start("enter " + room)
	while g.mode != "play" or g.stage.room != room or g.stage.time == 0 or not g.p.is_on_floor():
		await process_frame
	if g.profile.backward != reverse or (reverse and not g.stage.cinder):
		_fail("wrong entry direction or missing Cinder")
	print("GROVE entered ", room, " at ", g.p.position, " hp=", g.hp)


func _descent(reverse: bool) -> void:
	var span = g.stage.chapter.span
	if reverse:
		await _walk(Vector3(0, -1.6, -69.8))
		await _walk(Vector3(0, -1.25, -61.7), true)
		await _walk(Vector3(0, -0.65, -56.5), true)
		await _walk(Vector3(0, -0.65, -42))
	else:
		await _walk(Vector3(0, 0, -21.45))
		await _walk(Vector3(0, -0.65, -30.5), true)
		if span.collision_layer != 0:
			_fail("unlit arch already solid")
			return
		Input.action_press("lantern")
	await _walk(span.position)
	if span.collision_layer == 0 or g.p.aiming == reverse:
		_fail("expected lit arch outbound and Cinder's light on return")
		return
	print("GROVE arch supported at ", g.p.position, " aiming=", g.p.aiming)
	await _walk(Vector3(0, -0.65, -28 if reverse else -41))
	Input.action_release("lantern")
	if reverse:
		await _walk(Vector3(0, -0.65, -24.9))
		await _walk(Vector3(0, 0, -18.5), true)
		await _walk(Vector3(0, 0, -8))
		await _listen("Cinder on the path home")
		await _dialogue(1)
		await _walk(Vector3(0, 0, 1))
		await _listen("Conservatory door")
	else:
		await _walk(Vector3(0, -0.65, -58.45))
		await _walk(Vector3(0, -1.25, -66.45), true)
		await _walk(Vector3(0, -1.6, -71.5), true)
		await _door(Vector3(0, -1.6, -85), "glade")


func _glade(reverse: bool) -> void:
	var first := 1 if reverse else 0
	await _thorn(first, reverse)
	await _vine(first, reverse)
	await _vine(1 - first, reverse)
	await _thorn(1 - first, reverse)
	if reverse:
		await _door(Vector3(0, 0, 1), "descent", true)
	else:
		await _door(Vector3(0, 0, -101), "tombs")


func _thorn(index: int, reverse: bool) -> void:
	var hedge: Dictionary = g.stage.chapter.hedges[index]
	var offset := Vector3.FORWARD * 3.0 if reverse else Vector3.BACK * 3.0
	await _walk(hedge.at + offset)
	_start("illuminate thorns at %s" % hedge.at)
	if hedge.open > g.stage.time:
		_fail("expected closed thorns")
		return
	Input.action_press("guard")
	Input.action_press("lantern")
	while hedge.open <= g.stage.time:
		await process_frame
	Input.action_release("lantern")
	Input.action_release("guard")
	await _walk(hedge.at)
	if hedge.open <= g.stage.time or hedge.shoots[0].scale.y > 0.1:
		_fail("thorns not withdrawn underfoot")
		return
	await _walk(hedge.at - offset)
	print("GROVE cleared thorns at ", hedge.at, " reverse=", reverse)


func _vine(index: int, reverse: bool) -> void:
	var vine = g.stage.chapter.swings[index]
	var start: Vector3 = vine.b if reverse else vine.a
	var finish: Vector3 = vine.a if reverse else vine.b
	await _walk(start)
	_start("catch vine %d" % (index + 1))
	if vine.riding:
		_fail("caught without jumping")
		return
	Input.action_press("jump")
	while not vine.riding:
		await process_frame
	Input.action_release("jump")
	_start("ride vine %d" % (index + 1))
	while g.p.position.distance_to(finish + Vector3.UP * vine.LIFT) > 0.02:
		if not vine.riding:
			_fail("dismounted before the far lip")
			return
		await process_frame
	# Even once the vine stops over the bank, it should wait for a second jump.
	for tick in 10:
		await process_frame
	if not vine.riding or g.p.is_on_floor():
		_fail("automatic release without a second jump")
		return
	Input.action_press("jump")
	await process_frame
	Input.action_release("jump")
	while vine.riding or not g.p.is_on_floor():
		await process_frame
	if g.p.position.distance_to(finish) > 1.0:
		_fail("missed the far bank")
		return
	print("GROVE vine ", index + 1, " jump + release ", start, " -> ", g.p.position)


func _tombs() -> void:
	await _thorn(0, false)
	await _walk(Vector3(0, 0, -35.4))
	var gate = g.stage.chapter.gate
	var center: Vector3 = gate.position + Vector3.UP
	if g.stage.foes.clear(center + Vector3.BACK, center + Vector3.FORWARD):
		_fail("no physical barrier before Mantis")
		return
	print("GROVE bell gate blocks passage at ", center)
	await _walk(Vector3(0, 0, -43.8))
	_start("defeat Bell-Mantis", 480)
	if g.profile.flags.get("mantis_defeated", false):
		_fail("Mantis defeated before striking")
		return
	while not g.profile.flags.get("mantis_defeated", false):
		Input.action_press("strike")
		await process_frame
		Input.action_release("strike")
		await process_frame
	while gate.collision_layer != 0:
		await process_frame
	print("GROVE Bell-Mantis defeated at ", g.p.position, " gate open, hp=", g.hp)
	await _walk(g.stage.chapter.SHRINE)
	if g.profile.flags.get("moth_burst", false):
		_fail("burst granted before listening")
		return
	await _listen("moth shrine")
	await _dialogue(1)
	if not g.profile.flags.get("moth_burst", false):
		_fail("shrine did not unlock burst")
		return
	print("GROVE shrine granted burst at ", g.p.position)
	await _walk(Vector3(0, 0, -62.5))
	_start("first jump below terrace")
	Input.action_press("jump")
	_steer(Vector3.FORWARD)
	while g.p.position.y < 1.5:
		await process_frame
	Input.action_release("jump")
	await process_frame
	await _walk(Vector3(0, 2.2, -68), true)
	print("GROVE double jump landed at ", g.p.position)
	await _door(Vector3(0, 2.2, -85), "bridge")


func _bring_cinder() -> void:
	# Complete the intervening chapter so the return tests the real homeward state.
	for i in 3:
		var span: Dictionary = g.stage.chapter.spans[i]
		await _walk(span.seed.position + Vector3.BACK * 1.1)
		await _shine(i, false)
		await _walk(span.body.position)
		await _walk(span.body.position + Vector3.FORWARD * 7.0)
	await _door(Vector3(0, 0, -57), "pear")
	await _walk(Vector3(-6, 0, -12.9))
	await _shine(0, true)
	await _walk(Vector3(5.8, 0, -13.4))
	await _walk(Vector3(5.8, 1.25, -18.8), true)
	await _walk(Vector3(5.8, 2.5, -21.9), true)
	await _shine(1, true)
	await _walk(Vector3(-4.6, 0, -29.9))
	await _shine(2, true)
	await _walk(Vector3(0, 0, -20))
	await _listen("ask the seed")
	await _dialogue(4)
	await _door(Vector3(0, 0, 1), "bridge", true)
	for i in [2, 1, 0]:
		var span: Dictionary = g.stage.chapter.spans[i]
		await _walk(span.body.position + Vector3.FORWARD * 6.5)
		await _walk(span.body.position)
		await _walk(span.seed.position)
	await _door(Vector3(0, 0, 1), "tombs", true)
