extends Node3D

const Attention = preload("res://run/attention.gd")
const Pockets = preload("res://book/pockets.gd")
const Mill = preload("res://ways/mill.gd")
const Press = preload("res://ways/press.gd")
const Theatre = preload("res://ways/theatre.gd")
const CROSSINGS := {"descent":Mill,"loft":Mill,"ink":Press,"ribs":Press,
	"salt":Theatre,"nursery":Theatre,"canopy":preload("res://ways/wind.gd")}
const CHANNEL_LENGTH := 65.0
var crossing
var parting
const MARGINS := {"descent":"garden","glade":"garden","weir":"ferry","ink":"blotter",
	"ribs":"drawer","salt":"curtain","nursery":"balance","canopy":"thread",
	"tombs":"traces","bridge":"traces","pear":"traces","nave":"traces",
	"loft":"traces","choir":"traces","conservatory":"traces"}
var margin
var mend_every := 5
const Soil := ["descent", "glade", "tombs", "bridge", "pear", "canopy"]
var art := preload("res://atelier/objects.gd").new()
var scenery := preload("res://scenery/orchard.gd").new()
var cast := preload("res://cast/company.gd").new()
var foes := preload("res://combat/encounters.gd").new()
var actions := Attention.new(self)
var p
var f: Dictionary
var g
var chapter
var room: String
var time := 0.0
var start := Vector3.ZERO
var far_end := Vector3.ZERO
var fruit: Array[Node3D] = []
var arches: Array[Node3D] = []
var pickups: Array[Node3D] = []
var cinder: Node3D
var birth := 1.0
var prompt := ""
var meter := -1.0
var toast := ""
var expiry := 0.0
var immunity := 0.0
var low := -6.0
var plunge

func setup(game, id:String, script:Script) -> void:
	g = game
	p = g.p
	f = g.profile.flags
	room = id
	p.flags = f
	p.surface = "soil" if room in Soil else ("wet" if room in ["weir","nave","loft","choir"] else ("wood" if room in ["salt","nursery"] else "stone"))
	if room != "nursery":
		f.lent_burst = false
	art.room = room
	for system in [art, scenery, cast, foes]:
		add_child(system)
	foes.setup(self)
	chapter = script.new()
	add_child(chapter)
	chapter.build(self)
	refresh_pockets()
	if room in MARGINS:
		margin = load("res://finds/%s.gd" % MARGINS[room]).new()
		add_child(margin)
		margin.setup(self)
	if room in CROSSINGS:
		crossing = CROSSINGS[room].new()
		add_child(crossing)
		crossing.build(self)
	reset()
	if f.get("cinder_following", false):
		_companion(p.position - p.facing + Vector3.RIGHT * 0.85)

func open(length:float, width:float=18, rise:float=0) -> void:
	far_end = Vector3(0,rise,-length)
	low += minf(0, rise)
	# Returning with Cinder still puts us on the old shore. Only the
	# outward door, the scenery and the playable channel move downstream.
	scenery.build(room,length,width,rise,CHANNEL_LENGTH if room in CROSSINGS else 0.0)

func bank(at:Vector3, size:Vector2, memory:=false) -> StaticBody3D:
	if not memory:
		scenery.dress(at,size)
	return art.floor_piece(at,size,memory)

func prop(kind:String, at:Vector3, height:float) -> Node3D:
	return art.prop(kind,at,height)

func actor(kind:String, at:Vector3, height:float) -> Node3D:
	return cast.actor(kind,at,height)

func foe(kind:String, at:Vector3, key:String="") -> Node3D:
	return foes.spawn(kind,at,key)

func light(at:Vector3, hex:String, energy:=1.5, radius:=5.0) -> OmniLight3D:
	var glow := OmniLight3D.new()
	glow.position = at
	glow.light_color = Color(hex)
	glow.light_energy = energy
	glow.omni_range = radius
	add_child(glow)
	return glow

func sound(cue:String, at:=Vector3.INF) -> void:
	g.audio.play(cue,at)

func ask(node, label:String, callback:Callable, radius:=2.5) -> void:
	actions.bind_action("listen", node, label, callback, radius)

func beam(node, label:String, seconds:float, callback:Callable, radius:=4.3) -> void:
	actions.bind_action("light", node, label, callback, radius, seconds)

func hit(node, callback:Callable, radius:=2.6) -> void:
	actions.bind_action("strike", node, "", callback, radius)

func forget(node) -> void:
	actions.forget(node)

func lit(node, radius:=4.3) -> bool:
	return p.aiming and actions.score(node,radius,0.33) < INF

func near(at:Vector3, radius:float) -> bool:
	return p.global_position.distance_squared_to(at) <= radius*radius

func hint(text:String, progress:float=-1) -> void:
	prompt = text
	meter = progress

func note(text:String, seconds:=3.0) -> void:
	toast = text
	expiry = time + seconds

func say(lines:Array, at:=Vector3.INF, after:=Callable()) -> void:
	g.say(lines,at,after)

func finish(ending:String) -> void:
	g.finish(ending)

func set_flag(key:String, value:Variant=true) -> void:
	f[key] = value
	save()

func save() -> void:
	g.save()

func travel(id:String, backward:=false) -> void:
	g.travel(id,backward)

func door(at:Vector3,id:String,label:String,backward:=false,requires:="",denial:="") -> Node3D:
	var portal := prop("arch",at,3.6)
	arches.append(portal)
	portal.set_meta("destination",id)
	ask(portal,label,func():
		if requires != "" and not f.get(requires,false):
			note(denial if denial != "" else "The way is shut.")
		else:
			travel(id,backward)
	,1.95)
	return portal

func checkpoint(at:Vector3) -> void:
	var mark := prop("fruit",at + Vector3.UP * 0.36,1.0)
	mark.set_meta("rest",at)
	fruit.append(mark)

func page(index:int, at:Vector3) -> void:
	var key := "page_%d" % index
	if f.get(key,false):
		return
	var page_item := prop("pressed_page",at + Vector3.UP * 0.2,0.85)
	ask(page_item,"The pressed page",func():
		sound("page",at)
		say([g.profile.PAGES[index-1]],at+Vector3.UP,func():
			forget(page_item)
			page_item.hide()
			f[key] = true
			xp(3)
			save()
		)
	)

func glint(at:Vector3) -> void:
	var key := "glint_%s_%s" % [room,at]
	if not f.get(key,false):
		var drop := prop("glint",at,0.32)
		drop.set_meta("key",key)
		drop.set_meta("height",at.y)
		pickups.append(drop)

func reward(kept:bool) -> void:
	var key := "calmed" if kept else "shattered"
	f[key] = int(f.get(key,0)) + 1
	xp(3 if kept else 2)
	save()

func xp(amount:int) -> void:
	f.craft_xp = int(f.get("craft_xp",0)) + amount
	while f.craft_xp >= f.craft_next:
		f.craft_xp -= f.craft_next
		f.craft_points += 1
		f.craft_next = mini(22,f.craft_next+2)
		note("A thread for the cloak.   ·   Pause to weave it.")

func refresh_pockets() -> void:
	var pairs := Pockets.links(f).size()
	p.quick_wick = pairs >= 2
	mend_every = 4 if pairs >= 4 else 5

func hurt(from:Vector3) -> void:
	if busy() or immunity > 0 or p.evading:
		return
	if p.guarding:
		immunity = 0.32
		sound("guard_block",p.position)
		return
	immunity = 1.1
	g.hp -= 1
	sound("hurt",p.position)
	var away:Vector3 = p.position - from
	away.y = 0
	var direction := away.normalized()
	p.velocity += direction * 5.5
	# A centred hazard has no knockback, but still needs a readable pose.
	if direction.is_zero_approx():
		direction = -p.facing
	var still:bool = g.book.options.reduced_motion
	p.flinch(direction,still)
	var view:Basis = p.camera.global_basis
	g.book.struck(Vector2(-direction.dot(view.x), -direction.dot(view.z)))
	if not still:
		foes.fx.burst(p.global_position + Vector3.UP * 0.93,foes.fx.ROSE,0.66,direction)
	if g.hp <= 0:
		revise()
	else:
		save()

func revision(dt:float, seconds:float) -> float:
	# The same clock drives the portrait, impact, camera and blackout.
	# A fatal hit on land keeps its fast retry and existing recoil.
	var delay := 0.0
	if plunge:
		delay = 0.72
		plunge.sample(dt,seconds)
	else:
		p.model.pose(dt,0.0,p.velocity.y,p.is_on_floor(),false,false,0.0,p.soot)
		foes.fx.tick(dt)
	return delay

func busy() -> bool:
	return g.mode != "play"

func revise() -> void:
	if not busy():
		f.deaths += 1
		if g.hp>0 and not g.book.options.reduced_motion:
			plunge = preload("res://player/plunge.gd").new()
			add_child(plunge)
			plunge.begin(self)
			g.book.hud(-1,0,"")
			g.book.chapter("")
		sound("revise")
		save()
		g.revise()

func reset() -> void:
	if plunge:
		plunge.finish()
		plunge = null
	var backward:bool = g.profile.backward
	var at := far_end if backward else start
	var index:int = g.profile.anchor
	if index >= 0 and index < fruit.size():
		at = fruit[index].get_meta("rest")
		art.charge(fruit[index],1.0)
	p.reset_at(at+Vector3.UP*0.02,backward)
	if cinder:
		cinder.position = at + Vector3.RIGHT
	immunity = 2.0
	actions.block_until = time + 0.3
	if chapter.has_method("retry"):
		chapter.retry()
	if margin:
		margin.retry()
	if crossing:
		crossing.retry()

func _companion(at:Vector3) -> void:
	cinder = actor("cinder",at,1.22)
	var wick := light(Vector3.ZERO,"ffa055",0.8,2.45)
	wick.reparent(cinder)
	wick.position = Vector3.UP * 0.94

func born(at:Vector3) -> void:
	if not cinder:
		_companion(at)
		birth = 0
		set_flag("cinder_following")
		sound("birth",at)
		g.audio.region(room,f)

func resolve_scene(role:String, figure:Node3D, kept:bool, settled:=false) -> void:
	parting = preload("res://cast/parting.gd").new()
	add_child(parting)
	parting.start(self,role,figure,kept,settled)

func perform(dt:float) -> void:
	art.breathe(dt,p.position,p.velocity if not busy() else Vector3.ZERO)
	if parting:
		parting.advance(dt)
		if not busy():
			parting.frame()
	cast.tick(dt)
	# A doorway is a frame, never a wall over the keeper's face.
	var eye:Vector3 = p.camera.global_position
	var aim:Vector3 = p.position + Vector3.UP
	for portal in arches:
		var center := portal.position + Vector3.UP*1.75
		var nearest := Geometry3D.get_closest_point_to_segment(center,eye,aim)
		var obscures := center.distance_to(nearest) < 2.35 and (center-aim).dot(eye-aim)>0
		var mesh := portal.get_node("carving") as MeshInstance3D
		mesh.transparency = move_toward(mesh.transparency,1.0 if obscures else 0.0,dt*8)
		mesh.visible = mesh.transparency < 1.0
	for drop in pickups:
		if drop.visible:
			var near_ray := Geometry3D.get_closest_point_to_segment(drop.position,eye,aim)
			var size := smoothstep(0.13,0.85,drop.position.distance_to(near_ray))
			drop.scale = Vector3.ONE * maxf(0.015,size)
	if cinder:
		birth = minf(1,birth+dt*0.72)
		cinder.scale = Vector3.ONE * maxf(0.015,smoothstep(0,1,birth))
		if not busy():
			var side:Vector3 = p.facing.cross(Vector3.UP)
			var target:Vector3 = p.position - p.facing * 0.95 - side * 1.03 + Vector3.UP*(0.13+sin(time*2.0)*0.06)
			cinder.position = cinder.position.lerp(target,1.0-exp(-dt*4.2))
		var to:Vector3 = p.position - cinder.position
		cinder.rotation.y = lerp_angle(cinder.rotation.y,atan2(to.x,to.z),1.0-exp(-dt*6))

func _collect() -> void:
	for i in fruit.size():
		var item := fruit[i]
		if not item.visible:
			continue
		var radius := smoothstep(0.38,1.45,p.position.distance_to(item.get_meta("rest")))
		item.scale = Vector3.ONE*lerpf(0.05,0.85,radius)
		item.position.y = item.get_meta("rest").y + 0.36*radius
		if i != g.profile.anchor and p.is_on_floor() and near(item.position,2.0):
			g.profile.anchor = i
			g.profile.backward = p.facing.z > 0.25
			g.hp = 4
			p.soot = 1.0
			sound("fruit",item.position)
			art.charge(item,1.0)
			save()
	for drop in pickups:
		if not drop.visible:
			continue
		drop.position.y = drop.get_meta("height") + sin(time*2.8+drop.position.z)*0.09
		drop.rotation.y = time
		if p.position.distance_to(drop.position-Vector3.UP*0.62) < 1.28:
			drop.hide()
			f.glints += 1
			p.soot = minf(1,p.soot+0.12)
			if int(f.glints)%mend_every == 0:
				g.hp = mini(g.hp+1,4)
			sound("glint",drop.position)
			set_flag(drop.get_meta("key"))

func attack(kind:String) -> void:
	if kind != "sentence":
		foes.attack(kind)
		actions.hit(kind)
	if chapter.has_method("attack"):
		chapter.attack(kind)

func tick(dt:float) -> void:
	time += dt
	immunity = maxf(0,immunity-dt)
	hint("")
	p.tick(dt)
	if p.position.y < low:
		revise()
	if busy():
		return
	_collect()
	chapter.tick(dt)
	if margin and not busy():
		margin.step(dt)
	if crossing and not busy():
		crossing.step(dt)
	if not busy():
		foes.tick(dt)
	if not busy():
		actions.tick(dt)
	if not busy():
		perform(dt)
		if parting and parting.framed:
			# Return the interaction layer with control of the lens. Do
			# not spend the duration of an unlock notice under the shot.
			if time<expiry:
				expiry += dt
			g.book.hud(-1,0,"")
			return
		var show_note := time < expiry and meter < 0
		g.book.hud(g.hp,p.soot,toast if show_note else prompt,meter)
