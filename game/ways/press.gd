extends "res://ways/channel.gd"
## The impression on the back of a page reads in descending order.
## In Ribs the corresponding iron type hangs in the path like clappers.
var ink := false
var type: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var chase: StaticBody3D
var printed := 0
var smudges := 0
var exposure := 0.0
var bells: Array[Dictionary] = []
const IMPRESSIONS := [1,3,2]

func build(stage) -> void:
	prepare(stage)
	ink = w.room=="ink"
	if ink:
		_case()
	else:
		_stacks()
	finish()

func _case() -> void:
	deck(-4,9,0,5.8,6)
	deck(7,9,0,5.2,6)
	# An inset pair of quills delineates each take-off, including the
	# second stroke, which must be written across the page, not down it.
	_stroke(at(-4,-0.6),-Z)
	_stroke(at(-1.72,9),X)
	deck(6.5,16.6,0.9,4.4,4.7)
	deck(0,26,0,19,10)
	w.checkpoint(at(4.8,23.3))
	footlight(at(-5,30.4),BLUE)
	for i in 3:
		var pos := at((i-1)*6.5,27.9)
		var stamp: Node3D = w.prop("stamp",pos,1.58)
		type.append(stamp)
		trim.rosette(pos+Y*0.035,0.92)
		lamps.append(w.light(pos+Y*1.88,"e57255",1.76,4.5))
		for j in IMPRESSIONS[i]:
			var head: Vector3 = pos+Y*2.88+X*(j-(IMPRESSIONS[i]-1)*0.5)*0.64
			trim.wire([head+Y*0.5,head+Y*7.4],0.023,Stitch.GOLD)
			trim.hoop(head,X*0.29,Y*0.53,0.029,Stitch.GOLD,0.29)
			trim.bead(head,0.126,0.34,HONEY,1.1,true)
		if not w.f.get("counterprint",false):
			w.ask(stamp,"Press the type   ·   "+["I","III","II"][i],_print_type.bind(i),2.6)
	for x: float in [-8.65,8.65]:
		post(at(x,28),10.35)
		w.prop("book_stack",at(x,23.4),2.4).rotation.y = -signf(x)*0.41
	trim.wire([at(-8.7,28,10.2),at(8.7,28,10.2)],0.13,Stitch.BRONZE)
	chase = lane(at(-5,31),at(-5,43),3.2,true)
	deck(-5,45,0,4.8,4)
	mark([at(-4,8),at(7,9),at(6.5,16.6,0.9),at(-5,45)])
	if w.f.get("counterprint",false):
		printed = 3
		exposure = 1.0
		w.art.remember(chase,1.0)
	_show_type()

func _stroke(start: Vector3, dir: Vector3) -> void:
	var side := Y.cross(dir)
	for i in 4:
		var p := start-dir*i*0.46+Y*0.044
		trim.wire([p+side*0.39-dir*0.25,p,p-side*0.39-dir*0.25],0.028,HONEY,0.55)
	for flip: float in [-1,1]:
		var heel := start+side*flip*1.61
		var quill := Y*1.9+side*flip*0.57
		trim.wire([heel,heel+quill],0.021,Stitch.GOLD)
		for n in 13:
			var pos := heel+quill*(0.18+n*0.053)
			var fan := side*0.19*sin(PI*(n+1)/14)
			trim.blade(pos,fan+quill*0.16,Y*0.062,BLUE,0.23,0.0)
			trim.blade(pos,-fan+quill*0.16,Y*0.062,Stitch.WICK,0.28,0.0)

func _print_type(i: int) -> void:
	if IMPRESSIONS[i] != 3-printed:
		printed = 0
		smudges += 1
		w.note("The ink runs uphill. Count the drops above each stamp." if smudges==1 else
			"The fullest hook prints first. Work down to a single drop.",3.4)
		w.sound("shard_hit",type[i].position)
	else:
		printed += 1
		w.sound("clang",type[i].position)
		if printed==3:
			w.set_flag("counterprint")
			for stamp in type:
				w.forget(stamp)
			w.sound("span",chase.position)
			w.note("The counterprint takes. A line appears on the left.")
	_show_type()

func _show_type() -> void:
	for i in type.size():
		var down: bool = IMPRESSIONS[i]>3-printed
		w.art.charge(type[i],1.0 if down else 0.0)
		lamps[i].light_color = BLUE if down else ROSE

func _stacks() -> void:
	lane(at(-4,0),at(-4,11),3.35)
	deck(0,14,0,15.5,6)
	lane(at(4,17),at(4,25),3.15)
	deck(0,28,0,15.5,6)
	w.checkpoint(at(3.65,27.5))
	for x: float in [-4,4]:
		lane(at(x,31),at(x,40),3.05)
		deck(x,41.7,0,4.7,3.4)
		deck(x*0.7,46.65,0.98,3.7,3.4)
		footlight(at(x,30.25),HONEY)
	for p: Vector3 in [at(-6.55,15.2),at(6.55,12.3),at(6.5,28.6),at(-6.5,28.6)]:
		w.prop("ribs_cabinet",p,3.9).rotation.y = -signf(p.x)*0.88
		w.prop("candle",p+Y*3.89,0.84)
	_clapper(-4,5.7,0.0,0.96)
	_clapper(4,21.3,1.2,1.21)
	_clapper(-4,35,1.9,1.28)
	_clapper(4,34,0.3,0.92)
	_clapper(4,38,2.3,1.32)
	mark([at(-4,9),at(4,23.5),at(4,36),at(4,40),at(2.8,46.6,0.98)])

func _clapper(x: float, d: float, phase: float, speed: float) -> void:
	var center := at(x,d)
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = center+Y*6.84
	var cord := Stitch.new()
	cord.wire([Vector3.ZERO,-Y*5.4],0.038,Stitch.GOLD)
	cord.hoop(-Y*5.6,X*0.975,Y*1.14,0.046,Stitch.GOLD,0.38)
	cord.hang(pivot,"Thread")
	var bell: Node3D = w.prop("bell",center,2.05)
	bell.reparent(pivot,false)
	bell.position = -Y*6.6
	var light: OmniLight3D = w.light(center,"ff7546",1.74,3.74)
	light.reparent(pivot,false)
	light.position = -Y*5.8
	bells.append({"p":center,"pivot":pivot,"phase":phase,"speed":speed,"light":light,"side":0.0})
	trim.wire([pivot.position,pivot.position+Y*16],0.049,Stitch.GOLD)
	trim.bead(pivot.position,0.31,0.5,Stitch.BRONZE)
	trim.hoop(center+Y*0.04,X*1.31,Z*0.68,0.032,ROSE,0.52)

func step(dt: float) -> void:
	var d := distance()
	if d < -18:
		return
	if d > -4:
		intro("Write two strokes from the quills. Down the page, then across." if ink else
			"Iron listens. Pass between the tolls, or fold into Quiet.")
	if ink:
		if d<14 and d>-3:
			w.hint("Dash where the gold points. Keep running as the writing fades." if w.f.get("sentence",false)
				else "Listen by the wet page to learn Sentence.")
		elif d>=20 and d<31 and printed<3:
			w.hint("The weight of the ink sets the order.   ·   %d / 3" % printed)
		for i in type.size():
			var target := 0.64 if IMPRESSIONS[i]>3-printed else 1.0
			type[i].scale.y = move_toward(type[i].scale.y,target,dt*1.98)
		if printed==3 and exposure<1.0:
			exposure = minf(1.0,exposure+dt*0.93)
			w.art.remember(chase,exposure)
		return
	var quiet: bool = w.f.get("quiet",false) and w.p.guarding
	for b in bells:
		var angle := 0.76*sin(w.time*b.speed*1.57+b.phase)
		b.pivot.rotation.z = angle
		var low: Vector3 = b.pivot.position-b.pivot.basis.y*5.78
		var near_bell: bool = w.near(b.p,6)
		b.light.light_color = BLUE if quiet and near_bell else ROSE
		if near_bell and not quiet:
			if angle*b.side<0:
				w.sound("bell_ring",low)
			if (low-w.p.position-Y*0.89).length()<1.22:
				w.hurt(low-X*cos(w.time*b.speed*1.57+b.phase))
		b.side = angle
		if near_bell:
			w.hint("Quiet   ·   The iron cannot hear you." if quiet else "Wait for the bell to swing clear.")
