extends "res://finds/margin.gd"
## Two silent walks with a breath between. A new fruit must not be inserted
## into the old list; even a failed crossing can be retried here.
const START := Vector3(-6,0,-34)
const BAY := Vector3(-6.4,0,-49.5)
var leg := 0
var pacing := false
var doors := []
var glows := []
var opened := 0.0
var threshold := StaticBody3D.new()

func build() -> void:
	leave("docket",Vector3(6.1,0,-12.8))
	var rail := Stitch.new()
	for i in 3:
		var at := START+Vector3.FORWARD*i*4.0
		rail.rosette(at+Vector3.UP*0.04,0.96)
		glows.append(w.light(at+Vector3.UP*0.38,"e9be75",0.56,2.9))
		if i<2:
			for side:float in [-0.65,0.65]:
				var a := at+Vector3(side,0.05,-0.75)
				rail.wire([a,a+Vector3.FORWARD*2.5],0.034,Stitch.GOLD,0.7)
	rail.hang(self,"QuietRunner")
	w.bank(BAY,Vector2(6.1,7))
	w.prop("arch",BAY+Vector3.BACK*3.25,4.95)
	var panel := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6,4,0.38)
	panel.shape = shape
	threshold.position = BAY+Vector3(0,2,3)
	threshold.add_child(panel)
	add_child(threshold)
	for side:float in [-1.0,1.0]:
		var door = w.prop("ribs_cabinet",BAY+Vector3(side*0.85,0,3),3.3)
		doors.append(door)
		for z in [-2,0,2]:
			var wall = w.prop("book_stack",BAY+Vector3(side*2.67,0,z),3.2)
			wall.rotation.y = -side*PI/2
	w.prop("ribs_cabinet",BAY+Vector3.FORWARD*2.93,3.95)
	if w.f.get("drawer_open",false):
		leg = 2
		opened = 1.0
	leave("seal",BAY,leg==2)
	var lining = w.prop("coat",BAY+Vector3(-1.4,0,-1.9),2.1)
	w.ask(lining,"Try the spare clasp",func():
		if not owns("clasp"):
			w.note("One button missing. Listen for the rain bells in the Descent.")
			return
		w.set_flag("coat_echo")
		w.sound("coat",lining.position)
		w.say(["It fits. The other side of the buttonhole is stitched up.",
			"For an instant the coat stoops, as if offering an arm to someone very small."],lining.position+Vector3.UP)
	,1.65)

func retry() -> void:
	pacing = false

func tick(dt:float) -> void:
	for i in glows.size():
		glows[i].light_energy = 1.84 if i<=leg else 0.22
	if leg==2:
		opened = minf(1,opened+dt*0.83)
		threshold.collision_layer = 0 if opened>=0.65 else 1
		for i in 2:
			doors[i].position.x = BAY.x+(2*i-1)*(0.85+1.23*smoothstep(0,1,opened))
		return
	var delta:Vector3 = w.p.position-START
	var run := -delta.z-leg*4.0
	if absf(delta.x)>0.95 or absf(delta.y)>0.12 or not w.p.is_on_floor():
		pacing = false
		return
	if not owns("docket") or not w.f.get("quiet",false):
		if absf(run)<2:
			w.hint("A quiet docket lies east of the chapel. Learn the step there.")
		return
	if absf(run)<=0.9:
		pacing = true
		w.hint("Rest the cloak on the flower. Hold it from brass to brass.")
	elif pacing and run>0.9:
		if not w.p.guarding or w.p.velocity.length()>1.62:
			pacing = false
			w.sound("clang",w.p.position)
		elif run>=3.1:
			leg += 1
			pacing = false
			w.sound("page",w.p.position)
			if leg==2:
				w.set_flag("drawer_open")
				reveal("seal")
		else:
			w.hint("Quiet Step",run/3.1)
	elif run>0.9 and run<10:
		w.hint("The drawer heard you. Start again at the last bright flower.")
