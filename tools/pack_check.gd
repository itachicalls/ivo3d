extends SceneTree

# Run this external script against the exported pack. Resolve resource paths
# as the shipped game would, without any res://qa or source-tree fallback.
func _initialize() -> void:
	if "--qa" not in OS.get_cmdline_user_args() or ResourceLoader.exists("res://qa/tour.gd"):
		printerr("Require a production pack and isolated profile.")
		quit(1)
		return
	run.call_deferred()

func run() -> void:
	if ResourceLoader.exists("res://assets/paintings/panels/field.png"):
		printerr("Obsolete prologue painting in release")
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.profile.begin()
	game.profile.flags.met_maren = true
	for id in game.ROOMS:
		game.travel(id)
		for n in 62:
			await physics_frame
		if game.stage.room != id or not game.stage.chapter or game.stage.fruit.is_empty():
			printerr("Failed to load ", id)
			quit(1)
			return
		print("PACK ",id)
	var count:int = game.ROOMS.size()
	var shots := 0
	for key in game.cinema.SHOTS:
		game.cinema.line(game,key,"","check")
		var take = game.cinema.take
		if not take or not take.shot or root.get_camera_3d() != take.camera:
			printerr("Failed to stage ",key)
			quit(1)
			return
		for i in 12:
			take.step(1.0/30)
		shots += 1
	game.cinema.cut(game)
	if shots != 15 or root.get_camera_3d() != game.p.camera:
		printerr("Cinematic routing failure")
		quit(1)
		return
	game.queue_free()
	game = null
	# The dummy mixer releases its final Ogg references on the audio clock,
	# which is independent of the accelerated physics clock.
	for frame in 6:
		await process_frame
		OS.delay_msec(20)
	print("PACK_OK ",count," rooms, ",shots," film sets")
	quit()
