extends Node3D
## Spoken: the last light carried by hand becomes ordinary sunlight.

const Brush = preload("res://scenery/brush.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("dfaa61")
const FLAX := Color("ffde97")
const BARK := Color("533445")
const EYE := Vector3(1.48, 1.64, -2.35)
const COAT := Vector3(0.71, 0.026, 0.62)

var film
var take: String
var rng := RandomNumberGenerator.new()
var surface: ShaderMaterial
var sky_paint: ShaderMaterial
var keeper
var lid: Node3D
var iris: ShaderMaterial
var voice: MultiMesh
var breath: OmniLight3D
var lamps: Array[Node3D] = []
var wicks: Array[ShaderMaterial] = []
var pools: Array[OmniLight3D] = []
var children: Array[Node3D] = []
var heads: Array[Node3D] = []
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var mask: Node3D
var lapels: Array[Node3D] = []
var sounded := -1


func _paint(code: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = code
	return paint


func _piece(parent: Node3D, brush: Brush, at := Vector3.ZERO, paint := surface) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = brush.bake()
	item.material_override = paint
	parent.add_child(item)
	item.position = at
	return item


func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot


func _batch(mesh: Mesh, count: int, paint: Material) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return batch


func build(s, key: String) -> void:
	film = s
	take = key
	rng.seed = 710
	# UV2 carries heat and flexibility. Everything, including wind and clouds,
	# runs off the film clock so that a paused shot is completely still.
	surface = _paint("""
shader_type spatial;
render_mode cull_disabled;
uniform float seconds;
uniform float flame = 1.;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex(){
	local=VERTEX;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wave=sin(dot(p.xz,vec2(2.1,1.4))-seconds*2.3)+.42*sin(p.x*5.1+seconds*3.2);
	float flex=max(0.,UV2.y);
	VERTEX.xz+=flex*vec2(.053*wave,.021*sin(p.z*2.3+seconds*1.7));
}
void fragment(){
	vec3 c=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
	float g=texture(grain,local.xy*1.76+local.z*vec2(.78,2.6)).b;
	float rim=pow(clamp(1.-abs(dot(VIEW,NORMAL)),0.,1.),3.);
	float heat=clamp(UV2.x,0.,3.2);
	ALBEDO=c*(.68+g*.65);
	ROUGHNESS=.79-.38*min(1.,heat);
	EMISSION=c*(heat*flame+rim*.12);
	if(heat>1.){ ALBEDO*=.105+.3*flame; }
	if(UV2.y>0.) {
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(0.,.88,0.));
		BACKLIGHT=c*vec3(.38,.35,.21);
		SPECULAR=.08;
	}
}
""")
	surface.set_shader_parameter("grain", preload("res://atelier/heartwood.png"))
	film.environment.glow_enabled = film.fine
	film.environment.glow_intensity = 0.64
	film.environment.glow_bloom = 0.016
	film.environment.tonemap_exposure = .92
	film.sun.directional_shadow_max_distance = 15.0
	film.sun.shadow_normal_bias = 1.42
	_sky()
	match take:
		"end_voice": _summit()
		"end_dawn":
			_field()
			_orchard()
		"end_children":
			_field()
			_folded_coat()
			_child(false)
			_child(true)


func _sky() -> void:
	film.sky("3a6291","ffdca6","efb28a",0.025)
	film.environment.fog_light_energy = .43
	film.environment.fog_sky_affect = .035
	sky_paint = _paint("""
shader_type sky;
uniform float seconds;
uniform float morning;
uniform bool night;
uniform vec3 sunrise;
float hash(vec2 p) {
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
	vec2 a=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(a), hash(a+vec2(1,0)),f.x),
		mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
void sky(){
	vec3 d=EYEDIR;
	vec2 p=d.xy*vec2(4.,11.)+vec2(seconds*.012,d.x*.74);
	p.y+=noise(p*.8)*.66;
	float n=0.;
	float a=.53;
	for(int i=0;i<6;i++){
		n+=noise(p)*a;
		p=mat2(vec2(1.86,-.94),vec2(.94,1.86))*p;
		a*=.5;
	}
	float h=max(0.,d.y);
	float dist=length(d-normalize(sunrise));
	vec3 blue=mix(vec3(.012,.011,.053),vec3(.081,.28,.56),morning);
	vec3 peach=mix(vec3(.37,.081,.07),vec3(1.38,.54,.32),morning);
	vec3 color=mix(peach,blue,smoothstep(.0,.2,h));
	float haze=exp(-dist*8.);
	color=mix(color,vec3(1.55,.61,.3)*(.25+morning*.75),smoothstep(.5,.78,n)*.7);
	color+=vec3(2.3,1.1,.37)*haze*(.14+morning)*(.5+n);
	color+=vec3(11.,8.,4.)*(1.-smoothstep(.016,.019,dist));
	if(night){
		color=mix(vec3(.002,.005,.021),vec3(.077,.124,.263),n*n);
		color+=vec3(.64,.28,.05)*smoothstep(.38,.85,n)*exp(-abs(d.y+.23)*5.);
	}
	COLOR=color;
}
""")
	sky_paint.set_shader_parameter("night", take == "end_voice")
	film.environment.sky.sky_material = sky_paint


func sample(dt: float, t: float, beat: int, age: float) -> void:
	surface.set_shader_parameter("seconds", t)
	sky_paint.set_shader_parameter("seconds", t)
	var p := smoothstep(0.0, 3.55, age)
	match take:
		"end_voice": _speak(dt, t, beat, age, p)
		"end_dawn": _sunrise(t, beat, age, p)
		"end_children": _learn(t, beat, age, p)


# A convex cornea with the lids following its exact boundary. Stretching
# the aperture reveals the iris; the iris itself does not stretch.
func _summit() -> void:
	film.key("ffce8c", 2.7, Vector3(3,4,-2))
	film.fill("9bb2d6",0.64)
	film.environment.fog_density = 0.019
	film.environment.fog_light_color = Color("776484")
	keeper = film.keeper(Vector3(-0.72,0,0),-1.99)
	breath = film.light(Vector3.ZERO,"ffcb74",0.0,1.15)
	film.light(Vector3(-1.5,2.1,1.0),"bbd2ff",0.8,3.0)
	var roots := Brush.new()
	for i in 36:
		var a := TAU*i/36.0
		var start := Vector3(-0.72,-0.24,0)
		var ray := X.rotated(Y,a)
		var end := ray*(2.8+sin(9*a)*0.59)
		roots.tube([start,start+ray*0.7,start+ray*1.3-Y*0.13,start+end-Y*(1.8+sin(a*7)),start+end*1.6-Y*4],
			[0.24,0.239,0.204,0.097,0.008],BARK.lightened(rng.randf()*0.12),12)
	for i in 52:
		var thread := PackedVector3Array()
		var side := -1 if i%2 else 1
		for j in 81:
			var a := PI*j/80.0+.18*sin(i*.71)
			var x := cos(a)*(2.24+i*.072)
			var y := side*((.99+i*.042)*sin(a)+.058*sin(a*6.+i*.4)+.15*cos(a*4+i*.13))
			thread.append(EYE+Vector3(x,y,-.49-i*.052))
		roots.wire(thread,.008 if i%5 else .028,GOLD if i%5 else BARK,.22)
	_piece(self,roots)
	lid = _pivot(self,EYE)
	var shell := Brush.new()
	var lashes := Brush.new()
	for i in 97:
		var u := i/48.0-1.0
		var w := 1.0-u*u
		for j in 33:
			var v := j/16.0-1.0
			var point := Vector3(1.94*u,0.84*v*w,0.39*w*(1-v*v))
			var k := shell.vertices.size()
			shell.vertices.append(point)
			shell.normals.append(Vector3(0.4*u,0.94*v,1).normalized())
			shell.pigments.append(Color.WHITE)
			shell.finish.append(Vector2(u,v))
			if i*j>0:
				shell._quad(k-34,k-33,k,k-1)
			if j==0 or j==32:
				var tip := Vector3(u*0.13,v*w*(0.14+rng.randf()*0.11),0.12)
				lashes.tube([point,point+Z*0.067,point+tip],[0.016,0.009,0.001],GOLD,5,0.53)
	for sign_y in [-1,1]:
		var arc := PackedVector3Array()
		for i in 97:
			var u := i/48.0-1.0
			arc.append(Vector3(u*1.94,sign_y*0.84*(1-u*u),0))
		lashes.wire(arc,0.043,GOLD,0.42,12)
	_piece(lid,lashes)
	iris = _paint("""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float opening;
uniform float pupil;
uniform vec2 gaze;
varying vec2 pos;
void vertex(){pos=VERTEX.xy*vec2(1.,opening);}
void fragment(){
	vec2 p=(pos-gaze)/.695;
	float r=length(p);
	float a=atan(p.y,p.x);
	float warp=sin(a*17.+r*5.)+sin(a*34.-r*7.)+sin(r*33.+a*9.)*.37;
	float fibers=.25*sin(91.*a+7.*r+warp)+.18*sin(147.*a-15.*r+warp)+.15*sin(213.*a+sin(a*29.)*5.);
	fibers+=.12*sin(31.*a+warp)+.11*warp;
	float ring=smoothstep(.18,.7,r)*smoothstep(.0,.18,1.-r);
	vec3 c=mix(vec3(.005,.018,.045),vec3(.11,.38,.45),ring*(.82+fibers));
	c+=vec3(.87,.43,.086)*(1.-smoothstep(.31,.71,r))*(.7+fibers);
	c=mix(vec3(.002,.006,.014),c,smoothstep(pupil,pupil+.025,r));
	c=mix(c,vec3(1.1,.82,.5)*(1.-.83*abs(UV2.x)),smoothstep(.96,1.045,r+.014*warp));
	c*=1.-.84*pow(abs(UV2.y),2.);
	c+=vec3(2.1,2.,1.7)*exp(-length(p-vec2(-.27,.32))*26.);
	c+=vec3(.22,.38,.56)*exp(-abs(p.y-.55+.28*p.x*p.x)*14.)*exp(-p.x*p.x*2.);
	ALBEDO=c;
}
""")
	_piece(lid,shell,Vector3.ZERO,iris)
	var spark := SphereMesh.new()
	spark.radial_segments = 8
	spark.rings = 4
	voice = _batch(spark,156,film.dye("ffd17c",0.35,0.0,6.0))


func _speak(dt: float, t: float, beat: int, age: float, p: float) -> void:
	var naming := beat == 1
	var opening := 0.046+0.954*smoothstep(0.22,2.9,age) if not naming else 1.0
	var exhale := smoothstep(0.25,1.74,age) if naming else 0.0
	lid.scale.y = opening
	iris.set_shader_parameter("opening",opening)
	iris.set_shader_parameter("pupil",0.43-0.164*exhale+0.018*sin(t*1.69))
	iris.set_shader_parameter("gaze",Vector2(-0.12-0.19*exhale,-0.037+0.013*sin(t*1.31)))
	keeper.perform(dt,"offer" if naming else "receive",0.12+0.88*smoothstep(0.14,2.6,age))
	var throat: Vector3 = keeper.position+Vector3(0.135,1.343,0.08)
	var pulse := sin(PI*p)
	breath.position = throat+Z*0.16
	breath.light_energy = 0.055+0.42*pulse
	if sounded != beat and age>0.84:
		film.cue("seed" if not naming else "birth")
		sounded = beat
	for i in voice.instance_count:
		var a := i*2.39996+t*1.6
		var u := clampf((age-i*0.008)*0.49,0.0,1.0)
		if naming:
			u = 1.0-u
		var r := 0.21*sin(PI*u)
		var point := (EYE+Z*0.47).lerp(throat,u)
		point += Vector3(sin(a),cos(a)+sin(5*u),sin(a*2))*r
		var scale_f := maxf(0.00001,0.021*sin(PI*u)*(1.0+0.55*cos(a)))
		if i<34:
			point = Vector3(2.4*sin(i*7.74+t*.045),1.1+1.37*cos(i*3.4+t*.13),-0.68+sin(i))
			scale_f = 0.006+0.004*sin(a)
		voice.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_f),point))
	if naming:
		film.look(Vector3(-0.39+p*.23,1.3,2.19-.19*p),Vector3(-.13,1.24,-.08),33.0,2.24,.095)
	else:
		film.look(Vector3(.1-.22*p,1.2+.16*p,4.09-.43*p),Vector3(.06,1.07,-.1),35.0,4.52,.062)


# A single wind field carries through the orchard and the last three cuts.
func _field() -> void:
	var soil := PlaneMesh.new()
	soil.size = Vector2(180,160)
	film.place(soil,film.dye("424e32",1.0),Vector3(0,-0.012,-70))
	var hill := SphereMesh.new()
	var ridge = film.dye("525777")
	for i in 23:
		var x := float(i-11)*5.2
		var rock = film.place(hill,ridge,Vector3(x,-1.0,-38-rng.randf()*16))
		rock.scale = Vector3(21,3.2+1.26*sin(i*.63)+rng.randf()*1.3,16)
	var hedge := _batch(hill,170,film.dye("303238"))
	for i in 170:
		var scale_f := Vector3(1.7,.6+rng.randf()*1.7,1.8)
		hedge.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale_f),Vector3(i*.38-32,0,-26-rng.randf()*3)))
	var tuft := Brush.new()
	for i in 48:
		var base := Vector3(rng.randf()-.5,0,rng.randf()-.5)*.35
		var length := rng.randf_range(.055,.16)
		var shoot := Vector3(rng.randf_range(-.05,.08),length,rng.randf_range(-.06,.06))
		var hue := Color("2f593e").lerp(Color("ad9040"),rng.randf())
		tuft.blade(base,shoot,X.rotated(Y,i*2.4)*.006,hue,0.028,length*3.4)
		if i%17==0:
			tuft.blade(base+shoot,shoot*.26,X*.004,FLAX,.22,length*3.4)
	var grass := _batch(tuft.bake(),2240,surface)
	for i in grass.instance_count:
		var far := i>1380
		var d := rng.randf_range(-3.1,2.8) if not far else rng.randf_range(-20,-2.8)
		var x := rng.randf_range(-3.6,3.6) if not far else rng.randf_range(-14,14)
		var size := rng.randf_range(.62,1.63)
		var width := 1.0 if not far else 2.3
		if Vector2(x-COAT.x,d-COAT.z).length()<.53:
			size *= .31
		var basis := Basis(Y,i*2.4).scaled(Vector3(width,size,width))
		grass.set_instance_transform(i,Transform3D(basis,Vector3(x,0,d)))
	var bloom := Brush.new()
	bloom.tube([Vector3.ZERO,Y*.094,Y*.162+X*.017],[.002,.0015,.001],Color("48623b"),4,0,.38)
	for j in 7:
		var ray := X.rotated(Y,TAU*j/7)
		bloom.blade(Y*.162+X*.017,ray*.018+Y*.005,ray.cross(Y)*.006,Color("fff0ce"),.17,0)
	bloom.bead(Y*.164+X*.017,.005,.005,GOLD,.24)
	# Move the flower heads with the top of the stem, not independently.
	for i in range(12,bloom.finish.size()):
		bloom.finish[i] = Vector2(bloom.finish[i].x,.38)
	var flowers := _batch(bloom.bake(),133,surface)
	for i in 133:
		var at := Vector3(3.3*sin(i*53.63),0,-2.1+3.54*cos(i*7.877))
		flowers.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(1.+.26*sin(i))),at))


func _orchard() -> void:
	var tree := Brush.new()
	tree.tube([Y*-.32,Y*.49,X*-.19+Y*1.28,X*.023+Y*2.12,Y*3.5],
		[.56,.32,.26,.21,.06],BARK,16,0,-2)
	for i in 10:
		var dir := X.rotated(Y,i*2.4)
		tree.tube([Y*.76,dir*.32+Y*.19,dir*.83,dir*1.6-Y*.07],[.18,.21,.105,.01],BARK,10)
		var crown := dir*rng.randf_range(1.47,2.4)+Y*rng.randf_range(2.73,3.65)
		tree.tube([Y*1.38-X*.15,Y*1.97+dir*.36,crown*.79,crown,crown+Y*.65],
			[.185,.156,.09,.055,.007],BARK,12,0,-2)
		for j in 6:
			var twig := X.rotated(Y,j*2.4)*.78
			tree.tube([crown*.8,crown+twig*.48,crown+twig+Y*.42],[.045,.019,.004],BARK,6)
		for j in 75:
			var tip := crown+Vector3(rng.randf()-.5,rng.randf()*.54,rng.randf()-.5)*1.76
			var shoot := Vector3(sin(j),-.63,cos(j))*.26
			tree.blade(tip,shoot,shoot.cross(Y)*.34,Color("465638").lerp(Color("b77b41"),rng.randf()),.015,.52)
	# Brass cages, opaline glass and a separate light for the nearest grass.
	var cage := Brush.new()
	cage.wire([Y*1.87,Y*.28],.009,GOLD)
	for i in 8:
		var ray := X.rotated(Y,i*PI/4)
		cage.wire([Y*.28,Y*.156+ray*.07,ray*.164,ray*.18-Y*.105,ray*.128-Y*.22,Y*-.27],.007,GOLD,.08)
	cage.hoop(Y*.197,X*.071,Z*.071,.019,GOLD,.09,24)
	cage.hoop(Y*-.225,X*.118,Z*.118,.015,GOLD,.09,24)
	cage.bead(-Y*.28,.031,.058,GOLD)
	var glass := Brush.new()
	glass.tube([Y*.218,Y*.14,Y*.074,Y*.014,Y*-.056,Y*-.135,Y*-.208,Y*-.248,Y*-.25],
		[.017,.059,.098,.141,.165,.157,.11,.051,.003],Color("ff9d32"),28,2.25)
	var tree_mesh := tree.bake()
	var cage_mesh := cage.bake()
	var bulb := glass.bake()
	for i in 7:
		var at := Vector3(-2.41+.32*sin(i),0,-.59-3.74*i)
		film.place(tree_mesh,surface,at)
		for j in 2:
			var lamp := _pivot(self,at+Vector3(1.69-j*.81,1.59+j*.48+sin(i*2.6)*.23,.34-j*.12))
			var heat := surface.duplicate() as ShaderMaterial
			for mesh in [cage_mesh,bulb]:
				var item := MeshInstance3D.new()
				item.mesh = mesh
				item.material_override = surface if mesh==cage_mesh else heat
				lamp.add_child(item)
			lamps.append(lamp)
			wicks.append(heat)
			if i<3:
				pools.append(film.light(lamp.position-Y*.22,"ff9c37",1.6,3.6))


func _sunrise(t: float, beat: int, age: float, p: float) -> void:
	var dawn := p if beat==0 else 1.0
	var sun := Vector3(.23,-.022+.127*dawn,-1)
	sky_paint.set_shader_parameter("sunrise",sun)
	sky_paint.set_shader_parameter("morning",dawn*.79)
	film.key("ffbe71",.32+3.15*dawn,Vector3(.23,.06+.14*dawn,-1))
	film.fill("c3bbdc",.29+.48*dawn)
	film.environment.fog_density = .027+.012*(1.-dawn)
	film.environment.fog_light_color = Color("745669").lerp(Color("e9a273"),dawn)
	for i in lamps.size():
		var flicker := .96+.04*sin(t*5+i)
		# Let the procession accelerate out of the distance, then leave time
		# to see each of the nearest three glasses lose its flame.
		var delay := 3.08*pow(1.-float(i)/(lamps.size()-1),2.45)
		var dim := 1.0-smoothstep(0.,.32,age-delay) if beat==1 else 1.0
		wicks[i].set_shader_parameter("flame",dim*flicker)
		if i<pools.size():
			pools[i].light_energy = 1.74*dim*flicker
		lamps[i].rotation.z = .042*sin(1.41*t+i)
	if beat==0:
		film.look(Vector3(-.26+.16*p,.55+.54*p,3.71-.48*p),Vector3(.03,1.23,-.85),37.0,5.7,.09)
	else:
		film.look(Vector3(.15-.16*p,1.4,2.76-.4*p),Vector3(-.86,1.55,-1.22),34.0,5.55-2.42*p,.115)


func _folded_coat() -> void:
	var cloth := Brush.new()
	var wool := Color("342c48")
	# Broad compressed folds, with both sleeves brought across the front.
	for i in 3:
		var y := i*.022
		cloth.tube([Vector3(0,y,-.34),Vector3(0,y,-.29),Vector3(0,y,-.09),Vector3(0,y,.22),Vector3(0,y,.32),Vector3(0,y,.34)],
			[.03,.21,.252,.291,.278,.011],wool.lightened(.024*i),32)
	var folded := _piece(self,cloth,COAT)
	folded.scale.y = .24
	folded.rotation.y = -.33
	var trim := Brush.new()
	for side in [-1,1]:
		var a := Vector3(side*.158,.06,-.201)
		var b := Vector3(side*.222,.071,.103)
		var c := Vector3(side*.049,.124,.048)
		var cuff := Vector3(side*.089,.122,.061)
		trim.tube([a,a+X*.046*side+Z*.072,a+X*.052*side+Z*.17,b,b-X*side*.036+Y*.023,cuff,c,c-X*.013*side],
			[.034,.058,.065,.064,.062,.049,.05,.003],wool.lightened(.057),24)
		for hem in [cuff,c]:
			trim.hoop(hem,Y*.05,Vector3(-side*.015,0,.049),.0035,GOLD,.08,28)
		trim.bead(cuff+Y*.049,.009,.005,GOLD,.25,true,12)
		var collar := Brush.new()
		var shoulder := Vector3(side*.105,.064,-.243)
		var fold := Vector3(-side*.061,.043,.057)
		var edge := Vector3(-side*.105,.013,.156)
		collar.tube([Vector3.ZERO,fold*.47,fold,edge],[.031,.042,.036,.002],wool.lightened(.12),22)
		collar.wire([Y*.031,fold*.47+Y*.041,fold+Y*.036,edge+Y*.003],.004,GOLD,.06)
		lapels.append(_piece(self,collar,COAT+shoulder.rotated(Y,-.33)))
		trim.wire([Vector3(.244*side,.043,.176),Vector3(.215*side,.055,.282),Vector3(.121*side,.073,.29),Vector3(0,.082,.294)],.003,GOLD)
		for j in 2:
			var center := Vector3(.105*side,.078,.226)+Vector3(.076*side,.051,-.254)*j
			for wing in [-1,1]:
				trim.blade(center,X*wing*.047-Z*.034,Z*.017,GOLD,.15,0)
				trim.blade(center,X*wing*.031+Z*.022,Z*.013,FLAX,.12,0)
	trim.wire([Vector3(-.092,.066,-.263),Vector3(0,.093,-.296),Vector3(.092,.066,-.263)],.024,wool.lightened(.09),0,16)
	trim.wire([Vector3(0,.072,-.144),Vector3(0,.083,.103),Vector3(0,.084,.286)],.005,wool.darkened(.54))
	for i in 5:
		trim.bead(Vector3(0,.09,-.104+i*.078),.014,.009,GOLD,.22,true,12)
	_piece(self,trim,COAT).rotation.y = -.33


# Seen from behind in ordinary clothes. Keep the children's inside hands
# on the same arc, including when they walk away from the folded coat.
func _child(long_hair: bool) -> void:
	var child := _pivot(self,Vector3.ZERO)
	children.append(child)
	var linen := Color("623d53") if long_hair else Color("dbc29a")
	var skin := Color("b57950")
	var hair := Color("271c21") if long_hair else Color("553222")
	var body := Brush.new()
	var hem := .349 if long_hair else .51
	var radius := .207 if long_hair else .146
	body.tube([Y*(hem-.007),Y*hem,Y*(hem+.025),Y*.573,Y*.64,Y*.71,Y*.798,Y*.828,
		Y*.851,Y*.872,Y*.893,Y*.903],
		[.017,radius,radius*.98,.143,.127,.119,.136,.143,.14,.124,.084,.052],linen,40)
	body.hoop(Y*(hem+.016),X*radius,Z*radius,.004,GOLD,.05,48)
	body.hoop(Y*.866,X*.14,Z*.14,.013,linen.lightened(.13),.0,36)
	for j in 19:
		var a := j*TAU/19.
		var dir := X.rotated(Y,a)
		var fold := dir.rotated(Y,.09*sin(a*3.))
		body.tube([Y*.779+dir*.118,Y*.65+fold*.123,Y*lerpf(hem,.65,.42)+dir*lerpf(radius,.123,.42),
			Y*(hem+.024)+fold*(radius-.005),Y*(hem+.007)+fold*radius],
			[.001,.008,.011,.012,.004],linen.darkened(.052),12)
	if long_hair:
		body.hoop(Y*.671,X*.129,Z*.129,.009,Color("392339"),.05,48)
		for side in [-1,1]:
			body.hoop(Y*.672+X*.031*side+Z*.131,X*.031,Y*.017,.008,GOLD,.04,24)
			body.wire([Y*.669+Z*.132,Y*.621+Z*.149+X*.013*side,Y*.559+Z*.152+X*.032*side],.007,GOLD)
	else:
		for i in 4:
			body.bead(Y*(.791-.044*i)+Z*.129,.006,.006,GOLD,.16,true,10)
	body.tube([Y*.866,Y*.996],[.067,.059],skin,20)
	_piece(child,body).scale.z = .72
	var head := Brush.new()
	head.bead(Y*.115,.115,.153,skin,0,false,28)
	head.bead(Y*.16+Z*.014,.129,.138,hair,0,false,28)
	for j in 112:
		var a := j*2.4
		var dir := X.rotated(Y,a)
		var fall := rng.randf_range(.18,.31) if long_hair and dir.z>-.56 else rng.randf_range(.034,.089)
		var color := hair.lightened(rng.randf()*.069)
		var end := dir*.128+Y*(.116-fall)+Z*.036
		var curl := X*sin(a*13.)*.024+Z*cos(a*7.)*.014
		head.tube([Y*.279,Y*.253+dir*.097+curl*.45,Y*.181+dir*.129+Z*.018,
			dir*.128+Y*(.14-fall*.42)+Z*.034+curl,end+X*.012,end+curl-Y*.018],
			[.01,.018,.017,.013,.006,.001],color,6,0,.25 if long_hair else .037)
	heads.append(_piece(child,head,Y*.898))
	for side in [-1,1]:
		var leg := Brush.new()
		var pants := skin if long_hair else Color("574747")
		leg.tube([Y*.026,Y*.074,Y*.179,Y*.27,Y*.327,Y*.512,Y*.558],
			[.034,.039,.05,.048,.056,.069,.06],pants,18)
		leg.tube([Z*.045+Y*.056,Y*.055,Y*.046-Z*.074,Y*.047-Z*.125],
			[.022,.049,.043,.005],pants.darkened(.33),16)
		var hip := _pivot(child,Vector3(side*.069,.535,0))
		_piece(hip,leg,Y*-.535)
		legs.append(hip)
		var sleeve := Brush.new()
		sleeve.tube([Y*.038-X*.016*side,Y*.03,Y*.014+X*.011*side,Vector3(.012*side,-.022,0),
			Vector3(.025*side,-.137,.018),Vector3(.029*side,-.16,.016),
			Vector3(.032*side,-.182,.015),Vector3(.033*side,-.194,.011),Vector3(.035*side,-.207,.005),
			Vector3(.033*side,-.271,-.006),Vector3(.031*side,-.309,-.019),Vector3(.03*side,-.329,-.02)],
			[.006,.032,.047,.052,.04,.046,.042,.047,.042,.038,.034,.031],linen,24)
		var wrist := Vector3(.03*side,-.325,-.02)
		sleeve.hoop(wrist,X*.03,Z*.031,.004,GOLD,.085,24)
		sleeve.tube([wrist+Y*.009,wrist,wrist-Y*.026,wrist-Y*.043,wrist-Y*.052],
			[.016,.019,.026,.026,.019],skin,20)
		for digit in 4:
			var base := wrist + Vector3((digit-1.5)*.012,-.04,.002)
			var tip:Vector3 = base - Y*[.037,.046,.05,.043][digit]
			sleeve.tube([base,base-Y*.014,base.lerp(tip,.7)-Z*.004,tip-Z*.012,tip-Z*.015],
				[.008,.007,.006,.005,.001],skin,10)
		sleeve.tube([wrist-Y*.016,wrist-X*.021*side-Y*.03,wrist-X*.03*side-Y*.052-Z*.012],
			[.014,.011,.006],skin,12)
		var arm := _piece(child,sleeve,Vector3(.123*side,.84,0))
		arms.append(arm)
		if not long_hair and side==-1:
			var porcelain := Brush.new()
			porcelain.bead(Vector3.ZERO,.096,.131,Color("efddb6"),0,false,32)
			for eye in [-1,1]:
				porcelain.bead(Vector3(eye*.039,.012,.086),.022,.012,Color("382b38"),0,false,16)
			porcelain.tube([Y*.03+Z*.09,Y*-.028+Z*.119],[.006,.015],Color("edc89b"),12)
			mask = _piece(arm,porcelain,Vector3(-.046,-.515,-.021))
			mask.scale.z = .58
			var braid := Brush.new()
			braid.wire([wrist-Y*.064,wrist-Y*.082+Z*.009,Vector3(-.047,-.42,-.018)],.0025,GOLD)
			_piece(arm,braid)


func _learn(t: float, beat: int, age: float, p: float) -> void:
	sky_paint.set_shader_parameter("sunrise",Vector3(.208,.071,-1))
	sky_paint.set_shader_parameter("morning",1.0)
	film.environment.fog_density = .029
	film.environment.fog_light_color = Color("e0b79e")
	film.key("ffd29c",2.45,Vector3(.37,.29,-1))
	film.fill("d3d1ee",.78)
	var clasp := smoothstep(.18,1.92,age) if beat==0 else 1.0
	var walk := smoothstep(.46,3.52,age) if beat==2 else 0.
	var stride := sin(PI*walk)
	for i in 2:
		var side := 2*i-1
		var flutter := sin(t*3.24+i)*.035
		if beat==1:
			flutter += .29*sin(PI*p)*sin(3.6*age+i*.7)
		lapels[i].rotation = Vector3(-.038-absf(flutter),-.33,side*flutter*.46)
		var step := TAU*walk*2.0+i*.37
		var nod := smoothstep(.14,1.46,age)-smoothstep(2.,3.53,age)
		children[i].position = Vector3(-.27+(.285-.052*clasp)*side,.005+.023*absf(sin(step))*stride,-.19-walk*1.3)
		heads[i].rotation = Vector3(-.037+.018*sin(t*1.7+i),side*(.52*nod+.037*sin(t*1.24+i)),side*.039*sin(t*.98))
		for j in 2:
			var inside := i!=j
			var swing := cos(step+PI*j)*stride
			legs[i*2+j].rotation.x = .33*swing
			var arm := arms[i*2+j]
			arm.rotation.x = -.23*swing if not inside else .075*sin(t*2.)
			arm.rotation.z = -side*.158*clasp if inside else side*(.064+.032*sin(t*1.5+i))
	mask.rotation = Vector3(.17*sin(t*1.51),-.4+.27*sin(t*1.8),.08+.12*sin(t*2.1))
	match beat:
		0:
			film.look(Vector3(-.19+.22*p,.69+.06*p,3.35-.45*p),Vector3(.03,.526,-.17),32.,3.27,.073)
		1:
			var eye := Vector3(1.25-.36*p,.97,1.81-.16*p)
			film.look(eye,COAT+Vector3(-.08,-.015,-.038),36.,eye.distance_to(COAT)+.68*(1.-smoothstep(.08,1.43,age)),.19)
		2:
			film.look(Vector3(-.46+.31*p,.634+.14*p,2.44-.35*p),Vector3(-.06,.593,-.45),33.,2.75+walk,.095)
