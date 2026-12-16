extends Node3D
## A lamp-moth nested in a broken circlet. Three draws per ally;
## the hinges open on the same clock as the calmed creature.

const Brush = preload("res://scenery/brush.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("ffc24d")
const RIM := Color("fff2ba")
const MINT := Color("70fce2")
const INK := Color("5a2635")
static var _setting: ArrayMesh
static var _wing: ArrayMesh
static var _metal: ShaderMaterial
var _wings: Array[MeshInstance3D] = []
var _rim: MeshInstance3D
var _age := 0.0
var _accent := 0.0

func _init() -> void:
	if not _setting:
		_setting = _circlet()
		_wing = _enamel()
		_metal = ShaderMaterial.new()
		_metal.shader = preload("res://combat/gilt.gdshader")
	_rim = _piece(_setting)
	for side in [-1,1]:
		var wing := _piece(_wing)
		wing.scale.x = side
		wing.position = Vector3(side*0.012,0.021,0.056)
		_wings.append(wing)

func _piece(mesh:Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _metal
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func follow(dt:float,feet:Vector3,height:float,phase:float,calling:bool,still:bool) -> void:
	_age += dt
	var t := phase + 0.7*_age
	var size := clampf(0.63+height*0.15,0.76,1.08)
	var open := 1.0 if still else smoothstep(0,0.40,_age)
	var lift := 0.0 if still else 0.037*sin(t*1.68) + 0.048*sin(open*PI)
	_accent = move_toward(_accent,float(calling),dt*6.0)
	global_position = feet + Y*(height + size*(0.19 + 0.19*open) + lift)
	var camera := get_viewport().get_camera_3d()
	var axes := camera.global_basis if camera else Basis.IDENTITY
	var bank := 0.0 if still else 0.052*sin(t*1.23)
	global_basis = axes * Basis(Z,bank) * (size * (0.07+0.93*open+0.12*sin(open*PI)))
	var fold := 0.17 if still else 0.32+0.24*sin(t*3.7)+0.075*sin(t*7.4)
	var gleam := Vector2(0.0 if still else t,_accent+1.3*(1.0-open))
	_rim.set_instance_shader_parameter(&"gleam",gleam)
	for i in 2:
		var side := 2*i-1
		_wings[i].basis = Basis(Y,side*lerpf(1.49,fold,open)) * Basis(Z,side*0.18*_accent) \
			* Basis.from_scale(Vector3(side,1,1))
		_wings[i].set_instance_shader_parameter(&"gleam",gleam)

static func _circlet() -> ArrayMesh:
	var work := Brush.new()
	# A low oval in perspective. The far wire passes behind the wings.
	work.hoop(Vector3.ZERO,X*0.357,Vector3(0,0.117,-0.22),0.009,GOLD,1.28,64)
	for side in [-1,1]:
		var arc := PackedVector3Array()
		var widths := PackedFloat32Array()
		for j in 32:
			var u := j/31.0
			var a := u*2.24
			arc.append(Vector3(side*0.393*sin(a),-0.145*cos(a)+0.043*u,0.213*cos(a)))
			widths.append(0.001+0.016*pow(maxf(0,sin(PI*u)),0.75))
		work.tube(arc,widths,GOLD,8,1.0)
		for n in [9,13,17]:
			var at := arc[n]
			work.blade(at,X*side*0.058+Y*(0.038+n*0.002),Vector3(-side*0.014,0.012,0),RIM,1.1)
		work.bead(arc[-1],0.015,0.017,RIM,1.7,false,10)
		work.wire([Y*0.052+Z*0.07,Vector3(side*0.03,0.107,0.054),
			Vector3(side*0.065,0.131,0.042)],0.005,RIM,1.4)
	work.bead(Vector3(0,0.013,0.07),0.021,0.071,GOLD,1.55,true,14)
	work.bead(Vector3(0,0.071,0.075),0.023,0.023,RIM,2.2,false,12)
	var pin := Vector3(0,-0.13,0.22)
	work.hoop(pin,X*0.043,Y*0.045,0.007,GOLD,1.12,24)
	work.bead(pin,0.03,0.039,MINT,1.74,true,12)
	work.tube([pin-Y*0.04,pin-Y*0.061,pin-Y*0.108],[0.002,0.018,0.001],RIM,8,1.55)
	return work.bake()

static func _enamel() -> ArrayMesh:
	var w := Brush.new()
	# Cloisonné: scalloped outer margins, radial veins and a blue eyespot.
	for upper in [true,false]:
		var edge := PackedVector3Array()
		var origin := Vector3.ZERO if upper else -Y*0.018
		for i in 25:
			var u := i/24.0
			var a := lerpf(0.01,1.24,u) if upper else lerpf(-1.23,-0.02,u)
			var span := (0.206 + 0.084*sin(PI*u) - 0.128*pow(u,4)) if upper \
				else (0.108 + 0.084*sin(PI*u) + 0.032*u)
			span += 0.006*sin(u*TAU*4.0)
			var end := origin + Vector3(cos(a),sin(a),-0.11)*span
			if i>0:
				var prev := edge[-1]
				var base := origin.lerp(prev,0.07)
				var tip := origin.lerp(end,0.07)
				var m := origin.lerp(prev,0.71)+Z*0.023
				var n := origin.lerp(end,0.71)+Z*0.023
				w.panel(base,m,n,tip,Color("ff9838") if upper else Color("39b8b6"),0.94)
				w.panel(m,prev,end,n,Color("ab4b25") if upper else Color("205066"),0.36)
			if i%6==0:
				w.wire([origin,origin.lerp(end,0.71)+Z*0.026,end],0.0045,GOLD,1.12)
			edge.append(end)
		w.wire(edge,0.008,RIM,1.45,6)
	var eye := Vector3(0.152,0.116,0.016)
	w.bead(eye,0.046,0.044,INK,0.08,false,14)
	w.hoop(eye+Z*0.024,X*0.038,Y*0.037,0.006,GOLD,1.08,18)
	w.bead(eye+Z*0.037,0.023,0.023,MINT,1.6,true,12)
	return w.bake()
