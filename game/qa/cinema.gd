extends SceneTree

## Staged lines, real run clock. Never call _line or step the director by hand.
const Hub = preload("res://chapters/hub.gd")
const Choir = preload("res://chapters/aviary_choir.gd")
const Chapel = preload("res://chapters/ink_ribs.gd")
const Eye = preload("res://chapters/canopy.gd")
var game
var failed := false
var returns := 0
var count := 0
var folder := ProjectSettings.globalize_path("res://../review/cinema/")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not ("--qa" in args and "--cinema" in args) or DisplayServer.get_name() == "headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func check(ok:bool,message:String) -> void:
	if not ok and not failed:
		failed = true
		push_error("CINEMA FAIL "+message)
		quit(1)

func _process(_dt:float) -> bool:
	check(Engine.get_physics_frames() < 18000,"passage timeout")
	return false

func frame(name:String) -> Image:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(folder+name+".png") == OK,"frame write failed "+name)
	# Measure only the running scene. Ignore captions, borders and key prompts.
	var sample := image.get_region(Rect2i(0,int(image.get_height()*0.09),
		image.get_width(),int(image.get_height()*0.65)))
	sample.resize(96,36,Image.INTERPOLATE_BILINEAR)
	return sample

func motion(a:Image,b:Image) -> int:
	var difference := 0
	for x in a.get_width():
		for y in a.get_height():
			var c := a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(c.r)+absf(c.g)+absf(c.b) > 0.04:
				difference += 1
	return difference

func passage(lines:Array) -> void:
	var previous := ""
	var beat := 0
	var target := returns+1
	game.say(lines,Vector3.INF,func(): returns+=1)
	for line in lines:
		var id:String = line[2]
		beat = beat+1 if id == previous else 0
		previous = id
		var label := "%02d_%s_%d"%[count,id,beat]
		while game.mode == "speech" and game.cinema.take.age < 0.4:
			await process_frame
		var take = game.cinema.take
		check(take and game.cinema.key == id and take.beat == beat,"cut order "+label)
		check(root.get_camera_3d() == take.camera and not game.stage.visible,"camera "+label)
		check(game.book._margins.line == line[1] and not game.p.enabled,"line "+label)
		var eye:Transform3D = take.camera.transform
		var a := await frame(label+"_a")
		while take.age < 2.65:
			await process_frame
		var b := await frame(label+"_b")
		var delta := motion(a,b)
		check(delta>1,"static "+label)
		if game.book.options.reduced_motion:
			check(take.camera.transform.is_equal_approx(eye),"reduced motion "+label)
		print("FILM ",label," changed=",delta," / 3456")
		count += 1
		while game.mode=="speech" and game.cinema.key == id and game.cinema.take.beat == beat:
			await process_frame
	while game.mode=="release":
		await process_frame
	check(returns==target and game.mode=="play" and game.p.enabled,"continuation")
	check(not game.cinema.take and game.stage.visible and root.get_camera_3d()==game.p.camera,"restore")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.profile.begin()
	game.profile.flags.merge({"prologue_seen":true,"met_maren":true})
	game.travel("conservatory")
	while game.mode != "play":
		await process_frame
	for lines in [Hub.PROLOGUE,Choir.VERSE,Chapel.HANDS,Eye.SPOKEN,Eye.SHARED,Eye.TENDED]:
		await passage(lines)
	check(count==28 and returns==6,"story coverage")
	game.book.options.large_text = true
	game.book.options.reduced_motion = true
	game.book.options.contrast = true
	game.book._adjust("quality",1)
	await passage(Hub.PROLOGUE.slice(2,3))
	game.say(Choir.VERSE,Vector3.INF,func(): returns+=1)
	game._pause()
	game.command("title")
	await process_frame
	check(not game.cinema.take and game.mode=="title" and not game.p.visible and returns==7,"title cleanup")
	game.queue_free()
	for mix in 8:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("CINEMA_OK 28 beats, 6 passages, accessible replay, return to title")
		quit()
