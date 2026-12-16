extends SceneTree
## Regression fixtures for the long, non-silk route and the low fork.
const Driver = preload("res://qa/way_driver.gd")
const ROOMS = ["descent","loft","ink","ribs","salt","nursery","canopy"]
var errors := preload("res://qa/ascent.gd").Errors.new()
var g
var failed := false
var args := OS.get_cmdline_user_args()
var folder: String

func _initialize() -> void:
	if not "--qa" in args:
		quit(2)
		return
	OS.add_logger(errors)
	var path := ProjectSettings.globalize_path(get_script().resource_path)
	folder = path.get_base_dir().path_join("../../review/spillways").simplify_path()+"/"
	run.call_deferred()

func _process(_dt: float) -> bool:
	if not errors.first.is_empty() and not failed:
		failed = true
		printerr("WAYS FAIL: ",errors.first)
		quit(1)
	elif Engine.get_physics_frames()>21000:
		fail("route timeout")
	return false

func fail(reason: String) -> void:
	if failed:
		return
	failed = true
	push_error("WAYS FAIL: "+reason+" at "+str(g.p.position)+" hp="+str(g.hp))
	quit(1)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func snap(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	if "--cues" in args:
		print("FRAME ",Engine.get_process_frames()," ",id)
	DirAccess.make_dir_recursive_absolute(folder)
	if root.get_texture().get_image().save_png(folder+id+".png")!=OK:
		fail("image capture: "+id)

func enter(id: String) -> void:
	g.travel(id)
	while g.mode!="play":
		if g.mode=="speech":
			g._line()
		await process_frame
	g.book.chapter("")
	await wait(3)

func reload_save() -> void:
	var id: String = g.stage.room
	var hp: int = g.hp
	var index: int = g.profile.anchor
	g.command("title")
	await wait(2)
	g.command("continue")
	while g.mode!="play":
		await process_frame
	await wait(5)
	if g.stage.room!=id or g.profile.anchor!=index or g.hp!=hp:
		fail("Continue lost the room, fruit or mask")

func missed_cue(driver: Driver) -> void:
	# Let one call hit, then return one. Continue must restore a *partial*
	# answer without a free bridge or a shot already in flight.
	var box: Dictionary = g.stage.crossing.stages[0]
	await driver.walk(box.p)
	var hp: int = g.hp
	driver.watch("unanswered call",560)
	while driver.active() and g.hp==hp:
		await process_frame
	if box.answers!=0 or box.bridge.collision_layer!=0:
		fail("a missed call counted")
	while driver.active() and box.sent:
		await process_frame
	await driver.walk(box.p)
	driver.watch("first return")
	while driver.active() and not box.sent:
		await process_frame
	Input.action_press("lantern")
	Input.action_press("guard")
	while driver.active() and box.answers==0:
		await process_frame
	Input.action_release("guard")
	Input.action_release("lantern")
	await reload_save()
	box = g.stage.crossing.stages[0]
	if box.answers!=1 or box.bridge.collision_layer!=0 or box.sent or g.hp!=hp-1:
		fail("partial reply on Continue")

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for action in InputMap.get_actions():
		InputMap.action_erase_events(action)
		Input.action_release(action)
	g.set_process_input(false)
	g.profile.begin()
	var tests := ROOMS.filter(func(id): return "--"+id in args)
	if tests.is_empty():
		tests = ROOMS
	for id in tests:
		g.profile.flags.merge({"moth_burst":id!="descent","sentence":id!="descent" and id!="loft",
			"quiet":true,"parry":true,"lent_burst":id=="nursery","lend":true,"draft_done":true,
			"canopy_silk":false,"registrar":true,"cinder_said_canopy":true},true)
		await enter(id)
		var c = g.stage.crossing
		var lip: Vector3 = c.at(3.5 if id=="canopy" else 0.0,-2.15,0.025)
		g.p.reset_at(lip)
		await wait(18)
		await snap(id+"_mouth")
		var driver := Driver.new()
		driver.g = g
		driver.tree = self
		driver.p = g.p
		driver.fail = fail
		if id=="loft":
			await driver.walk(c.at(-4,-1.0))
			await driver.walk(c.at(-4,6.3))
			await driver.walk(c.at(-4,9.6))
			await wait(132)
			await snap("ferry")
			var s: Dictionary = c.stations[0]
			if not c.aboard(s) or s.phase<0.15:
				fail("moving carriage")
			g._pause()
			var where: Vector3 = s.body.position
			await wait(10)
			if s.body.position!=where:
				fail("moving while paused")
			g.command("resume")
			driver.aim(Vector3.LEFT)
			while g.mode=="play":
				await process_frame
			driver.aim(Vector3.ZERO)
			if g.mode!="revision":
				fail("expected a fall after leaving the cradle")
			while g.mode in ["revision","in"]:
				await process_frame
			await wait(6)
			if g.p.position.distance_to(lip)>0.1 or s.phase!=0.0 or s.body.position!=s.p:
				fail("fruit did not call ferry back")
		elif id=="ribs":
			await driver.walk(c.at(-4,-0.35))
			await driver.walk(c.at(-4,5.7))
			var hp: int = g.hp
			driver.watch("unguarded clapper")
			while driver.active() and g.hp==hp:
				await process_frame
			await driver.walk(c.at(-4,-0.35))
		elif id=="salt":
			await missed_cue(driver)
			c = g.stage.crossing
		var deaths: int = g.profile.flags.deaths
		await driver.cross(g,fail,id in ["descent","ribs"])
		if not g.p.is_on_floor() or deaths!=g.profile.flags.deaths or c.distance()<54.0:
			fail("end of "+id)
		if id=="canopy" and (c.calm or g.profile.anchor!=7 or not "Listen to the eye" in g.stage.prompt):
			fail("normal route to eye")
		if id=="nursery" and not g.profile.flags.lent_burst:
			fail("cost of Lend changed")
		if id in ["descent","ink","salt","nursery"]:
			await reload_save()
			c = g.stage.crossing
			if c.distance()<20:
				fail("mid-crossing save")
			if id=="descent" and c.span.collision_layer!=1 or id=="ink" and c.chase.collision_layer!=1:
				fail("restored bridge")
			if id=="salt" and (c.stages[0].answers!=2 or c.stages[1].answers!=2):
				fail("restored replies")
			if id=="nursery" and c.unwound!=1.0:
				fail("restored key")
	g.queue_free()
	for i in 8:
		OS.delay_msec(20)
		await process_frame
	if not failed:
		print("WAYS_OK ",tests,"; controller-only crossings, checkpoints and persistent mechanisms")
		quit(0)
