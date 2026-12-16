extends "res://finds/margin.gd"

const ORDER := [1,2,0]
const ROOST := Vector3(4.82,1.07,-11.57)
const FORK := Vector3(7.87,2.6,-47.68)
const Liquid = preload("res://atelier/liquid.gd")
var rain: Liquid
var drips: Array[Liquid] = []
var bells := []
var lamps := []
var notes := 0
var bridge:StaticBody3D
var tender: Node3D
var dew: OmniLight3D
var showing := -1.0
var sounded := -1
var peal: Array[float] = [0.0,0.0,0.0]

func build() -> void:
	if w.room == "descent":
		leave("score",Vector3(3.8,0,1.2))
		var frame := Stitch.new()
		var rail := Vector3(5,3.6,-5.5)
		rain = Liquid.new()
		add_child(rain)
		rain.prepare()
		rain.hide()
		frame.wire([rail+Vector3.BACK*4.5,rail+Vector3.FORWARD*4.5],0.08,Stitch.BRONZE)
		for side:float in [-1,1]:
			var top := rail+Vector3.BACK*side*4.5
			var foot := top+Vector3(0.42,-3.6,0)
			frame.tube([foot,foot+Vector3.UP*0.42,top+Vector3(0.42,-0.63,0),top],
				[0.19,0.13,0.07,0.09],Stitch.BRONZE,9)
			frame.bead(top,0.16,0.26,Stitch.GOLD,0.52)
		for i in 3:
			var foot := Vector3(5,0,-2.2-3.3*i)
			var h:float = [0.25,1.44,0.81][i]
			frame.wire([foot+Vector3.UP*3.6,foot+Vector3.UP*(h+0.83)],0.025,Stitch.GOLD)
			var bell = w.prop("bell",foot+Vector3.UP*h,0.92)
			bells.append(bell)
			var drip := Liquid.new()
			add_child(drip)
			drip.prepare()
			drips.append(drip)
			frame.bead(foot+Vector3.UP*0.038,0.314,0.026,Color("306478"),0.24,true,18)
			frame.hoop(foot+Vector3.UP*0.052,Vector3.RIGHT*0.32,Vector3.BACK*0.32,0.021,Stitch.GOLD)
			lamps.append(w.light(foot+Vector3.UP*h,"efbd66",0.34,2.4))
			mark(foot,0.5)
			w.hit(bell,ring.bind(i),2.45)
		frame.hang(self,"RainScale")
		_roost(ROOST)
		if w.f.get("garden_tuned",false):
			notes = 3
	else:
		# The eastern fork crosses the first vine gap obliquely. Its last
		# step rejoins the next checkpoint; the original swing is unchanged.
		bridge = w.bank(Vector3(7,0.92,-41.1),Vector2(4.2,4),true)
		w.bank(Vector3(5.24,0,-37.5),Vector2(1.18,2.9))
		w.bank(Vector3(8,1.78,-46.4),Vector2(4.3,4.4))
		w.bank(Vector3(6.7,0.91,-51.6),Vector2(4.4,4.2))
		var tuned:bool = w.f.get("garden_tuned",false)
		w.art.remember(bridge,1.0 if tuned else 0.18)
		leave("clasp",Vector3(8,1.78,-46.4),tuned)
		if tuned:
			_roost(FORK)
		if not tuned:
			var reed = w.prop("chime",Vector3(3.9,0,-35.2),1.64)
			w.ask(reed,"The silent trellis",func(): w.say(["One string runs back to three bells in the Descent."]))

func _roost(at: Vector3) -> void:
	var stand := Stitch.new()
	var foot := Vector3(at.x, 0 if w.room=="descent" else 1.78, at.z)
	var lip := at-Vector3.UP*0.14
	stand.tube([foot,foot+Vector3.UP*0.18,lip-Vector3.UP*0.13,lip],
			[0.24,0.09,0.055,0.16],Stitch.BRONZE,12)
	stand.hoop(lip,Vector3.RIGHT*0.24,Vector3.BACK*0.24,0.026,Stitch.GOLD,0.15)
	for i in 9:
		var radial := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)
		stand.blade(lip-Vector3.UP*0.16,radial*0.31+Vector3.UP*0.21,
				radial.cross(Vector3.UP)*0.089,Color("748681"),0.08,0.0)
	stand.hang(self,"RainCup")
	tender = w.actor("moth_small",at,0.62)
	dew = w.light(at,"8ed5cd",0.82,2.2)
	w.ask(tender,"The Rainkeeper",_listen,1.86)

func _listen() -> void:
	if w.room=="glade":
		w.say(["She keeps testing the gap with one feeler." if not owns("clasp") else
				"She folds her wings around the shape of the missing tooth."],tender.position)
	elif notes==3:
		w.say(["For the first time, both wings point east."],ROOST)
	elif not owns("score"):
		w.say(["A wing brushes the rail. At the near end, a scrap of paper stirs."],ROOST)
	elif showing<0:
		# A demonstration, never a solution: no strikes, flags or notes awarded.
		showing = 0
		sounded = -1
		w.note("Watch where the rain falls.",1.7)

func _guide(dt: float) -> void:
	var still: bool = w.g.book.options.reduced_motion
	var target := FORK if w.room=="glade" else ROOST
	if showing>=0:
		showing += dt
		var step := int(showing/1.68)
		if step < 3:
			var i: int = ORDER[step]
			target = bells[i].position + Vector3(-0.42,0.62,0)
			if sounded!=step and showing-step*1.68>1.08:
				sounded = step
				peal[i] = 0.62
				w.sound(["bell","verger_bell","mirror"][i],bells[i].position)
		else:
			showing = -1
		if still:
			target = ROOST
	if not still:
		target.y += sin(w.time*2.5)*0.058
	var delta := target-tender.position
	tender.position += delta.limit_length(dt*6.85)
	var facing: Vector3 = delta if delta.length()>0.23 else w.p.position-tender.position
	tender.rotation.y = lerp_angle(tender.rotation.y,atan2(facing.x,facing.z),1-exp(-dt*6))
	dew.position = tender.position+Vector3.UP*0.31

func retry() -> void:
	showing = -1

func ring(_kind:String,i:int) -> void:
	if notes == 3:
		return
	if not owns("score"):
		w.note("A scrap of music lies at the near end of the rail.")
		return
	showing = -1
	peal[i] = 1.0
	notes = notes+1 if i==ORDER[notes] else (1 if i==ORDER[0] else 0)
	w.sound(["bell","verger_bell","mirror"][i],bells[i].position)
	if notes == 3:
		w.set_flag("garden_tuned")
		w.note("In the Glade, a branch unfolds east of the first vine.",5)
	else:
		w.note("Rain falls from mouth to mouth.   %d / 3"%notes,1.3)

func tick(dt:float) -> void:
	if tender:
		_guide(dt)
	if not bells.is_empty():
		var n := int(showing/1.68)
		rain.visible = showing>=0 and n<3
		if rain.visible:
			var bell: Node3D = bells[ORDER[n]]
			var point := bell.position+Vector3.UP*0.88
			rain.sample(Vector3(5.04,3.58,point.z),point,(showing-n*1.68)/1.64,0.074,0.44)
		if notes < 3 and w.near(Vector3(5,0,-5.5),5.0):
			w.hint("Strike the bells from highest to lowest." if owns("score") else "Find the score at the end of the rail.")
		for i in 3:
			peal[i] = maxf(0,peal[i]-dt*0.84)
			lamps[i].light_energy = (2.0 if ORDER.find(i)<notes else 0.32) + peal[i]*2.7
			# Rotate about the hanging eye, not about the bell's open mouth.
			var bell: Node3D = bells[i]
			var eye := bell.position + bell.basis.y*0.83
			var still: bool = w.g.book.options.reduced_motion
			var angle := 0.016*sin(w.time*2+i) + 0.29*peal[i]*sin(18.0*peal[i])
			bell.rotation.z = 0.0 if still else angle
			bell.position = eye - bell.basis.y*0.83
			var lip := bell.position+Vector3.BACK*0.117
			var u := fposmod(w.time*0.31+i*0.37,1)
			drips[i].sample(lip,Vector3(5,0.065,lip.z),u,0.039,0.34)
