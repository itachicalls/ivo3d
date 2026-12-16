extends "res://finds/margin.gd"
## A marionette answers each cue. It cannot be kept or killed: it is
## theatrical machinery. Its return strokes are real combat projectiles.
const STAND := Vector3(-5,0,-27)
const WING := Vector3(-5,0,-31.55)
var stand:Node3D
var puppet:Node3D
var spot:OmniLight3D
var sign:Node3D
var beat := 0
var answer := 0.0
var target := Vector3.ZERO
var lift := 0.0
var strings: Array[MeshInstance3D] = []

func build() -> void:
	leave("cue",Vector3(5.3,0,-5.5))
	stand = w.prop("salt_ghostlight",STAND,1.35)
	mark(STAND,1.2)
	puppet = w.actor("salt_mannequin",WING,2.6)
	var rig := Stitch.new()
	for x:float in [-1.0,1.0]:
		var thread := Stitch.new()
		thread.wire([Vector3.ZERO,Vector3.UP],0.016,Stitch.GOLD,0.12)
		strings.append(thread.hang(self,"FlyLine"))
		rig.hoop(Vector3(x,8.84,0),Vector3.RIGHT*0.19,Vector3.UP*0.19,0.042,Stitch.GOLD)
	rig.wire([Vector3(-1.42,9,0),Vector3(1.42,9,0)],0.086,Stitch.BRONZE)
	rig.hang(self,"Pulleys",WING)
	spot = w.light(WING+Vector3(0,2,0.4),"ffab75",1.8,5)
	sign = w.foes.fx.tell()
	beat = 3 if w.f.get("wings_bowed",false) else 0
	lift = 1.0 if beat==3 else 0.0
	_fly(0.0)
	bind_cue()
	leave("shoe",Vector3(-6,0,-29.6),beat==3)

func bind_cue() -> void:
	w.forget(stand)
	if beat<3:
		w.hit(stand,knock,2.4)
		if beat==1:
			w.beam(stand,"Show the lamp to the prompter",0.58,shine,2.4)

func retry() -> void:
	if beat<3:
		beat = 0
		answer = 0
		sign.hide()
		w.cast.mood(puppet,"idle")
		bind_cue()

func knock(_kind:String) -> void:
	cue(false)

func shine() -> void:
	cue(true)

func cue(lit:bool) -> void:
	if answer>0 or beat==3:
		return
	if not owns("cue"):
		w.note("A stage direction lies across from the costume rack.")
		return
	if lit!=(beat==1):
		retry()
		w.note("Back to the first mark. Knock, light, knock.")
		return
	beat += 1
	bind_cue()
	if beat==3:
		w.set_flag("wings_bowed")
		w.cast.impact(puppet,Vector3.FORWARD,2)
		w.sound("coat",WING)
		reveal("shoe")
		return
	answer = 1.84
	target = w.p.position
	w.cast.mood(puppet,"wind")
	w.sound("bell",WING)

func tick(dt:float) -> void:
	_fly(dt)
	if beat==3:
		return
	if answer<=0:
		if w.near(STAND,3):
			w.hint("The prompter waits for a knock." if beat!=1 else "Hold the lantern to the stand.")
		return
	var last := answer
	answer = maxf(0,answer-dt)
	spot.light_energy = 1.6+2.0*sin(PI*answer/1.84)
	if answer>0.92:
		var aim := (target-WING).normalized()
		w.foes.fx.warning(sign,WING+Vector3.UP*0.1,aim,(1.84-answer)/0.92,0.94)
		w.note("Prompter   ·   Catch the reply" if beat==1 else "Prompter   ·   Leap the low reply",0.6)
	elif last>0.92:
		sign.hide()
		w.cast.mood(puppet,"strike")
		w.sound("throw",WING)
		if beat==1:
			w.foes.fire(WING+Vector3.UP*1.4,target-WING-Vector3.UP*0.5,false)
		else:
			var flat := target-WING
			flat.y = 0
			w.foes.roots(WING,flat.normalized(),false)
	elif answer==0:
		w.cast.mood(puppet,"idle")

func _fly(dt:float) -> void:
	if beat==3:
		lift = minf(1.0,lift+dt/2.85)
		var release := smoothstep(0,0.26,lift)
		var high := smoothstep(0.18,1,lift)
		w.cast.gesture(puppet,"release",release)
		puppet.position = WING+Vector3(0.54*sin(TAU*high),high*6.4,-high*0.52)
		puppet.rotation = Vector3(-0.14*release,PI*high,0.2*sin(11*lift)*(1-high))
		spot.light_energy = 0.52+2.8*sin(PI*release)
		puppet.visible = lift<1
	for i in 2:
		var mount := WING+Vector3(2*i-1,8.84,0)
		var joint: Vector3 = w.cast.joint(puppet,"hand_l" if i==0 else "hand_r")
		var cord := strings[i]
		cord.visible = lift<1
		cord.position = joint
		var delta := mount-joint
		cord.basis = Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(1,delta.length(),1))
