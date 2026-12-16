extends Node3D
## Tended. The last light in the split fruit becomes the first lamp in the hall.

const Stitch := preload("res://chapters/home_stitch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BRASS := Color("ce8846")
const INK := Color("322036")
const HEART := Vector3(0, 1.24, 0)

# Hand-blown wall: two long reflected windows, amber bounce and a cold rim.
# The split is cut out of the curved wall itself. Its lips meet from the
# ends inwards; only the last weld stays incandescent.
const GLASS := """
shader_type spatial;
render_mode cull_back, depth_prepass_alpha, specular_schlick_ggx;
uniform float seal = 1.0;
varying vec3 p;
void vertex() { p = VERTEX; }
float zig(float x) { return abs(fract(x) - 0.5) - 0.25; }
void fragment() {
	float y = p.y - 0.02;
	float slope = zig(y*2.3)*0.14 + zig(y*5.2+0.1)*0.094 + zig(y*17.0)*0.029;
	float cut = p.x - 0.06*y - slope - 0.111;
	float end = 0.76 - abs(y) - seal*0.93;
	float gap = smoothstep(0.0,0.35,end) * (0.165 + zig(4.1*y)*0.08) * (1.0-seal);
	float lip = abs(cut) - gap;
	float line = (1.0-smoothstep(0.003,0.009,abs(lip))) + 0.36*exp(-47.0*abs(lip));
	float fire = line * smoothstep(-0.11,0.07,end) * step(0.0,p.z);
	if (lip < 0.0 && p.z > 0.0) { discard; }
	float wave = sin(83.0*p.y + 2.6*sin(12.0*p.z) + 3.4*p.x);
	vec3 n = normalize(NORMAL + vec3(0.005*sin(76.0*p.x+wave),0.009*wave,0.0));
	float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),2.4);
	vec3 r = reflect(-VIEW,n);
	float streak = abs(r.x + 0.63 - r.y*0.27);
	float pane = (exp(-35.0*streak) + 0.45*exp(-80.0*abs(streak-0.09)))
		* smoothstep(-0.1,0.35,r.y)*smoothstep(-0.2,0.25,r.z);
	float gold = exp(-22.0*abs(r.x-0.79)) * smoothstep(0.05,0.4,r.z);
	vec3 blue = vec3(0.16,0.66,0.84);
	vec3 honey = vec3(1.0,0.44,0.097);
	NORMAL = n;
	ALBEDO = blue * 0.19;
	ROUGHNESS = 0.13;
	SPECULAR = 0.66;
	EMISSION = blue*(0.08 + rim*1.25) + vec3(1.1,1.55,1.76)*pane
		+ honey*gold + vec3(3.7,1.58,0.42)*fire;
	ALPHA = min(1.0,0.105+0.81*rim+0.48*pane+0.34*gold+fire);
}
"""

var film
var take: String
var hero
var cinder: Node3D
var glass := ShaderMaterial.new()
var ember: OmniLight3D
var page: Node3D
var flecks: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var pools: Array[OmniLight3D] = []
var sounded := -1


func build(s, key: String) -> void:
	film = s
	take = key
	glass.shader = Shader.new()
	glass.shader.code = GLASS
	s.sky("101331", "796083", "463f68", 0.045, 0.48)
	s.key("9acfff", 2.25, Vector3(-4, 5, -3))
	s.fill("aaa5e8", 0.39)
	s.environment.glow_enabled = s.fine
	s.environment.glow_intensity = 0.7
	s.environment.glow_hdr_threshold = 1.1
	if key == "end_keeper":
		_hall()
	else:
		_orchard()


func sample(dt: float, t: float, beat: int, age: float) -> void:
	match take:
		"turn": _turn(dt, t)
		"end_glass": _inside(t, beat, age)
		"end_keeper": _tend(dt, t, beat, age)


func _cue(beat: int, name_id: String) -> void:
	if sounded != beat:
		sounded = beat
		film.cue(name_id)


func _orchard() -> void:
	var wood := Stitch.new()
	wood.closed_eye()
	wood.hang(self, "Sleeping", Vector3(0.9, -0.19, -6.3))
	var grove := Stitch.new()
	for i in 46:
		var foot := Vector3((2.8 + i%6) * (-1 if i%2 else 1), -3, 1.2 - i*0.71)
		var arc := Vector3(-signf(foot.x), 0, -0.22)
		grove.tube([foot, foot + Y*3 + arc*0.5, foot + Y*6 - arc, foot + Y*8 + arc*2,
			foot + Y*10 + arc*5], [0.81, 0.48, 0.28, 0.22, 0.06], INK, 12, 0, -2)
		var drop := Vector3(4.5*sin(i*2.4), 1.8+1.6*cos(i*2.1), -2.3-i*0.22)
		grove.wire([drop, drop + Y*9], 0.009, BRASS, 0.32)
		grove.bead(drop, 0.05, 0.11, Stitch.WICK, 2.7, true)
	grove.hang(self, "Boughs")
	_fruit()
	cinder = film.actor("cinder", Vector3(0, 0.75, 0), 0.84)
	page = film.prop("pressed_page", Vector3.ZERO, 0.27)
	ember = film.light(Vector3(0.38, 1.25, 0.54), "ff9d57", 0.95, 2.4)
	film.light(Vector3(-0.3, 1.68, -0.37), "73dfff", 1.3, 2.2)
	if take == "turn":
		hero = film.keeper(Vector3(1.49, 0, 0.43), 1.35)
		film.art.room = "canopy"
		film.art.floor_piece(Vector3(0, 0, 0), Vector2(6, 4))
		film.light(Vector3(2.6, 2.5, -0.48), "ffb67c", 2.3, 4.0)
	else:
		var seed := SphereMesh.new()
		seed.radial_segments = 10
		seed.rings = 5
		var pollen = film.dye("ffca65", 0.3, 0.25, 3.0)
		for i in 33:
			flecks.append(film.place(seed, pollen, Vector3.ZERO))


func _radius(h: float) -> float:
	return sqrt(maxf(0, 1.0 - h*h)) * (0.664 - 0.315*h + 0.06*sin(5.0*h))


func _fruit() -> void:
	var wall := Stitch.new()
	var rim := Stitch.new()
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 89:
		var h := -cos(PI*i/88)
		path.append(Y*h*1.01)
		radii.append(maxf(0.001, _radius(h)))
	wall.tube(path, radii, Color.WHITE, 96)
	var shell = film.place(wall.bake(), glass, HEART)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.set_shader_parameter("seal", 0.0)
	# Gilt calyx, suspension cord and the filaments cradling the fruit.
	rim.tube([Y*0.91, Y*1.01, Y*1.12, Y*1.2-X*0.04, Y*1.28-X*0.13],
		[0.14, 0.087, 0.044, 0.036, 0.031], Stitch.BRONZE, 20)
	rim.wire([Y*1.27-X*0.13, Y*14-X*0.24], 0.015, BRASS, 0.36)
	rim.blade(Y*1.07, Vector3(0.51,-0.18,0.19), Y*0.14, Color("679985"), 0.07, 0)
	for h: float in [-0.944, -0.92, 0.86, 0.9]:
		var r := _radius(h)
		rim.hoop(Y*h*1.01, X*r, Z*r, 0.013, BRASS, 0.12, 64, 8)
	for i in 8:
		var a := (i+0.5)*TAU/8
		path.clear()
		for j in 49:
			var h := j/24.0-1.0
			var dir := Z.rotated(Y, a + sin(2.0*a)*0.53*(1.0-h*h))
			path.append(Y*h*1.01 + dir*(_radius(h)+0.006))
		rim.wire(path, 0.008, BRASS, 0.17, 8)
		for j in [4, 43]:
			rim.bead(path[j], 0.026, 0.043, Stitch.WICK, 0.49, true, 12)
	rim.hang(self, "Calyx", HEART)


func _turn(dt: float, t: float) -> void:
	var withdraw := smoothstep(0.26, 1.55, t)
	var pivot := smoothstep(0.88, 2.81, t)
	var settle := smoothstep(2.38, 3.51, t)
	hero.rotation.y = 1.35 + 2.72*pivot - 0.08*settle
	if t < 1.55:
		hero.perform(dt, "offer", 1.0-withdraw)
	else:
		hero.perform(dt, "mourn", 0.55*settle)
	cinder.rotation.y = 1.13 - 0.22*pivot
	_paper(t, 0.0)
	film.cast.gesture(cinder, "reach", 0.24+0.69*smoothstep(0.72, 2.55, t))
	ember.light_energy = 0.83 - 0.47*withdraw + 0.04*sin(5*t)
	var drift := smoothstep(0, 3.6, t)
	var eye := Vector3(0.42+0.47*drift, 1.57-0.25*drift, 3.64-0.48*drift)
	film.look(eye, Vector3(0.69+0.16*drift, 1.07, 0), 34, eye.z-0.39, 0.16)


func _inside(t: float, beat: int, age: float) -> void:
	var drift := smoothstep(0.0, 3.55, age)
	var inhale := 0.0
	if beat == 0:
		var weld := smoothstep(0.53, 2.99, age)
		glass.set_shader_parameter("seal", weld)
		cinder.rotation.y = 0.86 - 0.74*smoothstep(0, 1.5, age)
		cinder.position.z = 0.12 + 0.095*sin(PI*weld) - 0.16*weld
		film.cast.gesture(cinder, "reach", 0.68+0.32*sin(PI*weld)-0.68*smoothstep(2.0,3.42,age))
		ember.light_energy = 0.73 + 0.68*sin(PI*weld) - 0.38*weld
		if age > 2.32:
			_cue(beat, "seed")
		var eye := Vector3(0.52-0.65*drift, 1.41-0.12*drift, 3.25-0.73*drift)
		film.look(eye, HEART-Y*0.04, 32, eye.z-0.45, 0.19)
	else:
		glass.set_shader_parameter("seal", 1.0)
		var refuse := smoothstep(0.1, 1.14, age)
		inhale = smoothstep(1.31, 3.18, age)
		cinder.rotation.y = 0.12-1.31*refuse+0.58*inhale
		cinder.position.z = -0.04+0.098*inhale
		cinder.position.y = 0.75-0.06*refuse+0.11*inhale
		if age < 1.57:
			film.cast.gesture(cinder, "mourn", sin(PI*age/1.57))
		else:
			film.cast.gesture(cinder, "listen", inhale)
		ember.light_energy = 0.35+0.52*inhale+0.052*sin(3*t)
		ember.position.x = 0.38-0.72*inhale
		if age > 1.26:
			_cue(beat, "page")
		var eye := Vector3(0.52-0.48*drift, 1.54-0.26*drift, 2.04-0.23*drift)
		film.look(eye, Vector3(-0.09,1.22+0.036*drift,0), 31, eye.z-0.22, 0.19)
	_paper(t, inhale)


func _paper(t: float, inhale: float) -> void:
	# The page and its dust are trapped on the same side of the glass as she is.
	page.position = Vector3(-0.34, 0.83+0.19*inhale+0.024*sin(2*t), 0.21)
	page.rotation = Vector3(-0.35, 0.83+0.26*sin(t), 0.24+0.17*sin(1.3*t))
	for i in flecks.size():
		var u := fposmod(i*0.618+t*0.41, 1.0)
		var a := i*13.8 + u*5
		var mote := flecks[i]
		mote.position = page.position.lerp(Vector3(-0.088,1.55,0.17), u)
		mote.position += Vector3(sin(a), 0.45*cos(a), cos(a))*sin(PI*u)*0.086
		mote.scale = Vector3(1,1.84,1)*maxf(0.0001, (0.002+inhale*0.006)*sin(PI*u))


func _hall() -> void:
	film.sky("0c0d23", "47405b", "32233e", 0.052, 0.35)
	film.art.room = "nave"
	film.art.floor_piece(Vector3(0,0,-8), Vector2(16,23))
	hero = film.keeper(Vector3(0.62,0,0), 2.37)
	film.light(Vector3(1.8,2.3,-0.78), "f9b370", 1.8, 3.6)
	var hall := Stitch.new()
	hall.rosette(Vector3(0,0.018,0), 1.78)
	for j in 5:
		film.prop("arch", Vector3(0,-0.69,-3.7-4.6*j), 8.0)
		for side: float in [-1,1]:
			film.prop("arch", Vector3(4.6*side,-0.69,-3.7-4.6*j), 8.0)
			var base := Vector3(2.32*side, 0, -2.65-4.6*j)
			for i in 67:
				var d := Z.rotated(Y, i*2.4+side*0.68)
				var root := base + d*0.38
				var stem := d*(0.45+0.21*cos(i*1.35))+Y*(0.67+0.37*sin(i))
				var leaf := Color("598c7e").lerp(Color("bb7a52"), 0.49+0.48*sin(i*1.3))
				hall.blade(root, stem, d.cross(Y).rotated(stem.normalized(),0.73)*0.059,
					leaf, 0.1, 0)
				if i%5 == 0:
					var tip := root + d*0.3 + Y*(0.89+0.38*cos(i))
					hall.wire([root, root.lerp(tip,0.55)-d*0.08, tip], 0.009, BRASS)
					hall.bead(tip, 0.032, 0.082, Stitch.WICK, 1.78, true)
	# A single casting for all the lantern cages. Flame and pool have their
	# own dimmer, so the wake of light can run out to the very last arch.
	var frame := Stitch.new()
	for side: float in [-1,1]:
		var cap := Y*side*0.215
		var up := Y*side
		frame.tube([cap-up*0.018,cap,cap+up*0.016,cap+up*0.054,cap+up*0.071,cap+up*0.083],
			[0.145,0.145,0.138,0.098,0.048,0.012], Stitch.BRONZE, 32)
		for band: Vector2 in [Vector2(-0.018,0.147),Vector2(0.005,0.146),Vector2(0.053,0.098)]:
			frame.hoop(cap+up*band.x, X*band.y, Z*band.y, 0.006, BRASS, 0.14, 36)
		frame.bead(cap+up*0.084,0.031,0.048,BRASS,0.13,false,14)
	frame.tube([-Y*0.21,-Y*0.167,-Y*0.149,-Y*0.134],
		[0.091,0.057,0.064,0.016],BRASS,24)
	for i in 8:
		var d := X.rotated(Y, TAU*(i+0.5)/8)
		var path := PackedVector3Array()
		for j in 21:
			var h := j/10.0-1
			path.append(d*(0.131+0.061*(1-h*h))+Y*h*0.215)
		frame.wire(path,0.006,BRASS,0.06,7)
		frame.bead(path[10],0.013,0.022,BRASS,0.26)
	var cage := frame.hang(self, "Cage")
	var globe := SphereMesh.new()
	globe.radius = 0.186
	globe.height = 0.59
	var fire := Stitch.new()
	fire.tube([Y*-0.145, Y*-0.126, Y*-0.089, Y*-0.041, Y*-0.012, Y*0.044+X*0.009,
		Y*0.1+X*0.004, Y*0.161-X*0.022], [0.014,0.048,0.069,0.071,0.064,0.042,0.023,0.001],
		Color.WHITE, 24)
	var wick := fire.bake()
	for i in 33:
		var side := -1.0 if i%2 else 1.0
		var at := Vector3(side*(0.82+0.64*sin(i*2.2)), 1.62+0.84*cos(i*1.85), -0.58*i)
		if i == 0:
			at = Vector3(-0.41,1.22,0.31)
		elif i in [1,2,5,6,9,10,13,14]:
			at.x = side*(1.92+0.24*sin(i*2.7)+i*0.19)
			at.z = -i*0.18
			at.y = 1.52+0.84*sin(i*1.19)
		elif i > 2 and i%3 == 0:
			at.y += 1.26
		hall.wire([at+Y*0.28, at+Y*10],0.007,BRASS,0.15)
		hall.hoop(at+Y*0.329, X*0.035, Y*0.053, 0.008, BRASS, 0.07, 20)
		if i == 0:
			cage.position = at
		else:
			film.place(cage.mesh,cage.material_override,at)
		var bulb = film.place(globe,glass,at)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var flame = film.place(wick,film.dye("ffa338",0.35,0,1.0),at)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamps.append(flame)
		if i < 8:
			var pool: OmniLight3D = film.light(at, "ff993f", 0.0, 3.3)
			pool.light_size = 0.078
			pools.append(pool)
	hall.hang(self, "Vault")


func _tend(dt: float, t: float, beat: int, age: float) -> void:
	var drift := smoothstep(0, 3.59, age)
	if beat == 0:
		hero.perform(dt, "offer", smoothstep(0,1.14,age))
		if age > 0.84:
			_cue(beat, "bell_ring")
		var eye := Vector3(0.89-0.95*drift,1.56-0.55*drift,3.46+1.53*drift)
		film.look(eye, Vector3(0,1.17+0.26*drift,0), 38, eye.z+0.34*drift, 0.105)
	else:
		if age < 1.85:
			hero.perform(dt, "offer", 1.0-smoothstep(0.42,1.85,age))
		else:
			hero.perform(dt, "mourn", 0.88*smoothstep(1.85,3.4,age))
		var eye := Vector3(-0.62+0.45*drift,1.33+0.16*drift,2.26-0.31*drift)
		film.look(eye, Vector3(0.25,1.26-0.088*drift,0), 33, eye.distance_to(hero.position+Y*1.31)-0.15, 0.23)
	for i in lamps.size():
		var start := 0.81 + 2.4*pow(i/32.0,0.74)
		var burn := 1.0 if beat else smoothstep(start,start+0.29,age)
		var flicker := 1.0 + 0.06*sin(9.2*t+i) + 0.039*sin(13.8*t+0.8*i)
		var flame := lamps[i]
		flame.visible = burn > 0.001
		flame.scale = Vector3(1,flicker,1)*maxf(burn,0.001)
		flame.rotation = Vector3(0,t*2.8+i,0.094*sin(t*4+i))
		flame.material_override.emission_energy_multiplier = 4.8*flicker*burn
		if i < pools.size():
			pools[i].light_energy = burn*flicker*0.78
