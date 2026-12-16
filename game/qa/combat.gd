extends SceneTree
## Staged closeups with real room lighting, reactions and projectile drivers.
## Run at 60 Hz; --write-movie <path>.avi --fixed-fps 30 for slow motion.
const Flight = preload("res://combat/flight.gd")
const DT := 1.0/60.0
const MARK := Vector3(0,0,-10)
var game
var stage
var lens := Camera3D.new()
var render := false
var folder := ProjectSettings.globalize_path("res://../review/combat/")
var failed := false
var checks := 0

func _initialize() -> void:
	if not "--qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	render = DisplayServer.get_name() != "headless"
	if render:
		DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func _process(_dt:float) -> bool:
	expect(Engine.get_process_frames()<1400,"timeout",false)
	return false

func expect(ok:bool,label:String,count:=true) -> void:
	if not ok and not failed:
		failed = true
		push_error("COMBAT FAIL: "+label)
		quit(1)
	if count:
		checks += 1

func frame(label:="") -> void:
	await process_frame
	if render and label!="":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.save_png(folder+label+".png")==OK,label,false)

func aim(at:Vector3, distance:float, side:float=0) -> void:
	lens.position = at + Vector3(side,0.34,distance)
	lens.look_at(at)
	lens.fov = 34

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.profile.begin()
	game.travel("glade")
	while game.mode!="play":
		await process_frame
	game.set_physics_process(false)
	stage = game.stage
	stage.foes.quiet_all()
	stage.foes.tick(DT)
	stage.p.hide()
	game.book.hide()
	root.add_child(lens)
	lens.make_current()
	await frame()
	await calm()
	await flights()
	await recoil()
	await keeper()
	await parry()
	game.queue_free()
	lens.queue_free()
	for i in 8:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("COMBAT_OK ",checks," checks: halo, trails, recoil, shatter, immunity, parry and retirement")
		quit()

func calm() -> void:
	var arena = stage.foes
	arena.spawn("wickling",MARK,"trial")
	var ally = arena._fears.back()
	ally.heading = Vector3(-0.4,0,0.9).normalized()
	arena.resolve(ally,true)
	expect(not ally.wild() and ally.halo.visible,"calm mark")
	var rested:Basis
	for i in 120:
		aim(MARK+Vector3.UP*0.67,2.79+0.23*sin(i*0.026),-0.78+0.008*i)
		ally.phase += DT
		ally._pose(DT)
		arena.fx.tick(DT)
		stage.cast.tick(DT)
		if i==31:
			rested = ally.halo.get_child(1).basis
		await frame("halo" if i==73 else "")
	expect(ally.halo.global_position.y>ally.height,"clear of head")
	expect(not rested.is_equal_approx(ally.halo.get_child(1).basis),"opening wings")
	game.book.options.reduced_motion = true
	ally._pose(DT)
	var freeze:Transform3D = ally.halo.transform
	ally.phase += 0.64
	ally._pose(DT)
	expect(freeze.is_equal_approx(ally.halo.transform),"motion option")
	game.book.options.reduced_motion = false
	var emblem = ally.halo
	ally.dismiss()
	arena.tick(DT)
	await frame()
	expect(not is_instance_valid(emblem),"emblem retirement")

func flights() -> void:
	aim(MARK+Vector3.UP*1.24,5.5)
	var all: Array[Node3D] = []
	for k in 4:
		var gem := Flight.new(k)
		stage.add_child(gem)
		all.append(gem)
		gem.launch(_arc(k,0),Vector3.FORWARD if k==3 else Vector3.RIGHT)
	for i in 94:
		for k in 4:
			var gem = all[k]
			var dest := _arc(k,i+1)
			gem.advance(dest, Vector3.FORWARD if k==3 else dest-gem.position,DT)
		await frame("flights" if i==55 else "")
	for k in 4:
		var gem = all[k]
		var at:Vector3 = gem.position
		gem.advance(Vector3.ZERO,Vector3.DOWN,0)
		expect(at==gem.position and gem.global_transform.is_finite(),"zero delta")
		if k!=3:
			expect(gem._history[0]==at and gem._history[8].distance_to(at)>0.01,"travel history")
			gem.launch(MARK,Vector3.DOWN)
			expect(gem._history[-1]==MARK,"reused flight")
		gem.queue_free()
	await frame()

func _arc(k:int,i:int) -> Vector3:
	if k==3:
		return MARK+Vector3.BACK*(0.38+(55-i)*0.046)
	var speed:float = [16.8,-8.3,8.3][k]
	var x := (i-55)*DT*speed + (1.07 if k!=1 else -1.07)
	var height := 2.42-0.756*k + 0.09*sin(x*2.33+k)
	return MARK+Vector3(x,height,0)

func recoil() -> void:
	var arena = stage.foes
	arena.spawn("margin_hound",MARK,"test_hit")
	var fear = arena._fears.back()
	var body = fear.body
	aim(MARK+Vector3.UP*0.72,2.97,1.06)
	stage.cast.tick(DT)
	var pose:Node3D = body.get_node("Stature/Motion")
	var base:Transform3D = pose.transform
	fear.hit(MARK+Vector3(1.1,0,0.8),1)
	expect(fear.hp==1 and fear.wild(),"nonfatal hit")
	for i in 80:
		if i==48:
			fear.hit(MARK+Vector3.LEFT,2)
			expect(not fear.wild() and body.visible,"gameplay resolves before shatter")
		arena.tick(DT)
		stage.cast.tick(DT)
		if i==4:
			expect(not pose.transform.is_equal_approx(base),"directional recoil")
		await frame({5:"hit",63:"shatter"}.get(i,""))
	expect(not is_instance_valid(body) and arena.fx._retiring.is_empty(),"retired")
	expect(arena.fx._fading.is_empty(),"burst cleanup")

func keeper() -> void:
	stage.p.show()
	stage.p.reset_at(MARK)
	aim(MARK+Vector3.UP*0.89,3.6,-1.32)
	var start:Vector3 = stage.p.model.lamp_position()
	stage.immunity = 0
	stage.hurt(MARK+Vector3(-1.0,0,-0.4))
	stage.hurt(MARK+Vector3.RIGHT)
	expect(game.hp==3 and stage.p.velocity.x>0,"only first hit applied")
	for i in 54:
		stage.foes.fx.tick(DT)
		stage.p.model.pose(DT,0,0,true,false,false,0,1)
		if i==7:
			expect(stage.p.model.lamp_position().distance_to(start)>0.04,"lantern follow-through")
		await frame("keeper" if i==7 else "")
	expect(stage.p.model._hurt_age>=stage.p.model.HURT_LENGTH,"recovered")

func parry() -> void:
	var arena = stage.foes
	stage.p.flags.parry = true
	stage.p.aiming = true
	stage.p.guarding = true
	stage.immunity = 0
	arena.fire(arena.chest()+Vector3.FORWARD*1.8,Vector3.BACK,false)
	for i in 16:
		await physics_frame
		arena.tick(DT)
	expect(arena._shots.size()==1 and arena._shots[0].friendly,"reflected")
	var shot = arena._shots[0]
	expect(shot.node._kind==Flight.PARRY and shot.velocity.z<0,"distinct return")
	expect(game.hp==3 and shot.node._age<0.16,"clean parry")
	expect(arena._riposte>0.0,"fresh cloak opens a counter")
	stage.p.aiming = false
	stage.p.guarding = false
	arena.spawn("auditor",MARK+Vector3.FORWARD*1.62,"trial_counter")
	var auditor = arena._fears.back()
	arena.attack("strike")
	expect(auditor.hp==2 and arena._riposte==0.0,"one powered answer")
	arena.attack("strike")
	expect(auditor.hp==1,"no repeat bonus")
	arena.attack("strike")
	expect(not auditor.wild(),"heavy chain finishes")
	arena.quiet_all()
	await frame()
	expect(arena._shots.is_empty() and not is_instance_valid(shot.node),"room cleanup")
