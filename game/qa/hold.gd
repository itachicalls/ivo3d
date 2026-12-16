extends SceneTree
## Exercise the actual player, chapter, combat and camera ticks, not pose helpers.
var g
var s
var p
var failed := false
var locked := 0
var min_clearance := INF
var folder: String

func _initialize() -> void:
	if "--qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var script_path := ProjectSettings.globalize_path(get_script().resource_path)
	folder = script_path.get_base_dir().path_join("../../review/hold").simplify_path()+"/"
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok and not failed:
		failed = true
		push_error("HOLD FAIL: %s at %s, %s" % [what,p.position,g.mode])
		quit(1)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func snap(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	check(root.get_texture().get_image().save_png(folder+label+".png")==OK, label)

func room(id: String, keep: String = "") -> void:
	g.travel(id)
	while g.mode != "play":
		if g.mode == "speech":
			g._line()
		await physics_frame
	s = g.stage
	p = g.p
	for fear in s.foes._fears:
		if fear.key != keep:
			fear.dismiss()
	s.f.pendulum = true
	g.book.chapter("")
	await frames(4)

func ride(reverse: bool, label: String) -> void:
	var vine = s.chapter.swings[0]
	var edge: Vector3 = vine.b if reverse else vine.a
	p.reset_at(edge+Vector3.UP*0.02,reverse)
	await frames(26)
	check(p.is_on_floor() and not vine.riding,"grounded")
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	check(vine.riding,"catch")
	var hero = p.model
	var initial: Vector3 = p.camera.heading
	for i in 132:
		await physics_frame
		check(vine.riding and hero.suspended,"hold until second jump")
		if i > 10:
			var center: Vector3 = hero.hand_position(false)
			check(vine.bar.global_position.distance_to(center)<0.0005,"bar centre")
			check(absf(vine.bar.global_basis.x.dot(hero.bar_axis()))>0.9999,"bar angle")
			check(hero._free.wrist.get_blend_shape_value(0)>0.99,"fingers")
			check(hero.hand_position(true).distance_to(hero._chain.global_position)<0.0005,"lamp")
			check(vine.stem.to_global(Vector3.UP).distance_to(vine.crown)<0.001,"bough")
			var gap := center.distance_to(hero._head.global_position)
			min_clearance = minf(min_clearance,gap)
			check(gap>0.31,"bonnet clearance")
			check(p.camera.heading.distance_to(initial)<0.001,"no camera steering")
			locked += 1
		if i in [12,55,95,126] and not reverse:
			await snap(label+str(i))
		if i == 55 and reverse:
			await snap(label+"-back")
	if not reverse and DisplayServer.get_name() != "headless":
		var lens := Camera3D.new()
		root.add_child(lens)
		var at: Vector3 = hero.hand_position(false)
		lens.global_position = at + hero.global_basis * Vector3(-0.47,0.21,0.52)
		lens.look_at(at)
		lens.fov = 29
		lens.make_current()
		await frames(2)
		await snap(label+"-grip")
		p.camera.make_current()
		lens.queue_free()
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(not vine.riding and not hero.suspended,"release")
	await frames(22)
	check(hero._reach==0 and hero._free.wrist.get_blend_shape_value(0)<0.001,"open glove")
	await frames(36)
	check(p.is_on_floor(),"landing")

func interrupted() -> void:
	var vine = s.chapter.swings[0]
	g.book.options.reduced_motion = true
	p.reset_at(vine.a+Vector3.UP*0.02)
	await frames(24)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	await frames(52)
	check(vine.riding and p.camera.crossing==0,"still crossing")
	s.reset()
	await frames(3)
	check(not vine.riding and not p.model.suspended and p.model._grasp==0,"reset clears catch")
	g.book.options.reduced_motion = false

func hit() -> void:
	var mark := Vector3(0,0,-11)
	p.reset_at(mark+Vector3.UP*0.02)
	await frames(12)
	s.immunity = 0.0
	var hero = p.model
	var hp: int = g.hp
	var hood: Vector3 = hero._head.position
	var base: Vector3 = hero.to_local(hero._head.global_position)
	var source := Vector3(-0.85,0,-0.48).normalized()
	s.foes.fire(s.foes.chest()+source*2.0,-source,false)
	for i in 35:
		await physics_frame
		if g.hp < hp:
			break
	check(g.hp==hp-1 and g.book._margins._hurt>0,"projectile lost one mask mark")
	s.hurt(mark+Vector3.RIGHT)
	await frames(6)
	check(hero.to_local(hero._head.global_position).x-base.x>0.18,"head away from source")
	check(hero._head.position==hood and g.hp==hp-1,"neck attached and no double damage")
	check(p.camera.fov<p.camera.REST_FOV,"impact framing")
	await snap("strike")
	await frames(13)
	check(hero._torso.position.y<0.68,"knees catch weight")
	await snap("brace")
	await frames(54)
	check(hero._hurt_age>=hero.HURT_LENGTH and g.book._margins._hurt==0,"recovery")
	await snap("recover")
	g.book.options.reduced_motion = true
	p.guarding = true
	s.hurt(mark)
	check(g.hp==hp-1 and hero._hurt_age>=hero.HURT_LENGTH,"block")
	p.guarding = false
	s.immunity = 0
	s.hurt(p.position)
	await frames(8)
	check(g.hp==hp-2 and hero._hurt_still and p.camera._impact_age==1,"still pages")
	check(g.book._margins._hurt>0.5,"still damage cue")
	await frames(68)
	g.book.options.reduced_motion = false

func keeper() -> void:
	await room("descent")
	var m = s.margin
	s.f.found_score = true
	p.reset_at(Vector3(4.23,0.02,-10.62))
	await frames(23)
	await snap("rainkeeper")
	Input.action_press("listen")
	await frames(2)
	Input.action_release("listen")
	for i in 3:
		await frames(85 if i==0 else 101)
		check(m.sounded==i and m.notes==0,"demonstration without solving")
		check(m.tender.position.distance_to(m.bells[m.ORDER[i]].position)<1.0,"perch by bell")
	await frames(120)
	check(m.showing<0 and m.tender.position.distance_to(m.ROOST)<0.09,"return flight")

func quillback() -> void:
	await room("ink","ink_blot_desk")
	var animal
	for fear in s.foes._fears:
		if fear.key == "ink_blot_desk":
			animal = fear
	check(animal!=null and animal.kind=="quillback","legacy slot")
	p.reset_at(animal.home+Vector3(1.55,0.02,3.4))
	s.immunity = 0
	var hp: int = g.hp
	for i in 120:
		await physics_frame
		if animal.state=="wind":
			break
	check(animal.move=="rule","draw a line")
	await frames(47)
	check(animal.quills.fan>0.65,"open quill fans")
	check(s.prompt.begins_with("Quillback") and s.meter>0,"attack above desk prompt")
	check(s.chapter.furniture.back().transparency>0.8,"desk clears camera")
	await snap("quillback")
	await frames(24)
	check(animal.state=="recover" and not s.foes._shots.is_empty(),"low sweep")
	Input.action_press("jump")
	await frames(34)
	Input.action_release("jump")
	check(p.position.y>0.65 and g.hp==hp,"jump above line")
	await frames(48)
	Input.action_press("lantern")
	await frames(70)
	Input.action_release("lantern")
	check(animal.state=="kept" and s.f.get("ink_blot_desk_kept",false),"lantern calms")
	check(s.foes.spawn("quillback",animal.home,animal.key)==null,"no second reward")
	p.reset_at(Vector3(0,0.02,-8))
	await frames(18)
	check(s.chapter.furniture.back().transparency==0,"furniture returns")

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	# This driver can run alongside a controller session in the previous build.
	for action in InputMap.get_actions():
		InputMap.action_erase_events(action)
		Input.action_release(action)
	g.set_process_input(false)
	g.profile.begin()
	await room("glade")
	await ride(false,"vine")
	await ride(true,"vine")
	await interrupted()
	await hit()
	await room("tombs")
	await ride(false,"ring")
	await ride(true,"ring")
	await keeper()
	await quillback()
	g.queue_free()
	for i in 8:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("HOLD_OK ",locked," locked frames; min bar to bonnet pivot ",min_clearance," m; projectile, stagger, guard, still pages, Rainkeeper, Quillback")
		quit()
