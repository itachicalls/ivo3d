extends Node3D
## Distances in a crossing run away from the old lip (+d = world -Z).
## Never insert fruit into the old chapter's list, or change a return spawn.
const Stitch = preload("res://chapters/home_stitch.gd")
const START := {
	"descent": Vector3(0,-1.6,-90), "loft": Vector3(0,0,-59),
	"ink": Vector3(0,0,-70), "ribs": Vector3(0,0,-86),
	"salt": Vector3(0,0,-65), "nursery": Vector3(0,0,-65),
	"canopy": Vector3(0,21.6,-116.3)
}
const TITLES := {
	"descent":"The Sapworks", "loft":"The Tidemill", "ink":"The Counterprint",
	"ribs":"The Listening Stacks", "salt":"The Last Footlight",
	"nursery":"The Night Mobile", "canopy":"The High Exhale"
}
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BLUE := Color("76dace")
const ROSE := Color("ed765a")
const HONEY := Color("edb972")
var w
var origin: Vector3
var trim := Stitch.new()
var hue: Color
var entered := false
var stations: Array[Dictionary] = []

func distance() -> float:
	return origin.z-w.p.position.z

func at(x: float, d: float, h := 0.0) -> Vector3:
	return origin+Vector3(x,h,-d)

func prepare(stage) -> void:
	w = stage
	origin = START[w.room]
	hue = BLUE if w.room in ["loft","ink","canopy"] else HONEY
	if w.room!="canopy":
		# Keep the original door action, story requirements and reverse link.
		for arch in w.arches:
			if arch.position.z < -45:
				arch.position = at(0,56)
		deck(0,55,0,13,10)
		w.checkpoint(at(0,-2.15))
	else:
		# Preserve number 5 for a v1 summit retry, even on a first visit.
		w.chapter.breath._make_anchor()
		if not w.f.has("breath_phase"):
			w.fruit[w.chapter.breath.anchor].hide()
		w.checkpoint(at(3.5,-2.15))
	trim.rosette(at(0,-1.32,0.035),0.85)

func finish() -> void:
	var gate := at(0,56)
	for sign_x: float in [-1,1]:
		var foot := gate+Vector3(sign_x*5.75,0,0.8)
		post(foot,6.8+sign_x*0.63)
		if w.room!="canopy":
			w.prop("lantern",foot+Y*2.25,1.35)
	w.light(gate+Y*3.1,hue.to_html(false),2.0,6.8)
	trim.hang(self,"Watermarks")

func post(foot: Vector3, h: float) -> void:
	var cap := foot+Y*h
	trim.tube([foot-Y*1.75,foot,foot+Y*0.5,cap-Y*0.76,cap-Y*0.35,cap],
			[0.08,0.31,0.24,0.14,0.29,0.075],Stitch.LACQUER,12)
	for p: Vector3 in [foot+Y*0.55,cap-Y*0.33]:
		trim.hoop(p,X*0.265,Z*0.265,0.033,Stitch.GOLD,0.13,24)
	trim.bead(cap,0.13,0.29,hue,0.56,true,12)
	for i in 5:
		var axis := X.rotated(Y,i*TAU/5)
		trim.blade(cap-Y*0.37,axis*0.24+Y*0.54,axis.cross(Y)*0.083,Stitch.GOLD,0.12,0)

func deck(x: float, d: float, h: float, width: float, depth: float) -> StaticBody3D:
	var p := at(x,d,h)
	var base: StaticBody3D = w.bank(p,Vector2(width,depth))
	# Roots, iron stacks and gallery brackets bear weight all the way
	# down into the mist, rather than presenting a row of floating slabs.
	var spread := minf(width,depth)*0.22
	var foot := Vector3(p.x,w.low-1.85,p.z)
	if w.room in ["descent","canopy"]:
		_graft(p,foot,spread,d)
	elif w.room=="nursery":
		# The night tables stand on turned spindles, like the little horse.
		for side: float in [-1,1]:
			var knee := p+X*side*width*0.32+Z*side*depth*0.28
			var floor_at := Vector3(knee.x,w.low-1.85,knee.z)
			trim.tube([floor_at,knee-Y*3.6,knee-Y*2.5,knee-Y*2.23,knee-Y*1.97,
					knee-Y*1.61,knee-Y*1.11,knee-Y*0.56,knee-Y*0.23],
					[0.36,0.22,0.15,0.18,0.29,0.19,0.23,0.41,0.49],Color("c4a389"),16)
			trim.hoop(knee-Y*1.97,X*0.29,Z*0.29,0.046,Stitch.GOLD,0.11,28)
		trim.block(p-Y*0.58,Vector3(width*0.94,0.42,depth*0.91),Color("774858"))
	else:
		var stone := Color("426270") if w.room=="loft" else Color("49384e")
		trim.tube([foot,p-Y*3.4,p-Y*2.3,p-Y*1.7,p-Y*1.4,p-Y*0.36],
				[spread,spread*0.87,spread,spread*1.26,spread*1.29,spread*1.81],stone,16)
		for i in 12:
			var ray := X.rotated(Y,TAU*i/12)*spread
			trim.tube([foot+ray,p+ray*0.93-Y*3.4,p+ray*1.22-Y*1.69,p+ray*1.73-Y*0.37],
				[0.064,0.053,0.135,0.076],stone.lightened(0.22),6)
		trim.hoop(p-Y*1.6,X*spread*1.31,Z*spread*1.31,0.068,Stitch.BRONZE,0.14,32)
	return base

func _graft(p: Vector3, foot: Vector3, spread: float, seed_angle: float) -> void:
	var ivory: bool = w.room=="canopy"
	var bark := Color("d9b787") if ivory else Color("63374a")
	for i in 3:
		var elbow := X.rotated(Y,i*2.094+seed_angle)*spread
		var roll := elbow.cross(Y)
		var knee := p-Y*3.8+roll*0.48
		var wood := bark.lerp(Color("806075"),0.18*i)
		var hand := p+elbow*1.46-Y*0.37
		trim.tube([foot+elbow*2.4,knee.lerp(foot,0.45)+roll,knee,
				p+elbow*0.95-Y*1.6,hand],
				[0.31*spread,0.39*spread,0.53*spread,0.29*spread,0.51*spread],wood,11,0.053,-2)
		for side: float in [-1,1]:
			var fork := p+elbow*0.86+roll*side*1.42-Y*0.18
			var pivot := knee.lerp(fork,0.62)-Y*0.14
			trim.tube([knee,pivot,fork],[0.24,0.135,0.042],wood.lightened(0.22),7,0.1,-2)
			var tip := fork+elbow*0.63-Y*(0.54+0.38*sin(seed_angle+i))
			trim.wire([pivot,fork-Y*0.19,tip],0.028,Stitch.GOLD,0.27)
			trim.bead(tip,0.068,0.147,Stitch.WICK if ivory else ROSE,0.35,true,10)
			for n in 6:
				var ray := X.rotated(Y,n*2.4+seed_angle)
				var pos := pivot.lerp(fork,n/6.0)
				trim.blade(pos,ray*0.39-Y*(0.21+0.18*sin(n*1.6)),ray.cross(Y)*0.11,
					Color("a7b7ad") if ivory else Color("518577"),0.12,0.74)

func lane(a: Vector3, b: Vector3, width: float, memory := false) -> StaticBody3D:
	var back := (a-b).normalized()
	var side := Y.cross(back).normalized()
	var body: StaticBody3D = w.art.floor_piece(a.lerp(b,0.5),Vector2(width,a.distance_to(b)),memory)
	body.basis = Basis(side,back.cross(side),back)
	if memory:
		# The woven shader draws its own hem. A fixed wire would float
		# over a lowered bridge or betray the invisible walking assist.
		return body
	for edge: float in [-1,1]:
		var hem := side*width*0.47*edge+Y*0.024
		trim.wire([a+hem,b+hem],0.018,Stitch.BRONZE,0.16)
	return body

func platform(x: float, d: float, h: float, size: Vector2, top: float) -> Dictionary:
	var p := at(x,d,h)
	var body: StaticBody3D = w.bank(p,size,true)
	w.art.remember(body,1)
	var frame := Stitch.new()
	var half := size*0.47
	var corners := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var pin := Vector3(corner.x*half.x,0.04,corner.y*half.y)
		corners.append(pin)
		frame.wire([pin,pin+Y*top],0.019,Stitch.GOLD)
		frame.bead(pin,0.091,0.14,Stitch.GOLD,0.18)
	corners.append(corners[0])
	frame.wire(corners,0.04,Stitch.BRONZE)
	frame.rosette(Y*0.04,0.71)
	frame.hang(body,"Cradle")
	var station := {"body":body,"p":p,"half":size*0.5,"phase":0.0,"way":0,"wait":0.0}
	stations.append(station)
	return station

func aboard(station: Dictionary) -> bool:
	var delta: Vector3 = w.p.position-station.body.position
	return w.p.is_on_floor() and absf(delta.y)<0.1 and absf(delta.x)<station.half.x+0.13 and absf(delta.z)<station.half.y+0.13

func carry(station: Dictionary, target: Vector3) -> void:
	if aboard(station):
		w.p.position += target-station.body.position
	station.body.position = target

# A cradle waits for weight on either bank. Step off at the other end;
# if the rider fell or walked back the empty carriage answers from afar.
func shuttle(s: Dictionary, end: Vector3, duration: float, arch: Vector3, dt: float) -> void:
	var rider := aboard(s)
	if s.way == 0:
		var outbound: bool = s.phase == 0
		var next: Vector3 = end if outbound else s.p
		var summon: bool = not rider and w.near(next,6.5) and w.p.is_on_floor()
		s.wait = s.wait+dt if rider or summon else 0.0
		if s.wait > 0.65:
			s.way = 1 if outbound else -1
			s.wait = 0.0
			w.sound("span",s.body.position)
	else:
		s.phase = clampf(s.phase+dt*s.way/duration,0,1)
		if s.phase==0 or s.phase==1:
			s.way = 0
			s.wait = -1.9
			w.sound("fruit",s.body.position)
	var u := smoothstep(0,1,s.phase)
	carry(s,s.p.lerp(end,u) + arch*sin(u*PI))

func retry() -> void:
	for s in stations:
		s.body.position = s.p
		s.body.reset_physics_interpolation()
		s.phase = 0.0
		s.way = 0
		s.wait = 0.0

func footlight(p: Vector3, dye: Color) -> void:
	trim.rosette(p+Y*0.032,0.57)
	w.light(p+Y*1.3,dye.to_html(false),0.94,3.6)

func mark(path: Array) -> void:
	for p: Vector3 in path:
		w.glint(p+Y*0.75)

func intro(message: String, seconds := 4.5) -> void:
	if entered:
		return
	entered = true
	w.g.book.chapter(TITLES[w.room])
	w.note(message,seconds)
