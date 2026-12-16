extends "res://chapters/home_stitch.gd"
## Fragments have two lives: in motion during the release, then as small,
## permanent still lifes on the empty spot. All dimensions are in metres.
const IVORY := Color("f2d6ad")
const INK := Color("3a2338")
const GLASS := Color("88d8db")

func leaf() -> void:
	for i in 6:
		var l := float(i)/6
		var r := float(i+1)/6
		var a := X*(l-0.5)*0.62+Y*sin(PI*l)*0.056
		var b := X*(r-0.5)*0.62+Y*sin(PI*r)*0.056
		panel(a-Z*0.43,b-Z*0.43,b+Z*0.43,a+Z*0.43,IVORY,0.13)
		for j in 5:
			var offset := Z*(j-2)*0.122+Y*0.004
			if i in [0,5] or (i==4 and j%2==0):
				continue
			wire([a+offset,b+offset],0.009,INK if j else BRONZE,0.0,4)
	bead(Vector3(-0.146,0.045,0.33),0.049,0.015,Color("a6373c"),0.061)

func ledger(lid: bool, whole: bool) -> void:
	var oxblood := Color("712c30") if whole else INK
	if lid:
		block(X*0.67,Vector3(1.4,0.092,1.92),oxblood)
		hoop(Vector3(0.67,0.057,0),X*0.35,Z*0.51,0.019,GOLD,0.18)
		for i in 7:
			var ray := X.rotated(Y,TAU*i/7)
			blade(Vector3(0.67,0.06,0),ray*0.34,ray.cross(Y)*0.085,GOLD,0.35,0)
		wire([Vector3(0.08,0.051,-0.85),Vector3(1.26,0.051,-0.85),Vector3(1.26,0.051,0.85),
				Vector3(0.08,0.051,0.85),Vector3(0.08,0.051,-0.85)],0.016,GOLD)
		return
	block(Y*0.072,Vector3(1.4,0.125,1.92),oxblood)
	for i in 8:
		block(Y*(0.14+i*0.028),Vector3(1.29,0.028,1.84-i%3*0.019),IVORY.darkened(0.19*(i%2)))
	tube([Vector3(-0.67,0.24,-0.95),Vector3(-0.67,0.24,0.95)],[0.201,0.201],oxblood,14)
	for i in 4:
		hoop(Vector3(-0.67,0.24,(i-1.5)*0.47),X*0.208,Y*0.208,0.021,GOLD,0.12)

func feather(whole: bool) -> void:
	var rachis := PackedVector3Array()
	for i in 24:
		var t := i/23.0
		var p := Vector3(0.13*t*t,0.087*sin(t*PI),t-0.5)
		rachis.append(p)
		if i<4:
			continue
		for sign_x: float in [-1,1]:
			if not whole and sign_x>0 and i%3==0:
				continue
			var breadth := sin((i-3)*PI/21)
			var tip := Vector3(sign_x*breadth*0.16,0.023,0.19*breadth)
			blade(p,tip,Z*0.042,GLASS if whole else Color("7792b7"),0.38,0.0)
	wire(rachis,0.012,GOLD,0.26,5)

func mask(side: float, whole: bool, chorus := false) -> void:
	# Grow the brow and cheek away from a common eyelid. At the corners
	# the curves meet; no polygons span the actual openings.
	for upper: float in [-1,1]:
		var eyelid := PackedVector3Array()
		var hem := PackedVector3Array()
		var cut := PackedVector3Array()
		var scale_color := Color("c27955") if chorus else Color("cf9979")
		for j in 21:
			var v := upper*sin(PI*0.499*j/20)
			for k in 33:
				var u := k/32.0
				var p := _shell(u,v,side,upper,whole)
				var i := vertices.size()
				vertices.append(p)
				var a := _shell(u+0.001,v,side,upper,whole)-_shell(u-0.001,v,side,upper,whole)
				var b := _shell(u,v+0.0002,side,upper,whole)-_shell(u,v-0.0002,side,upper,whole)
				normals.append((a.cross(b)*side).normalized())
				var tint := smoothstep(0.42,1,u)*0.53+0.12*v*v
				pigments.append(IVORY.lerp(scale_color,tint))
				finish.append(Vector2(0.063,0.0))
				if j and k:
					if upper*side>0:
						_quad(i-34,i-1,i,i-33)
					else:
						_quad(i-34,i-33,i,i-1)
				if j==0 and k>=4 and k<=18:
					eyelid.append(p+Z*0.002)
				if k==32:
					hem.append(p)
				if k==0 and not whole:
					cut.append(p)
		wire(eyelid,0.009 if upper>0 else 0.005,INK,0,7)
		wire(hem,0.014,GOLD,0.21,7)
		if not cut.is_empty():
			wire(cut,0.006,BRONZE)
	var tear := PackedVector3Array()
	var brow := PackedVector3Array()
	for j in 17:
		var u := j/16.0
		tear.append(_shell(0.334+0.045*sin(PI*u),-0.49*u,side,-1,whole)+Z*0.005)
		brow.append(_shell(0.087+u*0.65,0.18+0.123*sin(u*PI),side,1,whole)+Z*0.006)
	wire(tear,0.005,GOLD,0.27)
	bead(tear[-1],0.013,0.021,GLASS,0.22,true,12)
	wire(brow,0.008,GOLD,0.2)
	for i in 5:
		bead(brow[3+i*2]+Y*0.03-Z*0.01,0.008,0.012,GOLD,0.18)
	if whole and side>0:
		var p := Y*0.28+Z*0.189
		bead(p,0.032,0.051,INK)
		hoop(p+Z*0.009,X*0.031,Y*0.052,0.006,GOLD,0.19,28)
		bead(p+Z*0.027,0.013,0.03,GLASS,0.32,true)

func _shell(u: float, v: float, side: float, upper: float, whole: bool) -> Vector3:
	var eye := maxf(0,1.0-pow((u-0.34375)/0.21875,2))
	var lid := 0.135+0.186*(u-0.34)+upper*0.113*pow(eye,0.71)
	var y := lid+v*(1.0-upper*lid)
	var r := sqrt(maxf(0.0,1.0-y*y))
	var x := (0.31+0.063*y)*sin(u*1.56)*r
	var nose := 0.074*exp(-pow(x/0.043,2)-pow((y+0.063)/0.25,2))
	var z := 0.237*r*cos(u*1.56)+nose-0.039*eye*exp(-absf(v)*7)
	var seam := 0.0 if whole else 0.009*sin(37*y)*(1.0-u)*r
	return Vector3(x*side+seam,0.45*y,z)

func singer(right: bool) -> void:
	var copper := Color("a36247")
	var enamel := Color("5d3047") if right else Color("334758")
	for side: float in [-1,1]:
		mask(side,true,true)
		bead(Vector3(0.146*side,0.056,0.083),0.088,0.053,enamel)
		bead(Vector3(0.128*side,0.06,0.151),0.015,0.034,WICK,0.83,true)
		var earring := Vector3(0.287*side,-0.131,-0.012)
		hoop(earring,X*0.048,Y*0.094,0.009,GOLD,0.19,28)
		bead(earring-Y*0.104,0.026,0.058,GLASS if right else copper,0.27,true)
	hoop(-Z*0.031,X*0.367,Y*0.468,0.012,GOLD,0.16,60)
	for i in 13:
		var axis := Y.rotated(Z,(i-6)*0.227)
		var start := axis*Vector3(0.294,0.396,0)-Z*0.062
		var tip := axis*(0.211+0.051*cos(i*PI)+0.057*axis.y)
		blade(start,tip,axis.cross(Z)*0.064,enamel,0.0,0.0)
		wire([start,start+tip*0.5+Z*0.034,start+tip],0.007,GOLD,0.16)
		bead(start+tip,0.014,0.024,GOLD,0.15)
	bead(Vector3(0,-0.159,0.219),0.062,0.089,INK)
	hoop(Vector3(0,-0.16,0.236),X*0.059,Y*0.093,0.012,copper,0.27,38)

func flakes(graphite: bool) -> void:
	for i in 12:
		var p := Vector3(0.14*cos(17.3*i),0.4*sin(8.7*i),0.14*cos(4.1*i))
		if graphite:
			blade(p,Vector3(0.12,0.17,0.07),Z*0.018,INK,0.12,0)
		else:
			bead(p,0.024+0.012*sin(i),0.035,IVORY if i%3 else GLASS,0.46,false,5)
