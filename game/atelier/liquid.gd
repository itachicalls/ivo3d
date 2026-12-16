extends Node3D
## Sampled on chapter / film time. No particles outlive a pause, seek or cut.
const Brush := preload("res://scenery/brush.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RAIN := Color(0.48,0.85,0.98,0.64)
const SAP := Color(1.0,0.63,0.19,0.79)
static var _bead: SphereMesh
static var _bath: ArrayMesh
static var _glaze: ShaderMaterial
var drop: MeshInstance3D
var thread: MeshInstance3D
var ring: MeshInstance3D

static func _water() -> ArrayMesh:
	if not _bath:
		var foam := Brush.new()
		foam.hoop(Vector3.ZERO,X,Z,0.007,Color.WHITE,0.0,144)
		foam.hoop(Vector3.ZERO,X,Z,0.011,Color.WHITE,1.0,120)
		# One continuous curved sheet from the depression up to the rim.
		# The rim thins between fingers instead of reading as a ring of spikes.
		var lip := PackedVector3Array()
		for i in 193:
			var a := TAU*i/192.0
			var axis := X.rotated(Y,a)
			var fold := pow(0.5+0.5*sin(a*11+0.66*sin(a*5)),2.2)
			var h := 0.089+0.048*sin(7*a)+0.019*cos(4*a)+0.163*fold
			for j in 7:
				var u := j/6.0
				var r := 0.13+0.21*u+0.036*sin(TAU*u)+u*u*(0.034*cos(a*5)+0.081*fold)
				var position := axis*r+Y*(h*u*u+0.007)
				var n := foam.vertices.size()
				foam.vertices.append(position)
				foam.normals.append((Y*(0.21+0.224*cos(TAU*u))-axis*(0.02+2.0*h*u)).normalized())
				foam.finish.append(Vector2(2.0,u))
				foam.pigments.append(Color.WHITE)
				if i and j:
					foam.indices.append_array(PackedInt32Array([n-8,n-7,n,n-8,n,n-1]))
				if j==6:
					lip.append(position)
		foam.wire(lip,0.008,Color.WHITE,2.5,6)
		for i in 31:
			var axis := X.rotated(Y,i*2.39996)
			var h := 0.17+0.31*fposmod(i*0.736,1)
			var size := 0.009+0.014*fposmod(i*0.81,1)
			foam.bead(axis*(0.56+0.19*sin(i*2.4))+Y*h,size,size*1.46,Color.WHITE,
					3.48+0.39*sin(i),false,8)
		# When the depression fills, a single bead escapes up the middle.
		foam.tube([-Y*0.023,Y*0.016,Y*0.054,Y*0.113,Y*0.164,Y*0.187],
				[0.174,0.113,0.069,0.042,0.026,0.001],Color.WHITE,24,5.0)
		foam.bead(Vector3.ZERO,0.038,0.046,Color.WHITE,6.0,false,16)
		_bath = foam.bake()
	return _bath

static func glass(parent: Node, hue: Color, pool := false) -> MeshInstance3D:
	if not _glaze:
		_glaze = ShaderMaterial.new()
		_glaze.shader = preload("res://atelier/liquid.gdshader")
		_bead = SphereMesh.new()
		_bead.radius = 1.0
		_bead.height = 2.0
		_bead.radial_segments = 24
		_bead.rings = 13
	var item := MeshInstance3D.new()
	item.mesh = _water() if pool else _bead
	item.material_override = _glaze
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	item.set_instance_shader_parameter("bath",hue)
	return item

func prepare(hue: Color = RAIN, drops := true) -> void:
	if drops:
		drop = glass(self,hue)
		thread = glass(self,hue)
		drop.hide()
		thread.hide()
	ring = glass(self,hue,true)
	ring.hide()

func splash(point: Vector3, u: float, radius: float) -> void:
	ring.visible = u>=0.0 and u<1.0
	if ring.visible:
		ring.position = point
		ring.scale = Vector3.ONE*radius
		ring.set_instance_shader_parameter("age",u)

# u=0..0.32: surface tension; 0.32..0.66: detachment and free fall;
# 0.66..1: crown and capillary waves. One trajectory even for oblique pours.
func sample(start: Vector3, end: Vector3, u: float, r: float, radius: float) -> void:
	splash(end,(u-0.66)/0.34,radius)
	drop.visible = u>=0 and u<0.66
	thread.visible = u>0.04 and u<0.4
	if not drop.visible:
		return
	var size := maxf(0.01,smoothstep(0,0.32,u))
	var fall := clampf((u-0.32)/0.34,0,1)
	var stretch := 1.0+smoothstep(0.23,0.36,u)*0.82+0.18*sin(PI*fall*3)
	var separation := start-Y*r*(1+size)*size
	drop.set_instance_shader_parameter("tension",size*(0.65-0.46*fall+0.26*sin(5*PI*fall)))
	drop.position = separation.lerp(end,fall)
	drop.position.y = lerpf(separation.y,end.y,fall*fall)
	drop.scale = Vector3(1.0/sqrt(stretch),stretch,1.0/sqrt(stretch))*r*size
	if thread.visible:
		var width := maxf(0.001,r*0.61*(1.0-smoothstep(0.23,0.4,u)))
		thread.position = start.lerp(drop.position,0.5)
		thread.scale = Vector3(width,maxf(0.002,start.distance_to(drop.position)*0.66),width)
