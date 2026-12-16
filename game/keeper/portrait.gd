extends Node3D
## Feet at local zero, looking down -Z. The owner supplies one pose per physics tick.

const SILK_SHADER := preload("res://keeper/silk.gdshader")
const GLASS_SHADER := preload("res://keeper/bubble.gdshader")
const HIP := 0.812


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
		var reach := minf(step * 0.52, 0.337)
		var stance := reach / step
		var planted := minf(cycle / stance, 1.0)
		var swing := maxf(0.0, (cycle - stance) / (1.0 - stance))
		var lift := pow(maxf(0.0, sin(PI * swing)), 1.0 + 0.7 * run)
		var travel := 2.0 * (planted - smoothstep(0.0, 1.0, swing)) - 1.0
		var heel := (1.0 - smoothstep(0.0, 0.29, planted)) + smoothstep(0.78, 1.0, swing)
		var toe := smoothstep(0.62, 1.0, planted) * (1.0 - smoothstep(0.12, 0.73, swing))
		pitch = weight * (heel * 0.13 - toe * (0.31 + 0.46 * run))
		pitch = lerpf(pitch, -0.32 + lead * 0.25 - rise * 0.09, flight)
		ankle.x = lerpf(reach * travel * weight, -lead * 0.205 - 0.07 * rise, flight)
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

	func _init(root: Node3D, side: String) -> void:
		sleeve = root.find_child("Sleeve" + side, true, false) as Node3D
		bracer = sleeve.find_child("Bracer" + side, true, false) as Node3D

	func bend(upper: float, spread: float, fore: float, splay: float) -> Basis:
		# Angles relative to the chest so the hand can lead the elbow.
		var hand := Basis(Vector3.RIGHT, fore) * Basis(Vector3.BACK, splay)
		sleeve.basis = Basis(Vector3.RIGHT, upper) * Basis(Vector3.BACK, spread)
		bracer.basis = sleeve.basis.transposed() * hand
		return hand


var _torso: Node3D
var _head: Node3D
var _silk: MeshInstance3D
var _chain: Node3D
var _glass: MeshInstance3D
var _wick: MeshInstance3D
var _left: Leg
var _right: Leg
var _free: Arm
var _carrying: Arm
var _cloth := ShaderMaterial.new()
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


func _ready() -> void:
	var scene := load("res://keeper/keeper.glb") as PackedScene
	var model := scene.instantiate() as Node3D
	add_child(model)
	_torso = model.find_child("Torso", true, false) as Node3D
	_head = model.find_child("Bonnet", true, false) as Node3D
	_silk = model.find_child("Silk", true, false) as MeshInstance3D
	_chain = model.find_child("Chain", true, false) as Node3D
	_glass = model.find_child("Glass", true, false) as MeshInstance3D
	_wick = model.find_child("Wick", true, false) as MeshInstance3D
	_left = Leg.new(model, "L")
	_right = Leg.new(model, "R")
	_free = Arm.new(model, "L")
	_carrying = Arm.new(model, "R")

	var paint := _silk.get_active_material(0) as BaseMaterial3D
	_cloth.shader = SILK_SHADER
	_cloth.set_shader_parameter("dye", paint.albedo_texture)
	_silk.material_override = _cloth
	_silk.extra_cull_margin = 0.8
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


func pose(delta: float, speed: float, vertical: float, grounded: bool, shining: bool,
		guarding: bool, strike: float, soot: float) -> void:
	var reset := delta <= 0.0
	var dt := clampf(delta, 0.0, 0.05)
	var blend := 1.0 if reset else 1.0 - exp(-19.0 * dt)
	if reset:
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

	if strike > _previous_strike:
		_combo = (_combo + 1) % 3 if _since_strike < 0.38 else 0
	_since_strike = _since_strike + dt if strike <= 0.0 else 0.0
	_previous_strike = strike
	var u := 1.0 - clampf(strike, 0.0, 1.0)
	var windup := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.16, 0.39, u))
	var cut := smoothstep(0.17, 0.46, u) * (1.0 - smoothstep(0.61, 1.0, u))
	var power := 1.22 if _combo == 2 else 1.0
	var under := -1.0 if _combo == 1 else 1.0

	var height := HIP - 0.003 + 0.003 * idle * cos(_clock * 2.08)
	height += _walk * (1.0 - _air) * (-0.038 + 0.014 * run - (0.03 + 0.024 * run) * cos(2.0 * TAU * _cycle))
	height -= 0.123 * settle + 0.062 * _ward + 0.04 * cut
	var flight := 0.0 if grounded else _air
	var reach_l := _left.target(_cycle, step, _walk, run, flight, rise, 1.0)
	var reach_r := _right.target(fposmod(_cycle + 0.5, 1.0), step, _walk, run, flight, rise, -1.0)
	height = minf(height, minf(reach_l, reach_r))
	var knee_l := _left.solve(height)
	var knee_r := _right.solve(height)
	var lean := -0.009 * breath - 0.18 * pace - 0.19 * settle - 0.09 * _ward
	lean += 0.06 * _open + 0.12 * windup - 0.24 * cut + 0.09 * rise * _air
	var twist := 0.14 * beat + (cut * 0.48 - windup * 0.38) * power - 0.21 * _ward
	_torso.position.y = height
	_torso.rotation = Vector3(lean, twist, 0.038 * beat + 0.028 * _open - 0.07 * cut)
	_head.rotation = Vector3(-0.68 * lean - 0.12 * _ward + 0.023 * breath - 0.075 * settle,
			-0.72 * twist + idle * 0.085 * sin(0.83 * _clock), 0.027 * sin(1.61 * _clock) - 0.055 * _open)
	_sway = lerpf(_sway, twist, 1.0 - exp(-7.0 * dt))
	_silk.rotation = Vector3(-0.71 * lean, -0.4 * twist, -0.42 * _torso.rotation.z)
	_cloth.set_shader_parameter("wind", Vector4(_clock, _trail, _air * (0.7 - 0.3 * rise) + settle * 0.35, _sway - twist))
	_cloth.set_shader_parameter("fold", Vector4(knee_l, knee_r, _ward, beat))

	var free_swing := -beat * (0.42 + 0.46 * run)
	_free.bend(-0.21 + free_swing + 1.09 * _ward - 0.56 * cut,
			-0.36 - 0.58 * _air - 0.29 * _ward, 0.46 + free_swing + 0.42 * run + 1.45 * _ward,
			-0.12 + 1.07 * _ward - 0.35 * _air)
	var carry := (1.0 - _open) * (1.0 - cut)
	var counter := beat * carry
	var hand := _carrying.bend(0.17 + counter * 0.27 + 1.21 * _open + 0.29 * _ward
			- 0.54 * windup + 1.36 * cut, 0.74 - 0.29 * _open + 0.32 * windup - 0.51 * cut,
			1.24 + counter * 0.19 + 0.055 * breath + 0.87 * _open + 0.19 * _air
			+ 0.22 * _ward + under * (0.62 * windup - 0.28 * cut) + 0.27 * cut,
			0.48 - 0.28 * _open + 0.24 * windup - 0.74 * cut)
	# A damped pendulum driven by changes of pace and the wrist, not world yaw.
	_swing_rate -= clampf((speed - _prev_speed) * 0.45, -1.8, 1.8)
	_prev_speed = speed
	var rest := 0.045 * sin(_clock * 1.87) - 0.21 * pace - 0.14 * rise * _air + 0.14 * counter
	_swing_rate += ((rest - _swing) * 83.0 - _swing_rate * 8.1) * dt
	_swing = clampf(_swing + _swing_rate * dt, -0.55, 0.55)
	var arc := carry * _swing + 0.28 * _open - 0.75 * windup + power * (1.44 - under * 0.41) * cut
	var hang := Basis(Vector3.UP, 0.37 * cut) * Basis(Vector3.RIGHT, arc)
	hang *= Basis(Vector3.BACK, 0.115 + 0.06 * beat + 0.15 * _air)
	_chain.basis = (_torso.basis * hand).transposed() * hang
	_beam.basis = hang.transposed() * Basis(Vector3.RIGHT, -0.058)
	_illuminate(clampf(soot, 0.0, 1.0), cut)


func _illuminate(fuel: float, cut: float) -> void:
	var flicker := 1.0 + 0.046 * sin(13.71 * _clock) + 0.031 * sin(7.13 * _clock)
	var flare := 4.0 * _open * (1.0 - _open)
	var light := (0.31 + 0.69 * fuel) * flicker * (1.0 + 0.53 * _open + 0.33 * flare + 0.62 * cut)
	_wick.scale = Vector3(1.0, (0.72 + 0.29 * fuel + 0.085 * _open) * flicker, 1.0)
	_wick.rotation = Vector3(-0.14 * _swing, _clock * 1.51, 0.07 * sin(_clock * 4.23))
	_ember.emission_energy_multiplier = 3.7 * light
	_bubble.set_shader_parameter("radiance", light)
	_pool.light_energy = 0.82 * light
	_pool.omni_range = 2.1 + fuel * 0.65 + _open * 0.65
	_beam.visible = _open > 0.015
	_beam.light_energy = 5.3 * _open * light
