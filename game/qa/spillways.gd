extends SceneTree
## Focused presentation regressions. Stage the approach, not the performance:
## each shot, retry and aftermath below runs on the real game clock.
## The separate campaign and ways drivers reach them by playing the routes.
const Hub = preload("res://chapters/hub.gd")
const Seal = preload("res://atelier/seal.gd")
var errors := preload("res://qa/ascent.gd").Errors.new()
var g
var folder: String
var failed := false
var checks := 0
var captures := 0

func _initialize() -> void:
	if "--qa" not in OS.get_cmdline_user_args():
		quit(2)
		return
	OS.add_logger(errors)
	folder = ProjectSettings.globalize_path("res://../review/spillways/")
	run.call_deferred()

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok and not failed:
		failed = true
		push_error("SPILLWAYS FAIL: "+reason+" in "+g.target+" / "+g.mode+" at "+str(g.p.position))
		quit(1)

func _process(_dt: float) -> bool:
	if not errors.first.is_empty() and not failed:
		failed = true
		printerr("SPILLWAYS FAIL: ",errors.first)
		quit(1)
	elif Engine.get_physics_frames()>6500:
		check(false,"scene timeout")
	return false

func wait(n: int) -> void:
	for i in n:
		await process_frame

func snap(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	if "--cues" in OS.get_cmdline_user_args():
		print("FRAME ",Engine.get_process_frames()," ",id)
	var camera := root.get_camera_3d()
	check(camera!=null and camera.global_transform.is_finite(),"lens: "+id)
	check(root.get_texture().get_image().save_png(folder+id+".png")==OK,"capture: "+id)
	captures += 1

func resume_play() -> void:
	while g.mode!="play":
		if g.mode=="speech":
			g._line()
		await process_frame
	await wait(3)

func enter(id: String) -> void:
	g.travel(id)
	await resume_play()
	g.book.chapter("")
	g.stage.foes.quiet_all()
	g.hp = 4

func place(foot: Vector3) -> void:
	g.p.reset_at(foot+Vector3.UP*0.02)
	await wait(4)
	check(g.p.is_on_floor(),"fixture must stand on solid ground")

func opening() -> void:
	await enter("descent")
	g.stage.say([Hub.PROLOGUE[-1]])
	var take = g.cinema.take
	var shot = take.shot
	await wait(110)
	await snap("crack")
	await wait(45)
	check(shot.sap.drop.visible and not shot.struck,"sap released")
	await snap("bead")
	await wait(36)
	check(shot.struck and shot.sap.ring.visible and not shot.sap.drop.visible,"bead hits once")
	await snap("impact")
	await wait(16)
	check(shot.sap.ring.visible and shot.pool.get_instance_shader_parameter("basin")>0.4,"rebound")
	await snap("rebound")
	await resume_play()
	check(root.get_camera_3d()==g.p.camera,"returned from film")
	g.profile.flags.found_score = true
	await place(Vector3(3.6,0,-3.1))
	var m = g.stage.margin
	m._listen()
	await wait(51)
	check(m.rain.visible and m.rain.drop.visible,"falling rain")
	await snap("rainkeeper")
	await wait(19)
	check(m.sounded==0 and m.rain.ring.visible and m.notes==0,"rain stroke in sync with the bell")
	await wait(242)
	check(not m.rain.visible and not g.profile.flags.get("garden_tuned",false),"demonstration cannot solve bells")

func fall(room: String, edge: float, wet: bool, still := false) -> void:
	g.book.options.reduced_motion = still
	await enter(room)
	await place(Vector3(0,0,edge))
	var r: Dictionary
	if wet and not still:
		r = g.stage.chapter.reflections[0]
		var phase: float = r.phase
		Input.action_press("lantern")
		await wait(36)
		check(r.held>0 and r.floor.collision_layer==1 and r.phase!=phase,"reflection freezes")
		var stopped: float = r.phase
		await wait(12)
		check(r.phase==stopped,"reflection stopped its drip")
		Input.action_release("lantern")
		await wait(286)
		check(r.held==0 and r.floor.collision_layer==0 and r.phase!=stopped,"thawed")
	var index: int = g.profile.anchor
	var old: int = g.profile.flags.deaths
	Input.action_press("forward")
	while g.mode=="play":
		await process_frame
	Input.action_release("forward")
	check(g.mode=="revision" and g.profile.flags.deaths==old+1,"one fall, one revision")
	if still:
		check(g.stage.plunge==null,"no plunge with Still pages")
	else:
		var p = g.stage.plunge
		check(p!=null and p.wet==wet,"fall material")
		await wait(12)
		check(g.book._margins.hp<0 and g.book._margins.hint=="","fall clears interaction overlay")
		check(p.sounded and g.p.model.position.y<0 and g.p.model.visible,"portrait follows through")
		await snap(room+"_fall")
		await wait(13)
		check(p.ripple.ring.visible if wet else p.leaves.size()==9,"impact pieces")
		await snap(room+"_wake")
	await resume_play()
	check(not g.stage.plunge and g.p.model.position.is_zero_approx() and g.hp==4,"retry restores portrait")
	check(index==g.profile.anchor and g.p.is_on_floor(),"retry restores checkpoint")
	g.book.options.reduced_motion = false

func props() -> void:
	g.profile.flags.merge({"glass_0":true,"glass_1":true})
	await enter("pear")
	await place(Vector3(0,0,-16.3))
	var c = g.stage.chapter
	c._reflect(2)
	await wait(51)
	check(c.ripeness>0.2 and c.ripeness<0.94,"fruit starting to open")
	await snap("kernel")
	await wait(126)
	check(c.ripeness==1.0 and c.core.visible,"kernel revealed")
	await place(Vector3(-1.46,0,-17.51))
	await snap("seed")
	await enter("ink")
	await place(Vector3(-2.38,0,-5.95))
	c = g.stage.chapter
	g.p.camera.zoom_by(-5)
	await wait(44)
	check(c.leak.drop.visible and c.flames[2].bead!=null,"ink and wax")
	await snap("ink_desk")
	var flame = c.flames[2]
	var first: Vector4 = flame.get_instance_shader_parameter("fire")
	g._pause()
	await wait(12)
	check(first==flame.get_instance_shader_parameter("fire"),"pause stops the wick")
	g.command("resume")
	await wait(26)
	check(first!=flame.get_instance_shader_parameter("fire"),"wick resumes")
	await snap("wick")
	g.p.camera.zoom_by(5)

func ledger() -> void:
	g.profile.flags.quiet = true
	await enter("ribs")
	var s = g.stage
	var registrar = s.chapter.registrar
	for i in 3:
		var seal: Dictionary = registrar.seals[i]
		var well = seal.well
		await place(Vector3(seal.wax.position.x+0.56,0,seal.wax.position.z+1.54))
		if i==1:
			Input.action_press("guard")
			Input.action_press("lantern")
			await wait(26)
			var u: float = well.flight[0]
			var from: Vector3 = well.release[0]
			var heat: float = well.amount
			Input.action_release("lantern")
			await wait(8)
			Input.action_release("guard")
			check(u>0.32 and well.amount<heat and well.flight[0]>u,"cooling cannot rewind a drop")
			check(well.release[0]==from and well.result.is_empty(),"drop detaches before the lamp goes out")
			registrar._strike("strike",seal)
			registrar._strike("strike",seal)
			await wait(21)
			check(well.chips.size()==13 and not well.spill.visible,"fracture without melting")
			await snap("broken_wax")
		else:
			Input.action_press("guard")
			Input.action_press("lantern")
			await wait(32)
			if i==0:
				await snap("warming")
			await wait(18)
			check(well.amount>0.3 and well.amount<0.65 and well.spill.visible and seal.wax.visible,"partial melt")
			if i==0:
				check(registrar.detail>0.8,"stationary melt detail")
				await snap("melting")
				g._pause()
				var before: float = well.amount
				var pouring: PackedFloat32Array = well.flight.duplicate()
				await wait(8)
				check(well.amount==before and well.flight==pouring,"wax stopped mid-drip")
				g.command("resume")
			await wait(33)
			Input.action_release("lantern")
			Input.action_release("guard")
			check(well.result=="melted","heat opens seal")
			if i==0:
				await snap("pooled")
				await wait(13)
				await snap("gold_rim")
				var mesh: Array = well.spill.mesh.surface_get_arrays(0)
				var points: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
				var indices: PackedInt32Array = mesh[Mesh.ARRAY_INDEX]
				var longest := 0.0
				for j in indices.size():
					var next := j-2 if j%3==2 else j+1
					longest = maxf(longest,points[indices[j]].distance_to(points[indices[next]]))
				check(longest<0.36,"no stray triangles between pool and satellite drops")
		if i<2:
			await wait(60)
			check(well.done and not seal.wax.visible and well.drops.is_empty(),"cooled")
	check(s.f.registrar_kept and registrar.opened==3 and not registrar.stamp.visible,"record closed")
	await wait(68)
	check(not s.parting.done and s.parting.leaves.size()==25,"loose pages")
	await snap("registrar")
	await wait(57)
	await snap("folio")
	await wait(94)
	check(s.parting.done and not registrar.clerk.visible,"clerk gone")
	check(s.parting.pieces[1].rotation.z<0.1,"bound ledger")
	var total: int = s.f.calmed
	check(g.profile.read(g.ROOMS),"save readable")
	await enter("ribs")
	s = g.stage
	var pools := 0
	var broken := 0
	for item in s.get_children():
		if item is Seal and item.done:
			if item.spill and item.spill.visible:
				pools += 1
			broken += item.chips.size()
	check(s.parting.done and not s.parting.actor.visible and s.f.calmed==total,"no repeat performance or reward")
	check(pools==2 and broken==13,"melted and broken outcomes restored")

func choir() -> void:
	await enter("choir")
	await place(Vector3(0,0,-21.3))
	var c = g.stage.chapter.choir
	c._end_song(true)
	var show = g.stage.parting
	await wait(22)
	check(g.cinema.key=="verse" and show.age==0,"no travel under the film")
	await resume_play()
	await wait(61)
	check(g.book._margins.hp<0 and g.book._margins.hint=="","takeoff clear of HUD")
	await snap("chorister")
	await wait(74)
	check(c.chorister.position.y>c.PERCH.y+3,"flight")
	await snap("takeoff")
	await wait(123)
	check(show.done and not c.chorister.visible and g.profile.flags.pendulum,"perch relinquished")

func wings() -> void:
	g.profile.flags.found_cue = true
	await enter("salt")
	await place(Vector3(-4.52,0,-25.54))
	var curtain = g.stage.margin
	curtain.cue(false)
	await wait(113)
	curtain.cue(true)
	await wait(113)
	curtain.cue(false)
	await wait(77)
	check(curtain.lift>0.2 and curtain.puppet.position.y>0.65 and curtain.strings[0].visible,"fly lines carry puppet")
	await snap("fly")
	await wait(102)
	check(not curtain.puppet.visible and not curtain.strings[1].visible and curtain.items.shoe.visible,"fly loft")

func duet(room: String, kept: bool) -> void:
	if room=="nursery":
		g.profile.flags.erase("draft_done")
		g.profile.flags.lend = true
		await enter(room)
	await place(Vector3(0.75,0,-45))
	var d = g.stage.chapter.duet
	d._settle(kept)
	var show = g.stage.parting
	await wait(68)
	check(not show.done and show.weight>0,"portrait composition")
	await snap(show.kind+("_kept" if kept else "_lost"))
	await wait(54)
	if room=="salt":
		await snap("salt_mask")
	await wait(60)
	check(show.done and d.body.visible==(kept and room=="nursery"),"proper exit")
	if room=="salt":
		check(show.pieces.size()==2 and show.pieces[0].position.y<0.1,"fallen mask")
	if room=="nursery" and kept:
		check(g.profile.flags.nursery_settled and d.body.position.is_equal_approx(d.home),"Draft reached her mark")
	await resume_play()

func run() -> void:
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(folder)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for action in InputMap.get_actions():
		InputMap.action_erase_events(action)
		Input.action_release(action)
	g.set_process_input(false)
	g.profile.begin()
	await opening()
	await fall("weir",-11.2,true)
	await fall("bridge",-7.2,false)
	await fall("bridge",-7.2,false,true)
	await props()
	await ledger()
	await choir()
	await wings()
	await duet("salt",true)
	await duet("nursery",false)
	await duet("nursery",true)
	g.queue_free()
	for i in 8:
		await process_frame
		OS.delay_msec(20)
	if not failed:
		print("SPILLWAYS_OK ",checks," checks; ",captures," frames; wax, rain, impact, reversions and exits")
		quit(0)
