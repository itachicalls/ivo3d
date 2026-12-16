extends "hand.gd"
## Walking surface, fascia, undercroft and the marks left by each region.
## Top stone, rim, body, undercut, striations / ornament.

const PALETTES = {
	"conservatory": ["53324a","d5bfa4","432939","402b45","e3af67"],
	"descent": ["483853","cdc1c8","38233e","30213c","9283a4"],
	"glade": ["4c3552","ceb0d1","39203b","281e42","e0c9e2"],
	"tombs": ["493950","bdb4bd","362438","302337","b1907c"],
	"bridge": ["57435c","d6c7bc","442c48","3e294b","abbeb6"],
	"pear": ["41324e","d1dad4","392741","352742","8fe7e0"],
	"weir": ["254347","abaca0","1e3539","202f39","d19c52"],
	"nave": ["284248","b6ab81","22303c","21313a","d19c52"],
	"loft": ["32454c","bbaf84","243840","21313a","edb264"],
	"choir": ["344c4c","bda779","243841","202637","daa556"],
	"ink": ["3e294d","995572","281f3c","221b3b","ed8346"],
	"ribs": ["84505a","edce96","582939","401e32","a32c49"],
	"salt": ["632238","c4767d","401c2b","311929","e4b46c"],
	"nursery": ["a28989","c2b6b7","734635","493445","deb16e"],
	"canopy": ["ba935e","fff0bc","925837","664535","f3cc63"]
}

var region: String
var stone: Color
var rim: Color
var wall: Color
var shadow: Color
var accent: Color


func carve(key: String, extent: Vector2, variation: int) -> ArrayMesh:
	region = key if PALETTES.has(key) else "glade"
	rng.seed = hash([region, extent, variation])
	var palette: Array = PALETTES[region]
	stone = Color(palette[0])
	rim = Color(palette[1])
	wall = Color(palette[2])
	shadow = Color(palette[3])
	accent = Color(palette[4])
	var across := extent.x
	var deep := extent.y
	var natural := region in ["descent","glade","bridge","pear","canopy"]
	# Everything below the thin walking skin retreats into the undercroft.
	# Keep the same planar landing at y=0, including on the moving platforms.
	var foot := minf(0.19,minf(across,deep)*0.12)
	slab(-Y*0.124,Vector3(across,0.208,deep),wall.darkened(0.25),0.005,CLIFF)
	if not natural:
		slab(-Y*0.357,Vector3(across-foot,0.36,deep-foot),shadow,0.059,CLIFF)
		slab(-Y*0.554,Vector3(across-foot*1.6,0.124,deep-foot*1.6),wall,0.039,CLIFF)
	if region in ["descent","glade","pear"]:
		slab(-Y*0.069,Vector3(across,0.138,deep),stone,0.024,SOIL)
	elif region in ["bridge","tombs","weir","loft"]:
		_flags(extent)
	else:
		_courses(extent)
	for i in 4:
		var out := [Z,X,-Z,-X][i] as Vector3
		var along := Y.cross(out)
		var width := across if i%2 == 0 else deep
		var side := out * (deep if i%2 == 0 else across) * 0.5
		var count := clampi(roundi(width / (1.41 if natural else 1.94)),1,48)
		var w := width / count
		var start := side - along*width*0.5
		var end := side + along*width*0.5
		var l := start - Y*0.185
		var r := end - Y*0.185
		if not natural:
			cord([l,r],0.024,0.024,accent,METAL)
			cord([l-Y*0.38-out*foot*0.7,r-Y*0.38-out*foot*0.7],0.014,0.014,accent,METAL)
		for j in count:
			var p := start + along*w*(j+0.5)
			var u := along*w*0.5
			if natural:
				_bank(p,u,out,j,foot)
			else:
				_frieze(p,u,out,j)
				if j%3==1 or count==1:
					_buttress(p,u,out,foot)
	return bake()


# Dress just the broad face and its worn arris. No buried backs or side
# walls per stone. The continuous bed closes the hairline gaps underneath.
func _paver(points: PackedVector2Array, center: Vector2, col: Color) -> void:
	var face := PackedVector3Array()
	var bed := PackedVector3Array()
	# A uniform inset per stone also keeps very short Voronoi edges convex.
	var inset := rng.randf_range(0.012,0.023)
	for pt: Vector2 in points:
		var v := pt.lerp(center,inset)
		face.append(Vector3(v.x,0,v.y))
		bed.append(Vector3(pt.x,-0.026,pt.y))
	sew(bed,face,col.darkened(0.13),GROUND)
	if face.size()==4:
		quad(face[0],face[1],face[2],face[3],col,GROUND)
	else:
		for j in range(2,face.size()):
			tri(face[0],face[j-1],face[j],col,GROUND)


# Clipped, jittered cells in stretched coordinates give the old river beds
# interlocking slabs. The nearest two rings suffice at this jitter bound.
func _flags(extent: Vector2) -> void:
	var cols := clampi(roundi(extent.x/1.68),1,32)
	var rows := clampi(roundi(extent.y/1.19),1,32)
	var step := extent/Vector2(cols,rows)
	var sites := PackedVector2Array()
	for j in rows:
		for i in cols:
			sites.append(Vector2(i+rng.randf_range(0.21,0.79),j+rng.randf_range(0.21,0.79)))
	for j in rows:
		for i in cols:
			var site := sites[i+j*cols]
			var polygon := PackedVector2Array([Vector2.ZERO,Vector2(cols,0),Vector2(cols,rows),Vector2(0,rows)])
			for y in range(maxi(0,j-2),mini(j+3,rows)):
				for x in range(maxi(0,i-2),mini(i+3,cols)):
					if x==i and y==j:
						continue
					var other := sites[x+y*cols]
					var delta := other-site
					var plane := (site+other).dot(delta)*0.5
					var clipped := PackedVector2Array()
					var d0 := polygon[-1].dot(delta)-plane
					for k in polygon.size():
						var d1 := polygon[k].dot(delta)-plane
						if (d0<0.0)!=(d1<0.0):
							clipped.append(polygon[k-1].lerp(polygon[k],d0/(d0-d1)))
						if d1<0.0:
							clipped.append(polygon[k])
						d0 = d1
					polygon = clipped
			for k in polygon.size():
				polygon[k] = polygon[k]*step-extent*0.5
			_paver(polygon,site*step-extent*0.5,tint(stone,0.096))


func _courses(extent: Vector2) -> void:
	var boards := region in ["canopy","nursery"]
	var width := 0.51 if boards else (2.13 if region=="salt" else 1.57)
	var depth := 3.84 if boards else 1.36
	var cols := clampi(roundi(extent.x/width),1,32)
	var x0 := -extent.x*0.5
	for i in cols:
		var sway := rng.randf_range(-0.19,0.19) if i+1<cols else 0.0
		var x1 := extent.x*((i+1+sway)/cols-0.5)
		var rows := clampi(roundi(extent.y/depth*rng.randf_range(0.76,1.24)),1,32)
		var z0 := -extent.y*0.5
		for j in rows:
			var shift := rng.randf_range(-0.28,0.28) if j+1<rows else 0.0
			var z1 := extent.y*((j+1+shift)/rows-0.5)
			var corners := PackedVector2Array([Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)])
			_paver(corners,Vector2(x0+x1,z0+z1)*0.5,tint(stone,0.073))
			z0 = z1
		x0 = x1


func _bank(p: Vector3, u: Vector3, out: Vector3, index: int, foot: float) -> void:
	var high := region == "canopy"
	if not high:
		var drop := rng.randf_range(0.68,1.58)
		_outcrop(p,u,out,foot,drop)
		_outcrop(p+u*rng.randf_range(-0.63,0.63)+out*foot*0.42,u*0.42,out,foot*0.65,drop*0.56)
	# A forked branch dives under the ledge; broken rootlets hang free.
	if high or rng.randf()<0.57:
		var bark := rim.darkened(0.19) if high else wall.lightened(0.13)
		var heel := p-out*foot*2.9-Y*rng.randf_range(0.49,0.86)
		var fork := p-u*0.14-out*foot*0.65-Y*0.37
		cord([heel,fork,p-u*0.56+out*0.038-Y*0.22,p-u-Y*0.108],
			0.143,0.032,bark,MATTE,0.0,7)
		cord([fork,p+u*0.34+out*0.03-Y*0.24,p+u*0.71-Y*0.17,p+u-Y*0.105],
			0.083,0.016,bark.lightened(0.057),MATTE,0.0,6)
		var bud := fork+u*0.24+out*0.16-Y*rng.randf_range(0.25,0.68)
		cord([fork,fork+out*0.18-Y*0.092,bud-u*0.13+Y*0.11,bud],0.023,0.002,accent,MATTE,0.0,4)
		if index%3==0:
			bead(bud,Vector3(0.028,0.048,0.028),GOLD if high else ICE,GLASS,0.39,6)
	# Tufts grow outside the landing rectangle, never in the runway.
	var perch := p + u*rng.randf_range(-0.81,0.81) - out*0.033
	for k in rng.randi_range(4,10):
		var root := perch + u*rng.randf_range(-0.22,0.22) - Y*0.034
		var peak := root + Y*rng.randf_range(0.062,0.195) + u*rng.randf_range(-0.17,0.17)
		var fold := root.lerp(peak,0.44)+out*0.029
		tri(root-u*0.03,fold,peak,tint(accent,0.22))
		tri(root+u*0.03,peak,fold,tint(rim,0.2))


func _outcrop(p: Vector3, u: Vector3, out: Vector3, foot: float, drop: float) -> void:
	var drift := u*rng.randf_range(-0.52,0.52)-out*foot*1.86
	var rock := tint(wall.lightened(0.087),0.19)
	var prev := PackedVector3Array()
	var offset := rng.randf_range(-0.4,0.4)
	for ring: Vector2 in [Vector2(0.025,0.91),Vector2(0.23,1.29),Vector2(0.54,0.98),Vector2(0.93,0.32)]:
		var center := p - out*foot*0.68 + (drift-Y*drop)*ring.x
		var row := circle(center,u*ring.y,out*foot*1.75*ring.y,7,offset+ring.x*0.33)
		for j in row.size():
			row[j] += out*foot*rng.randf_range(-0.21,0.21)-Y*drop*rng.randf_range(0.0,0.14)
		if prev.is_empty():
			for j in row.size():
				tri(center,row[j-1],row[j],rock,CLIFF)
		else:
			sew(prev,row,rock.lerp(shadow,ring.x),CLIFF)
		prev = row
	for j in prev.size():
		tri(prev[j-1],prev[j],p+drift-Y*drop*1.09,shadow,CLIFF)


func _buttress(p: Vector3, u: Vector3, out: Vector3, foot: float) -> void:
	var base := p-out*foot*1.64
	var aviary := region in ["weir","nave","loft","choir"]
	var ivory := region in ["ribs","nursery"]
	var stonework := rim.darkened(0.18) if ivory else wall.lightened(0.09)
	var drop := rng.randf_range(1.32,2.24) if aviary else rng.randf_range(1.13,1.58)
	var r := minf(foot*1.57,u.length()*0.42)
	turn(base,[Vector2(-drop,0.0),Vector2(-drop+0.09,r*0.49),Vector2(-0.84,r*0.56),
		Vector2(-0.72,r),Vector2(-0.61,r),Vector2(-0.54,r*1.19)],stonework,MATTE,0.0,9)
	for s: int in [-1,1]:
		var brace := PackedVector3Array([base-Y*0.99,base+u*s*0.17-Y*0.76,p+u*s*0.54-out*foot-Y*0.61,
			p+u*s*0.94-out*foot-Y*0.53])
		cord(brace,r*0.42,r*0.19,stonework,MATTE,0.0,6)
	if aviary:
		hoop(base-Y*0.69,X*r,Z*r,0.024,accent,METAL,0.0,10)


func _frieze(p: Vector3, u: Vector3, out: Vector3, index: int) -> void:
	var a := p - Y*0.39
	var span := u.abs()*1.93 + Y*0.276 + out.abs()*0.09
	var mount := a - out*0.035
	slab(mount,span,tint(wall),0.022)
	match region:
		"ribs", "nursery":
			slab(a,span*0.73,wall.lightened(0.094),0.019)
			slab(a+out*0.04,u.abs()*0.51+Y*0.081+out.abs()*0.015,accent if region=="nursery" else BRASS,0.004,METAL)
			bead(a+out*0.072-Y*0.062,Vector3.ONE*0.036,GOLD,METAL,0.0,8)
			if region == "ribs":
				turn(a+u,[Vector2(-0.34,0.032),Vector2(-0.21,0.135),Vector2(-0.09,0.079),
					Vector2(0.09,0.074),Vector2(0.21,0.157)],rim,MATTE,0.0,8)
				cord([a-u*0.79,a-u*0.39-Y*0.16,a+u*0.29-Y*0.22,a+u*0.83+Y*0.08],0.026,0.008,accent)
		"salt":
			for k in 3:
				var path := PackedVector3Array()
				for i in 9:
					var t := i/8.0
					path.append(a+u*(2*t-1)-Y*(0.13+sin(t*PI)*(0.34+0.057*k))+out*0.016*k)
				cord(path,0.061,0.061,Color("9c264e") if k<2 else BRASS,MATTE if k<2 else METAL,0.0,5)
			bead(a-Y*0.23,Vector3(0.088,0.042,0.088),FLAME,GLASS,1.16)
			cord([p+u*0.56-Y*0.092,p+u*0.56-Y*0.43],0.038,0.001,MILK,GLASS)
		"ink":
			var start := a + Y*0.21 + u*0.47 + out*0.024
			var end := start - Y*rng.randf_range(0.27,0.77)
			cord([start,start-Y*0.08,end],0.044,0.011,accent,METAL,0.29)
			bead(end,Vector3(0.027,0.05,0.027),accent,METAL,0.45,8)
		_:
			var aviary := region in ["weir","nave","loft","choir"]
			hoop(a+out*0.017,u*0.16,Y*0.121,0.016,accent,METAL,0.0,10)
			bead(a+out*0.019,Vector3(0.053,0.085,0.053),accent,METAL,0.09,6)
			for side in [-1,1]:
				cord([a+u*0.16*side,a+u*0.47*side+Y*0.073,a+u*0.72*side-Y*0.048,
					a+u*0.85*side+Y*0.036],0.019,0.004,accent,METAL)
			if aviary and index % 2 == 0:
				for i in 3:
					hoop(a-Y*(0.179+i*0.121), (out if i%2 else u.normalized())*0.041,
						Y*0.081,0.012,BRASS,METAL,0.0,7)
