extends Node3D
## One performance per resolved encounter. The chapter commits the outcome;
## this performance never awards anything, holds input or advances a quest.
const Props = preload("res://cast/keepsakes.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const LENGTH := {"registrar":3.48,"chorister":4.15,"rehearsal":2.9,"draft":2.58}
var w
var kind: String
var actor: Node3D
var kept: bool
var pieces: Array[Node3D] = []
var leaves: Array[Node3D] = []
var light: OmniLight3D
var age := 0.0
var done := false
var pan := true
var framed := false
var weight := 0.0
var initial: Vector3
var mark: Vector3
var angle: Vector3
var view: Vector3
var look: Vector3

func start(stage, role: String, figure: Node3D, saved: bool, settled: bool) -> void:
	w = stage
	kind = role
	actor = figure
	kept = saved
	initial = actor.position
	angle = actor.rotation
	# Keep the object on the boards, even when the last hit came from the air.
	mark = initial
	if kind in ["rehearsal","draft"]:
		mark = Vector3(0,0,-48)
	position = mark
	light = w.light(mark+Y*1.2,"ffb05e" if kept else "95ccdf",0,5.4)
	w.cast.mood(actor,"kept" if kept else "idle")
	match kind:
		"registrar":
			for lid in [false,true]:
				var book := Props.new()
				book.ledger(lid,kept)
				pieces.append(book.hang(self,"Cover" if lid else "Folio"))
			_scatter(25,settled)
		"chorister": _scatter(18,settled)
		"rehearsal":
			for side: float in [-1,1]:
				var half := Props.new()
				half.mask(side,kept)
				pieces.append(half.hang(self,"HalfMask"))
			_scatter(30,settled)
		"draft":
			if not kept:
				_scatter(17,settled)
	if settled:
		age = LENGTH[kind]
	advance(0.0)

func _scatter(count: int, settled: bool) -> void:
	if settled:
		count = 3 if kind in ["registrar","chorister"] else 0
	if not count:
		return
	var model := Props.new()
	match kind:
		"registrar": model.leaf()
		"chorister": model.feather(kept)
		_: model.flakes(kind=="draft")
	var first := model.hang(self,"Trace")
	leaves.append(first)
	for i in range(1,count):
		var copy := MeshInstance3D.new()
		copy.mesh = first.mesh
		copy.material_override = first.material_override
		add_child(copy)
		leaves.append(copy)

func advance(dt: float) -> void:
	if done:
		return
	var old := age
	age += dt
	var t := clampf(age/LENGTH[kind],0,1)
	var cue := age>0.67 and old<=0.67
	var late: bool = t>0.81 and old/LENGTH[kind]<=0.81
	if cue:
		w.sound({"registrar":"page","chorister":"flutter","rehearsal":"mirror","draft":"coat"}[kind],initial)
	if late and kind!="draft":
		w.sound({"registrar":"clang","chorister":"thaw","rehearsal":"shard_hit"}[kind],mark)
	light.light_energy = 0.23 + 2.4*sin(t*PI)
	match kind:
		"registrar": _file(t)
		"chorister": _fly(t)
		"rehearsal": _unmask(t)
		"draft": _daughter(t)
	if t>=1.0:
		done = true
		actor.visible = kind=="draft" and kept
		w.cast.gesture(actor,"idle",0)
		light.visible = kind!="draft"
		for i in leaves.size():
			if i>=3 or kind in ["draft","rehearsal"]:
				leaves[i].queue_free()
		leaves.clear()
		return
	var moving := Input.get_vector("left","right","forward","back").length()>0.22
	if not w.busy() and (moving or not w.p.is_on_floor() or w.p.evading):
		pan = false
	if w.g.book.options.reduced_motion:
		pan = false
	weight = move_toward(weight,1.0 if pan and t<0.79 else 0.0,dt*(2.7 if pan else 5.3))

func frame() -> void:
	# Only the rendered shot changes. Steering is still the keeper's orbit.
	framed = false
	if done or weight<=0 or not actor.is_visible_in_tree():
		return
	var lens: Camera3D = w.p.camera
	var target := mark+look
	var eye := mark+view
	if not w.foes.clear(target,eye):
		return
	var blend := smoothstep(0,1,weight)
	var shot := Transform3D(Basis.looking_at(target-eye),eye)
	lens.global_transform = lens.global_transform.interpolate_with(shot,blend)
	lens.fov = lerpf(lens.fov,48.5 if kind=="chorister" else 45.5,blend)
	framed = weight>0.075

func _file(t: float) -> void:
	var open := smoothstep(0.0,0.32,t)
	var seal := smoothstep(0.67,0.88,t)
	var fade := smoothstep(0.18,0.72,t)
	actor.rotation.y = lerp_angle(angle.y,0.0,open)
	actor.rotation.x = angle.x*(1.0-open)
	w.cast.gesture(actor,"release",open)
	w.cast.unwrite(actor,fade,0)
	pieces[0].scale = Vector3.ONE*maxf(0.005,smoothstep(0.12,0.38,t))
	pieces[1].scale = pieces[0].scale
	pieces[1].position = Vector3(-0.67,0.391,0)*pieces[0].scale.x
	pieces[1].rotation.z = lerpf(PI*0.97,-0.028,seal)+0.072*sin(PI*smoothstep(0.88,0.97,t))
	light.position = mark+Y*(3.45-2.81*fade)
	for i in leaves.size():
		var leaf := leaves[i]
		var seed := fposmod(i*0.618,1)
		var u := smoothstep(0.09+seed*0.29,0.59+seed*0.22,t)
		var a := i*2.399+u*(4.75 if kept else -3.15)
		var radius := 0.56*(1-u)+(2.2+seed)*sin(PI*u)
		var p := Vector3(sin(a)*radius,lerpf(1.3+seed*3.7,0.26,u)+1.42*sin(u*PI),cos(a)*radius)
		if i<3:
			p += Vector3(-1.38+0.28*i,-0.201,0.36+i*0.38)*u
		leaf.position = p
		leaf.rotation = Vector3(PI*sin(u*PI),a*(1-u)+i*0.44,0.72*sin(u*3*PI))
		leaf.scale = Vector3.ONE*maxf(0.012,smoothstep(0,0.16,u))
		leaf.visible = u>0 and (u<1.0 or i<3)
	# Hold on the raised hands until the paper takes the face with it.
	var descend := smoothstep(0.41,0.8,t)
	look = Vector3(-0.29*descend,3.24-2.7*descend,0)
	view = Vector3(-5.12+2.64*descend,2.6+1.16*open,9.76-5.51*descend)

func _fly(t: float) -> void:
	var rise := smoothstep(0.14,1,t)
	var stretch := smoothstep(0.01,0.28,t)
	var sign_x := 1.0 if kept else -1.0
	var lift := 14.0*rise+0.34*sin(rise*20)*stretch
	var arc := Vector3(sign_x*8.8*rise*rise,lift,-15*rise)
	actor.position = initial+arc
	actor.rotation.y = lerp_angle(angle.y,sign_x*2.66,smoothstep(0.14,0.66,t))
	actor.rotation.z = -sign_x*0.36*sin(PI*rise)
	w.cast.gesture(actor,"soar",stretch)
	w.cast.unwrite(actor,smoothstep(0.75,1.0,t),1)
	light.position = actor.position+Y*2.3
	for i in leaves.size():
		var u := smoothstep(0.11+0.015*i,0.65+0.018*i,t)
		var falling := sin(PI*u)
		var leaf := leaves[i]
		var side := 1.0 if i%2==0 else -1.0
		var x := side*(1+i%6*0.46+falling*cos(u*9+i))
		var end := Vector3(-1.3+i*1.2,0.04,0.13+sin(i*7)*0.39) if i<3 else Vector3(2*x,-8,2.5)
		leaf.position = Vector3(x,3.7+falling*1.34+i%4*0.45,falling*cos(i)).lerp(end,u*u)
		leaf.rotation = Vector3(0.65*falling,sin(i+u*6)*1.32,sin(u*13+i)*1.46*falling)
		leaf.visible = u>0 and (u<1.0 or i<3)
	# Dolly inside the first cage's fly line, across the bird's bank.
	look = Y*3.18+arc*(1.0-0.23*rise)
	view = Vector3(sign_x*(-5.9+13.6*smoothstep(0.1,0.91,t)),1.57+lift*0.43,8.32-0.91*rise)

func _unmask(t: float) -> void:
	var lift := smoothstep(0.0,0.26,t)
	var dissolve := smoothstep(0.22,0.71,t)
	var land := smoothstep(0.38,0.84,t)
	actor.rotation.x = angle.x*(1-lift)
	actor.rotation.y = lerp_angle(angle.y,-0.42,lift)
	w.cast.gesture(actor,"unmask",lift)
	w.cast.unwrite(actor,dissolve,1)
	var from := initial-mark+Y*1.75+actor.basis.z*0.31
	for i in 2:
		var side := 1.0 if i==1 else -1.0
		var mask := pieces[i]
		mask.visible = lift>0.9
		var apart := (0.0 if kept else 0.47)*land
		mask.scale = Vector3.ONE*lerpf(0.57,1.0,smoothstep(0.22,0.61,t))
		mask.position = from.lerp(Vector3(apart*side,0.06,0.1),land*land)+Y*(
				0.64*sin(PI*land)+0.16*sin(PI*smoothstep(0.84,0.98,t)))
		mask.rotation = Vector3(lerpf(0,-PI*0.5,land),lerp_angle(-0.16,side*apart,land),0)
	light.position = mark+pieces[0].position+Y*0.6
	_dust(t)
	look = (initial-mark+Y*1.49).lerp(Y*0.39,land*land)
	view = look+Vector3(-2.26+1.12*land,0.4+1.9*land,3.67-1.48*land)

func _daughter(t: float) -> void:
	var gather := smoothstep(0,0.38,t)
	actor.rotation.x = angle.x*(1.0-gather)
	if kept:
		actor.position = initial.lerp(mark,smoothstep(0.48,0.99,t))
		w.cast.gesture(actor,"offer",gather*(1.0-smoothstep(0.56,1,t)))
	else:
		w.cast.gesture(actor,"reach",gather)
		w.cast.unwrite(actor,smoothstep(0.18,0.81,t),2)
		_dust(t)
	look = actor.position-mark+Y*1.39
	view = look+Vector3(2.91-1.1*t,0.15,3.97)

func _dust(t: float) -> void:
	for i in leaves.size():
		var leaf := leaves[i]
		var seed := fposmod(i*0.618,1)
		var u := smoothstep(0.19+seed*0.24,0.73+seed*0.22,t)
		var ray := X.rotated(Y,i*2.399)
		var spread := (0.24+seed*1.55)*u
		leaf.position = initial-mark+ray*spread+Y*((1.92-0.85*seed)*(1.0-u*u))
		leaf.scale = Vector3.ONE*maxf(0.012,sin(u*PI))
		leaf.rotation.x = u*PI*2.5+i
		leaf.visible = u>0.0 and u<1.0
