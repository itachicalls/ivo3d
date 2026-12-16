extends "fittings.gd"
## One carving per kind. The same mesh is instanced at every visit to a room.

var painting := ""
var projection := Vector4(1,1,0.5,1)


func carve(kind: String, art: Texture2D) -> ArrayMesh:
	rng.seed = hash(kind)
	match kind:
		"pear": _pear()
		"fruit","fruit_dark","lantern": _glass(kind)
		"seed","light_seed": _seed()
		"mirror": _mirror()
		"arch": _arch()
		"gate": _gate()
		"ring","perch_ring","ring_gold": _ring()
		"vine": _vine()
		"stirrup": _stirrup()
		"tether": _tether()
		"flower": _flower()
		"bell": _bell(Vector3.ZERO,1.0)
		"candle","candle_ink": _candle(Vector3.ZERO,1.0)
		"chime": _chime()
		"cage": _cage()
		"shard": _amber()
		"glint": _glint()
		"wax_seal": _seal()
		"pressed_page": _page()
		"ink_desk": _desk()
		"nursery_crib": _crib()
		_:
			if kind in FITTINGS:
				fitting(kind)
			elif not art:
				return null
			else:
				_relief(kind, art.get_size().aspect())
	return bake()


func _roots(p: Vector3, radius: float, count: int) -> void:
	for i in count:
		var a := TAU*i/count
		var radial := Vector3(cos(a),0,sin(a))
		var cross_axis := Y.cross(radial)
		var end := radius*rng.randf_range(0.64,1.08)
		var path := PackedVector3Array()
		for j in 8:
			var t := j/7.0
			path.append(p + radial*end*(0.13+0.87*t) + Y*radius*(0.31*pow(1-t,3)+0.026*sin(11*t+a)+0.03)
				+ cross_axis*radius*0.079*sin(t*9+a))
		cord(path,radius*0.089,radius*0.005,tint(BARK.lightened(0.12),0.22))
		cord([path[3],path[4]+cross_axis*radius*0.14,path[6]+cross_axis*radius*0.17],radius*0.03,0.001,BRASS)


func _pear() -> void:
	painting = "characters/pear"
	projection = Vector4(1.41,0.995,0.51,1.0)
	_roots(Vector3.ZERO,0.34,12)
	# Two incomplete skins: a copper-black interior and individual broken
	# panes pulled away from a common seam. Leave the heart open to the eye.
	var profile := [Vector2(0.072,0.0),Vector2(0.099,0.113),Vector2(0.158,0.201),
		Vector2(0.269,0.267),Vector2(0.389,0.281),Vector2(0.49,0.252),
		Vector2(0.626,0.184),Vector2(0.736,0.144),Vector2(0.837,0.115),
		Vector2(0.881,0.069),Vector2(0.864,0)]
	var inner := []
	for r: Vector2 in profile:
		inner.append(Vector2(r.x,r.y*0.916))
	turn(Vector3.ZERO,inner,Color("522d21"),METAL,0.014,24)
	# Recess the ember behind the broken lip, following its taper.
	var ember := [Vector2(0.248,0.209),Vector2(0.329,0.258),Vector2(0.403,0.273),
		Vector2(0.48,0.243),Vector2(0.561,0.206),Vector2(0.611,0.155)]
	turn(Vector3.ZERO,ember,Color("b15618"),PLATE,0.41,24)
	bead(Vector3(0,0.403,0.254),Vector3(0.047,0.068,0.029),FLAME,LIVING,0.77,14)
	hoop(Vector3(0,0.403,0.268),X*0.047,Y*0.067,0.0035,GOLD,METAL,0.1,18)
	var opening := [0.0,0.024,0.021,0.084,0.425,0.276,0.034,0.018,0.014,0.016,0.0]
	var previous := PackedVector3Array()
	var last_n := PackedVector3Array()
	var seam := PackedVector3Array()
	var seam_r := PackedVector3Array()
	var slices := 20
	for j in profile.size():
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		var r: Vector2 = profile[j]
		var lower: Vector2 = profile[maxi(0,j-1)]
		var upper: Vector2 = profile[mini(profile.size()-1,j+1)]
		var slope := ((upper-r).normalized() + (r-lower).normalized()).normalized()
		var drift := rng.randf_range(-0.075,0.075)
		for i in slices+1:
			var a := lerpf(opening[j],TAU-opening[j],float(i)/slices)+drift
			if i>0 and i<slices:
				a += rng.randf_range(-0.069,0.069)
			var h := r.x + (rng.randf_range(-0.018,0.018) if j>1 and j<9 else 0.0)
			var radial := Vector3(sin(a),0,cos(a))
			row.append(radial*r.y*(1.0+0.015*sin(5*a+j*0.39))+Y*h)
			row_n.append(radial*slope.x - Y*slope.y)
		seam.append(row[0])
		seam_r.append(row[-1])
		if j:
			for i in slices:
				var panel := PackedVector3Array([previous[i],previous[i+1],row[i+1],row[i]])
				var center := (panel[0]+panel[1]+panel[2]+panel[3])*0.25
				var recess := PackedVector3Array()
				for k in 4:
					panel[k] = panel[k].lerp(center,0.026)
					recess.append(panel[k]*Vector3(0.936,1.0,0.936))
				sew(recess,panel,Color("a77748"),METAL)
				# Each pane carries the curvature of the whole pear with a
				# slight change of angle at its cut, like slumped glass.
				var ns := PackedVector3Array([last_n[i],last_n[i+1],row_n[i+1],row_n[i]])
				var bevel := (ns[0]+ns[1]+ns[2]+ns[3]).normalized()
				for k in 4:
					ns[k] = ns[k].lerp(bevel,0.22).normalized()
				var col := tint(Color("84cdd2"),0.126)
				tri(panel[0],panel[3],panel[2],col,PLATE,0.0,ns[0],ns[3],ns[2])
				tri(panel[0],panel[2],panel[1],col,PLATE,0.0,ns[0],ns[2],ns[1])
		previous = row
		last_n = row_n
	for line: PackedVector3Array in [seam,seam_r]:
		cord(line,0.0039,0.0021,GOLD,METAL,0.16)
		for k in [3,4,5]:
			bead(line[k],Vector3.ONE*0.006,GOLD,METAL,0.19,6)
	cord([Y*0.828,Y*0.901,Y*0.938-X*0.009,Y*0.965-X*0.027,Y*0.989-X*0.061],0.023,0.013,BARK,MATTE,0.0,10)
	leaf(Y*0.937-X*0.01,X*0.157-Y*0.058,Y*0.046,Z*0.06,Color("386b76"),ICE)
	cord([Y*0.937-X*0.01,Y*0.918+X*0.065+Z*0.007,Y*0.879+X*0.147+Z*0.06],0.004,0.001,GOLD,METAL)
	# The little branches in the amber face are raised, not decal lines.
	for i in 9:
		var a := TAU*i/9
		var d := X*cos(a)+Y*sin(a)
		var p := Y*0.405+Z*0.278
		cord([p,p+d*0.04-X*0.008-Z*0.004,p+d*0.098-Z*0.028],0.0028,0.0006,MILK,LIVING,0.31,4)


func _glass(kind: String) -> void:
	var dark := kind=="fruit_dark"
	var lamp := kind=="lantern"
	painting = "characters/lantern" if lamp else "props/"+kind
	projection = Vector4(1.83 if dark else (1.85 if lamp else 1.51),1,0.5,1)
	var profile: Array
	if lamp:
		profile = [Vector2(0.103,0.149),Vector2(0.155,0.201),Vector2(0.203,0.23),
			Vector2(0.262,0.25),Vector2(0.328,0.256),Vector2(0.397,0.247),
			Vector2(0.464,0.224),Vector2(0.523,0.184),Vector2(0.553,0.162),Vector2(0.6,0.144)]
		turn(Vector3.ZERO,[Vector2(0,0),Vector2(0,0.18),Vector2(0.028,0.2),
			Vector2(0.046,0.182),Vector2(0.119,0.184),Vector2(0.137,0.204),Vector2(0.146,0.143)],IRON,METAL)
		turn(Vector3.ZERO,[Vector2(0.56,0.186),Vector2(0.608,0.164),Vector2(0.632,0.2),
			Vector2(0.694,0.148),Vector2(0.74,0.069),Vector2(0.744,0.0)],IRON,METAL)
		for band: Vector2 in [Vector2(0.048,0.185),Vector2(0.134,0.20),Vector2(0.568,0.183),Vector2(0.641,0.193)]:
			hoop(Y*band.x,X*band.y,Z*band.y,0.008,BRASS,METAL,0.0,20)
		hoop(Y*0.802,X*0.068,Y*0.074,0.019,IRON,METAL,0.0,18)
		hoop(Y*0.916,Z*0.04,Y*0.071,0.012,BRASS,METAL,0.0,16)
		for i in 6:
			var a := TAU*i/6
			var d := Vector3(cos(a),0,sin(a))
			var cage := PackedVector3Array()
			for pt: Vector2 in profile:
				cage.append(d*(pt.y+0.007)+Y*pt.x)
			cord(cage,0.012,0.008,BRASS if i%3 else IRON,METAL,0.0,5)
			bead(d*0.191+Y*0.081,Vector3.ONE*0.017,GOLD,METAL,0.0,6)
	elif dark:
		profile = [Vector2(0,0),Vector2(0.02,0.102),Vector2(0.06,0.159),Vector2(0.19,0.248),
			Vector2(0.267,0.268),Vector2(0.34,0.271),Vector2(0.46,0.241),Vector2(0.64,0.141),
			Vector2(0.736,0.119),Vector2(0.785,0.107),Vector2(0.81,0.058),Vector2(0.794,0)]
	else:
		profile = [Vector2(0,0),Vector2(0.021,0.082),Vector2(0.061,0.136),Vector2(0.209,0.229),
			Vector2(0.318,0.299),Vector2(0.381,0.313),Vector2(0.446,0.316),Vector2(0.521,0.31),
			Vector2(0.584,0.287),Vector2(0.719,0.192),Vector2(0.783,0.127),Vector2(0.81,0.059),Vector2(0.79,0)]
	turn(Vector3.ZERO,profile,IRON if dark else AZURE,PLATE,0.0,24)
	if not lamp:
		cord([Y*0.772,Y*0.86,Y*0.953-X*0.025,Y*0.99-X*0.064],0.028,0.022,BARK if dark else BRASS,METAL)
		leaf(Y*0.87,X*0.198-Y*0.061,Y*0.071,Z*0.042,IRON if dark else AZURE,GOLD if not dark else BARK)
		for i in 5:
			var a := TAU*i/5
			var d := X*cos(a)+Z*sin(a)
			var tip := d*(0.122 if dark else 0.161)+Y*(0.733 if dark else 0.758)
			cord([Y*0.848,Y*0.812+d*0.075,tip],0.019,0.002,IRON if dark else GOLD,METAL,0.0,5)
	var p := Vector3(0,0.226,0.254) if lamp else Vector3(0,0.23,0.259) if dark else Vector3(0,0.382,0.311)
	bead(p,Vector3(0.026,0.056,0.015) if lamp else Vector3(0.035,0.041,0.012) * (0.45 if dark else 1.0),
		Color("be4226") if dark else FLAME,GLASS,0.43 if dark else 1.24,12)


func _seed() -> void:
	turn(Vector3.ZERO,[Vector2(0,0.151),Vector2(0.045,0.264),Vector2(0.101,0.199),
		Vector2(0.159,0.138),Vector2(0.195,0.202),Vector2(0.225,0.0)],IRON,METAL)
	hoop(Y*0.094,X*0.221,Z*0.221,0.012,GOLD)
	turn(Vector3.ZERO,[Vector2(0.173,0),Vector2(0.274,0.164),Vector2(0.411,0.181),
		Vector2(0.576,0.094),Vector2(0.739,0)],FLAME,LIVING,0.42,13)
	for i in 7:
		var a := TAU*i/7
		var u := Vector3(cos(a),0,sin(a))
		var v := Y.cross(u)
		leaf(Y*0.124+u*0.099,Y*(0.301+0.067*cos(a))+u*0.181,v*0.115,u*0.031,AZURE,ICE,0.13)
		cord([Y*0.108+u*0.094,Y*0.28+u*0.212,Y*0.425+u*0.293],0.019,0.002,GOLD,METAL)
	cord([Y*0.666,Y*0.803+X*0.02,Y*0.907-X*0.035],0.016,0.008,BARK)
	leaf(Y*0.779,-X*0.193+Y*0.156,Y*0.073,Z*0.036,AZURE,ICE,0.24)
	leaf(Y*0.844,X*0.162+Y*0.128,Y*0.061,Z*0.061,BRASS,GOLD,0.25)


func _mirror() -> void:
	var outline := PackedVector3Array()
	for j in 24:
		var a := TAU*j/24
		var u := signf(cos(a))*pow(absf(cos(a)),0.55)
		var v := signf(sin(a))*pow(absf(sin(a)),0.7)
		outline.append(Vector3(u*(0.162-0.023*pow(maxf(v,0.0),3)),0.522+v*0.419,0))
	cord(outline,0.032,0.032,IRON,METAL,0.0,8,true)
	for s: int in [-1,1]:
		var center := Y*0.522+Z*s*0.03
		var lip := PackedVector3Array()
		for p in outline:
			lip.append((p-Y*0.522)*Vector3(0.87,0.94,1)+Y*0.522+Z*0.02*s)
		for i in outline.size():
			var a := lip[i-1]
			var b := lip[i]
			var na := ((a-center)*Vector3(1.5,0.27,0)+Z*s).normalized()
			var nb := ((b-center)*Vector3(1.5,0.27,0)+Z*s).normalized()
			tri(a,b,center,Color("103c50"),PANE,0.0,na,nb,Z*s)
		cord(lip,0.005,0.005,ICE,LIVING,0.38,5,true)
		for i in lip.size():
			lip[i] = outline[i]+Z*s*0.031
		cord(lip,0.008,0.008,BRASS,METAL,0.0,5,true)
		_roots(X*0.148*s,0.117,5)
		turn(X*0.159*s,[Vector2(0.013,0.059),Vector2(0.046,0.064),Vector2(0.089,0.048),
			Vector2(0.15,0.034),Vector2(0.765,0.03),Vector2(0.81,0.038),Vector2(0.859,0.016)],IRON,METAL,0.0,10)
		for k in 3:
			var path := PackedVector3Array()
			for j in 23:
				var t := j/22.0
				var a := 18*t+k*TAU/3.0
				var h := 0.02+0.951*t
				var x := 0.166 + cos(a)*0.03 - 0.137*pow(t,12)
				path.append(Vector3(x*s,h,sin(a)*0.043))
			cord(path,0.024-k*0.007,0.004,BRASS if k==2 else tint(BARK.lightened(0.116)),METAL if k==2 else MATTE)
	bead(Vector3(0,0.926,0.039),Vector3(0.042,0.06,0.031),ICE,LIVING,0.27,12)
	hoop(Vector3(0,0.926,0.049),X*0.049,Y*0.058,0.007,BRASS)
	cord([Vector3(-0.161,0.14,0),Vector3(0,0.076,0.027),Vector3(0.149,0.135,0)],0.029,0.021,BARK)


func _arch() -> void:
	var lime := Color("b29ba7")
	var center := Y*0.541
	for s: int in [-1,1]:
		var foot := X*0.268*s
		turn(foot,[Vector2(0.005,0.082),Vector2(0.067,0.087),Vector2(0.134,0.065),
			Vector2(0.339,0.059),Vector2(0.445,0.064),Vector2(0.51,0.088),
			Vector2(0.545,0.078)],lime.darkened(0.12),MATTE,0.0,14,Y,1.24)
		for h in [0.033,0.106,0.476,0.535]:
			slab(foot+Y*h,Vector3(0.173,0.038,0.198),lime.lightened(0.12),0.008)
		for k in 4:
			var pillar := foot + X*0.041*(1 if k%2 else -1) + Z*0.081*(1 if k<2 else -1)
			turn(pillar,[Vector2(0.119,0.026),Vector2(0.151,0.017),Vector2(0.428,0.016),
				Vector2(0.465,0.027)],lime.lightened(0.08),MATTE,0.0,9)
		for face: int in [-1,1]:
			var boss := foot+Z*face*0.086
			cord([boss+Y*0.116,boss+Y*0.46],0.005,0.004,BRASS,METAL)
			for k: int in [-1,1]:
				leaf(boss+Y*0.386,X*k*0.059+Y*0.091,X*0.019,Z*face*0.019,BRASS,GOLD)
		for i in 9:
			var r := rng.randf_range(0.019,0.063)
			var p := foot + Vector3(rng.randf_range(-0.056,0.131)*s,r*0.57,rng.randf_range(-0.12,0.12))
			bead(p,Vector3(r*1.21,r,r),tint(lime.darkened(0.18),0.19),MATTE,0.0,7)
	# True wedge-shaped voussoirs, including the deep projecting keystone.
	for i in 17:
		var depth := 0.105 if i==8 else rng.randf_range(0.078,0.084)
		var outer := 0.391 if i==8 else rng.randf_range(0.326,0.341)
		var col := tint(lime)
		var last := PackedVector3Array()
		for z: float in [-depth,-depth+0.006,depth-0.006,depth]:
			var bevel := 0.006 if absf(z)==depth else 0.0
			var row := PackedVector3Array()
			for a in [PI*(i+0.006)/17+bevel*2.5,PI*(i+0.994)/17-bevel*2.5]:
				var u := X*cos(a)+Y*sin(a)*1.1
				row.append(center+u*(0.208+bevel)+Z*z)
				row.append(center+u*(outer-bevel)+Z*z)
			var swap := row[2]
			row[2] = row[3]
			row[3] = swap
			if not last.is_empty():
				sew(last,row,col.darkened(0.14) if z>0.0 and bevel==0.0 else col)
			if bevel>0.0:
				quad(row[0],row[1],row[2],row[3],col)
			last = row
	for s in [-1,1]:
		for radius in [0.217,0.245,0.313]:
			var curve := PackedVector3Array()
			for j in 33:
				var a := PI*j/32.0
				curve.append(center + X*radius*cos(a)+Y*radius*1.1*sin(a)+Z*0.085*s)
			cord(curve,0.009,0.009,MILK if radius<0.3 else BRASS,MATTE if radius<0.3 else METAL)
		for k in [-1,1]:
			for i in 4:
				var p := Vector3(k*0.017,0.87,0.103*s)
				leaf(p,X*k*(0.041+i*0.028)+Y*(0.115-0.037*i),Y*0.031,Z*s*0.031,lime,MILK)
		bead(Vector3(0,0.868,0.109*s),Vector3(0.026,0.048,0.013),AZURE,GLASS,0.16)


func _gate() -> void:
	for s: int in [-1,1]:
		_roots(X*0.133*s,0.146,6)
		var rail := PackedVector3Array()
		for j in 19:
			var t := j/18.0
			rail.append(X*s*(0.155-0.151*pow(t,6))+Y*t)
		cord(rail,0.037,0.009,IRON,METAL,0.0,9)
		for i in 7:
			var path := PackedVector3Array()
			for j in 23:
				var t := j/22.0
				var a := t*(11+i*0.4) + i*TAU/7
				var spread := 0.147 + 0.054*pow(1-t,6) - 0.139*pow(t,8)
				var x := spread*(0.65+0.32*sin(a)) if i<5 else spread*0.44*(1.0+sin(a))
				path.append(Vector3(s*x,t,cos(a)*0.054*(1-t*t)))
			cord(path,0.034 if i<5 else 0.012,0.004,tint(Color("b5a7ac") if i<5 else BRASS,0.14),MATTE if i<5 else METAL)
		cord([X*0.008*s,Y*0.337+X*0.012*s,Y*0.714+X*0.006*s,Y*0.994],0.013,0.004,MILK)
		for k: int in [-1,1]:
			var start := Y*0.44+Z*0.075+X*0.051*s
			cord([start,start+X*0.077*s+Y*0.061*k-Z*0.03,
				start+X*0.098*s+Y*0.197*k-Z*0.063],0.012,0.005,BRASS,METAL)
			leaf(start,X*0.067*s+Y*0.146*k,X*0.028,-Z*0.042,BRASS,GOLD)
	hoop(Vector3(0,0.44,0.089),X*0.063,Y*0.081,0.009,BRASS)
	bead(Vector3(0,0.44,0.082),Vector3(0.041,0.062,0.028),ICE,GLASS,0.24,12)


func _bell(p: Vector3, scale: float) -> void:
	var shape := []
	for q: Vector2 in [Vector2(0.076,0.369),Vector2(0.105,0.397),Vector2(0.16,0.329),
			Vector2(0.25,0.281),Vector2(0.58,0.21),Vector2(0.698,0.166),
			Vector2(0.755,0.086),Vector2(0.758,0),Vector2(0.68,0),Vector2(0.633,0.133),
			Vector2(0.256,0.226),Vector2(0.079,0.308),Vector2(0.076,0.369)]:
		shape.append(q*scale)
	turn(p,shape,BRASS,METAL)
	for ring: Vector2 in [Vector2(0.118,0.37),Vector2(0.194,0.309),Vector2(0.586,0.216),Vector2(0.64,0.196)]:
		hoop(p+Y*ring.x*scale,X*ring.y*scale,Z*ring.y*scale,0.016*scale,GOLD)
	cord([p+Y*0.072*scale,p+Y*0.65*scale],0.029*scale,0.021*scale,BARK,METAL)
	bead(p+Y*0.076*scale,Vector3.ONE*0.084*scale,GOLD,METAL,0.22)
	hoop(p+Y*0.838*scale,X*0.092*scale,Y*0.119*scale,0.028*scale,BRASS)
	for i in 8:
		var d := Vector3(sin(TAU*i/8),0,cos(TAU*i/8))
		cord([p+(d*0.276+Y*0.29)*scale,p+(d*0.211+Y*0.58)*scale],0.015*scale,0.009*scale,GOLD,METAL)


func _ring() -> void:
	var p := Y*0.586
	hoop(p,X*0.327,Y*0.327,0.056,BRASS,METAL,0.18,48)
	for r in [0.285,0.371]:
		hoop(p+Z*0.028,X*r,Y*r,0.012,GOLD,METAL,0.28,48)
	for i in 16:
		var a := TAU*i/16
		var d := Vector3(sin(a),cos(a),0)
		var u := Z.cross(d)
		leaf(p+d*0.327-u*0.056+Z*0.051,u*0.108,d*0.029,Z*0.011,BRASS,GOLD,0.27)
	_bell(Vector3.ZERO,0.244)
	for s in [-1,1]:
		leaf(Y*0.308+Z*0.06,X*0.168*s-Y*0.233,X*0.031,Z*0.051,Color("751329"),Color("d84131"))
	bead(Y*0.252+Z*0.047,Vector3(0.043,0.053,0.037),Color("bb292d"))
	hoop(Y*0.986,Z*0.04,Y*0.061,0.012,BRASS)


func _candle(p: Vector3, h: float) -> void:
	var bowl := []
	for q: Vector2 in [Vector2(0,0),Vector2(0,0.201),Vector2(0.05,0.258),Vector2(0.179,0.302),
			Vector2(0.21,0.344),Vector2(0.224,0.324),Vector2(0.115,0.18),Vector2(0.11,0)]:
		bowl.append(q*h)
	turn(p,bowl,Color("864732"),METAL,0,16)
	hoop(p+Y*h*0.21,X*h*0.333,Z*h*0.333,0.013*h,BRASS)
	turn(p,[Vector2(0.106,0.15)*h,Vector2(0.63,0.151)*h,Vector2(0.685,0.144)*h,
		Vector2(0.651,0.09)*h,Vector2(0.64,0)*h],Color("efbf81"),MATTE,0.057,16)
	for i in 8:
		var d := Vector3(cos(i*TAU/8),0,sin(i*TAU/8))
		var end := p + h*(d*0.148+Y*rng.randf_range(0.238,0.589))
		var wax := MILK if i%3 else Color("554173")
		cord([p+(d*0.134+Y*0.669)*h,p+(d*0.155+Y*0.613)*h,end],0.028*h,0.011*h,wax)
		bead(end,Vector3(0.021,0.038,0.021)*h,wax,MATTE,0.0,6)
	cord([p+Y*h*0.62,p+Y*h*0.751],0.009*h,0.008*h,IRON)
	# A small opaque coal inside the translucent flame. Store distance from
	# the wick in UV.y, including when mounted in a cage or on the desk.
	var first := vertices.size()
	turn(p,[Vector2(0.702,0)*h,Vector2(0.744,0.032)*h,Vector2(0.812,0.036)*h,
		Vector2(0.913,0.017)*h,Vector2(1,0)*h],MILK,10,0,14)
	for i in range(first,vertices.size()):
		finishes[i].y = (vertices[i].y-p.y)/h-0.702


func _cage() -> void:
	var verdigris := Color("618875")
	turn(Vector3.ZERO,[Vector2(0,0),Vector2(0,0.22),Vector2(0.035,0.236),
		Vector2(0.061,0.206),Vector2(0.115,0.198),Vector2(0.118,0)],BRASS,METAL)
	turn(Vector3.ZERO,[Vector2(0.537,0.201),Vector2(0.614,0.182),Vector2(0.671,0.144),
		Vector2(0.715,0.084),Vector2(0.728,0.04),Vector2(0.747,0.0)],verdigris,METAL)
	for h in [0.056,0.117,0.528,0.566]:
		hoop(Y*h,X*0.204,Z*0.204,0.009,GOLD)
	for i in 20:
		var a := TAU*i/20
		var u := Vector3(sin(a),0,cos(a))
		if i>=2 and i<=18:
			cord([u*0.201+Y*0.113,u*0.201+Y*0.534],0.005,0.005,BRASS,METAL)
		cord([u*0.202+Y*0.533,u*0.184+Y*0.615,u*0.147+Y*0.672,
			u*0.088+Y*0.718,Y*0.752],0.004,0.003,GOLD,METAL)
	# The little door is hanging open towards the viewer.
	var hinge := Vector3(0.116,0.125,0.163)
	var edge := Vector3(0.098,0,0.202)
	var up := Y*0.329
	cord([hinge,hinge+edge,hinge+edge+up,hinge+up],0.009,0.009,GOLD,METAL,0.0,6,true)
	for i in range(1,5):
		var start := hinge + edge*i/5.0
		cord([start,start+up],0.004,0.004,BRASS,METAL)
	bead(hinge+edge+up*0.47,Vector3.ONE*0.013,GOLD,METAL)
	bead(Y*0.772,Vector3(0.045,0.057,0.045),BRASS,METAL)
	for i in 4:
		hoop(Y*(0.841+0.046*i),(X if i%2 else Z)*0.022,Y*0.032,0.005,BRASS,METAL,0.0,12)
	_candle(Y*0.116,0.204)


func _chime() -> void:
	hoop(Y*0.92,X*0.069,Y*0.08,0.017,BRASS)
	turn(Vector3.ZERO,[Vector2(0.727,0.289),Vector2(0.756,0.267),Vector2(0.828,0.096),
		Vector2(0.853,0)],Color("598787"),METAL)
	hoop(Y*0.735,X*0.288,Z*0.288,0.013,GOLD)
	for i in 7:
		var a := TAU*i/7
		var center := Vector3(cos(a),0,sin(a))*0.237
		var end := 0.145+i*0.039
		cord([center+Y*0.737,center+Y*0.566],0.004,0.004,IRON)
		turn(center,[Vector2(end,0.031),Vector2(end+0.032,0.024),
			Vector2(0.578,0.025),Vector2(0.589,0.017),Vector2(0.598,0)],GOLD,METAL,0.14,10)
		bead(center+Y*(end+0.034),Vector3(0.031,0.017,0.031),ICE,GLASS,0.24,8)
	cord([Y*0.727,Y*0.028],0.005,0.005,BRASS)
	bead(Y*0.148,Vector3(0.071,0.143,0.071),ICE,GLASS,0.48,7)


func _stirrup() -> void:
	# The glove's four closed finger pads are fitted to this cross-section.
	cord([-X*0.107,X*0.107],0.0118,0.0118,Color("7d4439"),MATTE,0,16)
	for side: int in [-1,1]:
		var out := X*side
		var end := out*0.098
		cord([end,end+Y*0.053,out*0.083+Y*0.102,out*0.036+Y*0.144,Y*0.158],
				0.012,0.007,BRASS,METAL,0.08,10)
		for i in 3:
			hoop(out*(0.065+0.01*i),Y*0.013,Z*0.013,0.0026,GOLD,METAL,0.21,12)
		bead(end,Vector3.ONE*0.018,GOLD,METAL,0.1)
		bead(end+Z*0.012,Vector3.ONE*0.009,ICE,GLASS,0.32)
	hoop(Y*0.166,Y*0.024,Z*0.017,0.007,GOLD,METAL)


func _tether() -> void:
	# Unit span under tension, with both ends centred on their ferrules.
	cord([Vector3.ZERO,Y],0.022,0.034,Color("395155"),MATTE,0,10)
	for n in 3:
		var strand := PackedVector3Array()
		for i in 97:
			var t := i/96.0
			var angle := TAU*(8.0*t+n/3.0)
			strand.append(Y*t+(X*cos(angle)+Z*sin(angle))*(0.02+0.011*t))
		cord(strand,0.008,0.011,BRASS if n==0 else Color("739586"),MATTE,0.0,5)
	for i in 13:
		var axis := X.rotated(Y,i*2.4)
		var p := Y*(0.07+0.064*i)+axis*0.021
		var tip := p+axis*0.074-Y*0.004
		cord([p,tip],0.006,0.003,BARK)
		leaf(tip,axis*rng.randf_range(0.075,0.17)-Y*0.013,
				Y.cross(axis)*0.058,Y*0.003,Color("325257"),Color("a5c995"))


func _vine() -> void:
	var path := PackedVector3Array()
	for i in 33:
		var t := i/32.0
		var p := Vector3(0.045*sin(t*12),1-t,0.027*cos(t*9))
		path.append(p)
		if i%2==0 and i>0 and i<30:
			var u := X*(1 if i%4 else -1)
			var end := p+u*rng.randf_range(0.039,0.076)-Y*0.044
			cord([p,end],0.004,0.002,BARK)
			leaf(end,u*0.043-Y*0.057,u*0.041+Y*0.022,Z*0.038,Color("554064"),Color("93ab93"))
		if i%8 == 4:
			var strand := PackedVector3Array()
			for j in 17:
				var u := j/16.0
				strand.append(p+Vector3(0.061*sin(7*u)*u,-0.162*u+0.04*sin(12*u)*u,0.028*u))
			cord(strand,0.0021,0.0006,BRASS,MATTE,0.0,4)
	cord(path,0.018,0.001,Color("546360"))


func _flower() -> void:
	var center := Y*0.478
	for i in 19:
		var a := TAU*i/11 + (0.22 if i>=11 else 0.0)
		var d := X*cos(a)+Y*sin(a)
		var h := rng.randf_range(0.413,0.5) if i<11 else rng.randf_range(0.312,0.42)
		var bend := Z*rng.randf_range(0.07,0.16)
		leaf(center+(Z*0.053 if i>=11 else Vector3.ZERO),d*h,Z.cross(d)*0.146,bend,
			Color("3b1b57"),tint(Color("b39add"),0.09),0.09)
		cord([center+Z*0.053,center+d*h*0.34,center+d*h*0.87+bend*0.81],0.009,0.001,Color("a583c5"),MATTE,0.0,4)
	bead(center+Z*0.087,Vector3(0.128,0.128,0.068),BRASS)
	for i in 41:
		var a := i*2.39996
		var d := sqrt(i/41.0)
		var p := center + (X*cos(a)+Y*sin(a))*d*0.138+Z*(0.173-d*0.04)
		bead(p,Vector3(0.019,0.021,0.031),tint(GOLD if i%3 else FLAME),METAL,0.41,6)


func _glint() -> void:
	painting = "props/glint"
	projection = Vector4(1.19,1.23,0.5,1.11)
	var p := Y*0.493
	bead(p,Vector3(0.391,0.407,0.331),FLAME,PLATE,0.39,9)
	for i in 4:
		var d := (Y if i%2 else X) * (1 if i<2 else -1)
		var w := Z.cross(d)
		var tip := p+d*(0.51 if i%2 else 0.464)
		for s: int in [-1,1]:
			var mid := p+Z*s*0.346
			tri(mid,mid+w*0.053-d*0.012,tip,GOLD,GLASS,0.54)
			tri(mid,tip,mid-w*0.053-d*0.012,MILK,GLASS,0.39)
	bead(p,Vector3(0.079,0.092,0.354),GOLD,LIVING,0.91,8)


func _amber() -> void:
	painting = "props/shard"
	projection = Vector4(1.21,1,0.5,1)
	var prev := PackedVector3Array()
	for j in 5:
		var r: float = [0.0,0.289,0.398,0.231,0.0][j]
		var p := Vector3(0.047*sin(j*4),j*0.25,0)
		var row := circle(p,X*r,Z*r*0.72,7,j*0.344)
		for i in 7:
			if r>0:
				row[i] += Y*rng.randf_range(-0.083,0.083)
		if j:
			for i in 7:
				var c := tint(FLAME,0.23)
				tri(prev[i-1],prev[i],row[i],c,PLATE,0.31)
				tri(prev[i-1],row[i],row[i-1],tint(GOLD,0.24),PLATE,0.48)
		prev = row


func _moth(p: Vector3, scale: float, paint: Color) -> void:
	for s in [-1,1]:
		leaf(p,Vector3(0.131*s,0.114,0)*scale,Vector3(-0.056*s,0.069,0)*scale,
			Z*0.058*scale,paint.darkened(0.2),paint)
		leaf(p,Vector3(0.092*s,-0.118,0)*scale,Vector3(0.063*s,0.049,0)*scale,
			Z*0.044*scale,paint.darkened(0.23),paint)
		cord([p,p+Y*scale*0.069,p+Vector3(s*0.038,0.111,0.035)*scale],0.005*scale,0.001*scale,GOLD,METAL)
	bead(p+Z*0.013*scale,Vector3(0.021,0.086,0.019)*scale,paint.lightened(0.15),METAL)


func _seal() -> void:
	var red := Color("ab2944")
	var center := Y*0.299
	# Give the boss a rounded shoulder and concentric rings of vertices.
	# A triangle fan from the rim to the moth folds across the hot wax.
	var profile := [Vector2(-0.048,0),Vector2(-0.046,0.128),Vector2(-0.037,0.217),
		Vector2(-0.023,0.236),Vector2(0,0.243),Vector2(0.023,0.232),Vector2(0.037,0.206)]
	for j in range(9,-1,-1):
		var t := j*0.1
		profile.append(Vector2(0.048-0.009*t*t,0.206*t))
	turn(center,profile,red,MATTE,0.037,64,Z)
	var border := PackedVector3Array()
	for i in 128:
		var a := TAU*i/128
		border.append(center + (X*cos(a)+Y*sin(a))*(0.23+0.011*sin(11*a))+Z*0.032)
	cord(border,0.024,0.024,red.lightened(0.06),MATTE,0.0,12,true)
	hoop(center+Z*0.043,X*0.195,Y*0.195,0.005,GOLD,METAL,0.023,72)
	for i in 3:
		var p := center + X*(i-1)*0.127 - Y*(0.23 if i==1 else 0.18)
		cord([p,p-Y*(0.082+i*0.029)],0.024,0.008,red)
		bead(p-Y*(0.082+i*0.029),Vector3(0.012,0.021,0.012),red)
	for s: float in [-1,1]:
		# A pleat continues down the back of the seal. Subdivide in the
		# direction the heat runs so the cloth does not stretch into spikes.
		for i in 8:
			var dye := Color("993445").lerp(Color("64172b"),0.29+0.16*cos(i*1.7))
			var a := _pleat(s,i,0)
			var b := _pleat(s,i+1,0)
			for j in range(1,17):
				var c := _pleat(s,i+1,j)
				var d := _pleat(s,i,j)
				quad(a,b,c,d,dye)
				a = d
				b = c
	_moth(center+Z*0.053,1.09,Color("e34c60"))


func _pleat(side: float, across: int, row: int) -> Vector3:
	var t := row/16.0
	var u := across/8.0
	var pleat := sin(u*PI*3+0.37*t)
	return Vector3(side*u*(0.05+0.092*t),0.437+0.563*t,-0.029+0.021*pleat*t)


func _paper(u: float, v: float) -> Vector3:
	var x := (u-0.5)*(0.68+0.109*cos(v*TAU)) + 0.039*sin(v*8)
	return Vector3(x,0.06+0.884*v-0.086*x+0.02*sin(8*u),
		0.068*sin(v*TAU+u) + pow(absf(x)*2,3)*0.162 + 0.156*pow(1-v,13))


func _page() -> void:
	painting = "props/pressed_page"
	projection = Vector4(1.15,1,0.5,1)
	var last := PackedVector3Array()
	for j in 21:
		var row := PackedVector3Array()
		for i in 15:
			row.append(_paper(i/14.0,j/20.0))
			if i and j:
				quad(last[i-1],last[i],row[i],row[i-1],Color("ecc486"),PLATE,0.19)
		if j==0 or j==20:
			cord(row,0.011,0.008,Color("a66643"))
		last = row
	var stem := PackedVector3Array()
	for i in 13:
		stem.append(_paper(0.67-i*0.034,0.085+i*0.052)+Z*0.014)
	cord(stem,0.005,0.003,BRASS)
	for i in 15:
		var a := TAU*i/15
		var d := X*sin(a)+Y*cos(a)
		leaf(stem[-1],d*0.093,Z.cross(d)*0.019,Z*0.03,BRASS,GOLD,0.22)
	bead(stem[-1],Vector3(0.031,0.031,0.017),GOLD,METAL,0.35)


func _desk() -> void:
	var wood := Color("463560")
	slab(Y*0.719,Vector3(1.29,0.091,0.604),wood,0.031)
	slab(Y*0.643,Vector3(1.13,0.106,0.472),wood.darkened(0.14),0.02)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var axis := X*s*0.549+Z*t*0.211
			cord([axis*1.04,axis*0.973+Y*0.123,axis*0.936+Y*0.341,axis*1.04+Y*0.51,axis+Y*0.688],
				0.036,0.058,wood,MATTE,0.0,8)
			bead(axis*1.04,Vector3(0.046,0.031,0.046),BRASS,METAL)
		slab(Vector3(s*0.263,0.638,0.233),Vector3(0.452,0.104,0.059),wood.lightened(0.1),0.013)
		bead(Vector3(s*0.263,0.638,0.279),Vector3.ONE*0.024,GOLD,METAL)
	_candle(Vector3(0.278,0.763,-0.092),0.26)
	turn(Vector3(-0.348,0.756,0.187),[Vector2(0,0.058),Vector2(0.068,0.074),
		Vector2(0.102,0.036),Vector2(0.125,0.051)],BRASS,METAL)
	cord([Vector3(-0.34,0.77,0.18),Vector3(-0.32,0.773,0.291),
		Vector3(-0.32,0.742,0.315),Vector3(-0.328,0.344,0.311)],
		0.037,0.008,Color("bb532c"),METAL,0.22)
	slab(Vector3(0,0.774,0.068),Vector3(0.33,0.014,0.288),MILK)
	leaf(Vector3(0.083,0.787,0.187),Vector3(0.31,0.094,-0.048),Z*0.061,Y*0.037,BRASS,MILK)


func _crib() -> void:
	slab(Y*0.213,Vector3(0.748,0.058,0.455),MILK,0.016)
	slab(Y*0.289,Vector3(0.705,0.126,0.412),Color("63386a"),0.039)
	for s in [-1,1]:
		for t in [-1,1]:
			var p := Vector3(0.353*s,0,0.217*t)
			cord([p,p+Y*0.63],0.019,0.022,MILK)
			bead(p+Y*0.641,Vector3.ONE*0.031,MILK)
		slab(Y*0.58+Z*s*0.216,Vector3(0.707,0.035,0.036),MILK)
		slab(Y*0.58+X*s*0.353,Vector3(0.035,0.035,0.434),MILK)
		for i in range(-4,5):
			var p := Vector3(i*0.068,0.221,s*0.215)
			cord([p,p+Y*0.361],0.011,0.009,MILK)
			bead(p+Y*0.264,Vector3(0.013,0.046,0.013),MILK,MATTE,0.0,6)
		for i in range(-2,3):
			var p := Vector3(s*0.353,0.221,i*0.068)
			cord([p,p+Y*0.361],0.011,0.009,MILK)
	cord([Vector3(-0.34,0.56,0),Vector3(-0.34,0.771,0),Vector3(-0.221,0.885,0),
		Vector3(0.039,0.952,0),Vector3(0.253,0.986,0)],0.009,0.005,BRASS,METAL)
	for i in 5:
		var p := Vector3(-0.194+i*0.108,0.723+sin(i*2)*0.065,0.018*cos(i*2))
		cord([p,Vector3(p.x,0.892+i*0.024,0)],0.0018,0.0018,GOLD)
		_moth(p,0.293,Color("d7add6"))
	for i in 9:
		var a := Vector3(0.027*i,0.613,0.234+0.011*sin(2*i))
		var b := Vector3(0.027*(i+1),0.613,0.234+0.011*sin(2*i+2))
		quad(a,b,b-Y*0.181,a-Y*0.181,tint(GOLD))
		quad(a,b,b-Z*0.104,a-Z*0.104,tint(GOLD))


# No billboarding. The old illustrations sit on folded linen or a convex
# glass light; the lancets have a full-depth external stone and brass frame.
func _relief(kind: String, width: float) -> void:
	painting = "props/"+kind
	projection = Vector4(1.0/width,1,0.5,1)
	var pane := kind.begins_with("pane_")
	var folds := kind in ["coat","letter","mural"]
	var previous := PackedVector3Array()
	for i in 17:
		var t := i/16.0
		var z := sin(PI*t)*0.052
		if folds:
			z += sin(17.0*t)*0.017
		var p := Vector3(width*(t-0.5),0,z)
		var row := PackedVector3Array([p,p+Y*0.45+Z*0.019,p+Y])
		if i:
			for j in 2:
				quad(previous[j],previous[j+1],row[j+1],row[j],MILK,PAINT,0.61 if pane else 0.19)
		previous = row
	if pane:
		for s: int in [-1,1]:
			var p := X*(width*0.5-0.017)*s
			var line := PackedVector3Array([p,p+Y*0.57])
			for i in range(1,11):
				var t := i/10.0
				line.append(p*(1-t*t)+Y*(0.57+t*0.432))
			cord(line,0.033,0.03,Color("756249"),MATTE,0.0,8)
			for j in line.size():
				line[j] += Z*0.032
			cord(line,0.006,0.006,GOLD,METAL)
		slab(Y*0.014,Vector3(width+0.068,0.053,0.136),BRASS,0.011,METAL)
	elif kind == "coat":
		slab(Vector3(-0.025,0.518,-0.025),Vector3(0.071,1.021,0.056),BARK)
		cord([Vector3(-0.025,0.882,0),Vector3(-0.025,0.868,0.089),Vector3(0.041,0.902,0.086)],0.011,0.008,BRASS,METAL)
	elif kind in ["mural","letter"]:
		for s in [-1,1]:
			slab(X*s*width*0.5+Y*0.5,Vector3(0.036,1.03,0.064),BRASS,0.009,METAL)
			slab(Y*(0.5+s*0.493),Vector3(width,0.031,0.064),BRASS,0.009,METAL)
