extends "hand.gd"
## Furniture with a readable side and back, sized in the same local units
## as the relics. The cabinet fronts sit behind the wax, never through it.
const FITTINGS := ["ribs_cabinet","stamp","book_stack","salt_ghostlight",
		"salt_rack","nursery_horse","canopy_swing"]
const MAHOGANY := Color("5b2935")
const HIDE := Color("8c443b")
const VELVET := Color("443451")
const IVORY := Color("e7c18f")

func fitting(kind: String) -> void:
	match kind:
		"ribs_cabinet": _card_case()
		"book_stack": _volumes()
		"stamp": _die()
		"salt_ghostlight": _footlight()
		"salt_rack": _wardrobe()
		"nursery_horse": _rocker()
		"canopy_swing": _swing()

func _card_case() -> void:
	slab(Y*0.51-Z*0.019,Vector3(0.51,0.88,0.136),MAHOGANY,0.016)
	for y: float in [0.064,0.95]:
		slab(Y*y,Vector3(0.545,0.057,0.168),BARK,0.013)
		slab(Y*(y+0.016),Vector3(0.554,0.007,0.172),BRASS,0.003,METAL)
	for side: float in [-1,1]:
		var stem := X*side*0.232+Z*0.058
		turn(stem,[Vector2(0,0.017),Vector2(0.08,0.035),Vector2(0.114,0.021),
			Vector2(0.51,0.014),Vector2(0.88,0.018),Vector2(0.94,0.032),
			Vector2(0.98,0.016),Vector2(1,0)],BRASS,METAL,0,12)
		for i in 6:
			var p := Vector3(side*0.105,0.157+i*0.139,0.055)
			var timber := tint(HIDE,0.18)
			slab(p,Vector3(0.195,0.131,0.038),timber,0.009)
			slab(p+Z*0.019,Vector3(0.165,0.104,0.008),timber.darkened(0.29),0.005)
			slab(p+Z*0.024+Y*0.018,Vector3(0.091,0.029,0.007),BRASS,0.003,METAL)
			slab(p+Z*0.028+Y*0.018,Vector3(0.077,0.019,0.002),IVORY,0.001)
			var pull := p+Z*0.029-Y*0.019
			cord([pull-X*0.04,pull-X*0.025-Y*0.014+Z*0.008,pull+X*0.025-Y*0.014+Z*0.008,
					pull+X*0.04],0.004,0.004,GOLD,METAL)
			for j in 2:
				var line := p+Z*0.03+Y*(0.014+0.007*j)
				cord([line-X*0.03,line+X*rng.randf_range(0.0,0.031)],0.0013,0.0007,IRON)
		for j in 4:
			var stud := stem+Y*(0.131+j*0.242)
			hoop(stud,X*0.021,Z*0.021,0.003,GOLD,METAL,0.09,12)
		# The case stands free of the wall. Carry the rear corners down
		# to the same floor as the brass uprights, even from the back aisle.
		var back := X*side*0.229-Z*0.059
		turn(back,[Vector2(0,0.021),Vector2(0.009,0.024),Vector2(0.018,0.017),
			Vector2(0.036,0.027),Vector2(0.058,0.024)],BARK,MATTE,0,16)
		for toe: Vector3 in [stem,back]:
			hoop(toe+Y*0.009,X*0.022,Z*0.022,0.0035,BRASS,METAL,0.0,16)
	slab(Vector3(0,0.51,-0.086),Vector3(0.43,0.76,0.019),BARK,0.008)
	for y: float in [0.16,0.85]:
		slab(Vector3(0,y,-0.101),Vector3(0.48,0.021,0.023),BRASS,0.004,METAL)

func _volumes() -> void:
	# Each volume has a bent, hollow spine and its own uneven stack of leaves.
	var colors := [VELVET,MAHOGANY,Color("356061"),Color("79524b"),Color("393451")]
	var heel := Vector3.ZERO
	for i in 8:
		var s := rng.randf_range(0.79,1.0)
		var width := 0.59*s
		var h := 0.095+0.042*rng.randf()
		var front := s*0.209
		var hide: Color = colors[(i*3)%colors.size()]
		var origin := heel+X*rng.randf_range(-0.046,0.046)+Z*rng.randf_range(-0.034,0.033)
		for y: float in [0.009,h-0.009]:
			slab(origin+Y*y,Vector3(width,0.018,front*2),hide,0.004)
		slab(origin+Y*h*0.5,Vector3(width-0.029,h-0.034,front*2-0.03),tint(IVORY,0.13),0.005)
		var spine := origin+Z*front+Y*h*0.5
		cord([spine-X*width*0.5,spine+X*width*0.5],h*0.49,h*0.49,hide,MATTE,0,12)
		for j: float in [-0.43,-0.33,0.33,0.43]:
			hoop(spine+X*width*j,Y*h*0.495,Z*h*0.495,0.004,GOLD,METAL,0.04,12)
		var print_at := spine+Z*(h*0.494)
		slab(print_at,Vector3(0.16,0.047,0.006),BARK,0.002)
		for j in 3:
			var title := print_at+Z*0.004+Y*(j-1)*0.011
			cord([title-X*0.054,title+X*rng.randf_range(0.021,0.061)],0.002,0.001,GOLD,METAL)
		if i in [1,6]:
			var start := origin+Vector3(-width*0.47,h*0.5,0.046)
			cord([start,start-X*0.031,start-X*0.061-Y*0.07,start-X*0.058-Y*0.17],
					0.012,0.008,Color("c04849"))
		heel.y += h

func _die() -> void:
	turn(Vector3.ZERO,[Vector2(0,0),Vector2(0,0.277),Vector2(0.054,0.29),
			Vector2(0.076,0.262),Vector2(0.114,0.18),Vector2(0.157,0.157),
			Vector2(0.167,0.113),Vector2(0.232,0.081),Vector2(0.245,0)],BRASS,METAL,0.06,32)
	turn(Vector3.ZERO,[Vector2(0.18,0.119),Vector2(0.27,0.124),Vector2(0.36,0.083),
			Vector2(0.47,0.075),Vector2(0.62,0.088),Vector2(0.717,0.156),
			Vector2(0.77,0.18),Vector2(0.856,0.187),Vector2(0.918,0.161),
			Vector2(0.973,0.089),Vector2(0.996,0.036),Vector2(1,0)],MAHOGANY,MATTE,0,32)
	for band: Vector2 in [Vector2(0.059,0.284),Vector2(0.123,0.181),Vector2(0.239,0.127),
			Vector2(0.283,0.117),Vector2(0.716,0.158),Vector2(0.857,0.189)]:
		hoop(Y*band.x,X*band.y,Z*band.y,0.01,GOLD,METAL,0.13,32)
	for i in 12:
		var a := Z.rotated(Y,TAU*i/12)
		leaf(Y*0.739+a*0.17,Y*0.178,a.cross(Y)*0.038,a*0.03,GOLD,BRASS,0.11)
		leaf(Y*0.247+a*0.126,Y*0.108,a.cross(Y)*0.03,-a*0.043,BRASS,GOLD)
	bead(Y*0.986,Vector3(0.071,0.028,0.071),ICE,GLASS,0.47,16)

func _footlight() -> void:
	for i in 3:
		var axis := X.rotated(Y,TAU*i/3)
		var foot := axis*0.154+Y*0.013
		cord([foot,foot*0.82+Y*0.063,Y*0.14,Y*0.23],0.009,0.021,BRASS,METAL,0,10)
		bead(foot,Vector3(0.023,0.013,0.023),IRON,METAL)
	turn(Y*0.095,[Vector2(0,0.021),Vector2(0.13,0.026),Vector2(0.16,0.014),
			Vector2(0.5,0.012),Vector2(0.597,0.028),Vector2(0.63,0.089),
			Vector2(0.66,0.099),Vector2(0.665,0.018)],IRON,METAL)
	for y: float in [0.27,0.58,0.62,0.684]:
		hoop(Y*y,X*0.023,Z*0.023,0.006,GOLD,METAL,0,12)
	for i in 7:
		var d := X.rotated(Y,TAU*i/7)
		cord([Y*0.74+d*0.087,Y*0.82+d*0.119,Y*0.916+d*0.085,Y*0.969],0.004,0.003,GOLD,METAL)
	for y:float in [0.74,0.91]:
		hoop(Y*y,X*0.094,Z*0.094,0.006,BRASS)
	bead(Y*0.973,Vector3(0.039,0.027,0.039),BRASS,METAL)
	bead(Y*0.763,Vector3(0.026,0.037,0.026),FLAME,LIVING,0.4)

func _wardrobe() -> void:
	for s: float in [-1,1]:
		var pivot := X*0.547*s
		turn(pivot,[Vector2(0,0.077),Vector2(0.033,0.066),Vector2(0.11,0.036),
				Vector2(0.88,0.021),Vector2(0.963,0.042),Vector2(1.0,0)],BARK)
		slab(pivot+Y*0.03,Vector3(0.075,0.054,0.36),BARK,0.015)
		hoop(pivot+Y*0.884,X*0.038,Z*0.038,0.007,GOLD)
	cord([Vector3(-0.584,0.924,0),Vector3(0.584,0.924,0)],0.016,0.016,BRASS,METAL,0,12)
	for j in 6:
		var p := X*(j-2.5)*0.173
		hoop(p+Y*0.919,Z*0.03,Y*0.041,0.004,GOLD)
		cord([p+Y*0.884,p+Y*0.834],0.006,0.006,BRASS)
		cord([p+Y*0.834-X*0.106,p+Y*0.856,p+Y*0.834+X*0.106],0.013,0.013,IVORY)
		if j==5:
			continue
		var cloak := Color("694064").lerp(Color("283e5c"),j*0.24)
		for i in 13:
			var a := _hem(p,i,j)
			var b := _hem(p,i+1,j)
			var shoulder := p+Y*0.843+X*0.012*(i-6.5)
			quad(a,b,shoulder+X*0.012,shoulder,tint(cloak,0.16))
			cord([a,b],0.005,0.005,GOLD,METAL)
		bead(p+Y*0.798,Vector3(0.086,0.076,0.071),cloak)
		bead(p+Y*0.763+Z*0.068,Vector3.ONE*0.013,IVORY,GLASS,0.26)

func _hem(p: Vector3, i: int, j: int) -> Vector3:
	return p+Vector3((i-6.5)*0.016,0.38-0.057*j+0.028*cos(0.46*i),0.05*sin(i*1.57)+0.013*j)

func _rocker() -> void:
	# A carved horse whose face was never painted. Do not add eyes.
	var wood := Color("cd8d69")
	for s: float in [-1,1]:
		var runner := PackedVector3Array()
		for i in 33:
			var t := (i-16)/16.0
			runner.append(Vector3(t*0.718,0.032+t*t*0.143,s*0.159))
		cord(runner,0.031,0.029,MAHOGANY,MATTE,0,12)
		for end: int in [0,-1]:
			bead(runner[end],Vector3.ONE*0.032,GOLD,METAL)
		for leg: float in [-1,1]:
			var hoof := Vector3(0.43*leg,0.109,s*0.159)
			cord([hoof,Vector3(0.367*leg,0.182,s*0.156),Vector3(0.34*leg,0.302,s*0.134),
					Vector3(0.253*leg,0.526,s*0.088)],0.044,0.092,wood,MATTE,0,12)
			bead(hoof,Vector3(0.065,0.044,0.055),BARK)
	bead(Y*0.491,Vector3(0.44,0.201,0.186),wood,MATTE,0,28)
	cord([Vector3(0.25,0.49,0),Vector3(0.269,0.64,0),Vector3(0.315,0.768,0),
			Vector3(0.369,0.865,0)],0.175,0.097,wood,MATTE,0,20)
	bead(Vector3(0.389,0.857,0),Vector3(0.154,0.13,0.103),wood,MATTE,0,20)
	cord([Vector3(0.42,0.863,0),Vector3(0.55,0.792,0),Vector3(0.601,0.74,0)],
			0.102,0.071,wood,MATTE,0,16)
	bead(Vector3(0.588,0.752,0),Vector3(0.089,0.083,0.079),IVORY,MATTE,0,14)
	cord([Vector3(0.319,0.807,-0.224),Vector3(0.319,0.807,0.224)],0.022,0.022,MAHOGANY)
	for side: float in [-1,1]:
		leaf(Vector3(0.362,0.931,side*0.052),Vector3(-0.026,0.138,side*0.027),X*0.043,-X*0.032,HIDE,IVORY)
		bead(Vector3(0.319,0.807,side*0.224),Vector3.ONE*0.033,GOLD,METAL)
		hoop(Vector3(-0.056,0.376,side*0.211),X*0.045,Y*0.055,0.009,GOLD)
		cord([Vector3(-0.063,0.674,0),Vector3(-0.058,0.559,side*0.187),
				Vector3(-0.056,0.431,side*0.211)],0.014,0.012,BARK)
	bead(Vector3(-0.059,0.653,0),Vector3(0.202,0.069,0.186),MAHOGANY,MATTE,0,18)
	for i in 13:
		var pos := Vector3(0.129+i*0.014,0.587+i*0.031,0)
		leaf(pos,Vector3(-0.15,0.018,0),Y*0.08,Z*0.049*sin(i*2.0),MAHOGANY,HIDE)
	for i in 9:
		var base := Vector3(-0.376,0.51,i*0.012-0.048)
		cord([base,base-X*0.15+Y*0.08,base-X*0.24+Y*0.013,
				base-X*0.243-Y*(0.126+0.01*i),base-X*0.323-Y*0.195],
				0.034,0.003,tint(MAHOGANY,0.26))

func _swing() -> void:
	slab(Y*0.011,Vector3(0.311,0.022,0.103),HIDE,0.006)
	for side: float in [-1,1]:
		var pin := X*side*0.131
		for j in 3:
			var rope := PackedVector3Array()
			for k in 89:
				rope.append(pin+Y*k/88.0+Z.rotated(Y,k*1.064+j*2.094)*0.0028)
			cord(rope,0.0025,0.0025,IVORY if j==0 else BRASS)
		for k in 3:
			hoop(pin+Y*(0.029+0.009*k),X*0.008,Z*0.008,0.003,GOLD,METAL)
