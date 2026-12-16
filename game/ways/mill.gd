extends "res://ways/channel.gd"
## The mill under the orchard still drives the sluice in the bird house.
const Liquid = preload("res://atelier/liquid.gd")
var tide := false
var wheels: Array[MeshInstance3D] = []
var runnels: Array[Dictionary] = []
var comb: MeshInstance3D
var span: StaticBody3D
var seed_lamp: Node3D
var charge := 0.0
var clock := 0.0
var warning := false
var level := 0.0
var reach := 0.0

func build(stage) -> void:
	prepare(stage)
	tide = w.room=="loft"
	if tide:
		_tide()
	else:
		_sap()
	_machinery()
	finish()

func _sap() -> void:
	# The high run avoids the beetles. The lower run has room to fight.
	deck(-6,4.3,1,4.6,4.6)
	deck(-9,10.2,2,4.1,4.5)
	deck(-8,16.4,2.65,4.4,4.5)
	deck(-6,22,1.6,4,3.7)
	deck(5,5,0,6,6)
	deck(8,12,0.58,6,5.5)
	deck(6,19,0,6,5.5)
	w.foe("snuff_beetle",at(8,12,0.58),"sap_beetle")
	w.foe("wickling",at(6,20),"sap_wickling")
	deck(0,27,0.55,14,7)
	w.checkpoint(at(0,25.7,0.55))
	seed_lamp = w.prop("light_seed",at(0,29.4,0.55),1.52)
	footlight(at(0,29.4,0.55),HONEY)
	span = lane(at(0,30.5,0.55),at(0,42.5,0.55),3.3,true)
	deck(0,44.6,0.55,6.3,4.2)
	mark([at(-6,4.3,1),at(-9,10.2,2),at(-8,16.4,2.65),at(5,5),at(-1.8,48.2,1.45)])
	for side: float in [-1,1]:
		var bough := at(6.4*side,26,0.55)
		post(bough,5.3)
		trim.tube([bough+Y*5,bough+Y*4.4-X*side*1.9,bough+Y*3.7-X*side*3.1],
				[0.28,0.18,0.024],Stitch.BRONZE,9)
		w.prop("fruit_dark",bough+Y*2.41-X*side*3.1,1.36)
	if not w.f.get("sap_sluice",false):
		w.beam(seed_lamp,"Run sap through the wheel",1.35,_wake)

func _tide() -> void:
	lane(at(-4,0),at(-4,7.25),3.9)
	platform(-4,9.6,0,Vector2(4.8,4.68),13)
	deck(6,29,1.7,7.4,6.2)
	w.checkpoint(at(6,28.6,1.7))
	platform(2.6,36,2.25,Vector2(4.6,4),11)
	deck(-3,41.7,1.56,4.6,4.3)
	deck(-4.6,47.1,0.62,4.4,3.6)
	mark([at(-4,5),at(-3,41.7,1.56),at(-4.6,47.1,0.62)])
	for i in 4:
		var p := at(-7.2-i*1.12,24.7-i*2,1.76+sin(i*2.2)*2.1)
		var height := 2.4+0.47*i
		w.prop("cage",p,height).rotation.y = 1.68-i*0.27
		trim.wire([p+Y*height,p+Y*24],0.026,Stitch.GOLD)
		if i==1:
			w.light(p+Y*0.54,"ff9e61",2.2,6)
	footlight(at(4.6,31,1.7),BLUE)
	footlight(at(-4,6),BLUE)

func _wake() -> void:
	w.forget(seed_lamp)
	w.set_flag("sap_sluice")
	w.sound("span",seed_lamp.position)
	w.note("The teeth turn again. Jump the comb, or catch it on the cloak.",4)

func _machinery() -> void:
	var center := at(0,17,2.4) if tide else at(0,36.5,1.14)
	for side: float in [-1,1]:
		var wheel := Stitch.new()
		var p := center+X*side*(10.0 if tide else 6.3)
		for f: float in [-1,1]:
			for r: float in [0.72,3.78,4.47]:
				wheel.hoop(X*0.63*f,Y*r,Z*r,0.112,Stitch.BRONZE,0.0,64)
				wheel.hoop(X*0.71*f,Y*r,Z*r,0.031,Stitch.GOLD,0.17,64)
		for i in 18:
			var ray := Y.rotated(X,TAU*i/18)
			var tangent := ray.cross(X)
			var inner := ray*3.82
			var outer := ray*4.59+tangent*0.29
			wheel.panel(inner-X*0.7,inner+X*0.7,outer+X*0.7,outer-X*0.7,Color("664453"))
			wheel.wire([outer-X*0.74,outer+X*0.74],0.074,Stitch.GOLD)
			if i%2==0:
				wheel.tube([Vector3.ZERO,ray*1.8,inner],[0.295,0.099,0.15],Stitch.LACQUER,9)
			wheel.bead(inner-X*side*0.72,0.092,0.095,hue,0.62)
		wheels.append(wheel.hang(self,"Sluice",p))
		trim.tube([p-X*side,p+X*side*1.33,p+X*side*4],[0.28,0.375,0.22],Stitch.GOLD,12)
		post(p+X*side*2-Y*5,5.95)
		var lip := p+Y*7.85+Z*1.4
		trim.tube([lip+X*side*18+Y*0.88,lip+X*side*0.64+Y*0.68,lip+Y*0.46,lip],
				[0.41,0.31,0.29,0.35],Stitch.BRONZE,16)
		trim.hoop(lip,X*0.324,Z*0.324,0.042,Stitch.GOLD)
		for i in 4:
			var flow := Liquid.new()
			add_child(flow)
			flow.prepare(Liquid.RAIN if tide else Liquid.SAP)
			var off := X*(i-1.5)*0.113
			runnels.append({"effect":flow,"mouth":lip+off,"paddle":p+Z*1.42+Y*4.2+off,
					"phase":fposmod(i*0.24+side*0.12,1.0)})
	reach = 8.3 if tide else 2.15
	if tide:
		_breaker()
	else:
		_rake()
	comb.hide()

func _breaker() -> void:
	# One continuous breaking wave, transported by the same curve that
	# determines crest contact on the ferry. The foam curls toward the bank.
	var wave := Stitch.new()
	var shape := [Vector2(-1.5,-0.46),Vector2(-0.85,-0.27),Vector2(-0.41,-0.05),
		Vector2(-0.22,0.29),Vector2(-0.04,0.48),Vector2(0.18,0.51),
		Vector2(0.28,0.36),Vector2(0.17,0.31),Vector2(0.04,-0.01),Vector2(0.39,-0.22)]
	var last := PackedVector3Array()
	var cap := PackedVector3Array()
	for i in 153:
		var x := reach*(i/76.0-1.0)
		var edge := 0.43+0.57*smoothstep(0,2.8,reach-absf(x))
		var section := PackedVector3Array()
		for j in shape.size():
			var q: Vector2 = shape[j]
			var p := Vector3(x,q.y*edge,q.x)
			section.append(p)
			if i>0 and j>0:
				wave.panel(last[j-1],last[j],p,section[j-1],Color.WHITE)
		last = section
		cap.append(section[5])
		if i%2==1:
			var r := 0.012+0.022*fposmod(i*0.345,1)
			wave.bead(section[5]+Y*(0.06+0.135*sin(i*4.6))+Z*0.16*cos(i*2.4),r,r*1.47,
					Color.WHITE,1.5,false,6)
	wave.wire(cap,0.014,Color.WHITE,1.0,5)
	comb = wave.hang(self,"Breakwater")
	comb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://ways/whitecap.gdshader")
	foam.set_shader_parameter("current",preload("res://scenery/relief.png"))
	comb.material_override = foam
	comb.extra_cull_margin = 0.38

func _rake() -> void:
	var rake := Stitch.new()
	rake.tube([-X*reach,-X*1.94,X*1.94,X*reach],[0.16,0.109,0.109,0.16],Stitch.LACQUER,16)
	for i in 21:
		var root := X*((i-10)*0.204)
		var height := 0.39+0.081*cos(i*2.27)
		rake.tube([root-Y*0.12,root+Y*0.127,root+Y*height,root+Y*height+Z*0.144],
				[0.04,0.079,0.043,0.003],Stitch.GOLD,9,0.16)
		rake.bead(root+Z*0.121,0.045,0.07,ROSE,0.79,true)
	for side: float in [-1,1]:
		var pin := X*side*reach
		rake.hoop(pin,Y*0.186,Z*0.186,0.055,Stitch.BRONZE,0.19)
		rake.hoop(pin-X*side*0.093,Y*0.142,Z*0.142,0.031,Stitch.GOLD)
		trim.wire([at(pin.x,30.7,0.49),at(pin.x,42.5,0.49)],0.046,Stitch.BRONZE)
	comb = rake.hang(self,"Rake")

func retry() -> void:
	super.retry()
	clock = 0
	warning = false
	if not tide:
		charge = 1.0 if w.f.get("sap_sluice",false) else 0.0
		_lift()

func _lift() -> void:
	var u := smoothstep(0,1,charge)
	span.position.y = origin.y+0.55-(1.0-u)*5.7
	w.art.charge(seed_lamp,u)
	w.art.remember(span,1.0 if u>=0.998 else u*0.55)

func step(dt: float) -> void:
	var d := distance()
	if d < -24:
		return
	if d > -5 and not w.g.profile.backward:
		intro("Stand in the cradle. Raise the cloak as the tide passes." if tide else
			"Step high past the sleeping beetles, or go low through their nests.")
	if tide:
		shuttle(stations[0],at(6,23.6,1.7),5.3,Y*1.9,dt)
		var phase: float = w.time*1.32
		carry(stations[1],at(2.6+1.45*sin(phase),36,2.25+0.26*cos(phase)))
		if aboard(stations[0]):
			w.hint("Hold the cloak as the wave crosses. Step off when the cradle stops.")
	elif not w.f.get("sap_sluice",false):
		return
	elif charge < 1.0:
		charge = minf(1.0,charge+dt*0.73)
		_lift()
		if charge==1.0:
			w.sound("clang",span.position)
	clock += dt*charge if not tide else dt
	for i in wheels.size():
		wheels[i].rotation.x = clock*(0.46 if i==0 else -0.36)
	for r in runnels:
		var u := fposmod(clock*(0.48 if tide else 0.37)+r.phase,1)
		r.effect.sample(r.mouth,r.paddle,u,0.157,0.89)
	_wave(d)

func _wave(d: float) -> void:
	var pulse := fposmod(clock,3.85)
	var u := clampf((pulse-0.8)/2.6,0,1)
	var front := lerpf(23.2,10.0,u) if tide else lerpf(42.5,30.7,u)
	# Follow the crest of the ferry cable, not the player's jump.
	var relative := clampf((front-9.6)/14.0,0,1)
	level = relative*1.7+1.9*sin(relative*PI) if tide else 0.55
	comb.position = at(0,front,level+0.19)
	comb.scale.y = 0.1+smoothstep(0,0.8,pulse)*(1.0-smoothstep(3.25,3.55,pulse))
	comb.visible = pulse<3.55
	if tide:
		comb.set_instance_shader_parameter("flow_time",clock)
	if pulse<0.8 and not warning and w.near(comb.position,17):
		w.sound("splash" if tide else "bell_ring",comb.position)
		warning = true
	if pulse>0.8:
		warning = false
	if pulse<=0.8 or pulse>=3.4 or absf(front-d)>=0.45:
		return
	var x: float = w.p.position.x-comb.position.x
	if absf(x)<=reach+0.18 and absf(w.p.position.y-origin.y-level)<0.76:
		w.hurt(comb.position+X*x-Z*0.53)
