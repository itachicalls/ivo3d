extends Node3D
## Stage owns the clock; each returned node is a transform-only handle.
## GLBs are one metre tall with baked local pivots and share their mesh resources.

const PIGMENT := preload("res://cast/pigment.gdshader")
const BRISTLE := preload("res://cast/bristle.png")
const MOTHS := ["moth", "moth_small", "loom_moth", "ink_moth", "husk_moth"]
const STILL := ["pear", "lantern", "ivo_boots"]
const QUADRUPEDS := ["wickling", "margin_hound", "ink_blot"]
const INSECTS := ["snuff_beetle", "mantis"]
const BIRDS := ["heron", "chorister", "mask_gull"]
const SIDES := ["l", "r"]

# Time to arrive in the held pose, not a timer for releasing an attack.
# Allow for the shortest tell (including the injured mantis's quicker wind).
const LOAD_TIME := {
	"wickling": 0.49, "snuff_beetle": 0.72, "husk_moth": 0.43,
	"mantis": 0.46, "mask_gull": 0.68, "heron": 0.63,
	"ink_blot": 0.39, "ink_moth": 0.50, "margin_hound": 0.41,
	"auditor": 0.67, "salt_mannequin": 0.43, "borrower": 0.39, "chorister": 0.94,
}

# Contact has its own clock. A glancing blow during a windup, another hit
# on an open shell and a killing blow need not change the actor's mood.
class Impact:
	var away: Vector3
	var strength: float
	var final: bool
	var age := 0.0
	var start_kick: Vector4
	var start_whip: Vector4
	var start_drag: Vector4

	# Each successive link takes longer to reverse and settle. A second
	# hit takes over from the actual deflection, never a summed impulse.
	func pulse(start: Vector4, drive: Vector4, delay: float, rise: float) -> Vector4:
		var t := age - delay
		var recoil := 1.0 - 1.24 * smoothstep(rise, rise + 0.13, t)
		recoil += 0.24 * smoothstep(rise + 0.13, rise + 0.30, t)
		if final:
			recoil = 1.0 - 0.28 * smoothstep(rise, rise + 0.22, t)
		return start.lerp(drive * recoil, smoothstep(0.0, rise, t))


class Rig:
	var handle: Node3D
	var pose: Node3D
	var parts: Dictionary[String, Node3D] = {}
	var rest: Dictionary[String, Vector3] = {}
	var palms: Dictionary[String, Basis] = {}
	var leg_bounds: Dictionary[String, AABB] = {}
	var dye := ShaderMaterial.new()
	var kind: String
	var height: float
	var moth := false
	var quad := false
	var insect := false
	var bird := false
	var previous: Vector3
	var yaw: float
	var sampled := false
	var speed := 0.0
	var turn := 0.0
	var gait := 0.0
	var stride := 0.0
	var cycle := 0.0
	var state := "idle"
	var age := 0.0
	var calm := 0.0
	var draw := 0.0
	var strike := 0.0
	var hurt := 0.0
	var hit: Impact
	# xyz = local displacement direction, w = undirected flinch.
	var kick := Vector4.ZERO
	var whip := Vector4.ZERO
	var drag := Vector4.ZERO
	var recovery := 0.0
	var action := "idle"
	var amount := 0.0
	var clock := 0.0
	var breath := 0.0
	var inhale := 0.0
	var wing := 0.0
	var tail := 0.0
	var tip := Vector3.ZERO

	func rotate_part(key: String, angles: Vector3) -> void:
		if parts.has(key):
			# Reset the entire basis. Setting only Euler rotation would keep
			# rounding errors in scale from the previous wrist/forearm blend.
			parts[key].basis = Basis.from_euler(angles)

	# Children are flat, translation-only siblings in the export. Use the
	# original portrait coordinates even when a parent was already attached.
	func attach(key: String, parent_key: String) -> void:
		if parts.has(key) and parts.has(parent_key):
			var piece := parts[key]
			var scene_owner := piece.owner
			piece.owner = null
			piece.reparent(parts[parent_key], false)
			piece.owner = scene_owner
			piece.position = rest[key] - rest[parent_key]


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
	rig.height = maxf(height, 0.001)
	rig.moth = stem in MOTHS
	rig.quad = stem in QUADRUPEDS
	rig.insect = stem in INSECTS
	rig.bird = stem in BIRDS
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
		var key := String(mesh.name)
		rig.parts[key] = mesh
		rig.rest[key] = mesh.position
		if key.begins_with("leg_"):
			rig.leg_bounds[key] = mesh.get_aabb()
	for side in SIDES:
		for suffix in [side, "aux_" + side]:
			rig.attach("fore_" + suffix, "arm_" + suffix)
			rig.attach("hand_" + suffix, ("fore_" if rig.parts.has("fore_" + suffix) else "arm_") + suffix)
		if rig.parts.has("hand_" + side):
			rig.palms[side] = _palm_rest(stem, -1.0 if side == "l" else 1.0)
		rig.attach("tip_" + side, "wing_" + side)
		for pair in ["f", "b", ""]:
			var limb: String = pair + side
			rig.attach("shin_" + limb, "leg_" + limb)
			rig.attach("paw_" + limb, ("shin_" if rig.parts.has("shin_" + limb) else "leg_") + limb)
	rig.attach("charm", "hand_l")
	rig.attach("crown", "neck")
	rig.attach("tail_tip", "trail")
	add_child(rig.handle)
	_serial += 1
	rig.clock = fmod(float(_serial) * 2.399963, TAU)
	rig.breath = rig.clock
	rig.wing = rig.clock * 1.7
	rig.tail = rig.clock
	rig.cycle = rig.clock / TAU
	_company[rig.handle.get_instance_id()] = rig
	return rig.handle


## Visual only. The encounter retains ownership of the handle, even on death.
func impact(actor_node: Node3D, away: Vector3, power: int, final: bool = false) -> void:
	if not is_instance_valid(actor_node):
		return
	var r := _company.get(actor_node.get_instance_id()) as Rig
	if r == null or (r.hit and r.hit.final):
		return
	var hit := Impact.new()
	hit.away = (-actor_node.global_basis.z if away.is_zero_approx() else away).normalized()
	hit.strength = (1.0 if power <= 1 else 1.32) + (0.13 if final else 0.0)
	hit.final = final
	hit.start_kick = r.kick
	hit.start_whip = r.whip
	hit.start_drag = r.drag
	r.hit = hit
	var local := actor_node.global_basis.orthonormalized().transposed() * hit.away
	r.dye.set_shader_parameter("contact", Vector3.UP * 0.54 - local * 0.24)
	_impact_pose(r, 0.0)


func _impact_pose(r: Rig, dt: float) -> void:
	var hit := r.hit
	hit.age += dt
	if hit.final and hit.age >= 0.44:
		r.pose.hide()
		r.hit = null
		return
	# Keep the kick in world space even when the actor is turning to aim.
	# The crack origin, in contrast, stays on the struck side of the skin.
	var local := r.handle.global_basis.orthonormalized().transposed() * hit.away
	var drive := Vector4(local.x, local.y, local.z, 1.0) * hit.strength
	r.kick = hit.pulse(hit.start_kick, drive, 0.0, 0.052)
	r.whip = hit.pulse(hit.start_whip, drive, 0.024, 0.071)
	r.drag = hit.pulse(hit.start_drag, drive, 0.057, 0.093)
	var light := hit.strength * (1.0 - smoothstep(0.052, 0.31, hit.age))
	var split := smoothstep(0.103, 0.44, hit.age) if hit.final else 0.0
	r.dye.set_shader_parameter("fracture", Vector3(light, hit.age, split))
	if hit.age >= 0.45:
		r.hit = null


func mood(actor_node: Node3D, state: String) -> void:
	if not is_instance_valid(actor_node):
		return
	var rig := _company.get(actor_node.get_instance_id()) as Rig
	if rig == null or rig.state == state:
		return
	# Contact can finish on the very next combat tick. Hit the extended
	# silhouette immediately, then let the animation carry through the exit.
	# Spit and ring go straight from wind to idle in Fear._release().
	var cast_spell := rig.state == "wind" and state == "idle" and rig.kind in ["wickling", "mantis"]
	if state == "strike" or cast_spell:
		rig.strike = 1.0
		rig.draw = 0.0
		rig.recovery = 0.0
	elif state == "hurt":
		rig.hurt = 1.0
		rig.draw = 0.0
		rig.strike = 0.0
		rig.recovery = 0.0
	elif rig.state in ["strike", "hurt"]:
		rig.recovery = 1.0
	rig.state = state
	rig.age = 0.0


## Persistent shot direction. The caller owns the blend, including fade-out.
func gesture(actor_node: Node3D, action: String, amount: float) -> void:
	if not is_instance_valid(actor_node):
		return
	var rig := _company.get(actor_node.get_instance_id()) as Rig
	if rig != null:
		rig.action = action
		rig.amount = 0.0 if action == "idle" else clampf(amount, 0.0, 1.0)

func unwrite(actor_node: Node3D, amount: float, material: int) -> void:
	var rig := _company.get(actor_node.get_instance_id()) as Rig
	if rig:
		rig.dye.set_shader_parameter("unwrite",Vector2(amount, material))


func joint(actor_node: Node3D, key: String) -> Vector3:
	if not is_instance_valid(actor_node):
		return Vector3.ZERO
	var rig := _company.get(actor_node.get_instance_id()) as Rig
	if rig == null:
		return actor_node.global_position
	if rig.parts.has(key):
		return rig.parts[key].global_position
	return rig.pose.to_global(Vector3.UP * 0.5)


func tick(dt: float) -> void:
	dt = maxf(0.0, dt)
	for id in _company.keys():
		var rig := _company[id]
		if not is_instance_valid(rig.handle) or rig.handle.is_queued_for_deletion():
			_company.erase(id)
			continue
		if rig.hit:
			_impact_pose(rig, dt)
		if rig.handle.visible and rig.pose.visible and rig.kind not in STILL:
			_animate(rig, dt)
		else:
			rig.sampled = false


func _animate(r: Rig, dt: float) -> void:
	r.clock += dt
	r.age += dt
	r.calm = lerpf(r.calm, 1.0 if r.state == "kept" else 0.0, 1.0 - exp(-5.0 * dt))
	if r.state == "wind":
		r.draw = smoothstep(0.0, LOAD_TIME.get(r.kind, 0.5), r.age)
	else:
		r.draw *= exp(-12.0 * dt)
	if r.state == "strike":
		r.strike = 0.85 + 0.15 * exp(-9.0 * r.age)
	else:
		r.strike *= exp(-11.0 * dt)
	r.hurt = lerpf(r.hurt, 0.65 if r.state == "hurt" else 0.0, 1.0 - exp(-7.0 * dt))
	r.recovery *= exp(-3.6 * dt)
	_travel(r, dt)
	var effort := 1.0 + 0.36 * r.gait - 0.30 * r.calm + 0.28 * r.recovery
	r.breath += dt * effort * (3.42 if r.quad else 1.77)
	var lung := r.breath + 0.21 * sin(r.clock * 0.81)
	r.inhale = (sin(lung) + 0.16 * sin(2.0 * lung)) * (1.0 - 0.8 * r.draw)
	r.dye.set_shader_parameter("disposition", Vector4(r.calm, r.draw, r.strike, r.hurt))
	r.dye.set_shader_parameter("beat", Vector2(r.clock, r.inhale))
	_body(r)
	_look(r)
	if r.quad:
		_quadruped(r)
	elif r.insect:
		_insect(r)
	elif not r.moth:
		_biped(r)
		_arms(r)
	_secondary(r, dt)


func _travel(r: Rig, dt: float) -> void:
	# Integrate horizontal distance in figure heights. Neither a spring's
	# vertical arc nor a reset to a bank should send the legs spinning.
	var at := r.handle.position
	var yaw := r.handle.rotation.y
	var delta := Vector2(at.x - r.previous.x, at.z - r.previous.z) / r.height
	var distance := delta.length()
	var turning := 0.0
	if not r.sampled or dt <= 0.0 or distance > maxf(0.4, dt * 14.0) or r.state == "hurt":
		distance = 0.0
	else:
		turning = clampf(angle_difference(r.yaw, yaw) / (dt * 4.0), -1.0, 1.0)
	r.sampled = true
	r.previous = at
	r.yaw = yaw
	var pace := distance / maxf(dt, 0.0001)
	r.speed = lerpf(r.speed, pace, 1.0 - exp(-10.0 * dt))
	r.turn = lerpf(r.turn, turning, 1.0 - exp(-6.0 * dt))
	r.gait = lerpf(r.gait, smoothstep(0.01, 0.29, pace), 1.0 - exp(-16.0 * dt))
	var run := smoothstep(0.45, 3.1, r.speed)
	r.stride = lerpf(0.46, 0.81, run)
	if r.quad:
		r.stride = lerpf(0.61, 1.04, run)
	elif r.insect:
		r.stride = lerpf(0.40, 0.84, run)
	elif r.bird:
		r.stride = 0.56
	var direction := -1.0 if delta.dot(Vector2(sin(yaw), cos(yaw))) < 0.0 else 1.0
	var cycles := minf(distance / r.stride, dt * (5.7 if r.insect else 3.8))
	r.cycle = fposmod(r.cycle + direction * cycles, 1.0)


func _body(r: Rig) -> void:
	var phase := r.cycle * TAU
	var weight := r.gait * sin(phase)
	var settle := r.hurt * 0.09 + r.recovery * 0.075
	var pitch := 0.009 * r.inhale + settle
	var twist := 0.012 * sin(r.clock * 0.76) + 0.07 * weight
	var roll := 0.014 * weight - 0.07 * r.turn - 0.082 * r.hurt
	var shift := Vector3(0.012 * weight, 0.0, 0.0)
	var fulcrum := Vector3.UP * 0.47
	if r.quad:
		# Load the haunches; only Fear moves the figure through the air.
		pitch = 0.018 * r.inhale + 0.027 * weight + settle * 0.57
		shift.y = -r.gait * (0.025 + 0.017 * cos(phase * 2.0)) - 0.046 * r.hurt - 0.043 * r.recovery
		shift.z = -0.063 * r.draw + 0.055 * r.strike
		twist *= 0.48
		match r.kind:
			"wickling":
				shift.y -= 0.109 * r.draw
				pitch += -0.102 * r.draw + 0.095 * r.strike
			"margin_hound":
				shift.y -= 0.072 * r.draw + 0.046 * r.strike
				pitch += 0.12 * r.draw + 0.074 * r.strike
			"ink_blot":
				shift.y -= 0.078 * r.draw + 0.103 * r.strike
				twist += -0.18 * r.draw + 0.12 * r.strike
	elif r.insect:
		var beetle := r.kind == "snuff_beetle"
		fulcrum.y = 0.36
		pitch = 0.009 * r.inhale + settle * 0.33 + (0.07 if beetle else -0.092) * r.draw
		pitch += (0.037 if beetle else 0.136) * r.strike
		shift.y = -0.036 * r.draw - 0.012 * r.gait * cos(phase * 2.0)
		shift.z = -0.047 * r.draw + 0.044 * r.strike
		roll *= 0.46
		twist *= 0.39
	elif r.moth or r.kind == "mask_gull":
		var gull := r.kind == "mask_gull"
		var dive := 0.54 if gull else (0.41 if r.kind == "ink_moth" else 0.26)
		pitch += -0.21 * r.draw + dive * r.strike + 0.067 * r.gait
		roll += -0.24 * r.turn + 0.054 * sin(r.clock * 1.67)
		shift.y = 0.054 + 0.027 * sin(r.clock * 2.45) + 0.068 * r.draw
		shift.y -= (0.034 if gull else 0.013) * sin(r.wing - 0.53) + 0.061 * r.hurt
	elif r.kind in ["cinder", "bell_jelly"]:
		shift.y = 0.061 + 0.036 * sin(r.clock * 2.32) + 0.008 * sin(r.clock * 4.2)
		pitch += 0.072 * r.gait
		roll += (0.122 if r.kind == "bell_jelly" else 0.027) * sin(r.clock * 1.35)
	else:
		fulcrum.y = r.rest["leg_l"].y if r.rest.has("leg_l") else 0.0
		shift.x = -weight * (0.023 if r.bird else 0.014)
		roll += weight * (0.058 if r.bird else 0.023)
		pitch += 0.042 * r.gait - 0.085 * r.draw + 0.142 * r.strike + 0.027 * r.calm
		twist += 0.011 * sin(r.clock * 1.12 + 1.6)
		match r.kind:
			"auditor": roll += 0.072 * r.draw - 0.038 * r.strike
			"salt_mannequin": pitch += 0.092 * r.strike
			"borrower": twist += -0.18 * r.draw + 0.12 * r.strike
			"heron": pitch += -0.035 * r.draw + 0.124 * r.strike
			"chorister": pitch -= 0.06 * r.draw
	match r.action:
		"mourn": pitch += 0.084 * r.amount
		"reach": pitch += 0.075 * r.amount
		"offer": twist -= 0.078 * r.amount
		"release": pitch -= 0.053 * r.amount
		"unmask":
			twist += 0.31*r.amount
			roll -= 0.08*r.amount
		"soar":
			shift.y -= 0.051*sin(PI*r.amount)
			pitch += 0.21*sin(PI*r.amount)-0.15*r.amount
		"listen": roll += 0.024 * r.amount
	if r.hit:
		# Rock around the existing hip/keel pivot before solving the feet.
		var k := r.kick
		var flying := r.moth or r.kind == "mask_gull"
		var lean := 0.14 if r.quad or r.insect else (0.33 if flying else 0.255)
		pitch += lean * k.z
		roll -= lean * k.x
		twist += 0.17 * k.x + 0.095 * k.z - 0.12 * r.whip.x
		shift += Vector3(k.x, k.y, k.z) * (0.105 if flying else 0.041)
		if flying:
			shift.y += 0.052 * k.w - 0.096 * r.drag.w
		elif r.quad or r.insect:
			shift.y += 0.029 * k.w - 0.051 * r.whip.w
	var basis_pose := Basis.from_euler(Vector3(pitch, twist, roll))
	r.pose.transform = Transform3D(basis_pose, fulcrum + shift - basis_pose * fulcrum)


func _look(r: Rig) -> void:
	if not r.parts.has("crown") and not r.parts.has("neck"):
		return
	var t := r.clock
	# Short changes of focus followed by long holds, with less wandering
	# when facing a target. Keep the Registrar's eye close to the beam.
	var focus := 1.0 - maxf(maxf(r.draw, r.strike), r.amount)
	if r.kind == "registrar":
		focus *= 0.22
	var glance := smoothstep(-0.43, 0.46, sin(t * 0.83 + 0.6 * sin(t * 1.23))) - 0.5
	var yaw := (0.21 * glance + 0.039 * sin(t * 1.52)) * focus + 0.17 * r.turn
	var tilt := 0.036 * sin(t * 1.13) * focus - 0.119 * r.hurt
	var nod := -0.021 * r.inhale + 0.11 * r.calm + 0.146 * r.hurt + 0.08 * r.recovery
	var neck := 0.0
	match r.kind:
		"wickling": nod += -0.19 * r.draw + 0.068 * r.strike
		"ink_blot": nod += 0.15 * r.draw - 0.093 * r.strike
		"margin_hound": nod += -0.18 * r.draw + 0.157 * r.strike
		"snuff_beetle": nod += 0.15 * r.draw - 0.175 * r.strike
		"mantis":
			tilt += 0.207 * r.draw
			nod += -0.13 * r.draw + 0.106 * r.strike
		"heron":
			neck = -0.32 * r.draw + 0.75 * r.strike + r.gait * 0.073 * sin(r.cycle * TAU * 2.0)
			nod += 0.31 * r.draw - 0.72 * r.strike
			if not r.parts.has("neck"):
				nod += neck
		"chorister":
			neck = -0.205 * r.draw + 0.085 * r.calm + 0.032 * r.inhale
			nod -= 0.16 * r.draw
		"mask_gull": nod += 0.194 * r.draw - 0.236 * r.strike
		"quill_librarian": nod += 0.088 + 0.068 * sin(t * 0.93)
		"maren": tilt += 0.042
		"borrower": tilt -= 0.13 * r.draw
		_: nod += 0.109 * r.draw - 0.115 * r.strike
	match r.action:
		"mourn": nod += 0.315 * r.amount
		"listen":
			tilt += 0.174 * r.amount
			yaw -= 0.113 * r.amount
		"speak": nod += (0.048 * sin(t * 6.9) + 0.024 * sin(t * 10.3)) * r.amount
		"offer": nod += 0.091 * r.amount
		"release": nod -= 0.162 * r.amount
		"reach": nod -= 0.056 * r.amount
		"soar":
			neck -= 0.4*r.amount
			nod -= 0.24*r.amount
		"unmask": nod -= 0.31*r.amount
	var throat := Vector3(neck, yaw * 0.42, tilt * 0.28)
	if r.hit:
		# The face hangs back for the first frame, then outruns the chest.
		var snap := r.whip * 0.43 - r.kick * 0.19
		if r.bird:
			throat += Vector3(snap.z, 0.43 * snap.x, -snap.x) * 0.74
			snap = r.drag * 0.39 - r.whip * 0.21
		nod += snap.z - 0.09 * snap.y
		yaw += snap.x * 0.84
		tilt -= snap.x * 0.78 + snap.z * 0.22
	r.rotate_part("neck", throat)
	r.rotate_part("crown", Vector3(nod, yaw, tilt))


# X = forward excursion, Y = clearance. Linear stance opposes the motion
# of the root; only the return stroke eases and lifts off the ground.
func _step(phase: float, support: float) -> Vector2:
	phase = fposmod(phase, 1.0)
	if phase < support:
		return Vector2(1.0 - 2.0 * phase / support, 0.0)
	var swing := (phase - support) / (1.0 - support)
	return Vector2(2.0 * smoothstep(0.0, 1.0, swing) - 1.0, sin(PI * swing))


func _quadruped(r: Rig) -> void:
	var run := smoothstep(0.68, 2.05, r.speed)
	var duty := lerpf(0.62, 0.43, run)
	var spring := r.strike if r.kind == "wickling" and r.state == "strike" else 0.0
	for limb in ["fl", "fr", "bl", "br"]:
		var front: bool = limb.begins_with("f")
		var phase := r.cycle + (0.0 if limb.ends_with("l") else 0.5)
		# A four-beat walk closes into diagonal pairs at a trot.
		if not front:
			phase += lerpf(0.27, 0.5, run)
		var foot := _step(phase, duty)
		var travel := foot.x * 0.5 * duty * r.stride * r.gait
		var lift := foot.y * r.gait * (0.082 + 0.062 * run)
		travel = lerpf(travel, 0.245 if front else -0.22, spring)
		lift = lerpf(lift, 0.117 if front else 0.142, spring)
		# Catch the weight on the far pair; the near paws recoil in turn.
		if r.hit:
			var brace := r.whip if front else r.drag
			var end := 1.0 if front else -1.0
			travel += 0.078 * brace.z + 0.038 * end * brace.w
			lift += maxf(0.0, 0.042 * (brace.w - end * brace.z))
		_place_paw(r, limb, travel, lift, front)


func _place_paw(r: Rig, limb: String, travel: float, lift: float, front: bool) -> void:
	var leg := "leg_" + limb
	var shin := "shin_" + limb
	var paw := "paw_" + limb
	if not r.parts.has(leg):
		return
	if not r.parts.has(shin) or not r.parts.has(paw):
		r.rotate_part(leg, Vector3(-2.0 * travel, 0.0, 0.0))
		r.rotate_part(shin, Vector3((-3.4 if front else 3.4) * lift, 0.0, 0.0))
		return
	# Solve in the leg's sagittal plane using the actual bind lengths.
	# Front elbows fold back; hind knees fold forward. Angles are measured
	# from down towards +Z, hence the minus sign when applying X rotations.
	var thigh := r.rest[shin] - r.rest[leg]
	var calf := r.rest[paw] - r.rest[shin]
	var goal := r.rest[paw] + Vector3(0, lift, travel)
	var target := r.pose.transform.affine_inverse() * goal - r.rest[leg]
	var a := Vector2(thigh.y, thigh.z).length()
	var b := Vector2(calf.y, calf.z).length()
	if minf(a, b) < 0.001:
		return
	var d := clampf(Vector2(target.y, target.z).length(), absf(a - b) + 0.0001, a + b)
	var bend := -1.0 if front else 1.0
	var axis := atan2(target.z, -target.y)
	var upper := axis + bend * acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var lower := axis - bend * acos(clampf((b * b + d * d - a * a) / (2.0 * b * d), -1.0, 1.0))
	var hip := atan2(thigh.z, -thigh.y) - upper
	var hock := atan2(calf.z, -calf.y) - lower
	r.rotate_part(leg, Vector3(hip, 0.0, 0.0))
	r.rotate_part(shin, Vector3(hock - hip, 0.0, 0.0))
	r.rotate_part(paw, Vector3(-hock - r.pose.rotation.x - travel * lift * 5.0, 0.0, 0.0))


func _insect(r: Rig) -> void:
	var mantis := r.kind == "mantis"
	for side in SIDES:
		var s := -1.0 if side == "l" else 1.0
		for index in 3:
			var key: String = "leg_" + str(index) + side
			if not r.parts.has(key):
				continue
			# Outer pair and opposite middle leg support the shell together.
			var phase := r.cycle + (0.5 if (index == 1) != (s < 0.0) else 0.0)
			var foot := _step(phase, 0.57)
			var bounds := r.leg_bounds[key]
			var span := maxf(0.12, maxf(absf(bounds.position.x), absf(bounds.end.x)))
			var socket := r.rest[key]
			var sink := socket.y - (r.pose.transform * socket).y
			var sweep := -s * foot.x * r.gait * minf(0.46, 0.285 * r.stride / span)
			var raise := atan2(sink + 0.048 * foot.y * r.gait, span)
			if not mantis:
				# Fear owns the flip. The upturned feet scrabble, then tire.
				var flail := sin(r.clock * 16.0 + index * 2.0 + s) * exp(-0.62 * r.age)
				raise += r.hurt * (0.34 + 0.31 * flail)
			if r.hit:
				var wave := r.kick if index == 0 else (r.whip if index == 1 else r.drag)
				raise += 0.17 * (wave.w - s * wave.x)
				sweep += s * (0.18 * wave.z + 0.10 * (index - 1) * wave.w)
			r.parts[key].basis = r.pose.basis.transposed() * Basis.from_euler(Vector3(0, sweep, s * raise))
		if mantis:
			var claw := Vector3(-0.51 * r.draw + 0.54 * r.strike + 0.23 * r.hurt,
				s * (0.34 * r.draw - 0.16 * r.strike), s * (0.03 * r.inhale - 0.14 * r.draw))
			claw.x += 0.32 * r.whip.z - s * 0.19 * r.kick.x
			claw.y += s * (0.33 * r.kick.w - 0.21 * r.drag.w)
			r.rotate_part("claw_" + side, claw)


func _biped(r: Rig) -> void:
	var sole := INF
	var airborne := r.kind in ["mask_gull", "cinder"]
	for side in SIDES:
		var key: String = "leg_" + side
		if not r.parts.has(key):
			continue
		var s := -1.0 if side == "l" else 1.0
		var phase := r.cycle + (0.0 if s < 0.0 else 0.5)
		var step := _step(phase, 0.64 if r.bird else 0.56)
		var pitch := -step.x * r.stride * 0.57 * r.gait
		var lift := step.y * r.gait
		if r.kind == "mask_gull":
			pitch = 0.52 + 0.12 * sin(r.wing - s * 0.22) - 0.93 * r.strike
		elif r.kind == "cinder":
			pitch = 0.13 * r.gait + s * 0.059 * sin(r.clock * 2.32 - 0.6)
		elif r.bird:
			# Quick draw-back, then clear the long toes before planting.
			pitch += lift * (0.073 - 0.21 * step.x)
		elif r.kind == "auditor" and s > 0.0:
			pitch -= 0.72 * r.draw
		elif r.kind in ["maren", "verger", "quill_librarian", "registrar", "rehearsal", "ivo"]:
			pitch *= 0.64
		var spread := s * lift * (0.14 if r.bird else 0.064)
		if r.hit:
			var brace := r.drag if airborne else r.kick
			pitch += (0.31 if airborne else 0.105) * brace.z + s * 0.07 * brace.w
			spread += s * 0.073 * brace.w - 0.11 * brace.x
		var leg_pose := Basis.from_euler(Vector3(pitch, 0.0, spread))
		r.parts[key].basis = r.pose.basis.transposed() * leg_pose
		r.rotate_part("shin_" + side, Vector3(lift * (-0.42 if r.bird else 0.52), 0.0, 0.0))
		if not airborne and not r.parts.has("shin_" + side):
			# Single-piece legs roll over the heel, then the toe. Move the
			# pelvis, never the hip socket, to clear the supporting sole.
			var bounds := r.leg_bounds[key]
			var end_z := bounds.end.z if pitch > 0.0 else bounds.position.z
			var contact := Vector3(bounds.get_center().x, bounds.position.y, end_z)
			var hip := r.pose.transform * r.rest[key]
			sole = minf(sole, hip.y + (leg_pose * contact).y)
	if sole != INF:
		r.pose.position.y -= clampf(sole, -0.032, 0.032)


# The authored hands are not all hanging straight down: the elders clasp
# theirs and the readers support an open folio. Store each palm frame once.
func _palm_rest(kind: String, s: float) -> Basis:
	var fingers := Vector3(0, -1, 0.13)
	var thumb := Vector3(-0.61 * s, 0, 1)
	match kind:
		"maren", "verger":
			fingers = Vector3(-0.87 * s, -0.58, 0.31)
			thumb = Vector3(0, 1, 0.11)
		"quill_librarian", "registrar":
			fingers = Vector3(-0.59 * s, -0.34, 1)
			thumb = Vector3(s, 0, 0.62)
		"salt_mannequin":
			fingers = Vector3(-0.21 * s, -1, 0.38)
			thumb = Vector3(-0.41 * s, 0, 1)
		"cinder": thumb.x = -0.52 * s
		"ivo", "rehearsal": thumb.x = -(0.12 if s < 0 else 0.71) * s
	return _hand_frame(fingers, fingers.cross(thumb)).transposed()


func _hand_frame(fingers: Vector3, normal: Vector3) -> Basis:
	var forward := fingers.normalized()
	var radial := normal.cross(forward).normalized()
	return Basis(radial, forward.cross(radial), forward)


func _arms(r: Rig) -> void:
	var t := r.clock
	for side in SIDES:
		if not r.parts.has("arm_" + side):
			continue
		var s := -1.0 if side == "l" else 1.0
		var swing := -s * cos(r.cycle * TAU - 0.19) * r.gait
		var shoulder := 0.27 * swing - 0.023 * r.inhale + 0.018 * sin(t * 1.3 + s)
		var elbow := -0.12 * r.gait - 0.036 * sin(t * 1.22 + 0.5 * s)
		var out := 0.036 + 0.018 * r.inhale
		var wrist := 0.039 * sin(t * 1.38 + s * 0.8)
		if r.kind in ["maren", "verger", "registrar", "quill_librarian"]:
			shoulder *= 0.23
			elbow *= 0.27
			out *= 0.15
			wrist *= 0.27
		if r.kind == "quill_librarian":
			var balance := 0.049 * sin(t * 1.28 + s)
			r.rotate_part("arm_aux_" + side, Vector3(balance, 0, s * balance))
			r.rotate_part("fore_aux_" + side, Vector3(0, -s * balance, s * balance))
			r.rotate_part("hand_aux_" + side, Vector3(-balance, 0, -s * balance * 2.0))
		if r.kind == "cinder":
			shoulder = 0.091 * sin(t * 2.32 - 0.67 + 0.24 * s) + 0.17 * r.gait
			out += 0.082 + 0.037 * r.gait
		elif r.kind == "salt_mannequin":
			shoulder = -0.47 * r.draw
			out += 0.81 * r.draw
			elbow -= 0.28 * r.draw
		elif r.kind == "auditor":
			shoulder += (0.34 if s > 0 else -0.61) * r.draw
			elbow -= 0.49 * r.draw
			out += 0.21 * r.draw
		elif r.kind == "borrower":
			shoulder += 0.31 * r.draw
			elbow -= (0.68 + 0.14 * s) * r.draw
			out += 0.12 * r.draw
		elif r.kind in ["rehearsal", "draft_daughter"]:
			var gather := smoothstep(0.04, 0.20, -r.handle.rotation.x)
			shoulder += 0.19 * gather
			elbow -= 0.58 * gather
			out += 0.23 * gather
		shoulder -= 0.073 * r.recovery
		out += 0.12 * r.hurt
		elbow -= 0.19 * r.hurt
		r.rotate_part("arm_" + side, Vector3(shoulder, 0.0, s * out))
		r.rotate_part("fore_" + side, Vector3(elbow, 0.0, 0.0))
		r.rotate_part("hand_" + side, Vector3(wrist, 0.0, 0.0))
		if r.kind == "salt_mannequin":
			_present(r, side, Vector3(0.04 * s, -0.29, 1), Vector3(-0.54 * s, 0.17, 0.86),
				Vector3(0, 0.25, 1), Vector3.LEFT * s, r.strike)
		elif r.kind == "auditor":
			_present(r, side, Vector3(0.21 * s, -0.76, 0.68), Vector3(-0.25 * s, -0.54, 0.84),
				Vector3(0, -0.27, 1), Vector3.DOWN, r.strike)
		elif r.kind == "borrower":
			_reach(r, side, s, r.strike)
		elif r.kind in ["rehearsal", "draft_daughter"] and r.amount<=0.0:
			_reach(r, side, s, smoothstep(0.045, 0.24, r.handle.rotation.x))
		if r.amount > 0.0:
			_direct(r, side, s)
		if r.hit:
			# Add after reaching/striking so even a fully extended arm can
			# buckle. The near elbow folds as the far hand opens for balance.
			var flare := r.kick.w + 0.52 * s * r.kick.x
			var guard := r.whip.w - 0.48 * s * r.whip.x
			var swing_back := 0.39 * r.kick.z - 0.28 * r.drag.z
			r.parts["arm_" + side].basis = Basis.from_euler(Vector3(swing_back,
				-0.15 * r.whip.x, s * 0.32 * flare)) * r.parts["arm_" + side].basis
			if r.parts.has("fore_" + side):
				r.parts["fore_" + side].rotate_object_local(Vector3.RIGHT, -0.42 * guard)
			if r.parts.has("hand_" + side):
				r.parts["hand_" + side].rotate_object_local(Vector3.RIGHT, 0.31 * r.drag.w)
				r.parts["hand_" + side].rotate_object_local(Vector3.UP, -s * 0.27 * r.drag.w)


func _reach(r: Rig, side: String, s: float, weight: float) -> void:
	_present(r, side, Vector3(0.12 * s, -0.28, 1), Vector3(-0.24 * s, 0.14, 1),
		Vector3(-0.13 * s, 0, 1), Vector3(-s, -0.21, 0), weight)


func _direct(r: Rig, side: String, s: float) -> void:
	var a := r.amount
	match r.action:
		"offer":
			if s > 0.0:
				_present(r, side, Vector3(0.21, -0.71, 0.72), Vector3(-0.28, 0.12, 1),
					Vector3(-0.24, 0.16, 1), Vector3(-0.18, 1, 0), a)
		"reach": _reach(r, side, s, a)
		"unmask":
			# The reflection holds the lamp in her left fist. Keep it below
			# the face while the empty palm draws the porcelain forward.
			if s<0:
				_present(r,side,Vector3(-0.67,-0.67,0.48),Vector3(0.17,-0.29,1.0),
						Vector3(0.08,-1,0.19),Vector3(1,0,0.13),a)
			else:
				_present(r,side,Vector3(0.67,-0.25,0.71),Vector3(-0.61,0.94,0.28),
						Vector3(-0.35,1,0.13),Vector3(-1,0,-0.3),a)
		"speak":
			if s > 0.0:
				var phrase := 0.31 + 0.091 * sin(r.clock * 4.2) + 0.053 * sin(r.clock * 6.7)
				_present(r, side, Vector3(0.28, -0.92, 0.36), Vector3(-0.42, 0.23, 1),
					Vector3(-0.56, 0.18, 1), Vector3(-1, 0.54, 0), a * phrase)
		"release":
			var opening := smoothstep(0.18, 0.94, a)
			_present(r, side, Vector3(s * (0.29 + opening * 0.62), 0.18, 0.62),
				Vector3(s * 0.60, 0.58, 0.55), Vector3(s * 0.55, 0.48, 0.64),
				Vector3(-s * 0.31, 1, 0), a)


# Aim each segment in portrait space, then convert to parent-relative
# rotations. No translations or scaling, including during a partial blend.
func _present(r: Rig, side: String, upper: Vector3, lower: Vector3, fingers: Vector3,
		palm: Vector3, weight: float) -> void:
	if weight < 0.001:
		return
	var arm := "arm_" + side
	var fore := "fore_" + side
	var hand := "hand_" + side
	var shoulder := r.parts[arm]
	if not r.parts.has(fore) or not r.parts.has(hand):
		shoulder.basis = shoulder.basis.slerp(Basis(Quaternion(Vector3.DOWN, upper.normalized())), weight)
		return
	var elbow := r.parts[fore]
	var wrist := r.parts[hand]
	var from_upper := r.rest[arm].direction_to(r.rest[fore])
	var from_lower := r.rest[fore].direction_to(r.rest[hand])
	if from_upper.is_zero_approx() or from_lower.is_zero_approx():
		return
	var fore_pose := (shoulder.basis * elbow.basis).orthonormalized()
	var palm_pose := (fore_pose * wrist.basis).orthonormalized()
	var sign_x := -1.0 if side == "l" else 1.0
	var target := _hand_frame(fingers, palm * sign_x) * r.palms[side]
	shoulder.basis = shoulder.basis.slerp(Basis(Quaternion(from_upper, upper.normalized())), weight)
	fore_pose = fore_pose.slerp(Basis(Quaternion(from_lower, lower.normalized())), weight)
	elbow.basis = shoulder.basis.transposed() * fore_pose
	wrist.basis = fore_pose.transposed() * palm_pose.slerp(target, weight)


func _secondary(r: Rig, dt: float) -> void:
	if r.parts.has("charm"):
		r.rotate_part("charm", Vector3(0.07 * sin(r.clock * 1.64) - 0.12 * r.gait, 0,
			0.083 * sin(r.clock * 1.97) + 0.12 * r.turn))
	if r.parts.has("trail"):
		r.tail += dt * (2.1 + r.gait * 2.9 + r.calm * 1.32)
		var wag := 0.17 + 0.12 * r.gait + 0.19 * r.calm
		var lift := 0.094 + 0.062 * sin(r.tail - 0.73) + 0.25 * r.draw + 0.11 * r.gait
		if r.kind == "bell_jelly":
			lift = 0.14 * sin(r.tail - 0.68)
		elif r.bird:
			wag = 0.044
			lift = 0.048 + 0.068 * sin(r.wing - 1.04) + 0.17 * r.draw - 0.072 * r.strike
		elif r.moth:
			wag = 0.061
			lift = 0.112 * sin(r.tail) + 0.046 * sin(r.wing - 0.84) - 0.22 * r.strike
		elif r.kind == "mantis":
			wag = 0.042
			lift = 0.053 + 0.019 * r.inhale + 0.19 * r.draw
		var curve := Vector3(lift, wag * sin(r.tail) - 0.35 * r.turn, 0.041 * sin(r.tail * 0.71))
		r.tip = r.tip.lerp(curve, 1.0 - exp(-5.8 * dt))
		var end := r.tip * 0.64 + (r.tip - curve) * 0.4
		if r.hit:
			curve += Vector3(0.23 * r.whip.w, 0.33 * r.whip.x, -0.19 * r.whip.x)
			end += Vector3(0.39 * r.drag.w, -0.42 * r.drag.x, 0.25 * r.drag.z)
		r.rotate_part("trail", curve)
		r.rotate_part("tail_tip", end)
	if not (r.parts.has("wing_l") or r.parts.has("wing_r")):
		return
	var frequency := 17.8
	match r.kind:
		"loom_moth": frequency = 4.5
		"moth_small": frequency = 23.0
		"mask_gull": frequency = 7.4
		"mantis": frequency = 5.6
		"heron", "chorister": frequency = 2.41
	if r.action=="soar":
		frequency += 5.68*r.amount
	r.wing += dt * frequency * (1.0 + 0.34 * r.draw + 0.19 * r.gait - 0.29 * r.calm)
	for side in SIDES:
		var s := -1.0 if side == "l" else 1.0
		var phase := r.wing + s * 0.049
		var beat := sin(phase) + 0.14 * sin(2.0 * phase)
		var lag := sin(phase - 0.79)
		var fold := 0.0
		var span := 0.0
		var tip := 0.0
		if r.moth:
			fold = -0.21 + (0.55 - 0.19 * r.strike) * beat + 0.16 * r.strike
			span = 0.033 * lag + 0.088 * r.draw - 0.15 * r.hurt
		elif r.kind == "mask_gull":
			var stroke := 0.43 * (1.0 - 0.76 * r.strike)
			span = stroke * beat + 0.30 * r.draw - 0.43 * r.strike - 0.27 * r.hurt
			fold = 0.052 * lag + 0.55 * r.strike
			tip = stroke * (lag - 0.51 * beat) - 0.24 * r.strike
		elif r.kind == "mantis":
			span = -0.09 + 0.057 * beat - 0.36 * r.draw + 0.16 * r.strike
			fold = 0.07 * lag - 0.11 * r.draw
		else:
			# Folded primaries point down: a positive right-wing roll
			# opens them away from the flank rather than into the breast.
			var choir := r.kind == "chorister"
			span = 0.048 + 0.032 * r.inhale + 0.09 * r.gait
			span += (1.08 if choir else 0.21) * r.draw + 0.38 * r.strike
			if choir:
				span += 0.16 * r.draw * sin(phase * 1.64)
			fold = -0.096 * r.draw - 0.067 * r.strike
			tip = 0.032 * lag + r.draw * (0.13 + 0.11 * lag) + 0.16 * r.strike
			if r.action=="soar":
				span = lerpf(span,1.25+0.72*beat,r.amount)
				tip = lerpf(tip,0.39*lag-0.29*beat,r.amount)
				fold -= (0.12+0.15*lag)*r.amount
		if r.hit:
			# One wing spills air; the other catches the fall. The long
			# primaries continue through the change of stroke at the wrist.
			var catch := r.whip.w + s * 0.62 * r.whip.x
			if r.moth or r.kind == "mask_gull":
				fold += 0.38 * r.kick.z + 0.22 * catch
				span += 0.41 * catch - 0.44 * r.drag.w
			elif r.insect:
				span -= 0.34 * catch
				fold -= 0.26 * r.drag.z
			else:
				span += 0.49 * catch
				fold += 0.21 * r.kick.z
			tip += 0.43 * r.drag.w - 0.24 * r.whip.w
		r.rotate_part("wing_" + side, Vector3(0.042 * lag, s * fold, s * span))
		r.rotate_part("tip_" + side, Vector3(0.022 * lag, s * fold * 0.46, s * tip))
