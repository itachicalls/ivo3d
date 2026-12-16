extends SceneTree
## Isolated Canopy: old-format save, first activation, idle danger, pause,
## lethal revision, restart from the new fruit, Continue and active victory.
var g
var boss
var driver = preload("breath_driver.gd").new()
var failed := false
var shots := {}

func _initialize() -> void:
	if "--qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	if not ok and not failed:
		failed = true
		printerr("SUMMIT FAIL: ",label," ",g.mode," ",g.p.position," HP ",g.hp)
		if is_instance_valid(boss):
			printerr("phase ",boss.phase," hp ",boss.hp," returns ",boss.returns," light ",boss.light," ",g.stage.prompt)
		quit(1)

func frames(n:int) -> void:
	for i in n:
		await process_frame

func capture(id:String) -> void:
	if DisplayServer.get_name()=="headless" or shots.has(id):
		return
	shots[id] = true
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../review/sleeve/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_png(dir+id+".png")==OK,"render")

func approach() -> void:
	driver.release()
	for i in 300:
		driver.release()
		if boss.active:
			return
		if g.mode=="play":
			if driver.go(g,boss.eye+Vector3.BACK*2.92):
				Input.action_press("listen")
		elif g.mode=="speech" and g.elapsed>0.27:
			Input.action_press("listen")
		await process_frame
	check(false,"summit prompt")

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.profile.begin()
	g.profile.room = "canopy"
	g.profile.anchor = 4
	g.profile.flags.merge({"moth_burst":true,"sentence":true,"parry":true,"quiet":true,"lend":true,
		"found_cue":true,"canopy_silk":true,"cinder_following":true,"cinder_said_canopy":true})
	check(g.profile.write(),"legacy fixture")
	g.command("continue")
	await frames(96)
	check(g.hp==4 and g.profile.anchor==4,"old v1 fruit")
	boss = g.stage.chapter.breath
	g.p.reset_at(boss.eye+Vector3(0,0.02,5.1))
	await frames(18)
	await approach()
	await frames(60)
	await capture("inhale")
	await frames(128)
	g._pause()
	var at:float = boss.clock
	await frames(14)
	check(g.mode=="pause" and boss.clock==at,"frozen boss")
	g.command("resume")
	await frames(92)
	await capture("bindings")
	await frames(24)
	check(g.hp<4 and boss.hp==[8,8],"pressure hits, no scripted progress")
	for i in 2300:
		if boss.phase==1 and boss.transition<=0:
			break
		driver.step(g)
		await process_frame
	driver.release()
	check(boss.phase==1 and g.profile.anchor==5,"counter checkpoint")
	# No guard or movement: wait for real shots to exhaust the mask.
	for i in 1420:
		if g.mode=="revision":
			break
		await process_frame
	check(g.mode=="revision","glass is dangerous")
	await frames(85)
	check(not boss.active and g.hp==4 and g.profile.anchor==5 and g.stage.foes._shots.is_empty(),"death and retirement")
	await approach()
	check(boss.phase==1 and boss.returns==0,"phase retry")
	for i in 1880:
		if boss.phase==2:
			break
		driver.step(g)
		if boss.returns==1:
			await capture("answer")
		await process_frame
	driver.release()
	check(boss.phase==2,"three returns")
	g.command("title")
	await frames(2)
	g.command("continue")
	await frames(90)
	boss = g.stage.chapter.breath
	check(g.profile.flags.found_cue and g.profile.anchor==5 and g.profile.flags.deaths==1,"continue inventory")
	await approach()
	check(boss.phase==2 and boss.focus==0,"continue final phase")
	for i in 2200:
		if g.mode=="credits":
			break
		driver.step(g)
		if boss.phase==2 and boss.rain>0.33:
			await capture("release")
		await process_frame
	driver.release()
	check(g.mode=="credits" and g.profile.flags.get("ending_spoken",false),"finish via choice")
	g.queue_free()
	for i in 8:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("SUMMIT_OK v1, pressure, pause, lethal glass, phase retry, Continue, victory")
		quit()
