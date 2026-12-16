extends "res://ways/channel.gd"
## An empty theatre plays the keeper's own answers back at her. In the
## nursery the same counterweights carry her while her second jump is lent.
const TheatreMask = preload("res://cast/keepsakes.gd")
const MOUTH := Vector3(0,-0.159,0.28)
var salt := false
var stages: Array[Dictionary] = []
var live := -1
var mobile: Node3D
var key: Node3D
var winder: Node3D
var unwound := 0.0
var horses: Array[Node3D] = []

func build(stage) -> void:
	prepare(stage)
	salt = w.room=="salt"
	if salt:
		_footlights()
	else:
		_mobile()
	finish()

func _footlights() -> void:
	deck(-3,15,0,6.4,6)
	deck(3.6,20.9,0.93,5.5,4.2)
	deck(5,27.7,0,8,6.8)
	w.checkpoint(at(5,26.5))
	deck(5,44,0,6.2,4.8)
	_box(-3,0,12,0)
	_box(5,31.1,41.6,1)
	w.foes.returned_glass.connect(_answer)
	mark([at(-3,14),at(3.6,20.9,0.93),at(5,44),at(3,48.3,1.26)])
	for p: Vector3 in [at(-5.54,16),at(8.18,28.9),at(7.45,44.6)]:
		w.prop("salt_ghostlight",p,3.62)
		w.light(p+Y*3.12,"ffc57c",1.6,4)

func _box(x: float, edge: float, end: float, index: int) -> void:
	var p := at(x,edge-1.82)
	var bridge := lane(at(x,edge),at(x,end),3.0,true)
	footlight(p,HONEY)
	var id := "footlight_%d" % index
	var answers := clampi(int(w.f.get(id,0)),0,2)
	var box := {"p":p,"id":id,"bridge":bridge,"answers":answers,
		"masks":[],"spills":[],"lines":[],"timer":0.0,"sent":false,"rise":1.0 if answers==2 else 0.0}
	stages.append(box)
	var high := p+Vector3(0,9.66,-7.6)
	trim.tube([high-X*4.73,high-X*3.36,high+X*3.36,high+X*4.73],
			[0.027,0.11,0.11,0.027],Stitch.BRONZE,12)
	for j in 2:
		var sign_x := -1.0 if j==index else 1.0
		var pos := p+Vector3(sign_x*3.35,1.38,-7.6)
		var fig := TheatreMask.new()
		fig.singer(sign_x>0)
		var mask := fig.hang(self,"Prompter",pos)
		mask.scale = Vector3.ONE*2.54
		mask.rotation.y = -sign_x*0.42
		if j<answers:
			mask.position.y = 6.9
			mask.rotation.x = -0.55
		box.masks.append(mask)
		box.spills.append(w.light(pos+Z,"ff8063",0,5))
		var pulley := high+X*sign_x*3.35
		trim.hoop(pulley,X*0.33,Y*0.33,0.052,Stitch.GOLD,0.14,32)
		trim.wire([pulley,pulley+Y*16],0.032,Stitch.BRONZE)
		var string := Stitch.new()
		string.wire([Vector3.ZERO,-Y],0.021,Stitch.GOLD,0.12)
		var thread := string.hang(self,"FlyLine",pulley)
		thread.scale.y = pulley.y-mask.position.y-0.91
		box.lines.append(thread)
	w.art.remember(bridge,box.rise)

func _answer() -> void:
	if live<0:
		return
	var box: Dictionary = stages[live]
	if not box.sent or box.answers==2:
		return
	var impact: Vector3 = box.masks[box.answers].position
	w.foes.fx.burst(impact,BLUE,1.1)
	w.sound("mirror",impact)
	box.answers += 1
	box.timer = 0.0
	box.sent = false
	w.set_flag(box.id,box.answers)
	if box.answers==2:
		w.sound("span",box.p)
		w.note("Two replies. The boards rise to meet them.",2.3)
	else:
		w.note("An answering voice in the other wing.",1.4)

func _call(dt: float) -> void:
	live = -1
	for i in stages.size():
		var b: Dictionary = stages[i]
		var on_mark: bool = w.near(b.p,3.1) and w.f.get("parry",false)
		if on_mark and b.answers<2:
			live = i
			b.timer += dt
			w.hint("Face the masks   ·   Lantern + cloak to return the call   ·   %d / 2" % b.answers)
			if b.timer>=1.12 and not b.sent:
				var mouth: Vector3 = b.masks[b.answers].transform * MOUTH
				w.foes.fire(mouth,w.foes.chest()-mouth,false)
				w.sound("glass_fall",mouth)
				b.sent = true
			if b.timer>3.82:
				b.timer = 0.0
				b.sent = false
		else:
			b.timer = 0.0
			b.sent = false
		if b.answers==2 and b.rise<1.0:
			b.rise = minf(1,b.rise+dt*1.2)
			w.art.remember(b.bridge,b.rise)
		for j in 2:
			var warm := 0.0
			if live==i and j==b.answers and not b.sent:
				warm = smoothstep(0.05,1.12,b.timer)
			var mask: Node3D = b.masks[j]
			var goal := 6.9 if j<b.answers else 1.38+0.095*sin(1.7*w.time+j)
			mask.position.y = move_toward(mask.position.y,goal,dt*4.25)
			mask.rotation.x = lerpf(mask.rotation.x,-0.55 if j<b.answers else warm*0.21,dt*7.0)
			var line: MeshInstance3D = b.lines[j]
			var delta := mask.transform*(Y*0.392)-line.position
			line.basis = Basis(Quaternion(-Y,delta.normalized()))*Basis.from_scale(Vector3(1,delta.length(),1))
			b.spills[j].position = mask.transform*(MOUTH+Z*0.21)
			b.spills[j].light_energy = 0.26+warm*4.8

func _mobile() -> void:
	platform(3,3.6,0,Vector2(4.5,4.8),18)
	deck(7,17,4.25,6,6)
	deck(3.4,22.8,3.65,4.5,4.35)
	deck(0,29,2.85,13.2,6.3)
	w.checkpoint(at(0,28,2.85))
	key = w.prop("nursery_horse",at(-4.65,30.1,2.85),1.96)
	key.rotation.y = 0.74
	var brass := Stitch.new()
	brass.wire([Vector3.ZERO,Z*0.34],0.053,Stitch.BRONZE)
	brass.bead(Z*0.34,0.063,0.072,Stitch.GOLD,0.26)
	for s: float in [-1,1]:
		brass.hoop(Z*0.34+X*0.144*s,X*0.134,Y*0.114,0.038,Stitch.GOLD,0.35,32)
	winder = brass.hang(key,"WindUp",Vector3(-0.31,0.93,0.27))
	if not w.f.get("night_mobile",false):
		w.ask(key,"Wind the little horse",_wind,3.0)
	footlight(key.position,HONEY)
	platform(-5,35.2,2.85,Vector2(4.6,4.8),18)
	deck(-5.4,47.15,0.65,5.1,4.2)
	mark([at(3,0.53,0.48),at(7,16.7,4.25),at(3.4,22.8,3.65),at(-5.4,47.15,0.65)])
	var arms := Stitch.new()
	for i in 7:
		var radial := X.rotated(Y,TAU*i/7)
		var end := radial*(6.7+cos(i*3.2)*2.0)-Y*(4.1+sin(i)*2.4)
		arms.wire([Vector3.ZERO,end*Vector3(1,0.1,1),end],0.032,Stitch.GOLD)
		for side: float in [-1,1]:
			arms.blade(end,radial*side+Y*0.63,radial.cross(Y)*0.56,Stitch.WICK,0.5,0)
			arms.blade(end,radial*side*0.75-Y*0.53,radial.cross(Y)*0.38,ROSE,0.22,0)
		arms.bead(end,0.085,0.36,HONEY,0.61)
	arms.hoop(Vector3.ZERO,X*5.5,Z*5.5,0.06,Stitch.BRONZE)
	arms.wire([Vector3.ZERO,Y*15],0.07,Stitch.GOLD)
	mobile = arms.hang(self,"SevenPaperMoths",at(-1.5,34,12.1))
	for i in 2:
		var foot := at(-5.5 if i==0 else 6,10+i*24,2.8)
		var horse: Node3D = w.prop("nursery_horse",foot,2.85)
		horse.rotation.y = 1.15 if i==0 else -0.9
		trim.wire([foot-Y*6,foot+Y*18],0.036,Stitch.GOLD)
		horses.append(horse)

func _wind() -> void:
	w.forget(key)
	w.set_flag("night_mobile")
	w.sound("flutter",key.position)
	w.note("The other half of the mobile comes down.",2.6)

func _carriage(dt: float) -> void:
	var first := stations[0]
	var second := stations[1]
	shuttle(first,at(7,11.52,3.9),3.75,X*2.36,dt)
	horses[0].position.y = 6.5-first.body.position.y
	var wound: bool = w.f.get("night_mobile",false)
	unwound = minf(1.0,unwound+dt*0.55) if wound else 0.0
	winder.rotation.z = 0.72-TAU*2.1*smoothstep(0,1,unwound)
	key.rotation.z = sin(w.time*5.5)*sin(unwound*PI)*0.19
	mobile.rotation.y += dt*(0.12+sin(unwound*PI)*0.48)
	if unwound>=1.0:
		shuttle(second,at(-8,42,1.5),3.5,-X*2.78,dt)
	else:
		second.body.position = second.p+Y*6.3*(1.0-smoothstep(0,1,unwound))
		if distance()>23 and distance()<32.4 and not wound:
			w.hint("One horse still has its key.")
	horses[1].position.y = 8.8-second.body.position.y
	if aboard(first) or aboard(second):
		w.hint("Stay on the rosette. Jump as it comes to rest.")

func retry() -> void:
	super.retry()
	live = -1
	for b in stages:
		b.sent = false
		b.timer = 0.0
	if not salt:
		unwound = 1.0 if w.f.get("night_mobile",false) else 0.0
		_carriage(0.0)

func step(dt: float) -> void:
	if distance() < -20:
		return
	if distance() > -4.8:
		intro("Take your mark at the footlight. Return both calls." if salt else
			"Your weight winds the mobile. Let it lift you to the high shelf.")
	if salt:
		_call(dt)
	else:
		_carriage(dt)
