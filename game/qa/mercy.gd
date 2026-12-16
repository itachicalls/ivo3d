extends "res://qa/campaign.gd"

## --headless --fixed-fps 60 --quit-after 65000 --script res://qa/mercy.gd -- --qa --shared
## Replace --shared with --tended for a separate fresh Begin-to-credits run.
## Inherit Campaign's title checks, complete itinerary, watchdog and input helpers.
var ending: String


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--qa" not in args or "--tour" in args or ("--shared" in args) == ("--tended" in args):
		printerr("MERCY requires -- --qa and exactly one of --shared or --tended, without --tour")
		quit(2)
		return
	ending = "shared" if "--shared" in args else "tended"
	OS.add_logger(errors)
	_run.call_deferred()


func _enter_key() -> void:
	if ending == "shared":
		await super._enter_key()
		return
	# Confirm Begin and turn the credit page using the controller.
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_A
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func _glade(reverse: bool) -> void:
	if not reverse:
		var before: int = g.profile.flags.calmed
		await _walk(Vector3(1.7, 0, -4.8))
		_start("calm the first Wickling", 150)
		Input.action_press("guard")
		Input.action_press("lantern")
		while g.profile.flags.calmed == before:
			await process_frame
		Input.action_release("lantern")
		Input.action_release("guard")
		print("MERCY Glade calm: ", before, " -> ", g.profile.flags.calmed)
	await super._glade(reverse)


func _door(at: Vector3, room: String, reverse := false) -> void:
	# Detour from the terrace immediately after the first successful burst.
	if room == "bridge" and not reverse:
		await _walk(Vector3(-1.8, 2.2, -73))
		await _walk(Vector3(-5.8, 3.35, -73), true)
		await _listen("amber flower")
		await _dialogue(1)
		_require(["shard_tombs"])
		if g.profile.flags.syllables != 1:
			_fail("expected first syllable in Tombs")
			return
		await _walk(Vector3(0, 2.2, -73))
	await super._door(at, room, reverse)


func _choir() -> void:
	if ending == "tended":
		await super._choir()
		return
	var choir = g.stage.chapter.choir
	var lamp := Vector3(-3.8, 0, -6.6)
	await _walk(lamp)
	await _listen("Lamp")
	await _dialogue(1)
	await _water([9.5, 23.5])
	await _walk(Vector3(4.6, 1.1, -24.4), true)
	await _listen("Name")
	await _dialogue(2)
	await _water([25.5, 30, 39.5], 1)
	await _walk(Vector3(-4.6, 0.85, -41.3), true)
	await _listen("Keeper")
	await _dialogue(1)
	_require(["choir_heard_lamp", "choir_heard_name", "choir_heard_keeper"])
	# Save the Name by extinguishing both outer windows on their own ledges.
	await _hold_light("choir_dark_keeper")
	if choir.over or g.profile.flags.get("pendulum", false):
		_fail("first outer window ended the song")
		return
	await _face(Vector3.BACK)
	await _water([38.5, 34, 22.5, 9.5], 2)
	await _walk(lamp)
	await _face(Vector3.FORWARD)
	await _hold_light("choir_dark_lamp")
	await _dialogue(4)
	_require(["choir_dark_keeper", "choir_dark_lamp", "aviary_true", "aviary_sung", "pendulum"])
	if g.profile.flags.aviary_name_lost or g.profile.flags.get("choir_dark_name", false):
		_fail("true verse lost the Name")
		return
	await _water([9.5, 25.5, 30, -choir.ring.a.z])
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
	await _home(Vector3(0, 3.9, -62))
	_require(["aviary_told"])


func _canopy() -> void:
	_require(["shard_tombs", "moth_burst", "pendulum", "sentence", "quiet", "parry", "lend"])
	if g.profile.flags.calmed < 4 or g.profile.flags.syllables < 2:
		_fail("not eligible for Shared before the final choice")
		return
	if ending == "shared":
		await super._canopy()
		return
	await _gallery("canopy")
	var canopy = g.stage.chapter
	await _walk(canopy.TURN + Vector3.BACK * 1.6)
	if not "Listen at the crack" in g.stage.prompt or canopy.offered:
		_fail("missing warning at the crack")
		return
	await _listen("turn away")
	await _dialogue(1)
	if not canopy.offered or canopy.closing:
		_fail("expected a separate lantern confirmation")
		return
	_start("seal the fruit")
	var started := Engine.get_physics_frames()
	Input.action_press("lantern")
	while not canopy.closing:
		await process_frame
	Input.action_release("lantern")
	var held := Engine.get_physics_frames() - started
	if held < 2.3 * Engine.physics_ticks_per_second:
		_fail("fruit sealed before a full 2.3 second beam")
		return
	print("MERCY intentional turn and beam: ", held, " ticks")
	_start("Tended paintings", 600)
	while g.mode != "credits":
		if g.mode == "speech" and g.elapsed > 0.25:
			await _listen("Tended painting")
		else:
			await process_frame


func _finish() -> void:
	_start("read " + ending + " credits")
	var menu = g.book._menu
	if not menu.is_visible_in_tree() or menu._home != "end" or menu._ending != ending or menu._page != "music":
		_fail("wrong ending or missing music credits")
		return
	await _enter_key()
	if menu._page != "credits" or g.mode != "credits":
		_fail("missing sound and lettering credits")
		return
	for room in g.ROOMS:
		if not route.has(room):
			_fail("never entered " + room)
	var regions: int = g.CARDS.size()
	if regions != 7:
		_fail("expected seven chapter cards")
	for room in g.CARDS:
		_require(["seen_" + room])
	var flags: Dictionary = g.profile.flags
	_require(["ending_" + ending])
	if flags.aviary_true != (ending == "shared"):
		_fail("Choir outcome changed before credits")
	if g.profile.endings != [ending] or flags.deaths != 0 or not g.saved:
		_fail("expected only the chosen ending saved without revision")
	if failed:
		return
	var ticks := Engine.get_physics_frames()
	_start("shutdown")
	g.queue_free()
	g = null
	for mix in 6:
		await process_frame
		OS.delay_msec(20)
	OS.remove_logger(errors)
	if not errors.first.is_empty():
		_fail(errors.first)
		return
	print("MERCY PASS: Begin -> ", ending.capitalize(), " credits; regions=", regions, " deaths=", flags.deaths,
		" calmed=", flags.calmed, " shattered=", flags.shattered, " syllables=", flags.syllables,
		" true_verse=", flags.aviary_true, " ticks=", ticks)
	quit(0)
