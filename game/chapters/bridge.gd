extends Node

const Flight := preload("res://combat/flight.gd")
const Liquid := preload("res://atelier/liquid.gd")
const Stitch := preload("res://chapters/home_stitch.gd")
const SEED_Z := [-6.5,-22.5,-38.5]
const PEAR := Vector3(0,0,-24)
const HEART := Vector3(0,0,-20.9)
const GLASS := [Vector3(-6,0,-14),Vector3(5.8,2.5,-23),Vector3(-4.6,0,-31)]
var w
var spans := []
var mirrors := []
var shell:Node3D
var pulse:OmniLight3D
var core:Node3D
var wave:Flight
var count := 0
var cycle := 2.5
var danger := 0.0
var heading := Vector3.ZERO
var splinter:Flight
var shadow:OmniLight3D
var fall := 0.0
var brood := false
var sap: Liquid
var petals: Array[Node3D] = []
var ripeness := 0.0

func build(s) -> void:
	w = s
	if s.room == "bridge":
		_crossing()
	else:
		_chapel()

func _crossing() -> void:
	w.open(56,18)
	w.bank(Vector3(0,0,-2),Vector2(14,12))
	w.bank(Vector3(0,0,-55),Vector2(14,10))
	w.door(Vector3(0,0,2),"tombs","Tomb Row",true)
	w.door(Vector3(0,0,-58),"pear","The Mourning Pear")
	w.checkpoint(Vector3(-1,0,-2))
	w.foe("snuff_beetle",Vector3(4,0,-4))
	w.foe("husk_moth",Vector3(-4,2,-5))
	w.foe("wickling",Vector3(3,0,-54))
	for i in 3:
		var x := -1.15 if i != 1 else 1.15
		var z:float = SEED_Z[i]
		if i < 2:
			w.bank(Vector3(0,0,z-14.5),Vector2(8,6))
			w.checkpoint(Vector3(x*1.6,0,z-13.8))
		var at := Vector3(x,0,z)
		var seed = w.prop("seed",at,1.22)
		var span = w.bank(Vector3(x,0,z-6.5),Vector2(4.15,10.02),true)
		var flame = w.light(at+Vector3.UP,"ffbf75",0.12,4.2)
		var state := {"seed":seed,"body":span,"light":flame,"life":0.0,"solid":false}
		spans.append(state)
		if not w.f.get("cinder_following",false):
			w.beam(seed,"Leave the light burning",1.38,_kindle.bind(state))
		else:
			_kindle(state,false)
		w.glint(at+Vector3(0,0.85,-4.2))
		w.glint(at+Vector3(0,0.85,-8.2))
		if i != 1:
			var chime = w.prop("chime",at+Vector3(1.3,1.1,-6.2),1.05)
			w.hit(chime,_ring.bind(chime))
	if w.f.get("cinder_following",false) and not w.f.get("cinder_bridge",false):
		var mote = w.prop("flower",Vector3(-1,0,-53),0.7)
		w.ask(mote,"Cinder",func():
			w.say([["Cinder","The light you left is walking."]],w.cinder.position+Vector3.UP)
			w.set_flag("cinder_bridge")
			w.forget(mote))

func _ring(kind:String, node) -> void:
	w.p.soot = 1.0
	w.sound("bell_ring",node.position)
	if kind == "strike" and not w.p.is_on_floor():
		w.p.bounce()

func _kindle(state:Dictionary, announce:=true) -> void:
	if announce:
		w.sound("seed",state.seed.position)
		w.sound("span",state.body.position)
	state.life = 7.0
	state.solid = true
	w.art.remember(state.body,1.0)
	w.art.charge(state.seed,1.0)
	w.forget(state.seed)

func _spans(dt:float) -> void:
	var home:bool = w.f.get("cinder_following",false)
	for state in spans:
		if not home:
			state.life = maxf(0,state.life-dt)
		var breath := 0.75+0.25*pow(maxf(0,sin(w.time*4.4)),3)
		var level:float = breath if home else minf(1,state.life/2.0)
		state.light.light_energy = 0.2+level*2
		w.art.charge(state.seed,level)
		if state.solid and state.life <= 0.42:
			state.solid = false
			w.art.remember(state.body,0)
			w.beam(state.seed,"Leave the light burning",1.38,_kindle.bind(state))
		if not home and state.solid and state.life < 2.0 and w.near(state.body.position,5.3):
			w.hint("The light is going out.")
		if not home and not state.solid and w.near(state.seed.position,7.5):
			w.hint("Hold the lantern on a seed, then leave it burning behind you.")

func _chapel() -> void:
	w.open(36,24)
	w.bank(Vector3(0,0,-18),Vector2(22,44))
	w.door(Vector3(0,0,2),"bridge","The Bridge That Forgets",true,
		"cinder_following","The bridge has forgotten the way back. The fruit still hears you.")
	w.checkpoint(Vector3(0,0,-5))
	shell = w.prop("pear",PEAR,8.7)
	pulse = w.light(PEAR+Vector3(0,3.3,2.5),"ff9855",2.3,9)
	_kernel()
	for i in 2:
		w.bank(Vector3(5.8,1.25*(i+1),-17.5-5.5*i),Vector2(4.9,5.0))
		w.glint(Vector3(5.8,2.15+i*1.25,-16-i*5))
	for i in 3:
		var glass = w.prop("mirror",GLASS[i],2.55)
		glass.rotation.y = -signf(GLASS[i].x)*0.52
		mirrors.append(glass)
		if w.f.get("glass_%d"%i,false) or w.f.get("cinder_following",false):
			_reflect(i,false)
		else:
			w.beam(glass,"Hold the lantern on the glass",1.58,_reflect.bind(i),3.05)
	wave = Flight.new(Flight.BRIAR)
	w.add_child(wave)
	wave.hide()
	splinter = Flight.new(Flight.THORN,1.42)
	w.add_child(splinter)
	splinter.hide()
	shadow = w.light(PEAR,"ff6956",0,2.5)
	if count == 3:
		ripeness = 1.0
		_open()

func _kernel() -> void:
	sap = Liquid.new()
	w.add_child(sap)
	sap.prepare(Liquid.SAP)
	for i in 8:
		var plate := Stitch.new()
		var line := PackedVector3Array()
		var prev := PackedVector3Array()
		var length := 2.41+0.23*cos(i*2.6)
		for j in 25:
			var t := j/24.0
			var width := 0.045*(1-t)+0.57*pow(maxf(0,sin(PI*t)),0.72)
			var spine := Vector3(0,length*t,-0.233*sin(t*PI))
			line.append(spine-Vector3.BACK*0.009)
			var row := PackedVector3Array()
			for k in 9:
				var x := (k-4)*0.25
				row.append(spine+Vector3(x*width,0,0.24*width*absf(x)))
				if j and k:
					var dye := Color("663347").lerp(Color("d58d4e"),0.16+0.32*t+absf(x)*0.33)
					plate.panel(prev[k-1],prev[k],row[k],row[k-1],dye,0.14)
			if j and j%4==0:
				for k in [0,8]:
					plate.wire([line[j-3],row[k]],0.009,Stitch.GOLD,0.22)
			prev = row
		plate.wire(line,0.026,Stitch.GOLD,0.48)
		for j in 5:
			var u := j*4+3
			plate.bead(line[u],0.048,0.082,Stitch.WICK,0.53,true)
		petals.append(plate.hang(w,"Sepal",HEART+Vector3.BACK.rotated(Vector3.UP,i*TAU/8)*0.37))
	_bloom(0)

func _bloom(dt: float) -> void:
	ripeness = move_toward(ripeness,count/3.0,dt*0.34)
	var opened := smoothstep(0.65,1.0,ripeness)
	shell.get_node("carving").set_instance_shader_parameter("unfurl",opened)
	for i in petals.size():
		var angle := i*TAU/8
		var spread := 0.1+0.14*ripeness+opened*(1.12+0.13*sin(i*2.4))
		petals[i].basis = Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,spread)
	var source := PEAR+Vector3(0,3.73,2.44)
	var landing := HEART+Vector3(0.19,1.05,0.1)
	sap.visible = count>0 and not w.cinder
	if sap.visible:
		sap.sample(source,landing,fposmod(w.time*0.47,1),0.118,0.58)

func _reflect(i:int, announce:=true) -> void:
	count += 1
	var glass = mirrors[i]
	w.forget(glass)
	w.art.charge(glass,1.0)
	w.light(GLASS[i]+Vector3(0,1.5,0.6),"81efe4",2.2,5)
	if announce:
		w.sound("mirror",GLASS[i])
		w.sound("pear_hit",PEAR)
		w.set_flag("glass_%d"%i)
		if count == 3:
			_open()

func _open() -> void:
	w.foes.quiet_all()
	wave.hide()
	splinter.hide()
	shadow.light_energy = 0
	w.art.charge(shell,1.0)
	if not w.f.get("cinder_following",false):
		core = w.prop("seed",HEART,1.1)
		w.art.charge(core,1)
		w.light(HEART+Vector3.UP,"ffbf75",1.8,5)
		w.ask(core,"Ask the seed",_ask)
		w.note("The seed is listening.")

func _ask() -> void:
	w.g.audio.hush(5.2)
	w.sound("seed",HEART)
	w.say(["A child's pulse, unfinished."],HEART+Vector3.UP,_emerge)

func _emerge() -> void:
	w.forget(core)
	core.hide()
	w.born(HEART)
	w.say(["Something small stands up inside the light.",["Cinder","You opened me once already."],
		["Cinder","You smell like the story."]],HEART+Vector3.UP,_home)

func _home() -> void:
	w.note("Take Cinder home across the bridge.",5)

func _roots(dt:float) -> void:
	cycle -= dt
	if cycle <= 0:
		cycle = 5.6 - count*0.52
		danger = 1.95
		heading = w.p.position - PEAR
		heading.y = 0
		heading = heading.normalized()
		wave.launch(PEAR,heading)
		wave.show()
		w.sound("pear_groan",PEAR)
	if danger > 0:
		var old := danger
		danger -= dt
		var sweep := clampf(1.0-danger,0,1)
		var front := PEAR + heading*(2.3+sweep*10)
		front.y = 0.04+sin(sweep*PI)*0.24
		wave.advance(front,heading,dt)
		wave.scale.x = 2.28+0.12*sin(danger*16.0)
		if old > 1 and danger <= 1:
			w.sound("pear_root",PEAR)
		if danger > 1:
			w.hint("The root draws back. Leap.")
		elif w.near(wave.position,2.4) and w.p.position.y < 0.65:
			w.hurt(PEAR)
		if danger <= 0:
			wave.hide()
	if count >= 1 and cycle < 1.6 and cycle+dt >= 1.6:
		fall = 1.25
		shadow.position = w.p.position + Vector3.UP*0.65
		splinter.launch(shadow.position + Vector3.UP*6.0, Vector3.DOWN)
		splinter.show()
		w.sound("glass_fall",shadow.position)
	if fall > 0:
		fall -= dt
		splinter.advance(shadow.position + Vector3.UP*clampf(fall*15,0.0,6.0), Vector3.DOWN,dt)
		shadow.light_energy = 3.0+sin(fall*15)
		if fall <= 0:
			shadow.light_energy = 0
			splinter.hide()
			w.foes.fx.burst(shadow.position-Vector3.UP*0.54,w.foes.fx.ROSE,1.12)
			if w.near(shadow.position,1.35):
				w.hurt(shadow.position)
	if count == 2 and not brood:
		brood = true
		w.foe("wickling",PEAR+Vector3(-3,0,0),"pear_brood")

func tick(dt:float) -> void:
	if w.room == "bridge":
		_spans(dt)
		return
	_bloom(dt)
	var beat := sin(w.time*(1.3 if count==3 else 2.2+count*1.3))
	shell.scale = Vector3(1+beat*0.016,1-beat*0.012,1+beat*0.016)
	pulse.light_energy = 2.0+beat*0.55+0.18*count
	if count < 3:
		if w.p.position.z > -12:
			w.hint("She is not a foe. Hold the lantern on each mirror.")
		else:
			_roots(dt)
	elif w.cinder and w.p.position.z > -10 and not w.f.get("cinder_pear",false):
		w.set_flag("cinder_pear")
		w.note("Cinder    ·    Don’t close me.")
