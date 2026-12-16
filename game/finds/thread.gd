extends "res://finds/margin.gd"
## The bobbin makes an east limb off the eighth root, opposite the page.
const HUB := Vector3(2.7,9.6,-49)
const TIP := Vector3(9.75,9.6,-49)
var drum:Node3D
var vanes := []
var rungs := []
var locks := 0
var swing_light:OmniLight3D
var handle:Node3D
var heard := false
var complete := false

func build() -> void:
	leave("bobbin",Vector3(7.6,0,-0.45))
	w.bank(HUB,Vector2(3.2,3.3))
	w.bank(TIP,Vector2(3.5,4))
	drum = w.prop("ring_gold",HUB+Vector3.UP*0.45,0.97)
	w.ask(drum,"Fit the bobbin",wind,2.15)
	var thread := Stitch.new()
	for i in 3:
		var at := Vector3(4.92+1.23*i,9.6,-49)
		var plank = w.bank(at,Vector2(1.23,2.52),true)
		rungs.append(plank)
		var vane = w.prop("chime",at+Vector3(0,0.4,-1.23),0.96)
		vanes.append(vane)
		thread.wire([at+Vector3(0,1.3,-1.23),at+Vector3(0,9,-1.23)],0.017,Stitch.GOLD)
	thread.hang(self,"LiftLines")
	if w.f.get("swing_wound",false):
		locks = 3
		w.forget(drum)
	leave("loop",TIP,locks==3)
	handle = w.prop("ring_gold",Vector3(4.96,0.65,-3.71),0.62)
	handle.hide()
	w.ask(handle,"Thread the empty swing",memory,1.8)
	swing_light = w.light(w.chapter.SWING+Vector3.UP*1.35,"ffd076",0,4.8)
	heard = w.f.get("double_swing",false)
	complete = Pockets.links(w.f).size()==7
	for i in 3:
		w.art.remember(rungs[i],1 if i<locks else 0.14)

func take(id:String) -> void:
	super.take(id)
	complete = Pockets.links(w.f).size()==7

func wind() -> void:
	if not owns("bobbin"):
		w.note("A bobbin lies below, this side of the swing.")
		return
	if vanes[locks].position.y>10.35:
		w.note("Wait until the next chime touches the wood.",1.4)
		return
	w.sound("bell_ring",vanes[locks].position)
	w.art.remember(rungs[locks],1.0)
	locks += 1
	if locks==3:
		w.forget(drum)
		w.set_flag("swing_wound")
		reveal("loop")
	else:
		w.forget(drum)
		w.ask(drum,"Wind when the next chime is low   ·   %d / 3"%locks,wind,2.15)

func memory() -> void:
	if heard or not complete:
		return
	heard = true
	w.set_flag("double_swing")
	w.sound("flutter",w.chapter.SWING)
	swing_light.light_energy = 2.65
	w.say(["The lead pear on one end. The bobbin on the other.",
		"The seat tips. A hand has held it steady here so often that the rope remembers how.",
		["Cinder","Again."],"For once, the swing comes back before it is called."],
		w.chapter.SWING+Vector3.UP)

func tick(_dt:float) -> void:
	for i in 3:
		var fixed := i<locks
		var drop := 0.5+0.5*sin(w.time*2.34-i*2.19)
		if w.g.book.options.reduced_motion:
			drop = 0
		vanes[i].position.y = 9.6 if fixed else 9.64+1.8*drop
		if i==locks and w.near(HUB,2.7) and owns("bobbin"):
			drum.rotation.z = drop*PI
			if vanes[i].position.y<=10.35:
				w.art.charge(drum,1.0)
			else:
				w.art.charge(drum,0.1)
	handle.visible = not heard and complete
	if heard:
		swing_light.light_energy = 1.8+0.7*sin(w.time*1.36)
