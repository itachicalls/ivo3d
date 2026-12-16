extends SceneTree
## Isolated room fixtures: position the keeper at the start of each station;
## exercise real physics, prompts, input, dialogue and the disk profile.
const Book = preload("res://book/pockets.gd")
var g
var s
var m
var checks := 0
var failed := false
var walking = preload("breath_driver.gd").new()

func _initialize() -> void:
	if "--qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	checks += 1
	if not ok and not failed:
		failed = true
		push_error("FINDS FAIL: %s %s at %s, %s, %s" % [g.profile.room,label,g.p.position,g.mode,s.prompt if s else ""])
		quit(1)

func frames(n:int) -> void:
	for i in n:
		await physics_frame

func settle() -> void:
	for i in 180:
		await physics_frame
		if g.mode == "speech":
			g._line()
		if g.mode == "play":
			return
	check(false,"timeout")

func room(id:String) -> void:
	g.travel(id)
	await settle()
	s = g.stage
	m = s.margin
	s.foes.quiet_all()
	await frames(24)
	check(s.room==id and m!=null,id)

func stand(at:Vector3) -> void:
	g.p.reset_at(at+Vector3.UP*0.02)
	await frames(23)
	check(g.p.is_on_floor(),"footing at "+str(at))

func walk(to:Vector3,jump:=false) -> void:
	# No repositioning or probe shortcuts within a side path.
	if jump:
		Input.action_press("jump")
	for frame in 160:
		for key in ["left","right","forward","back"]:
			Input.action_release(key)
		if frame==35:
			Input.action_release("jump")
		if g.mode!="play" or g.p.position.y<to.y-2.1:
			check(false,"fall before "+str(to))
			return
		if "--steps" in OS.get_cmdline_user_args() and frame%8==0:
			print("walk ",frame," ",g.p.position," ",g.p.velocity)
		if walking.go(g,to) and g.p.is_on_floor() and absf(g.p.position.y-to.y)<0.1:
			walking.release()
			await frames(9)
			check(g.p.is_on_floor() and g.p.position.distance_to(to)<0.58,"land "+str(to))
			return
		await physics_frame
	check(false,"missed "+str(to))

func press(action:String,n:=2) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)
	await frames(2)

func pickup(id:String) -> void:
	check(m.items.has(id) and m.items[id].visible,"available "+id)
	await stand(m.items[id].position-Vector3.UP*0.35+Vector3.BACK*0.64)
	await press("listen")
	await settle()
	var disk = g.Profile.new(true)
	check(disk.read(g.ROOMS) and Book.has_item(disk.flags,id) and not m.items.has(id),"collected "+id)

func capture(label:String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../review/sleeve/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_png(dir+label+".png")==OK,"image")

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.profile.begin()
	await room("descent")
	await pickup("score")
	for i in [0,1,2,0]:
		var at:Vector3 = m.bells[i].position
		await stand(Vector3(at.x,0,at.z+0.95))
		await press("strike")
		if i==0 and not s.f.get("garden_tuned",false):
			check(m.notes==0,"wrong note")
	check(s.f.get("garden_tuned",false),"rain scale")
	await room("glade")
	check(m.bridge.collision_layer==1,"trellis")
	await stand(Vector3(4.52,0,-38.18))
	await walk(m.bridge.position,true)
	await walk(Vector3(7,0.92,-42.63))
	await walk(Vector3(8,1.78,-46.35),true)
	await pickup("clasp")
	await capture("branch")
	await walk(Vector3(7,1.78,-47.95))
	await walk(Vector3(6.7,0.91,-51.6),true)
	await walk(Vector3(5.15,0.91,-51.6))
	await walk(Vector3(3.4,0,-52.2),true)
	g.profile.flags.moth_burst = true
	s.immunity = 0
	Input.action_press("guard")
	await press("dash")
	Input.action_release("guard")
	s.hurt(Vector3.ZERO)
	check(g.p.evading and g.hp==4,"evade")
	await frames(30)
	s.hurt(Vector3.ZERO)
	check(g.hp==3,"health")
	g.command("title")
	await frames(2)
	g.command("continue")
	await settle()
	s = g.stage
	m = s.margin
	check(g.hp==3 and m.owns("clasp") and m.items.is_empty(),"Continue")
	g._pause()
	var menu = g.book._menu
	menu._turn("pockets")
	menu._activate(1)
	menu._select(1)
	menu._activate(0)
	check(menu._object==1 and menu._reverse,"inspection")
	await frames(25)
	await capture("journal")
	g.command("resume")
	print("FINDS Orchard OK")
	await room("weir")
	await stand(m.cage.position+Vector3.BACK)
	await press("listen")
	check(not m.moving,"unrepaired cage")
	await pickup("tongue")
	await stand(m.cage.position+Vector3.BACK)
	await press("listen")
	check(m.moving,"cage")
	await stand(m.NEAR)
	await frames(345)
	check(s.f.get("ferry_crossed",false) and g.p.position.distance_to(m.FAR)<0.2,"ride")
	await walk(Vector3(-6.9,0.02,-20.26))
	await walk(Vector3(-7.7,0.82,-23.5),true)
	await pickup("steps")
	print("FINDS Aviary OK")
	await room("ink")
	await pickup("blot")
	await stand(m.source.position+Vector3.BACK)
	await press("lantern",50)
	check(not m.fixed and not m.steps[0].collision_layer,"reject bad impression")
	for i in [0,0,1]:
		await stand(m.lenses[i].position+Vector3.BACK)
		await press("listen")
	await stand(m.source.position+Vector3.BACK)
	await press("lantern",50)
	check(m.fixed and m.steps[2].collision_layer==1,"print stair")
	var erratum = s.foes._fears.back()
	check(erratum.kind=="erratum" and not m.items.hem.visible,"guarded page")
	erratum.hit(g.p.position,3)
	check(erratum.hp==5,"sealed wings")
	Input.action_press("guard")
	for i in 140:
		if erratum.state=="recover":
			break
		await physics_frame
	check(s.foes._shots.size()==3,"triple stroke")
	await frames(40)
	Input.action_release("guard")
	await press("lantern",83)
	check(s.f.get("margin_erased_kept",false),"quiet the Erratum")
	await walk(Vector3(5.75,0,-51.1))
	for ledge in m.steps:
		await walk(ledge.position,true)
	await pickup("hem")
	print("FINDS Ink OK")
	g.profile.flags.quiet = true
	await room("ribs")
	await pickup("docket")
	check(g.p.quick_wick,"paired wick")
	await stand(m.START)
	await press("forward",23)
	check(not m.pacing and m.leg==0,"reject noisy step")
	for i in 2:
		await stand(m.START+Vector3.FORWARD*(i*4.0+0.48))
		Input.action_press("guard")
		await press("forward",164)
		Input.action_release("guard")
		check(m.leg==i+1,"quiet leg")
	await frames(60)
	check(m.threshold.collision_layer==0,"hidden room")
	await walk(Vector3(-6,0,-45.3))
	await walk(m.BAY,true)
	await pickup("seal")
	await capture("drawer")
	await stand(m.BAY+Vector3(-1.4,0,-1.1))
	await press("listen")
	await settle()
	check(s.f.get("coat_echo",false),"paired clasp")
	print("FINDS Ribs OK")
	await room("salt")
	await pickup("cue")
	await stand(m.STAND+Vector3.BACK*1.22)
	var before:int = g.hp
	await press("strike")
	await press("guard",112)
	check(m.beat==1 and g.hp==before,"guard first reply")
	await press("lantern",40)
	await frames(58)
	await press("jump",46)
	await frames(10)
	check(m.beat==2 and g.hp==before,"leap second reply")
	await press("strike")
	check(m.beat==3,"puppet bow")
	await pickup("shoe")
	check(s.mend_every==4,"paired mend")
	print("FINDS Salt OK")
	g.profile.flags.lend = true
	g.profile.flags.lent_burst = true
	await room("nursery")
	await pickup("weight")
	await stand(Vector3(-5.99,0,-37.45))
	await walk(m.PAN)
	var local:Vector3 = g.p.position-m.deck.position
	await press("listen")
	await frames(174)
	check(m.lift==1 and g.p.position.distance_to(m.deck.position+local)<0.03 and m.pear.visible,"counterweight")
	Input.action_press("forward")
	await press("jump",42)
	Input.action_release("forward")
	await frames(17)
	check(g.p.is_on_floor() and absf(g.p.position.y-3.25)<0.12,"single leap")
	await pickup("measure")
	print("FINDS Nursery OK")
	await room("canopy")
	await pickup("bobbin")
	await stand(m.HUB)
	for i in 3:
		for wait in 240:
			if m.vanes[i].position.y<10.24 and s.actions.block_until<s.time:
				break
			await physics_frame
		await press("listen")
		check(m.rungs[i].collision_layer==1,"wind rung")
	await walk(m.TIP)
	await pickup("loop")
	await stand(m.handle.position+Vector3(0,-0.65,0.44))
	await press("listen")
	await settle()
	check(s.f.get("double_swing",false) and Book.links(s.f).size()==7,"all pairs")
	g.command("title")
	await frames(2)
	g.command("continue")
	await settle()
	check(Book.owned(g.profile.flags).size()==14 and g.stage.margin.heard,"journal persisted")
	print("FINDS Canopy OK")
	g.profile.flags.merge({"prologue_seen":true,"met_maren":true,"cinder_following":true,
		"maren_witnessed":true,"weir_open":true,"cinder_bridge":true,"aviary_sung":true,"aviary_told":true},true)
	for where in ["tombs","bridge","pear","conservatory","nave","loft","choir"]:
		await room(where)
		if where=="bridge":
			for span in s.chapter.spans:
				await stand(span.body.position)
		if where=="loft":
			for print_node in m.prints:
				await stand(print_node.position)
		await stand(m.site.position+Vector3.BACK*1.1)
		await press("listen")
		await settle()
		check(s.f.get(m.key,false),"trace "+where)
	print("FINDS return visits OK")
	g.profile.begin()
	check(Book.owned(g.profile.flags).is_empty() and Book.links(g.profile.flags).is_empty(),"fresh pockets")
	await finish()

func finish() -> void:
	g.queue_free()
	for i in 7:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("FINDS_OK ",checks)
		quit()
