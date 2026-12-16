extends SceneTree

## Standalone proof of a single shot family, without a game or save profile.
## --script res://qa/rushes.gd -- --qa opening lantern:1
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or args[0] != "--qa" or not args[1].is_valid_identifier():
		quit(2)
		return
	_run.call_deferred(args)

func _run(args:PackedStringArray) -> void:
	var script := load("res://cinema/%s.gd"%args[1])
	if not script or not script.can_instantiate():
		quit(1)
		return
	var folder := ProjectSettings.globalize_path("res://../review/rushes/")
	DirAccess.make_dir_recursive_absolute(folder)
	for arg in args.slice(2):
		var key := arg.get_slice(":",0)
		if not key.is_valid_identifier():
			quit(2)
			return
		var film = preload("res://cinema/set.gd").new()
		root.add_child(film)
		film.position.y = 512
		film.stage(script,key)
		for beat in maxi(1,int(arg.get_slice(":",1))):
			if beat > 0:
				film.next_line()
			for i in 112:
				film.step(1.0/30.0)
				if i in [6,51,111]:
					await process_frame
					await RenderingServer.frame_post_draw
					var frame := root.get_texture().get_image()
					var path := folder+"%s_%d_%03d.png"%[key,beat,i]
					if frame.save_png(path) != OK:
						quit(1)
						return
		film.queue_free()
		await process_frame
	print("RUSHES_OK ",args[1])
	quit()
