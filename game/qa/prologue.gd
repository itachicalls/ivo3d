extends SceneTree

## Optional real game recording. Use --write-movie <path>.avi --fixed-fps 30.
## This drives Begin once; no scripted camera, fake frames or story jumps.
var game

func _initialize() -> void:
	if not "--qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.command("new")
	var seen := []
	for i in 2400:
		await physics_frame
		if game.cinema.take and not game.cinema.key in seen:
			seen.append(game.cinema.key)
		if game.mode == "speech" and game.book._margins.speaker == "Maren" and game.elapsed >= 1.5:
			break
	var complete:bool = seen == ["field","keepers","lantern","crack"] and game.profile.flags.get("prologue_seen",false)
	game.queue_free()
	for i in 6:
		await process_frame
		OS.delay_msec(20)
	print("PROLOGUE_OK" if complete else "PROLOGUE_FAIL",seen)
	quit(0 if complete else 1)
