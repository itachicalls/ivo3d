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

func build() -> void:
	leave("cue",Vector3(5.3,0,-5.5))
	stand = w.prop("salt_ghostlight",STAND,1.35)
	mark(STAND,1.2)
	puppet = w.actor("salt_mannequin",WING,2.6)
	var rig := Stitch.new()
	for x:float in [-0.47,0.47]:
		rig.wire([Vector3(x,1.42,0),Vector3(x*2,9,0)],0.021,Stitch.GOLD)
	rig.hang(puppet,"FlyLines")
	spot = w.light(WING+Vector3(0,2,0.4),"ffab75",1.8,5)
	sign = w.foes.fx.tell()
	beat = 3 if w.f.get("wings_bowed",false) else 0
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
	if beat==3:
		puppet.rotation.x = move_toward(puppet.rotation.x,1.17,dt*2.4)
		spot.light_energy = 0.57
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
