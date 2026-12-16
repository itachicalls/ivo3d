extends Node3D
## Only the portrait follows through under the surface. The controller stays
## at its last valid physics sample until the usual checkpoint restore.
const Liquid = preload("res://atelier/liquid.gd")
const Props = preload("res://cast/keepsakes.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
var w
var wet := false
var start: Transform3D
var lens := 0.0
var trail := Vector3.ZERO
var ripple: Liquid
var leaves: Array[MeshInstance3D] = []
var sounded := false
var rim: OmniLight3D

func begin(stage) -> void:
	w = stage
	wet = w.room in ["weir","nave","loft","choir","ink"]
	start = w.p.camera.global_transform
	lens = w.p.camera.fov
	trail = Vector3(w.p.velocity.x,0,w.p.velocity.z).limit_length(6.0)*0.11
	position = w.p.position
	if wet:
		position.y = w.low-0.265
		ripple = Liquid.new()
		add_child(ripple)
		ripple.prepare(Liquid.RAIN if w.room!="ink" else Color("f6ae78"),false)
	else:
		var page := Props.new()
		page.leaf()
		for i in 9:
			leaves.append(page.hang(self,"LooseLeaf"))
	rim = w.light(position+Y*1.34,"8ce2ff" if wet else "ffcc85",1.6,4.4)
	w.p.model.show()

func sample(dt: float, t: float) -> void:
	var model = w.p.model
	var rush := smoothstep(0,0.68,t)
	var arc := smoothstep(0,1,t)
	model.pose(dt,0.0,-17.5,false,false,false,0.0,w.p.soot*(1-rush))
	model.position = trail*t-Y*(2.8*t if wet else 1.2*t+2.4*t*t)
	model.rotate_object_local(X,-rush*dt*1.32)
	model.rotate_object_local(Vector3.BACK,dt*(0.49+0.84*rush))
	var surface := position+trail*0.16
	if not sounded and t>=0.115:
		sounded = true
		w.sound("splash" if wet else "page",surface)
	if wet:
		ripple.splash(trail*0.16,(t-0.115)/0.87,2.36)
	else:
		for i in leaves.size():
			var u := maxf(0,t-0.041*i)
			var ray := X.rotated(Y,i*2.399+u*1.8)
			var page := leaves[i]
			page.position = ray*(0.25+u*(1.5+cos(i)))+Y*(0.43+u*(2+sin(i)*1.5)-2.31*u*u)
			page.rotation = Vector3(u*3.88+i,i+u*3.73,0.5+u*4.1)
			page.scale = Vector3.ONE*(0.003+0.47*smoothstep(0,0.26,u))
	rim.light_energy = 1.54+1.8*sin(PI*rush)
	var camera: Camera3D = w.p.camera
	var target := surface+Y*0.84*(1-arc)
	if not wet:
		target += model.position*0.75
	var retreat := start.basis.z.slide(Y).normalized()
	var offset := retreat*(3.15-1.29*arc)+Y*(1.48+2.54*arc)+start.basis.x*0.89*arc
	var eye: Vector3 = target+offset.normalized()*camera._clear_length(target,offset)
	var shot := Transform3D(Basis.looking_at(-offset),eye)
	camera.global_transform = start.interpolate_with(shot,smoothstep(0,0.58,t))
	camera.fov = lerpf(lens,53.0,rush)

func finish() -> void:
	w.p.model.position = Vector3.ZERO
	rim.queue_free()
	queue_free()
