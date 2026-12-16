extends Node3D
## Stage owns the clock; each returned node is a transform-only handle.
## GLBs are one metre tall with baked local pivots and share their mesh resources.

const PIGMENT := preload("res://cast/pigment.gdshader")
const BRISTLE := preload("res://cast/bristle.png")
const MOTHS := ["moth", "moth_small", "loom_moth", "ink_moth", "husk_moth"]
const STILL := ["pear", "lantern", "ivo_boots"]

class Rig:
	var handle: Node3D
	var pose: Node3D
	var head: Node3D
	var left: Node3D
	var right: Node3D
	var arms: Array[Node3D] = []
	var pendulum: Node3D
	var trail: Node3D
	var dye := ShaderMaterial.new()
	var kind: String
	var state := "idle"
	var clock := 0.0
	var breath := 0.0
	var wing := 0.0
	var signal_mix := Vector4.ZERO
	var target := Vector4.ZERO
	var moth := false


var _company: Dictionary[int, Rig] = {}
var _repertory: Dictionary[String, PackedScene] = {}
var _serial := 0


func actor(kind: String, at: Vector3, height: float) -> Node3D:
	# The companion normal maps and duplicate cloak painting refer to the same forms.
	var stem := kind.trim_suffix("_n")
	if stem == "ivo_cloak":
		stem = "ivo"
	if not _repertory.has(stem):
		var path := "res://cast/%s.glb" % stem
		if not stem.is_valid_identifier() or not ResourceLoader.exists(path):
			push_error("Missing cast portrait: " + kind)
			return null
		_repertory[stem] = load(path) as PackedScene
	var rig := Rig.new()
	rig.kind = stem
	rig.moth = stem in MOTHS
	rig.handle = Node3D.new()
	rig.handle.name = kind
	rig.handle.position = at
	# Keep requested size separate from both gameplay and animated transforms.
	var stature := Node3D.new()
	stature.name = "Stature"
	stature.scale = Vector3.ONE * height
	rig.handle.add_child(stature)
	rig.pose = Node3D.new()
	rig.pose.name = "Motion"
	stature.add_child(rig.pose)
	var portrait := _repertory[stem].instantiate() as Node3D
	rig.pose.add_child(portrait)
	rig.dye.shader = PIGMENT
	rig.dye.set_shader_parameter("bristle", BRISTLE)
	for child in portrait.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.material_override = rig.dye
		mesh.extra_cull_margin = 0.2
		mesh.set_instance_shader_parameter("pivot", mesh.position)
		match String(mesh.name):
			"crown": rig.head = mesh
			"wing_l": rig.left = mesh
			"wing_r": rig.right = mesh
			"arm_l", "arm_r": rig.arms.append(mesh)
			"charm": rig.pendulum = mesh
			"trail": rig.trail = mesh
	add_child(rig.handle)
	_serial += 1
	rig.clock = fmod(float(_serial) * 2.399963, TAU)
	rig.wing = rig.clock * 1.7
	_company[rig.handle.get_instance_id()] = rig
	return rig.handle


func mood(actor_node: Node3D, state: String) -> void:
	if not is_instance_valid(actor_node):
		return
	var rig := _company.get(actor_node.get_instance_id()) as Rig
	if rig == null or rig.state == state:
		return
	rig.state = state
	match state:
		"kept": rig.target = Vector4(1, 0, 0, 0)
		"wind": rig.target = Vector4(0, 1, 0, 0)
		"strike": rig.target = Vector4(0, 0, 1, 0)
		"hurt": rig.target = Vector4(0, 0, 0, 1)
		_: rig.target = Vector4.ZERO


func tick(dt: float) -> void:
	for id in _company.keys():
		var rig := _company[id]
		if not is_instance_valid(rig.handle) or rig.handle.is_queued_for_deletion():
			_company.erase(id)
		elif rig.handle.visible and rig.kind not in STILL:
			_animate(rig, dt)


func _animate(r: Rig, dt: float) -> void:
	r.clock += dt
	var t := r.clock
	var rate := 33.0 if r.state in ["strike", "hurt"] else 8.0
	r.signal_mix = r.signal_mix.lerp(r.target, 1.0 - exp(-dt * rate))
	var calm := r.signal_mix.x
	var draw := r.signal_mix.y
	var rush := r.signal_mix.z
	var pain := r.signal_mix.w
	var agitation := 1.0 - 0.42 * calm + 0.7 * draw + 0.38 * rush
	r.breath += dt * agitation * (3.7 if r.kind == "wickling" else 2.18)
	var pulse := sin(r.breath + 0.32 * sin(t * 0.74))
	var heave := 0.007 * pulse - 0.105 * draw + 0.034 * rush - 0.06 * pain
	r.pose.scale.y = 1.0 + heave
	r.dye.set_shader_parameter("disposition", r.signal_mix)
	r.dye.set_shader_parameter("beat", Vector2(t, pulse))
	if r.head != null:
		r.head.rotation = Vector3(
			0.039 * pulse + 0.15 * calm + 0.19 * draw - 0.12 * rush - 0.2 * pain,
			0.12 * sin(t * 0.89) * (1.0 - rush) + 0.09 * pain * sin(t * 33.0),
			0.045 * sin(t * 1.24) - 0.13 * pain
		)
	if r.kind == "cinder":
		r.pose.position.y = 0.065 + 0.036 * sin(t * 2.36) + 0.008 * sin(t * 4.5)
		r.pose.rotation.z = 0.023 * sin(t * 1.62)
		for arm in r.arms:
			arm.rotation.x = 0.07 * sin(t * 2.36 - 0.74 + arm.position.x * 7.0)
			arm.rotation.z = signf(arm.position.x) * (0.064 + 0.042 * pulse)
	if r.pendulum != null:
		r.pendulum.rotation.z = 0.086 * sin(t * 1.97)
		r.pendulum.rotation.x = 0.06 * sin(t * 1.64)
	if r.trail != null:
		r.trail.rotation.y = 0.21 * sin(t * 2.21) * agitation
		r.trail.rotation.x = 0.105 * sin(t * 2.21 - 0.74) + 0.23 * draw
		if r.kind == "bell_jelly":
			r.pose.position.y = 0.061 + 0.056 * pulse
			r.pose.rotation.z = 0.16 * sin(t * 1.26)
	if r.left == null or r.right == null:
		return
	var speed := 17.0
	if r.kind == "loom_moth":
		speed = 4.7
	elif r.kind == "mask_gull":
		speed = 6.8
	elif r.kind == "mantis":
		speed = 5.3
	r.wing += dt * speed * agitation
	var flap := sin(r.wing) + 0.13 * sin(2.0 * r.wing)
	if r.moth:
		var sweep := -0.14 + 0.66 * flap + 0.34 * draw
		r.right.rotation.y = sweep
		r.left.rotation.y = -sweep
		r.pose.position.y = 0.066 + 0.038 * pulse - 0.012 * flap
		r.pose.rotation.x = 0.036 * pulse + 0.28 * rush
	else:
		var spread := 0.095 * flap - 0.29 * draw + 0.18 * rush
		if r.kind == "mask_gull":
			spread = 0.44 * flap + 0.25 * draw - 0.13 * rush
			r.pose.position.y = 0.069 + 0.037 * pulse - 0.022 * flap
		r.right.rotation.z = spread
		r.left.rotation.z = -spread
