extends Node3D
## Two unreliable memories. All tracks are functions of the current line:
## a cut can come before contact, or long after the action has settled.

const Brush = preload("res://scenery/brush.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("d9a761")
const BRONZE := Color("80503c")
const IVORY := Color("ffedce")
const LAMP := Vector3(0.205, 0.069, 0.053)
const SEAT := Vector3(-0.067, 0.186, 0.018)

var film
var workshop: bool
var rng := RandomNumberGenerator.new()
var finish: ShaderMaterial
var sparks: MultiMeshInstance3D
var word: Node3D
var glow: OmniLight3D
var last_cue := -1

func build(s, key: String) -> void:
	film = s
	workshop = key == "hands"
	rng.seed = 2037
	film.environment.glow_enabled = film.fine
	film.environment.glow_bloom = 0.035
	film.environment.glow_intensity = 0.76
	film.sun.light_angular_distance = 0.0 if workshop else 1.4
	film.sun.shadow_bias = 0.08
	film.sun.shadow_normal_bias = 1.45
	finish = _shader("""
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
varying vec3 p;
void vertex() {
	p = VERTEX;
	float sway = max(UV2.y,0.0);
	float phase = clock*1.74 + p.x*2.3 + p.z*1.3;
	VERTEX.x += sway*(sin(phase)*0.056 + sin(phase*2.71+p.y*8.0)*0.015);
	VERTEX.z += sway*cos(phase*1.35)*0.028;
}
void fragment() {
	vec3 pigment = pow(COLOR.rgb,vec3(2.2));
	vec2 coord = p.xz*vec2(1.8,3.7)+p.y*vec2(0.51,2.9);
	vec4 g = texture(grain,coord);
	float gold = smoothstep(0.12,0.3,COLOR.g-COLOR.b);
	float wood = float(UV2.y < -1.5);
	vec3 n = faceforward(NORMAL,-VIEW,NORMAL);
	vec3 bump = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(g.r-0.5,0.,g.g-0.5);
	NORMAL = normalize(n + bump*(0.17+0.57*wood));
	ALBEDO = pigment*(0.63+0.74*g.b);
	if (UV2.y < -2.5) {
		vec2 grain_uv = vec2(p.x*0.91,p.z*7.2 + 0.07*sin(p.x*11.+p.z*38.));
		vec4 fine=texture(grain,grain_uv);
		float line=sin(p.z*785. + 3.7*fine.b + 4.*sin(p.x*8.+p.z*37.));
		ALBEDO *= 0.52+0.82*fine.b+0.094*line;
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(0,0,0.078*line));
	}
	METALLIC = gold*0.8*(1.-wood);
	ROUGHNESS = 0.51+g.a*0.21-gold*0.34;
	EMISSION = pigment*UV2.x;
	BACKLIGHT = pigment*max(UV2.y,0.0)*0.47;
}
""")
	finish.set_shader_parameter("grain", preload("res://atelier/heartwood.png"))
	if workshop:
		_workbench()
	else:
		_orchard()
	_dust()

func sample(_dt: float, t: float, beat: int, age: float) -> void:
	finish.set_shader_parameter("clock", t)
	sparks.position = Vector3(sin(t*0.46), sin(t*0.53), cos(t*0.35)) * (0.023 if workshop else 0.15)
	if workshop:
		_hands(t, beat, age)
	else:
		_verse(t, beat, age)

func _sound(beat: int, age: float, when: float, cue: String) -> void:
	if beat != last_cue and age >= when:
		last_cue = beat
		film.cue(cue)

func _shader(source: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = source
	return mat

func _piece(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = mat
	parent.add_child(model)
	model.position = at
	return model

func _oval(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1
	ball.height = 2
	ball.radial_segments = 48
	ball.rings = 28
	var model := _piece(parent, ball, mat, at)
	model.scale = size
	return model

func _dust() -> void:
	sparks = MultiMeshInstance3D.new()
	add_child(sparks)
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	var grain := SphereMesh.new()
	grain.radial_segments = 6
	grain.rings = 3
	grain.material = film.dye("ffdba5", 0.4, 0, 2.6)
	dust.mesh = grain
	dust.instance_count = 135 if workshop else 680
	for i in dust.instance_count:
		var p := Vector3(rng.randf_range(-1,1), rng.randf_range(0,0.8), rng.randf_range(-2,0.35))
		var r := rng.randf_range(0.0004,0.002)
		if not workshop:
			p *= 5.0
			r *= 5.0
		dust.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r), p))
	sparks.multimesh = dust
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Maren. Use the portrait's anatomical hand meshes and wrist pivots, but solve
# the sleeves from the contact points instead of moving the mask with the arm.
var maren: Node3D
var bind := {}
var parts := {}
var face: Node3D
var cloak: MeshInstance3D
var silk := ShaderMaterial.new()
var lantern: Node3D
var bubble := ShaderMaterial.new()
var cloth_moth: Node3D

func _workbench() -> void:
	film.sky("10132c", "5f3c54", "24162d", 0.086, 0.38)
	film.key("ffce98", 0.94, Vector3(-4,3,-0.42))
	film.fill("999be7", 0.29)
	film.sun.shadow_opacity = 0.68
	film.sun.directional_shadow_max_distance = 3.0
	film.environment.ssao_radius = 0.066
	film.environment.tonemap_exposure = 0.93
	film.light(Vector3(-0.36,0.49,-0.23), "74bbff", 0.31, 1.1)
	film.light(Vector3(0.5,0.15,-0.1), "ff9c42", 0.094, 0.65)
	var softbox = film.light(Vector3(-0.4,0.56,0.4),"ffdbb2",0.178,1.1,true)
	softbox.shadow_opacity = 0.67
	softbox.shadow_blur = 2.4
	var bench := Brush.new()
	for i in range(-2,4):
		var z := i*0.185
		var start := bench.finish.size()
		bench.block(Vector3(0,-0.032,z), Vector3(2.2,0.064,0.1835), Color("65372e").darkened(rng.randf()*0.24))
		for k in range(start,bench.finish.size()):
			bench.finish[k] = Vector2(0,-3)
		for side: float in [-1.0,1.0]:
			bench.bead(Vector3(side*0.412,0,z),0.004,0.0018,BRONZE)
	# Brass-bound reels, thread through the table inlay, and candle stubs.
	for p in [Vector3(-0.43,0,-0.049), Vector3(-0.37,0,-0.1), Vector3(0.39,0,0.14)]:
		var h := rng.randf_range(0.066,0.1)
		bench.tube([p,p+Y*0.006,p+Y*0.008,p+Y*(h-0.008),p+Y*(h-0.006),p+Y*h,p+Y*h],
				[0.025,0.025,0.014,0.014,0.025,0.025,0.002],BRONZE,32)
		for j in 30:
			bench.hoop(p+Y*(0.009+(h-0.018)*j/30), X*0.019,Z*0.019,0.0015,GOLD,0.05,24)
	for j in 2:
		bench.hoop(Y*0.0002, X*(0.341+j*0.005), Z*(0.195+j*0.004),0.00072,GOLD,0.07,128)
	for j in 42:
		var a := TAU*j/42
		var p := Vector3(cos(a)*0.34,0.001,sin(a)*0.195)
		bench.blade(p,-p*0.04,p.cross(Y)*0.006,GOLD,0.08,0)
	for i in 8:
		var p := Vector3((-1 if i%2 else 1)*rng.randf_range(0.37,0.59),0,-rng.randf_range(0.14,0.33))
		film.prop("candle",p,rng.randf_range(0.09,0.31))
	for i in range(-9,10):
		var p := Vector3(i*0.153,-1,-1.19)
		bench.tube([p,p+Y*2.7],[0.073,0.073],Color("382134"),16,0,-2)
		bench.wire([p+Z*0.075,p+Z*0.075+Y*2.7],0.004,BRONZE)
	_piece(self,bench.bake(),finish)
	maren = preload("res://cast/maren.glb").instantiate()
	add_child(maren)
	maren.position = Vector3(0,-0.936,-0.314)
	maren.scale = Vector3.ONE*1.74
	var pigment := ShaderMaterial.new()
	pigment.shader = preload("res://cast/pigment.gdshader")
	pigment.set_shader_parameter("bristle",preload("res://cast/bristle.png"))
	var skin := _skin()
	for mesh: MeshInstance3D in maren.find_children("*","MeshInstance3D",true,false):
		var key := String(mesh.name)
		bind[key] = mesh.position
		parts[key] = mesh
		if key.begins_with("hand") or key.begins_with("fore"):
			mesh.material_override = skin
			mesh.set_instance_shader_parameter("side",-1.0 if key.ends_with("_l") else 1.0)
			mesh.set_instance_shader_parameter("sleeve",key.begins_with("fore"))
		else:
			mesh.material_override = pigment
			mesh.set_instance_shader_parameter("pivot",mesh.position)
	_mask()
	_relics()
	word = _oval(self,Vector3.ZERO,Vector3.ONE,film.dye("ffce65",0.3,0,5.0))
	word.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow = film.light(LAMP, "ff9e38", 0.02, 0.46)
	cloth_moth = film.actor("moth_small",Vector3.ZERO,0.049)

func _skin() -> ShaderMaterial:
	# Bend beyond the metacarpals, leaving the opposing thumb independent.
	# Rotate the shading frame with each phalanx, including the nails.
	var skin := _shader("""
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
instance uniform float side;
instance uniform float curl;
instance uniform bool sleeve;
uniform sampler2D pores : repeat_enable, filter_linear_mipmap;
varying vec3 rest;
vec3 turn(vec3 d,vec3 p,vec3 v,float a) {
	vec2 q=vec2(dot(v,d),dot(v,p));
	return v + d*((cos(a)-1.)*q.x-sin(a)*q.y) + p*(sin(a)*q.x+(cos(a)-1.)*q.y);
}
void vertex() {
	rest=VERTEX;
	vec3 d=normalize(vec3(-side*0.87,-0.58,0.31));
	vec3 p=normalize(cross(d,vec3(0.,1.,0.11)))*side;
	float across=dot(VERTEX,cross(p,d)*side);
	float flex=curl*(1.-smoothstep(0.020,0.025,across))*(1.-across*12.);
	if(sleeve) {
		// Taper the hidden wrist cap inside the cupped palm.
		vec3 fore = vec3(-0.0554*side,-0.0704+0.0114*side,0.1268);
		float fraction = dot(rest,fore)/dot(fore,fore);
		VERTEX -= (rest-fore*0.96)*smoothstep(0.89,1.08,fraction)*0.74;
	}
	for(int j=1;j>=0;j--) {
		float hinge=0.047+float(j)*0.018;
		float a=flex*smoothstep(hinge-0.005,hinge+0.007,dot(rest,d));
		vec3 joint=d*hinge+p*float(j)*0.006;
		VERTEX=joint+turn(d,p,VERTEX-joint,a);
		NORMAL=turn(d,p,NORMAL,a);
	}
}
void fragment() {
	vec3 grain=texture(pores,rest.xy*18.+rest.z*vec2(-14.,16.)).rgb-0.5;
	NORMAL=normalize(NORMAL+grain*0.12);
	if(sleeve && (COLOR.r<0.42 || UV.y>0.25)) {
		ALBEDO=COLOR.rgb*(1.+grain.r*0.28);
		ROUGHNESS=0.71-0.44*UV.y;
		METALLIC=UV.y;
		EMISSION=COLOR.rgb*0.105;
	} else {
		float tendon = sleeve ? 0.0 : smoothstep(0.022,0.044,length(rest));
		ALBEDO=mix(vec3(0.65,0.34,0.217),COLOR.rgb*vec3(0.9,0.82,0.77),tendon)*(1.+grain.r*0.26);
		ROUGHNESS=0.51+grain.b*0.22;
		SPECULAR=0.32;
		BACKLIGHT=vec3(0.14,0.037,0.018);
		SSS_STRENGTH=0.075;
	}
}
""")
	skin.set_shader_parameter("pores",preload("res://cast/bristle.png"))
	return skin

func _palm_frame(direction: Vector3, radial: Vector3) -> Basis:
	var d := direction.normalized()
	var n := d.cross(radial).normalized()
	return Basis(d,n.cross(d),n)

func _arm(side: float, wrist: Vector3, direction: Vector3, radial: Vector3, flex: float) -> void:
	var tag := "_l" if side < 0 else "_r"
	var sleeve := "arm"+tag
	var cuff := "fore"+tag
	var hand := "hand"+tag
	var shoulder: Vector3 = bind[sleeve]
	var upper: Vector3 = bind[cuff]-shoulder
	var lower: Vector3 = bind[hand]-bind[cuff]
	var w := maren.to_local(to_global(wrist))
	var axis := (w-shoulder).normalized()
	var d := w.distance_to(shoulder)
	var along := (d*d + upper.length_squared()-lower.length_squared())/(2*d)
	var pole := Vector3(side*0.86,-1,-0.4).slide(axis).normalized()
	var elbow := shoulder+axis*along+pole*sqrt(maxf(0,upper.length_squared()-along*along))
	parts[sleeve].basis = Basis(Quaternion(upper.normalized(),(elbow-shoulder).normalized()))
	parts[cuff].position = elbow
	parts[cuff].basis = Basis(Quaternion(lower.normalized(),(w-elbow).normalized()))
	parts[hand].position = w
	var rest := _palm_frame(Vector3(-side*0.87,-0.58,0.31),Y+Z*0.11)
	parts[hand].basis = _palm_frame(direction,radial)*rest.transposed()
	parts[hand].set_instance_shader_parameter("curl",flex)

# Blank fired clay. The eye openings are cut through the continuous shell;
# a recessed, dark inner lining catches the silhouettes of the rims.
func _clay(u: float, v: float) -> Vector3:
	var width := 0.1*sqrt(maxf(0.0001,1-v*v))*(1.0+0.17*v)
	var x := width*sin(u*1.49)
	var y := v*0.109
	var z := 0.061*cos(u*1.49)*sqrt(maxf(0,1-v*v))
	z += 0.019*exp(-pow(x/0.012,2)-pow((y+0.005)/0.022,2))
	z -= 0.009*exp(-pow((absf(x)-0.043)/0.03,2)-pow((y-0.016)/0.014,2))
	z += 0.005*exp(-pow((absf(x)-0.056)/0.028,2)-pow((y+0.005)/0.018,2))
	return Vector3(x,y,z)

func _mask() -> void:
	var shell := Brush.new()
	var trim := Brush.new()
	for j in 97:
		var v := j/48.0-1
		for i in 113:
			var u := i/56.0-1
			var p := _clay(u,v)
			shell.vertices.append(p)
			shell.pigments.append(IVORY)
			shell.finish.append(Vector2.ZERO)
			var du := _clay(u+0.001,v)-_clay(u-0.001,v)
			var dv := _clay(u,v+0.001)-_clay(u,v-0.001)
			shell.normals.append(du.cross(dv).normalized())
			if i and j:
				var k := shell.vertices.size()-1
				shell.indices.append_array([k-114,k-1,k,k-114,k,k-113])
	for side: float in [-1.0,1.0]:
		var edge := PackedVector3Array()
		for j in 97:
			edge.append(_clay(side,j/48.0-1))
		trim.wire(edge,0.0016,GOLD,0.07,8)
	var fissure := PackedVector3Array()
	for j in 118:
		var v := 1.0-j/59.0
		var u := 0.42+0.044*sin(j*0.25)+0.02*sin(j*0.76)+rng.randf_range(-0.009,0.009)
		fissure.append(_clay(u,v)+Z*0.00036)
	trim.wire(fissure,0.00066,BRONZE,0.14,6)
	var glaze := _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D clay : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment() {
	float x=(abs(p.x)-0.043)/0.029;
	float y=(p.y-0.014-0.005*x)/0.012;
	float edge=abs(y)+x*x;
	if(edge<1.) discard;
	vec3 g=texture(clay,p.xy*4.7+p.z*2.3).rgb-0.5;
	vec3 bone=vec3(0.85,0.743,0.57)*(1.+g.b*0.21);
	float rim=1.-smoothstep(1.08,1.21,edge);
	ALBEDO=mix(bone,vec3(0.46,0.23,0.09),rim);
	NORMAL=normalize(NORMAL+g*0.042);
	ROUGHNESS=0.32+0.12*g.g;
	METALLIC=rim*0.79;
	CLEARCOAT=0.35;
}
""")
	glaze.set_shader_parameter("clay",preload("res://atelier/alabaster.png"))
	face = _piece(self,shell.bake(),glaze)
	_piece(face,trim.bake(),finish)
	_oval(face,Vector3(0,0.012,-0.006),Vector3(0.089,0.069,0.039),film.dye("150f1b",0.82))

func _relics() -> void:
	# Take the actual keeper's detached costume and hardware before assembly.
	var portrait := preload("res://keeper/keeper.glb").instantiate()
	cloak = portrait.find_child("Silk",true,false)
	lantern = portrait.find_child("Chain",true,false)
	for item in [cloak,lantern]:
		item.owner = null
		item.get_parent().remove_child(item)
		add_child(item)
	portrait.free()
	silk.shader = preload("res://keeper/silk.gdshader")
	silk.set_shader_parameter("dye", cloak.get_active_material(0).albedo_texture)
	cloak.material_override = silk
	cloak.rotation.y = PI
	lantern.rotation = Vector3.ZERO
	lantern.scale = Vector3.ONE*0.48
	var glass: MeshInstance3D = lantern.find_child("Glass",true,false)
	bubble.shader = preload("res://keeper/bubble.gdshader")
	for i in glass.mesh.get_surface_count():
		if glass.get_active_material(i).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			glass.set_surface_override_material(i,bubble)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.find_child("Wick",true,false).hide()

func _hands(t: float, beat: int, age: float) -> void:
	var drift := sin(t*1.91)
	var lift := smoothstep(0.12,2.58,age) if beat == 0 else 1.0
	var seat := smoothstep(0.04,0.87,age) if beat == 1 else float(beat>1)
	var wrap := smoothstep(0.71,1.94,age) if beat == 1 else float(beat>1)
	var seal := smoothstep(1.94,3.28,age) if beat == 1 else float(beat>1)
	var touch := smoothstep(0.04,1.55,age) if beat == 2 else 0.0
	var retreat := smoothstep(1.9,3.44,age) if beat == 2 else 0.0
	var hover := Vector3(-0.069,0.222+0.003*drift,0.052)
	face.position = Vector3(-0.104,0.076,0.118).lerp(hover,lift).lerp(SEAT,seat)
	face.rotation = Vector3(-1.14+0.91*lift+0.14*seat,0.24-0.34*lift+0.21*seat,-0.42+0.28*lift+0.14*seat)
	var left := face.transform*Vector3(-0.189,-0.053,-0.003)
	left += Vector3(-0.048,-0.018,-0.015)*retreat
	var brace := Vector3(0.97,-0.06,0.61)
	_arm(-1,left,face.basis*brace,face.basis*Y+Z*0.18,0.06+0.05*lift-0.08*retreat)
	cloak.position = Vector3(SEAT.x,0.031+wrap*0.087,-0.014)
	cloak.scale = Vector3(0.43-0.08*wrap,0.027+0.079*wrap,0.4)
	silk.set_shader_parameter("wind",Vector4(t,0.03,0.69*sin(wrap*PI),drift*0.08))
	lantern.position = LAMP+Y*0.1464+Vector3(0.176,0,-0.036)*(1-seal)+Y*0.011*sin(PI*seal)
	bubble.set_shader_parameter("radiance",0.04+seal*(0.86+0.09*sin(t*6)))
	var gathered := smoothstep(0.87,3.21,age) if beat == 0 else 1.0
	var light_at := Vector3(0.052,0.049,0.114).lerp(Vector3(0.121,0.183+0.004*drift,0.035),gathered)
	light_at.y += 0.046*sin(PI*gathered)
	light_at = light_at.lerp(LAMP,seal)+Y*0.046*sin(PI*seal)
	word.position = light_at
	word.scale = Vector3(1,1.18+0.12*sin(t*6)+seal*0.44,1)*(0.013+0.014*gathered-0.012*seal)
	glow.position = light_at+Y*0.007
	glow.light_energy = (0.026+0.024*gathered+0.035*sin(PI*seal))*(1.0+0.061*sin(11*t))
	var cup := light_at+Vector3(0.108,-0.036,0.021)
	cup += Vector3(0.055,0.062,-0.064)*(1-gathered)
	cup += Vector3(0.045,0.07,-0.007)*seal
	var stroke := Vector3(0.122,0.129,0.106)-X*0.028*smoothstep(1.16,1.96,age)
	var right := cup.lerp(stroke,touch).lerp(Vector3(0.262,0.186+drift*0.004,-0.032),retreat)
	var reach := touch-0.79*retreat
	var fingers := Vector3(-0.88,0.02,0.66).lerp(Vector3(-1,-0.1,0.118),reach)
	_arm(1,right,fingers,Y+Z*(0.62-0.52*reach),0.29*gathered-0.24*seal-0.09*reach)
	cloth_moth.position = Vector3(-0.224+lift*0.1,0.019+0.079*sin(lift*PI),0.216-0.084*lift)
	cloth_moth.rotation.y = 0.41+0.24*drift
	var move := smoothstep(0,3.6,age)
	match beat:
		0:
			_sound(beat,age,1.38,"flutter")
			var eye := Vector3(-0.29+0.39*move,0.398-0.117*move,0.774)
			var aim := Vector3(-0.014,0.085+0.092*lift,0.067)
			film.look(eye,aim,31.0,eye.distance_to(face.position.lerp(word.position,0.72*gathered)),0.29)
		1:
			_sound(beat,age,2.98,"seed")
			var eye := Vector3(0.213-0.39*move,0.41,0.861-0.079*move)
			var aim := Vector3(0.024+0.053*seal,0.123,0.045)
			film.look(eye,aim,29.0,eye.distance_to(face.position.lerp(word.position,seal)),0.23)
		2:
			var eye := Vector3(0.164-0.231*move,0.214-0.043*move,0.592-0.067*move)
			var chin := face.position+Vector3(0.014, -0.036,0.054)
			film.look(eye,chin+Y*0.007,27.0,eye.distance_to(chin)+0.084*(1-touch),0.3)

# The flooded orchard. Keep the sleeper turned into the sunset: the choir
# hasn't given her a face or a name. The last syllable never leaves the glass.
const FRUIT := Vector3(0.18,1.51,-0.55)
var mother: Node3D
var linen: ShaderMaterial
var orchard_moth: Node3D
var globes: Array[Node3D] = []
var cords: Array[Node3D] = []
var hearts: Array[Node3D] = []
var mounts: Array[Vector3] = []
var sea: MeshInstance3D
var current: ShaderMaterial
var pearls: Array[Node3D] = []
var glasswork: ShaderMaterial

func _orchard() -> void:
	film.sky("382852","ffa378","875777",0.036,0.82)
	film.fill("9999d9",0.46)
	film.key("ffbd77",3.7,Vector3(1.4,1.85,-4.8))
	film.sun.directional_shadow_max_distance = 12
	film.light(Vector3(-1.2,1.5,0.65),"e79271",1.12,3.1)
	film.light(Vector3(0.58,0.84,-0.76),"5edbff",0.31,2.1)
	_oval(self,Vector3(4.7,2.4,-31),Vector3.ONE*1.29,film.dye("ffcf88",0.5,0,8))
	var leaves := Brush.new()
	var air := Brush.new()
	for side: float in [-1.0,1.0]:
		var row := preload("res://scenery/wings.gd").new()
		row.grow("glade",48,2.8,1.4,side,air,leaves)
		var trees := _piece(self,row.bake(),finish)
		trees.scale = Vector3(side,1,1)*0.38
	var foliage := ShaderMaterial.new()
	foliage.shader = preload("res://scenery/leaves.gdshader")
	foliage.set_shader_parameter("herbarium",preload("res://scenery/herbarium.png"))
	_piece(self,leaves.bake(),foliage).scale = Vector3.ONE*0.38
	_meadow()
	_sleeper()
	_glass_tree()
	orchard_moth = film.actor("moth_small",FRUIT,0.116)
	glow = film.light(FRUIT, "ffa533",0.22,1.7)
	word = _oval(self,Vector3.ZERO,Vector3.ONE*0.019,film.dye("ffcc70",0.4,0,5.5))
	_water()

func _sleeper() -> void:
	# Borrow the adult articulation, not Maren's identity. Strip away the
	# metal moth pins, and pleat the nightdress over the seated hip as she
	# lowers her shoulders. The feet stay in the meadow through the bend.
	mother = film.actor("maren",Vector3.ZERO,1.72,PI)
	linen = _shader("""
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
instance uniform vec3 pivot;
instance uniform bool hair;
uniform float bend;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p=VERTEX+pivot;
	float theta=bend*(1.-smoothstep(0.415,0.56,p.y));
	mat2 turn=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)));
	vec2 hip=vec2(0.,0.49);
	VERTEX.xy=hip+turn*(p.xy-hip)-pivot.xy;
	NORMAL.xy=turn*NORMAL.xy;
}
void fragment() {
	if(UV.y>0.32) discard;
	vec3 wash=texture(grain,p.xy*5.+p.z*vec2(-3.,4.)).rgb;
	vec3 dye=mix(vec3(0.105,0.176,0.234),vec3(0.71,0.79,0.68),smoothstep(0.13,0.83,p.y));
	if(hair) dye=vec3(0.124,0.041,0.027);
	ALBEDO=dye*(0.52+0.77*wash.r+COLOR.r*0.35);
	ROUGHNESS=0.78;
	NORMAL=normalize(NORMAL+0.23*(wash-0.5));
	RIM=0.31;
}
""")
	linen.set_shader_parameter("grain",preload("res://cast/bristle.png"))
	for mesh: MeshInstance3D in mother.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = linen
		mesh.set_instance_shader_parameter("hair",mesh.name == &"crown")
		mesh.extra_cull_margin = 1.0

func _meadow() -> void:
	# Ranks of seed heads fold over in the same travelling gust as the bough.
	var field := Brush.new()
	field.block(Vector3(0,-0.15,-7),Vector3(36,0.27,26),Color("574562"))
	for i in 5100:
		var p := Vector3(rng.randf_range(-4.5,4.5),-0.027,rng.randf_range(-6,1.67))
		var h := rng.randf_range(0.097,0.36)
		h *= 0.5+0.58*smoothstep(0.28,1.36,Vector2(p.x,p.z).length())
		var dye := Color("527071").lerp(Color("d5ba9a"),rng.randf())
		var reach := Vector3(-0.055-0.052*sin(p.z*2.1),h,0.043)
		field.blade(p,reach,X*0.012,dye,0.05,1.24)
		field.blade(p,reach*0.8+Vector3(0.11,0,0.018),Z*0.015,dye,0.05,0.83)
		if i%7 == 0:
			field.blade(p,reach*1.34,X*0.007,IVORY,0.13,1.1)
	_piece(self,field.bake(),finish)

func _glass_tree() -> void:
	glasswork = _shader("""
shader_type spatial;
render_mode cull_back, depth_draw_always;
uniform float clock;
instance uniform float warmth;
instance uniform float breath;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec3 tint=mix(vec3(0.12,0.85,0.96),vec3(1.,0.45,0.11),warmth);
	float stria=sin(p.y*84.+p.x*3.2+sin(p.z*11.));
	NORMAL=normalize(NORMAL+vec3(0,0.012*stria,0));
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	float rim=pow(1.-facing,2.5);
	vec3 r=reflect(-VIEW,NORMAL);
	float gleam=pow(max(0.,dot(r,normalize(vec3(-0.64,0.62,0.36)))),64.);
	float band=pow(max(0.,1.-abs(r.y+0.71+0.035*sin(r.x*4.+clock))),26.);
	ALBEDO=tint*0.25;
	ROUGHNESS=0.24;
	SPECULAR=0.32;
	CLEARCOAT=0.78;
	CLEARCOAT_ROUGHNESS=0.23;
	EMISSION=tint*(0.09+1.28*rim+breath*0.34*pow(facing,4.))+
		vec3(1.,0.91,0.75)*(3.2*gleam+0.63*band);
	ALPHA=clamp(0.14+(1.-facing)*0.43+rim+gleam+0.4*band,0.,0.94);
}
""")
	# A dark silvered back behind the heart keeps the individual branches
	# behind the glass from coming into hard focus through its front wall.
	var lining := _shader("""
shader_type spatial;
render_mode cull_front;
void fragment() {
	float edge=pow(max(0.,1.-abs(dot(NORMAL,VIEW))),1.8);
	ALBEDO=vec3(0.034,0.021,0.054);
	ROUGHNESS=0.37;
	EMISSION=vec3(0.048,0.028,0.064)+edge*vec3(0.023,0.28,0.31);
}
""")
	var bough := Brush.new()
	var bark := Color("4e2a3f")
	bough.tube([Vector3(-2,-0.4,-1.5),Vector3(-1.77,1.3,-1.26),Vector3(-1.52,2.22,-0.86),
			Vector3(-0.74,2.41,-0.74),Vector3(0.18,2.26,-0.55),Vector3(1.26,2.44,-0.81),
			Vector3(1.94,2.72,-1.4)],[0.38,0.26,0.16,0.097,0.067,0.046,0.004],bark,16,0,-2)
	var caps := Brush.new()
	for side: float in [-1.0,1.0]:
		var top := Y*side
		caps.tube([top*0.931,top*0.976,top,top*1.049,top*1.058],[0.34,0.31,0.2,0.13,0.01],BRONZE,32)
		for j in 3:
			var r := 0.37-j*0.077
			caps.hoop(top*(0.93+j*0.047),X*r,Z*r,0.018,GOLD,0.12,40,8)
		for j in 10:
			var ray := X.rotated(Y,j*TAU/10)
			caps.blade(top*1.02+ray*0.14,ray*0.425-top*0.198,ray.cross(Y)*0.067,GOLD,0.12,0)
		caps.hoop(top*1.122,X*0.084,Y*0.122,0.022,GOLD,0.18,24,8)
		caps.hoop(top*1.251,Z*0.068,Y*0.11,0.017,GOLD,0.18,24,8)
	caps.bead(-Y*1.41,0.062,0.133,GOLD,0.68,true,16)
	var hardware := caps.bake()
	var positions := [FRUIT,Vector3(-0.506,1.37,-0.24),Vector3(0.86,1.66,-1.13),
			Vector3(-1.05,1.89,-1.06),Vector3(-0.23,1.86,-1.67),Vector3(1.27,1.02,-0.53),
			Vector3(-1.08,1.12,-1.43),Vector3(0.42,1.21,-2.04),Vector3(1.53,1.85,-1.64)]
	for i in positions.size():
		var p: Vector3 = positions[i]
		var radius := 0.198 if i == 0 else rng.randf_range(0.112,0.177)
		var warm := i%3 == 0 or i == 5
		var anchor := Vector3(p.x,2.31+0.08*absf(p.x),p.z)
		var fork := anchor.lerp(Vector3(p.x*0.79,2.31,-0.74),0.63)+Y*0.072
		bough.tube([Vector3(p.x*0.73,2.31,-0.69),fork,anchor,anchor+X*0.32+Y*0.17],
				[0.045,0.037,0.022,0.002],bark,10)
		for j in 17:
			var base := anchor+Vector3(0.32,0.17,0)*rng.randf()
			var ray := X.rotated(Y,j*2.4)
			bough.blade(base,ray*0.19-Y*rng.randf_range(0.08,0.35),ray.cross(Y)*0.041,
					Color("619c8a").lerp(GOLD,rng.randf()),0.04,0.45)
		var line := Brush.new()
		line.wire([Vector3.ZERO,p-anchor+Y*radius*1.24],0.0037,GOLD,0.15)
		cords.append(_piece(self,line.bake(),finish,anchor))
		var hub := Node3D.new()
		add_child(hub)
		hub.position = p
		hub.scale = Vector3.ONE*radius
		mounts.append(p)
		globes.append(hub)
		var globe := _oval(hub,Vector3.ZERO,Vector3.ONE,glasswork)
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		globe.set_instance_shader_parameter("warmth",float(warm))
		_oval(hub,Vector3.ZERO,Vector3.ONE*0.985,lining).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_piece(hub,hardware,finish)
		var core := _oval(hub,Vector3.ZERO,Vector3.ONE,film.dye("ffae44" if warm else "59dcd7",0.29,0,3.7))
		hearts.append(core)
	_piece(self,bough.bake(),finish)

func _water() -> void:
	current = _shader("""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform float clock;
varying vec3 p;
void vertex(){
	p=VERTEX;
	VERTEX.y+=0.025*sin(p.x*7.4+clock*2.6)+0.018*sin(p.z*13.3-clock*3.7+p.x*4.);
}
void fragment(){
	vec2 flow=vec2(clock*0.066,clock*0.039);
	vec2 a=texture(ripples,p.xz*0.63+flow).rg-0.5;
	vec2 b=texture(ripples,p.zx*1.81-flow.yx).rg-0.5;
	vec2 slope=a*0.68+b*0.28;
	vec3 n=normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y));
	NORMAL=faceforward(n,-VIEW,n);
	float f=pow(max(0.,1.-abs(dot(n,VIEW))),3.);
	ALBEDO=vec3(0.016,0.12,0.16);
	ROUGHNESS=0.3;
	METALLIC=0.09;
	SPECULAR=0.19;
	EMISSION=vec3(0.04,0.48,0.58)*(0.16+f*0.72+length(slope));
}
""")
	current.set_shader_parameter("ripples",preload("res://scenery/relief.png"))
	var water := PlaneMesh.new()
	water.size = Vector2(8,8)
	water.subdivide_depth = 168
	water.subdivide_width = 168
	sea = _piece(self,water,current)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 49:
		var r := rng.randf_range(0.004,0.027)
		var bead := _oval(self,Vector3.ZERO,Vector3(r,r*1.14,r),glasswork)
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pearls.append(bead)

func _verse(t: float, beat: int, age: float) -> void:
	var lower := smoothstep(0.06,2.84,age) if beat == 0 else 1.0
	var stir := smoothstep(0.25,2.93,age) if beat == 2 else float(beat>2)
	var flood := smoothstep(0,3.48,age) if beat == 3 else 0.0
	var drown := smoothstep(0.4,0.73,flood)
	var move := smoothstep(0,3.6,age)
	var drift := sin(t*1.46)
	var hip := Vector3(-0.08,0.208+0.037*(1-lower),0.029)
	var bend := 1.04*(1-lower)
	linen.set_shader_parameter("bend",bend)
	film.cast.gesture(mother,"mourn",0.42+0.55*sin(PI*lower))
	mother.basis = Basis(Z,-1.592+bend)*Basis(Y,PI+0.14)*Basis(X,0.09)
	mother.position = hip-mother.basis*Y*0.842
	word.visible = beat == 0
	word.position = hip+mother.basis*Vector3(0,0.42,0)+Y*(0.18+0.66*smoothstep(1.53,3.51,age))
	word.position.x += 0.043*drift
	current.set_shader_parameter("clock",t)
	glasswork.set_shader_parameter("clock",t)
	for i in globes.size():
		var hub := globes[i]
		var swell := 1.0 if beat > 1 else (smoothstep(0.12*i,1.54+i*0.21,age) if beat == 1 else 0.0)
		var breath := sin(3.12*t-i*1.32)
		var swing := sin(1.83*t+i*2.1)*0.062
		var cord := cords[i]
		cord.rotation.z = swing
		hub.position = cord.transform*(mounts[i]-cord.position)
		hub.rotation.z = swing
		hub.get_child(0).set_instance_shader_parameter("breath",0.18+swell*(0.6+0.37*breath))
		var r := (0.094+swell*(0.23+0.069*breath))*(1.0-0.82*drown)
		if i == 0:
			r *= 1.0-0.86*stir
		hearts[i].scale = Vector3(r,r*(1.4+breath*0.21),r)
		hearts[i].position = Y*breath*0.105
	var center := globes[0].position
	orchard_moth.visible = stir > 0.001
	orchard_moth.position = center+Vector3(0.039*drift,-0.074+0.032*sin(3.2*t),0.046)
	orchard_moth.rotation = Vector3(-0.18,0.6*drift,0.28*sin(t*2))
	orchard_moth.scale = Vector3.ONE*maxf(0.001,stir*(1.0-drown))
	glow.position = center+Z*0.08
	glow.light_energy = (0.058+0.121*sin(PI*stir)+0.037*drift)*(1.0-drown)
	sea.visible = beat == 3
	sea.position.y = lerpf(0.73,2.16,flood)
	for i in pearls.size():
		var bead := pearls[i]
		var start := fposmod(i*0.618+t*0.391,1.0)
		bead.position = center+Vector3(0.62*sin(2.4*i)+0.039*sin(t*3+i),start*1.25-0.64,0.42*cos(i*1.32))
		bead.visible = beat == 3 and bead.position.y < sea.position.y
	film.environment.fog_density = lerpf(0.036,1.27,drown)
	film.environment.fog_light_color = Color("875777").lerp(Color("104365"),drown)
	film.environment.fog_sky_affect = lerpf(0.12,1.0,drown)
	film.sun.light_color = Color("ffbd77").lerp(Color("63edff"),drown)
	film.sun.light_energy = lerpf(3.7,1.2,drown)
	match beat:
		0:
			var eye := Vector3(-0.6+0.44*move,0.93-0.44*move,3.28-0.51*move)
			var aim := Vector3(0.06,0.635-0.214*lower,0)
			film.look(eye,aim,37.0,eye.distance_to(hip),0.14)
		1:
			var eye := Vector3(-0.92+1.11*move,1.16+0.28*move,1.55-0.21*move)
			var aim := Vector3(-0.19+0.31*move,1.49,-0.55)
			var focus := mounts[1].lerp(center,smoothstep(0.75,2.73,age))
			film.look(eye,aim,34.0,eye.distance_to(focus),0.26)
		2:
			_sound(beat,age,1.41,"flutter")
			var eye := FRUIT+Vector3(0.45-0.56*move,0.14-0.21*move,1.04-0.18*move)
			film.look(eye,FRUIT-Y*0.018,32.0,eye.distance_to(center)-0.16*(1-stir),0.34)
		3:
			var eye := FRUIT+Vector3(-0.27+0.41*move,0.24-0.54*move,1.21)
			film.look(eye,FRUIT+Y*(0.11*move-0.062),36.0,eye.distance_to(center)-0.18*drown,0.24)
