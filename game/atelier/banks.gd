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
	var inset := minf(0.12, minf(across, deep)*0.11)
	var natural := region in ["descent","glade","bridge","pear","canopy"]
	# Shadow bed behind the joints, then individually dressed capstones.
	slab(-Y*0.165, Vector3(across,0.25,deep), wall, 0.051)
	if region != "canopy":
		slab(-Y*0.416, Vector3(across-inset,0.38,deep-inset), shadow, 0.067)
		slab(-Y*0.59, Vector3(across-inset*0.56,0.095,deep-inset*0.56), wall, 0.025)
	var cols := clampi(roundi(across / 1.44), 1, 32)
	var rows := clampi(roundi(deep / 1.18), 1, 32)
	var soil := region in ["descent","glade","pear"]
	if soil:
		# A continuous bed of root felt, not a masonry grid.
		cols = 1
		rows = 1
	var step_x := across / cols
	var step_z := deep / rows
	for j in rows:
		var x := -0.5 * across
		var z := (j + 0.5)*step_z - deep*0.5
		for i in cols:
			var x1 := -0.5*across + step_x*(i+1)
			if i < cols-1:
				x1 += step_x * rng.randf_range(-0.23,0.23)
			var c := tint(stone,0.082)
			slab(Vector3((x+x1)*0.5,-0.082,z),Vector3(x1-x,0.164,step_z),c,0.023,8 if soil else GROUND)
			x = x1
	for i in 4:
		var out := [Z,X,-Z,-X][i] as Vector3
		var along := Y.cross(out)
		var width := across if i%2 == 0 else deep
		var side := out * (deep if i%2 == 0 else across) * 0.5
		var count := clampi(roundi(width / (1.26 if natural else 1.72)),1,48)
		var w := width / count
		var start := side - along*width*0.5
		var end := side + along*width*0.5
		var l := start - Y*0.185
		var r := end - Y*0.185
		cord([l,r],0.032,0.032,rim if natural else accent,MATTE if natural else METAL)
		if not natural:
			cord([l-Y*0.38,r-Y*0.38],0.014,0.014,accent,METAL)
			var band := out*0.095 + Y*0.002
			cord([start+along*0.095-band,end-along*0.095-band],0.008,0.008,accent,METAL)
		for j in count:
			var p := start + along*w*(j+0.5)
			var u := along*w*0.5
			if natural:
				_bank(p,u,out,j)
			else:
				_frieze(p,u,out,j)
	return bake()


func _bank(p: Vector3, u: Vector3, out: Vector3, index: int) -> void:
	var high := region == "canopy"
	if not high:
		# Split, downturned corbels taper into purple shale.
		var tip := p - Y*rng.randf_range(0.67,1.12) - out*0.25 + u*rng.randf_range(-0.45,0.45)
		var corners := PackedVector3Array([p-u-Y*0.126,p+u-Y*0.126,
			p+u-out*0.31-Y*0.21,p-u-out*0.31-Y*0.21])
		var broken := PackedVector3Array()
		for corner in corners:
			broken.append(corner.lerp(tip,rng.randf_range(0.21,0.49)) + out*0.08)
		sew(corners, broken, tint(wall,0.18))
		for i in 4:
			tri(broken[i-1],broken[i],tip,tint(shadow.lightened(0.07),0.23))
		if index%3 == 0:
			bead(p-Y*0.32+out*0.031,Vector3.ONE*0.048,ICE if index%2 else GOLD,GLASS,0.39,6)
	# Two interweaving strands with a loose, fine end below the lip.
	var depth := rng.randf_range(0.18,0.39)
	for k in (2 if high else 1):
		var path := PackedVector3Array()
		for i in 9:
			var t := i / 8.0
			var drop := 0.135 + sin(PI*t)*depth + 0.085*sin(TAU*t+k*PI)
			path.append(p + u*(2.0*t-1.0) - Y*drop + out*0.052*cos(TAU*t+k*PI))
		cord(path,0.075 if high else 0.043,0.026,rim.darkened(0.13) if high else wall.lightened(0.105))
		var a := path[5]
		cord([a,a+u*0.24-Y*0.11,a-u*0.04-Y*0.27,a+u*0.22-Y*depth*1.53],0.02,0.002,accent)
	# Tufts grow outside the landing rectangle, never in the runway.
	var perch := p + u*rng.randf_range(-0.81,0.81) - out*0.033
	for k in 7:
		var root := perch + u*rng.randf_range(-0.22,0.22) - Y*0.034
		var peak := root + Y*rng.randf_range(0.062,0.195) + u*rng.randf_range(-0.17,0.17)
		tri(root-u*0.023,root+u*0.023,peak,tint(accent,0.23))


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
				cord(path,0.061,0.061,Color("9c264e") if k<2 else BRASS)
			bead(a-Y*0.23,Vector3(0.088,0.042,0.088),FLAME,GLASS,1.16)
			cord([p+u*0.56-Y*0.092,p+u*0.56-Y*0.43],0.038,0.001,MILK,GLASS)
		"ink":
			var start := a + Y*0.21 + u*0.47 + out*0.024
			var end := start - Y*rng.randf_range(0.27,0.77)
			cord([start,start-Y*0.08,end],0.044,0.011,accent,METAL,0.29)
			bead(end,Vector3(0.027,0.05,0.027),accent,METAL,0.45,8)
		_:
			var aviary := region in ["weir","nave","loft","choir"]
			hoop(a+out*0.017,u*0.16,Y*0.121,0.016,accent,METAL,0.0,12)
			bead(a+out*0.019,Vector3(0.053,0.085,0.053),accent,METAL,0.09,8)
			for side in [-1,1]:
				cord([a+u*0.16*side,a+u*0.47*side+Y*0.073,a+u*0.72*side-Y*0.048,
					a+u*0.85*side+Y*0.036],0.019,0.004,accent,METAL)
			if aviary and index % 2 == 0:
				for i in 4:
					hoop(a-Y*(0.26+i*0.104), (out if i%2 else u.normalized())*0.041,
						Y*0.073,0.012,BRASS,METAL,0.0,8)
