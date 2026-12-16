extends Node
## No health bar for the Sleeper. The three things the keeper can undo
## are the fastenings, the returning glass and the tension in the light.
const Rig = preload("res://chapters/breath_rig.gd")
const TITLES := ["I   ·   The fastenings","II   ·   The answering glass","III   ·   Let go"]
var w
var eye:Vector3
var rig := Rig.new()
var points := []
var active := false
var phase := 0
var hp := [8,8]
var exposed := 0
var returns := 0
var focus := 0
var light := 0.0
var transition := 0.0
var clock := 0.0
var next := 0.0
var volley := 0
var ring := -1.0
var crossed := false
var rain := -1.0
var last_hp := 4
var shot_pending := false
var anchor := -1
var node:Node3D
var victory:Callable

func place(stage, at:Vector3, target:Node3D, ending:Callable) -> void:
	w = stage
	eye = at
	node = target
	victory = ending
	points = [eye+Vector3(-4.5,0,2.5),eye+Vector3(4.5,0,2.5),eye+Vector3.BACK*0.82]
	add_child(rig)
	rig.build(w,eye,points)
	w.foes.returned_glass.connect(_reflected)
	if w.f.has("breath_phase"):
		_make_anchor()

func _make_anchor() -> void:
	if anchor<0:
		anchor = w.fruit.size()
		w.checkpoint(eye+Vector3.BACK*5.22)

func begin() -> void:
	if active or w.busy():
		return
	phase = clampi(int(w.f.get("breath_phase",0)),0,3)
	if phase==3:
		victory.call()
		return
	_make_anchor()
	w.g.profile.anchor = anchor
	w.g.profile.backward = false
	w.forget(node)
	w.fruit[anchor].hide()
	w.expiry = 0
	active = true
	_enter(phase)

func _enter(index:int) -> void:
	phase = index
	rig.pulse.hide()
	rig.fall.hide()
	for pin in rig.clasps:
		w.forget(pin)
	w.foes.quiet_all()
	shot_pending = false
	transition = 1.85
	ring = -1
	rain = -1
	volley = 0
	clock = 0
	next = 1.55
	focus = 0
	returns = 0
	hp = [8,8]
	exposed = 0
	light = 0
	w.p.soot = 1.0
	w.g.hp = 4 if index==0 else mini(4,w.g.hp+1)
	last_hp = w.g.hp
	w.set_flag("breath_phase",index)
	w.sound(["bell_ring","glass_fall","chor_song","calm"][index],eye)
	if index==3:
		w.g.audio.hush(3.7)
	else:
		w.g.audio.region(["breath","counterglass","canopy"][index],w.f)
	w.g.book.chapter("The Held Breath   ·   "+TITLES[index] if index<3 else "The air moves.")
	rig.light.light_color = Color(["ff8564","8fcce8","ebbd75","fff5c6"][index])
	rig.pose(0,phase,hp,focus,0,w.g.book.options.reduced_motion)

func stop() -> void:
	if not active:
		return
	active = false
	for pin in rig.clasps:
		w.forget(pin)
	w.foes.quiet_all()
	rig.rest()
	w.fruit[anchor].show()
	w.g.audio.region("canopy",w.f)
	w.g.book.chapter("")
	w.chapter.offer_eye()

func _strike(kind:String,i:int) -> void:
	if not active or phase!=0 or transition>0 or hp[i]<=0:
		return
	if i!=exposed:
		w.sound("clang",points[i])
		w.note("Follow the warm cord to the other binding.",1.35)
		return
	var power := 2 if kind=="strike" and w.foes._combo==2 else 1
	var seam := 4 if hp[i]>4 else 0
	hp[i] = maxi(seam,hp[i]-power)
	_impact(points[i]+Vector3.UP,hp[i]==0)
	if hp[i]==seam:
		exposed = 1-i
		w.sound("ring_let",points[i])
	if hp[i]==0:
		w.forget(rig.clasps[i])

func _impact(at:Vector3,broken:bool) -> void:
	rig.recoil = 1
	w.sound("shatter" if broken else "pear_hit",at)
	w.foes.fx.burst(at,Rig.FOAM if broken else Rig.HONEY,1.5 if broken else 0.73)

func _reflected() -> void:
	# Called inside the projectile loop. Only mark the return; never clear
	# the shot array or advance the phase in this callback.
	if active and phase==1 and shot_pending:
		shot_pending = false
		returns += 1
		_impact(rig.core.global_position,true)

func _wave(dt:float) -> void:
	if ring<0:
		return
	ring += dt
	var radius := maxf(0.62,(ring-0.84)*6.4)
	rig.pulse.visible = true
	rig.pulse.scale = Vector3(radius,1,radius)
	var feet:Vector3 = w.p.position-eye
	if ring<0.94:
		w.hint("The ring gathers   ·   Leap or raise the cloak",ring/0.94)
	elif not crossed and Vector2(feet.x,feet.z).length()<=radius+0.44:
		crossed = true
		if feet.y<0.52:
			w.hurt(eye)
	if radius>12:
		rig.pulse.hide()
		ring = -1

func _rain(dt:float) -> void:
	if rain<0:
		return
	rain += dt
	rig.fall.visible = true
	rig.fall.rotation.y = 0.0 if w.g.book.options.reduced_motion else rain*2.3
	if rain<1.22:
		w.hint("The floor reddens   ·   Step out or shield the light",rain/1.22)
		return
	var at:Vector3 = rig.fall.global_position
	rig.fall.hide()
	rain = -1
	w.sound("glass_fall",at)
	w.foes.fx.burst(at+Vector3.UP*0.4,Rig.LIP,1.56)
	if w.near(at,1.55):
		w.hurt(at)

func _glass() -> void:
	w.hint("Face the knot   ·   Lantern + cloak to return glass   %d / 3"%returns)
	var source := rig.core.global_position
	if next-clock<0.91:
		rig.light.light_energy += 3.6
		w.hint("Glass   ·   Face the flower and hold both triggers" if w.g.pad else "Glass   ·   Face the flower and hold X + Q",1.0-(next-clock)/0.91)
	if clock<next:
		return
	var aim:Vector3 = w.foes.chest()-source
	w.foes.fire(source,aim,false)
	if returns>0:
		for side:float in [-1,1]:
			w.foes.fire(source,aim.rotated(Vector3.UP,side*0.53),false)
	w.sound("throw",source)
	shot_pending = true
	next = clock+2.86-0.21*returns

func _release(dt:float) -> void:
	var pin:Node3D = rig.clasps[focus]
	if w.g.hp<last_hp:
		light = 0
	last_hp = w.g.hp
	var lit:bool = w.lit(pin,2.85) and w.p.is_on_floor()
	light = move_toward(light,1 if lit else 0,dt*(0.63 if lit else 0.31))
	var side:String = ["west","east","middle"][focus]
	w.hint("Hold the lantern at the %s knot   ·   %d / 3"%[side,focus],light)
	if light>=1:
		_impact(points[focus]+Vector3.UP,true)
		focus += 1
		light = 0
		w.p.soot = 1.0
		if focus==3:
			_enter(3)

func tick(dt:float) -> void:
	if not active or w.busy():
		return
	if w.p.position.z>eye.z+8.5 or w.p.position.y<eye.y-1.15:
		stop()
		return
	var still:bool = w.g.book.options.reduced_motion
	if transition>0:
		var before := transition
		transition = maxf(0,transition-dt)
		if not still:
			w.p.focus(rig.core.global_position,0.68*sin(PI*transition/1.85))
		if phase==3:
			var scale_out := smoothstep(0.0,1.85,transition)
			rig.scale = Vector3.ONE*maxf(0.01,scale_out)
		elif phase==0 and transition==0:
			for i in 2:
				w.hit(rig.clasps[i],_strike.bind(i),2.47)
		if before>0.9 and transition<=0.9:
			w.sound("wing",eye)
			w.foes.fx.burst(rig.core.global_position,Rig.FOAM,1.92)
		rig.pose(dt,phase,hp,focus,light,still)
		return
	if phase==3:
		if w.p.is_on_floor():
			active = false
			rig.rest()
			victory.call()
		return
	clock += dt
	rig.pose(dt,phase,hp,exposed if phase==0 else focus,light,still)
	if phase==1:
		if returns==3:
			_enter(2)
			return
		if clock-dt<next-0.91 and clock>=next-0.91:
			w.sound("pane_listen",eye)
		_glass()
		return
	if phase==0:
		if hp==[0,0]:
			_enter(1)
			return
		w.hint("Strike the gold binding   ·   %s   ·   %d / 16"%["West" if exposed==0 else "East",16-hp[0]-hp[1]])
	else:
		_release(dt)
		if phase==3:
			return
	if clock>=next:
		if phase==2 and volley%2==0:
			rain = 0
			rig.fall.global_position = Vector3(w.p.position.x,eye.y,w.p.position.z)
			w.sound("pear_root",rig.fall.global_position)
		else:
			ring = 0
			crossed = false
			w.sound("bell",eye)
		volley += 1
		next = clock+(3.36 if phase==0 else 2.32)
	_wave(dt)
	if not w.busy():
		_rain(dt)
	if phase==2 and not w.busy() and focus>0:
		# A lateral exhale bends travel between the last two lights. The
		# cloak has the same wind resistance as on the roots below.
		var gust := maxf(0,sin(clock*2.0))
		var side := 1 if focus==1 else -1
		if absf(w.p.position.x)<6.6:
			w.p.push += Vector3.RIGHT*side*gust*2.55
		rig.weather(side,clock,gust,still)
