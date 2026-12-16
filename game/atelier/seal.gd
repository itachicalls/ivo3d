extends Node3D
## All positions under this node are local to the cabinet's front. The
## gameplay target never changes position as its painted surface runs.
const Liquid = preload("res://atelier/liquid.gd")
const Stitch = preload("res://chapters/home_stitch.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const RED := Color("c43142")
const HOT := Color("ff6b31")
var wax: Node3D
var face: MeshInstance3D
var rest: Transform3D
var spill: MeshInstance3D
var streams: Array[MeshInstance3D] = []
var drops: Array[Liquid] = []
var flight := PackedFloat32Array()
var release := PackedVector3Array()
var chips: Array[MeshInstance3D] = []
var result := ""
var amount := 0.0
var cooling := 0.0
var done := false

func install(at: Vector3, yaw: float, target: Node3D, saved: String) -> void:
	position = at
	rotation.y = yaw
	wax = target
	if wax:
		face = wax.get_node("carving")
		rest = face.transform
		face.extra_cull_margin = 1.04
	if saved!="broken":
		spill = _puddle()
		spill.hide()
	if saved.is_empty():
		for i in 5:
			streams.append(Liquid.glass(self,RED))
			streams[i].hide()
			flight.append(-1)
			release.append(Vector3.ZERO)
			var bead := Liquid.new()
			add_child(bead)
			bead.prepare(HOT)
			drops.append(bead)
	else:
		finish(saved,true)

func _puddle() -> MeshInstance3D:
	# A single skin, with a broad flat centre and a rolled wet edge. The
	# last strip of the gilded rim is left half buried in the surface.
	var pool := Stitch.new()
	var profile := [Vector2(0,0.094),Vector2(0.4,0.091),Vector2(0.72,0.077),
		Vector2(0.91,0.066),Vector2(0.98,0.053),Vector2(1,0.026),Vector2(0.99,0.001)]
	var gold := PackedVector3Array()
	var spatter := PackedVector3Array()
	for i in 97:
		var a := TAU*i/96
		var ray := X.rotated(Y,a)
		var reach := 1.0+0.092*sin(5*a)+0.058*cos(8*a+1.43)+0.027*cos(13*a)
		var edge := ray*Vector3(0.69,0,0.38)*reach
		for j in profile.size():
			var q: Vector2 = profile[j]
			var pos := edge*q.x+Y*(q.y+sin(a*7)*q.x*0.004)
			var n := pool.vertices.size()
			pool.vertices.append(pos)
			pool.normals.append(Y.slerp(ray,smoothstep(2.0,6.0,j)))
			pool.pigments.append(RED.darkened(0.22*q.x+0.05*sin(a*4)*q.x))
			pool.finish.append(Vector2(0.13,-1))
			if i and j:
				var prev := n-profile.size()
				pool.indices.append_array(PackedInt32Array([prev-1,prev,n]))
				if j>1:
					pool.indices.append_array(PackedInt32Array([prev-1,n,n-1]))
		if i<79:
			gold.append(Vector3(0.082,0.088+0.012*sin(a*4.0),0)+ray*Vector3(0.23,0,0.116))
		if i%13==7:
			spatter.append(edge*1.14+Y*0.007)
	# Keep the indexed radial strips contiguous before adding loose drops.
	for i in spatter.size():
		pool.bead(spatter[i],0.025+0.016*cos(i*5),0.015,RED,0.18,true,12)
	pool.wire(gold,0.011,Stitch.GOLD,0.18)
	return pool.hang(self,"CoolingWax",Z*0.39)

func finish(outcome: String, restored := false) -> void:
	result = outcome
	if outcome=="broken":
		if wax:
			wax.hide()
		for i in 13:
			var p := Stitch.new()
			var corner := Vector3(0.06+0.042*sin(i),0.04,0.135)
			p.tube([-X*0.08,Vector3.ZERO,corner],[0.009,0.093,0.016],RED.darkened(0.1+i%4*0.053),5)
			if i%3==0:
				p.wire([-X*0.08+Y*0.04,Y*0.075,corner*0.7+Y*0.06],0.012,Stitch.GOLD)
			chips.append(p.hang(self,"BrokenWax"))
	if restored:
		cooling = 1.0
		amount = 1.0
	advance(0,0.0)

func advance(dt: float, input: float) -> void:
	if done:
		return
	if result.is_empty() and amount==0 and input==0 and flight.count(-1.0)==flight.size():
		return
	if not result.is_empty():
		cooling = minf(1.0,cooling+dt/0.87)
	if result=="broken":
		_fragments()
	else:
		amount = move_toward(amount,0.72*input if result.is_empty() else 1.0,dt*0.88)
		_melt(dt)
	if cooling>=1.0:
		done = true
		if wax:
			wax.hide()
		for flow in drops:
			flow.queue_free()
		for stem in streams:
			stem.queue_free()
		drops.clear()
		streams.clear()

func _melt(dt: float) -> void:
	var hot := smoothstep(0.02,0.94,amount)
	var settle := smoothstep(0.16,0.97,amount)
	var local := Transform3D.IDENTITY
	if face:
		face.set_instance_shader_parameter("soften",hot)
		face.scale = rest.basis.get_scale()*Vector3(1.0-0.31*settle*settle,1.0-0.995*settle,1.0)
		face.position = rest.origin.lerp(Vector3(0,position.y-wax.position.y+0.021,0.31),settle)
		local = global_transform.affine_inverse()*face.global_transform
		wax.visible = amount<0.972
	spill.visible = amount>0.245
	var growth := smoothstep(0.245,0.91,amount)
	spill.scale = Vector3.ONE*(0.01+0.99*sqrt(growth))
	for i in streams.size():
		var seed := fposmod(i*0.618,1)
		var run := smoothstep(0.036+seed*0.19,0.56+seed*0.18,amount)
		var base := local*Vector3((i-2)*0.081,0.165+0.019*sin(i),0.049+hot*0.019)
		var toe := base-Y*minf(maxf(0.0,base.y-0.16),0.23+run*(0.28-0.15*seed))
		var width := 0.005+0.046*sin(PI*run)
		var flow := streams[i]
		flow.visible = run>0.0 and run<1.0 and base.y>0.17
		flow.position = base.lerp(toe,0.5)
		flow.scale = Vector3(width,maxf(0.001,0.6*base.distance_to(toe)),width)
		# Detached wax falls under its own clock even if the lamp is lowered.
		if flight[i]<0 and amount>0.071+0.32*seed:
			flight[i] = 0
		if flight[i]>=0:
			if flight[i]<0.32:
				release[i] = toe
			flight[i] += dt/(0.67+0.28*seed)
			var end := Vector3(release[i].x*0.94,0.019+0.068*spill.scale.y,0.31+0.19*seed)
			drops[i].sample(release[i],end,flight[i],0.061,0.21)
			if flight[i]>=1.0 and amount<0.05:
				flight[i] = -1

func _fragments() -> void:
	if spill:
		spill.hide()
	for flow in streams:
		flow.hide()
	for bead in drops:
		bead.hide()
	for i in chips.size():
		var piece := chips[i]
		var ray := Y.rotated(Z,TAU*i/13)
		var origin := ray*0.47+Vector3(0,1.27,0.14)
		var foot := Vector3(ray.x*0.89,0.068,0.28+absf(ray.y)*0.65)
		var t := smoothstep(0,0.58+i*0.021,cooling)
		piece.position = origin.lerp(foot,t)+Y*(0.47*sin(PI*t)+0.103*sin(PI*smoothstep(0.82,1.0,cooling)))
		piece.rotation = Vector3(sin(PI*t)*i,t*i,sin(PI*t)*2.41)
