extends Node3D
## Feet at local zero, looking down -Z. The owner supplies one pose per physics tick.

const SILK_SHADER := preload("res://keeper/silk.gdshader")
const GLASS_SHADER := preload("res://keeper/bubble.gdshader")
const HIP := 0.812
const HURT_LENGTH := 0.76
const BAR := Vector3(0.016, -0.081, 0.0)
const REACH_TIME := 0.17


class Leg:
	const UPPER := 0.375
	const LOWER := 0.347
	var thigh: Node3D
	var shin: Node3D
	var boot: Node3D
	var pitch := 0.0
	var ankle := Vector2.ZERO # aft, height

	func _init(root: Node3D, side: String) -> void:
		thigh = root.find_child("Thigh" + side, true, false) as Node3D
		shin = thigh.find_child("Shin" + side, true, false) as Node3D
		boot = shin.find_child("Boot" + side, true, false) as Node3D

	func target(cycle: float, step: float, weight: float, run: float,
			flight: float, rise: float, lead: float) -> float:
		# Constant backwards velocity in stance cancels forward ground speed.
		# At a run the contact time shortens and both feet leave the ground.
		var reach := minf(step * 0.54, 0.337)
		var stance := reach / step
		var planted := minf(cycle / stance, 1.0)
		var swing := maxf(0.0, (cycle - stance) / (1.0 - stance))
		var lift := pow(maxf(0.0, sin(PI * swing)), 1.0 + 0.7 * run)
		# Match ground velocity at both ends of swing. The toe trails the
		# hip briefly after push-off, then the heel sweeps back into contact.
		var travel := 2.0 * (planted - smoothstep(0.0, 1.0, swing)) - 1.0
		travel += 2.0 * minf((1.0 - stance) / stance, 1.55) * swing * (1.0 - swing) * (1.0 - 2.0 * swing)
		var heel := (1.0 - smoothstep(0.0, 0.29, planted)) + smoothstep(0.78, 1.0, swing)
		var toe := smoothstep(0.62, 1.0, planted) * (1.0 - smoothstep(0.12, 0.73, swing))
		pitch = weight * (heel * 0.13 - toe * (0.31 + 0.46 * run))
		pitch = lerpf(pitch, -0.32 + lead * 0.25 - rise * 0.09, flight)
		ankle.x = lerpf(reach * travel * weight, -lead * 0.205 - 0.07 * rise, flight)
		# Roll around heel and toe instead of rotating the sole through the floor.
		ankle.x += (0.071 if pitch > 0.0 else -0.192) * (1.0 - cos(pitch)) + 0.09 * sin(pitch)
		ankle.y = 0.09 * cos(pitch) + maxf(0.071 * sin(pitch), -0.192 * sin(pitch))
		ankle.y += weight * (1.0 - flight) * lift * (0.082 + run * 0.142)
		ankle.y += flight * (0.115 + 0.07 * lead + 0.045 * rise)
		return ankle.y + sqrt(maxf(0.0, (UPPER + LOWER) ** 2 - ankle.x ** 2))

	func solve(height: float) -> float:
		var drop := height - ankle.y
		var d := clampf(Vector2(ankle.x, drop).length(), 0.04, UPPER + LOWER)
		var bend := acos(clampf((d*d - UPPER*UPPER - LOWER*LOWER) / (2.0*UPPER*LOWER), -1.0, 1.0))
		var angle := atan2(-ankle.x, drop) + atan2(LOWER * sin(bend), UPPER + LOWER * cos(bend))
		thigh.position.y = height
		thigh.rotation.x = angle
		shin.rotation.x = -bend
		boot.rotation.x = pitch - angle + bend
		return maxf(0.0, UPPER * sin(angle) - 0.082)


class Arm:
	var sleeve: Node3D
	var bracer: Node3D
	var wrist: MeshInstance3D

	func _init(root: Node3D, side: String) -> void:
		sleeve = root.find_child("Sleeve" + side, true, false) as Node3D
		bracer = sleeve.find_child("Bracer" + side, true, false) as Node3D
		wrist = bracer.find_child("Hand" + side, true, false) as MeshInstance3D

	func bend(upper: float, spread: float, fore: float, splay: float,
			flex: float, roll: float, carrying := false, hang := 0.0, rake := 0.0) -> Basis:
		if hang > 0.0:
			# Reach forwards and up, elbow behind the wrist. Blend angles,
			# not the shortest quaternion path backwards through the shoulder.
			upper = lerpf(upper, 3.11 - rake, hang)
			fore = lerpf(fore, 2.72 - rake, hang)
			spread = lerpf(spread, -0.36, hang)
			splay = lerpf(splay, -0.09, hang)
		# Angles relative to the chest so the hand can lead the elbow.
		var forearm := Basis(Vector3.RIGHT, fore) * Basis(Vector3.BACK, splay)
		sleeve.basis = Basis(Vector3.RIGHT, upper) * Basis(Vector3.BACK, spread)
		bracer.basis = sleeve.basis.transposed() * forearm
		var hand := forearm * Basis(Vector3.UP, roll) * Basis(Vector3.RIGHT, flex)
		if hang > 0.0:
			hand = hand.slerp(Basis(Vector3.RIGHT, fore + 0.1) * Basis(Vector3.UP, -PI/2), hang)
		if carrying:
			# Keep the bar across the palm even as the elbow opens laterally.
			var heading := atan2(-sin(splay), maxf(0.28, sin(fore) * cos(splay)))
			hand = Basis(Vector3.UP, heading + roll) * Basis(Vector3.RIGHT, fore + flex)
		wrist.basis = forearm.transposed() * hand
		return hand


var _torso: Node3D
var _head: Node3D
var _silk: MeshInstance3D
var _chain: MeshInstance3D
var _grip: Vector3
var _opened := false
var _fade_materials: Array[BaseMaterial3D] = []
var _opacity := 1.0
var _glass: MeshInstance3D
var _wick: MeshInstance3D
var _fire := preload("res://atelier/flame.gd").new()
var _left: Leg
var _right: Leg
var _free: Arm
var _carrying: Arm
var _cloth := ShaderMaterial.new()
var _finishes: Array[ShaderMaterial] = []
var _bubble := ShaderMaterial.new()
var _ember := StandardMaterial3D.new()
var _pool: OmniLight3D
var _beam: SpotLight3D

var _clock := 0.0
var _cycle := 0.0
var _walk := 0.0
var _air := 0.0
var _open := 0.0
var _ward := 0.0
var _trail := 0.0
var _sway := 0.0
var _swing := 0.0
var _swing_rate := 0.0
var _prev_speed := 0.0
var _prev_vertical := 0.0
var _prev_ground := true
var _landing := 1.0
var _impact := 0.0
var _previous_strike := 0.0
var _since_strike := 1.0
var _combo := 0
var _hurt_age := HURT_LENGTH
var _hurt_push := Vector3.ZERO
var _hurt_still := false
var suspended := false
var arc_time := 0.0 # travel fraction, always measured from the departure bank
var _reach := 0.0
var _grasp := 0.0


func _ready() -> void:
	var scene := load("res://keeper/keeper.glb") as PackedScene
	var model := scene.instantiate() as Node3D
	add_child(model)
	_torso = model.find_child("Torso", true, false) as Node3D
	_head = model.find_child("Bonnet", true, false) as Node3D
	_silk = model.find_child("Silk", true, false) as MeshInstance3D
	_chain = model.find_child("Chain", true, false) as MeshInstance3D
	_grip = _chain.position
	_glass = model.find_child("Glass", true, false) as MeshInstance3D
	_wick = model.find_child("Wick", true, false) as MeshInstance3D
	_left = Leg.new(model, "L")
	_right = Leg.new(model, "R")
	_free = Arm.new(model, "L")
	_carrying = Arm.new(model, "R")

	var paint := _silk.get_active_material(0) as BaseMaterial3D
	_cloth.shader = SILK_SHADER
	_finishes.append(_cloth)
	_cloth.set_shader_parameter("dye", paint.albedo_texture)
	_silk.material_override = _cloth
	_silk.extra_cull_margin = 0.8
	var finishes := {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part == _silk or part == _chain or part == _glass or part == _wick:
			continue
		for slot in part.mesh.get_surface_count():
			var base := part.get_active_material(slot) as BaseMaterial3D
			if not base or not base.albedo_texture or base.metallic > 0.1:
				continue
			var kind := 1
			if base.resource_name == "Kidskin" or part == _carrying.wrist or part == _free.wrist:
				kind = 2
			elif base.resource_name == "Porcelain" or base.roughness < 0.3:
				kind = 3
			if not finishes.has(kind):
				var finish := ShaderMaterial.new()
				finish.shader = SILK_SHADER
				finish.set_shader_parameter("dye", paint.albedo_texture)
				finish.set_shader_parameter("surface_kind", kind)
				finishes[kind] = finish
				_finishes.append(finish)
			part.set_surface_override_material(slot, finishes[kind])
	_bubble.shader = GLASS_SHADER
	for surface in _glass.mesh.get_surface_count():
		var mat := _glass.get_active_material(surface) as BaseMaterial3D
		if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			_glass.set_surface_override_material(surface, _bubble)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ember.albedo_color = Color("ff981d")
	_ember.emission_enabled = true
	_ember.emission = Color("ffac42")
	_wick.material_override = _ember
	var candle := _wick.mesh.get_aabb()
	var size := candle.size.y*3.86
	var wick_base := candle.get_center()-Vector3.UP*(candle.size.y*0.51+size*0.696)
	_fire.place(_wick,wick_base,size,0)
	_fade_materials.append(_ember)
	for piece: MeshInstance3D in [_chain, _glass]:
		for slot in piece.mesh.get_surface_count():
			var surface := piece.get_active_material(slot) as BaseMaterial3D
			if surface:
				var local := surface.duplicate() as BaseMaterial3D
				piece.set_surface_override_material(slot, local)
				_fade_materials.append(local)
	_pool = OmniLight3D.new()
	_pool.light_color = Color("ffb268")
	_pool.omni_attenuation = 0.82
	_pool.light_volumetric_fog_energy = 0.18
	_glass.add_child(_pool)
	_beam = SpotLight3D.new()
	_beam.light_color = Color("ffd597")
	_beam.spot_angle = 24.0
	_beam.spot_range = 7.5
	_beam.spot_attenuation = 0.65
	_beam.light_volumetric_fog_energy = 0.32
	_glass.add_child(_beam)
	pose(0.0, 0.0, 0.0, true, false, false, 0.0, 1.0)


func lamp_position() -> Vector3:
	return _glass.global_position


func hand_position(right: bool) -> Vector3:
	# Centre of the palm, independent of the lamp even after release.
	return _carrying.wrist.to_global(_grip) if right else _free.wrist.to_global(BAR)


func bar_axis() -> Vector3:
	return -_free.wrist.global_basis.z


func contact_weight() -> float:
	return smoothstep(0.38, 0.83, _reach)


func _let_go() -> void:
	suspended = false
	_reach = 0.0
	_grasp = 0.0
	_free.wrist.set_blend_shape_value(0, 0.0)


## World-space recoil, away from the source. The next pose advances the hit;
## the animation never moves the controller or changes its action timers.
func flinch(direction: Vector3, reduced_motion := false) -> void:
	direction.y = 0.0
	_hurt_push = global_basis.z if direction.is_zero_approx() else direction.normalized()
	_hurt_still = reduced_motion
	_hurt_age = 0.0


func _clear_flinch() -> void:
	_hurt_age = HURT_LENGTH
	_scar(Vector4.ZERO)


func _scar(value: Vector4) -> void:
	for finish in _finishes:
		finish.set_shader_parameter("impact", value)


func _hang(hand: Basis, arc: float, offset := Vector3.ZERO) -> void:
	# Solve gravity in portrait space. Only rotate around the grip's X axis;
	# parenting the lamp to a yawed shot must not alter the swing or beam.
	var palm := _torso.basis * hand
	var down := palm.transposed() * Vector3.DOWN
	_chain.basis = Basis(Vector3.RIGHT, atan2(-down.z, -down.y) + arc)
	_chain.position = _grip + palm.transposed() * offset
	_beam.basis = (palm * _chain.basis).transposed() * Basis(Vector3.RIGHT, -0.058)


func _release(open: float, opacity: float) -> void:
	_opened = open > 0.0
	_carrying.wrist.set_blend_shape_value(0, open)
	if is_equal_approx(opacity, _opacity):
		return
	_opacity = opacity
	_chain.visible = opacity > 0.001
	_bubble.set_shader_parameter("opacity", opacity)
	for mat in _fade_materials:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if opacity < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.albedo_color.a = opacity


func perform(dt: float, gesture: String, amount: float) -> void:
	# Standalone, scrub-friendly cinema track. Amount controls the action
	# directly, while dt drives breathing, flame, and loose cloth only.
	if _hurt_age < HURT_LENGTH:
		_clear_flinch()
	if suspended or _reach > 0.0:
		_let_go()
	dt = clampf(dt, 0.0, 0.05)
	_clock += dt
	var t := clampf(amount, 0.0, 1.0)
	var ease_in := smoothstep(0.0, 1.0, t)
	var offer := ease_in if gesture == "offer" else 0.0
	var reach := ease_in if gesture == "receive" else 0.0
	var bow := ease_in if gesture == "mourn" else 0.0
	var release := t if gesture == "release" else 0.0
	var lift := smoothstep(0.39, 1.0, release)
	offer += smoothstep(0.0, 0.34, release) * (1.0 - 0.39 * lift)
	var breath := sin(_clock * 2.08 + 0.23 * sin(_clock * 0.8))
	var drift := sin(_clock * 1.49 - 0.41)
	var height := HIP - 0.005 + 0.003 * breath - 0.036 * bow - 0.014 * reach
	_left.target(0.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0)
	_right.target(0.5, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0)
	var knees := Vector2(_left.solve(height), _right.solve(height))
	var lean := -0.012 * breath - 0.29 * bow - 0.083 * reach + 0.058 * offer
	var twist := 0.15 * offer - 0.23 * reach
	_torso.position.y = height
	_torso.rotation = Vector3(lean, twist, 0.018 * offer - 0.031 * reach)
	_head.rotation = Vector3(0.021 * breath - 0.28 * bow - 0.13 * reach - 0.08 * offer + 0.41 * lift,
			-0.73 * twist + 0.041 * drift, -0.048 * offer + 0.053 * bow)
	_silk.rotation = Vector3(-0.8 * lean, -0.5 * twist, -0.42 * _torso.rotation.z)
	_cloth.set_shader_parameter("wind", Vector4(_clock, 0.0, 0.13 * lift, -0.17 * twist))
	_cloth.set_shader_parameter("fold", Vector4(knees.x, knees.y, 0.0, 0.0))
	_free.bend(-0.17 + 1.48 * reach + 0.18 * bow + 0.022 * drift,
			-0.47 + 0.23 * reach, 0.48 + 1.34 * reach + 0.025 * breath + 0.12 * bow,
			-0.24 + 0.51 * reach, -0.075 + 0.21 * reach + 0.017 * drift, 0.13 + 1.26 * reach)
	var hand := _carrying.bend(0.17 + 1.39 * offer - 0.13 * bow,
			0.71 - 0.42 * offer + 0.04 * reach, 1.24 + 0.98 * offer - 0.27 * bow + 0.033 * breath,
			0.46 - 0.56 * offer, 0.14 - 0.32 * offer + 0.025 * drift, 0.035 * drift, true)
	var clear := smoothstep(0.33, 0.55, release)
	_swing = 0.034 * drift - 0.09 * sin(PI * offer)
	_open = offer * 0.73
	_hang(hand, _swing, Vector3(0.04 * lift, 0.98 * lift - 0.052 * sin(PI * clear), -0.32 * clear))
	_release(smoothstep(0.27, 0.46, release), 1.0 - smoothstep(0.62, 1.0, release))
	_illuminate(1.0, 0.0)


func pose(delta: float, speed: float, vertical: float, grounded: bool, shining: bool,
		guarding: bool, strike: float, soot: float) -> void:
	if _opened:
		_release(0.0, 1.0)
	var reset := delta <= 0.0
	var dt := clampf(delta, 0.0, 0.05)
	var blend := 1.0 if reset else 1.0 - exp(-19.0 * dt)
	if reset:
		_clear_flinch()
		_let_go()
		_landing = 1.0
		_swing = 0.0
		_swing_rate = 0.0
		_sway = 0.0
		_cycle = 0.0
		_previous_strike = 0.0
		_since_strike = 1.0
		_prev_speed = speed
	_clock += dt
	speed = clampf(speed, 0.0, 6.0)
	var pace := speed / 6.0
	var run := smoothstep(2.2, 5.6, speed)
	var rise := clampf(vertical / 8.0, -1.0, 1.0)
	_open = lerpf(_open, float(shining), blend)
	_ward = lerpf(_ward, float(guarding), blend)
	_air = lerpf(_air, float(not grounded), blend)
	_walk = lerpf(_walk, smoothstep(0.03, 0.87, speed), blend)
	_trail = lerpf(_trail, pace, 1.0 if reset else 1.0 - exp(-7.0 * dt))
	if grounded and not _prev_ground and not reset:
		_landing = 0.0
		_impact = smoothstep(1.4, 10.5, -_prev_vertical)
		_cycle = 0.0
	_prev_ground = grounded
	_prev_vertical = vertical
	_landing = minf(1.0, _landing + dt / 0.31)
	var settle := _impact * (smoothstep(0.0, 0.2, _landing) - 1.17 * smoothstep(0.2, 0.68, _landing)
			+ 0.17 * smoothstep(0.68, 1.0, _landing))
	var step := lerpf(0.48 + 0.08 * speed, lerpf(0.74, 1.72, pace), run)
	if grounded:
		_cycle = fposmod(_cycle + dt * speed / (step * 2.0), 1.0)
	var beat := cos(TAU * _cycle) * _walk * (1.0 - _air)
	var breath := sin(2.08 * _clock + 0.23 * sin(_clock * 0.8))
	var idle := (1.0 - _walk) * (1.0 - _air)
	_reach = move_toward(_reach, float(suspended), dt / (REACH_TIME if suspended else 0.29))
	var hang := smoothstep(0.0, 1.0, _reach)
	_grasp = move_toward(_grasp, float(suspended and _reach > 0.73), dt / 0.05)
	_free.wrist.set_blend_shape_value(0, _grasp)
	var rush := sin(PI * arc_time)
	var sweep := cos(PI * arc_time)
	var swing_lag := sin(TAU * arc_time - 0.44)
	var strain := 0.036 * sin(3.2 * _clock)

	if strike > _previous_strike:
		_combo = (_combo + 1) % 3 if _since_strike < 0.38 else 0
	_since_strike = _since_strike + dt if strike <= 0.0 else 0.0
	_previous_strike = strike
	var u := 1.0 - clampf(strike, 0.0, 1.0)
	var windup := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.16, 0.39, u))
	var cut := smoothstep(0.17, 0.46, u) * (1.0 - smoothstep(0.61, 1.0, u))
	var follow := smoothstep(0.39, 0.62, u) * (1.0 - smoothstep(0.62, 1.0, u))
	var recoil := smoothstep(0.59, 0.78, u) * (1.0 - smoothstep(0.78, 1.0, u))
	var power := 1.22 if _combo == 2 else 1.0
	var under := -1.0 if _combo == 1 else 1.0

	# The shoulders give first, then the knees catch the weight. Track the
	# original impulse through turns; loose parts lag and swing past neutral.
	var push := Vector3.ZERO
	var jolt := 0.0
	var brace := 0.0
	var echo := 0.0
	if _hurt_age < HURT_LENGTH:
		_hurt_age = minf(HURT_LENGTH, _hurt_age + dt)
		var t := _hurt_age
		brace = smoothstep(0.085, 0.31, t) * (1.0 - smoothstep(0.38, HURT_LENGTH, t))
		var heat: float
		if _hurt_still:
			heat = 0.54 * (1.0 - smoothstep(0.33, HURT_LENGTH, t))
			brace *= 0.32
		else:
			push = global_basis.transposed() * _hurt_push
			jolt = smoothstep(0.0, 0.083, t) * (1.0 - smoothstep(0.135, 0.34, t))
			echo = (smoothstep(0.025, 0.17, t) - 1.55 * smoothstep(0.17, 0.43, t)
					+ 0.55 * smoothstep(0.43, HURT_LENGTH, t))
			heat = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.18, 0.62, t))
		_scar(Vector4(push.x, push.z, t, heat) if heat > 0.0 else Vector4.ZERO)

	var height := HIP - 0.003 + 0.003 * idle * cos(_clock * 2.08)
	height += _walk * (1.0 - _air) * (-0.038 + 0.014 * run - (0.03 + 0.024 * run) * cos(2.0 * TAU * _cycle))
	height -= 0.123 * settle + 0.062 * _ward + 0.04 * cut
	var flight := 0.0 if grounded else _air
	# A normal level jump lands at ~8 m/s. Only a missed landing opens
	# the free hand over the head and pulls the near knee into the coat.
	var plunge := smoothstep(8.7,15.6,-vertical)*flight*(1.0-hang)
	var reach_l := _left.target(_cycle, step, _walk, run, flight, rise, 1.0)
	var reach_r := _right.target(fposmod(_cycle + 0.5, 1.0), step, _walk, run, flight, rise, -1.0)
	height = minf(height, minf(reach_l, reach_r))
	if plunge>0.0:
		var flutter := sin(_clock*7.1)
		_left.ankle.y += (0.17+0.056*flutter)*plunge
		_right.ankle.y += (0.051-0.038*flutter)*plunge
		_right.pitch -= 0.45*plunge
	if hang > 0.0:
		# Extend through the low point, then bicycle the lead foot toward the bank.
		height = lerpf(height, 0.795 + 0.043 * rush, hang)
		_left.ankle = _left.ankle.lerp(Vector2(0.19 * swing_lag - 0.11, 0.29 + 0.065 * sweep), hang)
		_right.ankle = _right.ankle.lerp(Vector2(0.22 + 0.14 * swing_lag, 0.315 - 0.1 * sweep), hang)
		_left.pitch = lerpf(_left.pitch, -0.26 - 0.16 * sweep, hang)
		_right.pitch = lerpf(_right.pitch, -0.66 + 0.15 * swing_lag, hang)
	# Short catching step on the weighted side. Solve the boots against
	# the floor rather than lowering the entire model below the collision bank.
	if grounded and jolt > 0.0:
		var foot := _right if push.x + push.z * 0.4 > 0.0 else _left
		foot.ankle.x = lerpf(foot.ankle.x, 0.18 * push.z, jolt)
		foot.ankle.y += 0.073 * jolt
	height -= minf(maxf(0.0, height - 0.56), (0.043 * jolt + 0.187 * brace) * (1.0 - flight))
	var knee_l := _left.solve(height)
	var knee_r := _right.solve(height)
	var lean := -0.009 * breath - 0.18 * pace - 0.19 * settle - 0.09 * _ward
	lean += 0.06 * _open + 0.12 * windup - 0.24 * cut + 0.09 * rise * _air
	var twist := 0.14 * beat + (cut * 0.48 - windup * 0.38) * power - 0.21 * _ward
	lean += 0.25*plunge
	twist -= 0.39*plunge
	var gaze := Vector3(-0.68 * lean - 0.12 * _ward + 0.023 * breath - 0.075 * settle,
			-0.72 * twist + idle * 0.085 * sin(0.83 * _clock), 0.027 * sin(1.61 * _clock) - 0.055 * _open)
	lean = lerpf(lean, -0.22 * sweep + 0.04 * rush + strain, hang)
	twist = lerpf(twist, -0.34 + 0.08 * swing_lag, hang)
	gaze = gaze.lerp(Vector3(-0.65 * lean + 0.14 * sweep, 0.16, 0.12), hang)
	gaze += Vector3(0.46,0.21,-0.12)*plunge
	_sway = lerpf(_sway, twist, 1.0 - exp(-7.0 * dt))
	_head.rotation = gaze + Vector3(push.z * (0.23 * echo - 0.16 * jolt) - 0.31 * brace,
			push.x * (0.29 * brace - 0.22 * jolt), push.x * (0.17 * jolt - 0.25 * echo))
	lean = lerpf(lean, push.z * 0.56, jolt)
	lean = lerpf(lean, -0.46, brace)
	twist += (0.41 * push.x + 0.32 * push.z) * jolt - 0.32 * brace
	var roll := 0.038 * beat + 0.028 * _open - 0.07 * cut - push.x * (0.52 * jolt + 0.14 * brace)
	roll += 0.17 * (push.z * jolt + brace)
	roll -= hang * (0.155 + 0.055 * rush + strain)
	_torso.position.y = height
	_torso.rotation = Vector3(lean, twist, roll)
	_silk.rotation = Vector3(-0.71 * lean, -0.4 * twist, -0.42 * _torso.rotation.z)
	_cloth.set_shader_parameter("wind", Vector4(_clock, lerpf(_trail, rush, hang), _air * (0.7 - 0.3 * rise) + settle * 0.35, _sway - twist))
	_cloth.set_shader_parameter("fold", Vector4(knee_l, knee_r, maxf(_ward, 0.46 * brace), beat))

	var lag := cos(TAU * _cycle - 0.39) * _walk * (1.0 - _air)
	# Draw the free forearm across the bib and keep the lamp clear of it.
	var shield := brace * (1.0 - _ward)
	var free_swing := (1.0 - _ward - shield) * (0.41 + 0.39 * run)
	_free.bend(-0.17 - beat * free_swing + 1.09 * _ward - 0.48 * cut + 0.035 * breath + 0.94 * shield + 2.57*plunge,
			-0.47 - 0.48 * _air - 0.21 * _ward - 0.79 * jolt + 0.21 * shield,
			0.48 - lag * free_swing + 0.46 * run + 1.45 * _ward + 0.17 * settle - 0.32 * follow + 1.29 * shield + 2.16*plunge,
			-0.24 + 1.02 * _ward - 0.35 * _air + 1.08 * shield,
			-0.07 - 0.12 * lag + 0.21 * _ward + 0.038 * breath + 0.19 * shield,
			0.13 + 0.38 * _ward + 0.12 * lag + 0.49 * shield, false, hang, 0.20 + 0.16 * sweep - strain)
	var carry := (1.0 - _open) * (1.0 - cut)
	var counter := beat * carry
	var aim := _open * (1.0 - cut) * (1.0 - windup)
	var tuck := carry * brace
	var hand := _carrying.bend(0.17 + counter * 0.27 + 1.21 * aim + 0.29 * _ward
			- 0.54 * windup + 1.24 * cut - 0.18 * recoil - 0.32 * tuck - hang * (0.32 + 0.42 * swing_lag),
			0.71 - 0.29 * aim + 0.32 * windup - 0.46 * cut + 0.55 * jolt - 0.15 * tuck + 0.56*plunge,
			1.24 + lag * carry * 0.19 + 0.045 * breath + 0.87 * aim + 0.19 * _air
			+ 0.22 * _ward + under * (0.49 * windup - 0.18 * cut) + 0.48 * cut - 0.19 * settle + 0.46 * tuck,
			0.46 - 0.28 * aim + 0.19 * windup - 0.54 * cut - 0.17 * follow + 0.19 * echo,
			0.14 - 0.24 * aim - 0.21 * follow + 0.13 * recoil + 0.047 * lag, 0.08 * windup, true)
	# A damped pendulum driven by changes of pace and the wrist, not world yaw.
	_swing_rate -= clampf((speed - _prev_speed) * 0.45, -1.8, 1.8)
	_prev_speed = speed
	var rest := 0.045 * sin(_clock * 1.87) - 0.21 * pace - 0.14 * rise * _air + 0.14 * counter
	_swing_rate += ((rest - _swing) * 83.0 - _swing_rate * 8.1) * dt
	_swing = clampf(_swing + _swing_rate * dt, -0.55, 0.55)
	var arc := carry * _swing + 0.28 * aim - 0.61 * windup
	arc += power * (1.29 - under * 0.33) * (0.71 * cut + 0.29 * follow) - 0.23 * recoil
	arc += 0.72 * echo * push.dot((_torso.basis * hand).x.cross(Vector3.UP))
	arc += hang * (0.39 * sweep - 0.29 * rush)
	_hang(hand, arc)
	_illuminate(clampf(soot, 0.0, 1.0), cut)


func _illuminate(fuel: float, cut: float) -> void:
	var flicker := 1.0 + 0.046 * sin(13.71 * _clock) + 0.031 * sin(7.13 * _clock)
	var flare := 4.0 * _open * (1.0 - _open)
	var light := (0.31 + 0.69 * fuel) * flicker * (1.0 + 0.53 * _open + 0.33 * flare + 0.62 * cut) * _opacity
	_wick.scale = Vector3(1.0, (0.72 + 0.29 * fuel + 0.085 * _open) * flicker, 1.0)
	_wick.rotation = Vector3(-0.14 * _swing, _clock * 1.51, 0.07 * sin(_clock * 4.23))
	_fire.visible = _opacity>0.08
	_fire.animate(_clock,Vector2(0.12*_swing,-0.14*_trail),clampf(light,0.37,1.48))
	_ember.emission_energy_multiplier = 3.7 * light
	_bubble.set_shader_parameter("radiance", light)
	_pool.light_energy = 0.82 * light
	_pool.omni_range = 2.1 + fuel * 0.65 + _open * 0.65
	_beam.visible = _open > 0.015
	_beam.light_energy = 5.3 * _open * light
