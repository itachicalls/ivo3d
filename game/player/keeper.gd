extends CharacterBody3D

## The room owns time. Call tick once per active physics step, after setting
## flags, surface and any transient push, and before resolving encounters.
signal sound(cue: String)
signal struck(kind: String)

const Portrait := preload("res://keeper/portrait.gd")
const Orbit := preload("res://player/orbit.gd")
const Bindings := preload("res://player/bindings.gd")
const HEIGHT := 1.65
const RUN := 6.0
const AIR_TIME := 0.765
const JUMP_HEIGHT := 1.55
const LAUNCH := 4.0 * JUMP_HEIGHT / AIR_TIME
const GRAVITY := 2.0 * LAUNCH / AIR_TIME
const GRACE := 0.12
const SWINGS := [0.22, 0.22, 0.34]

var enabled: bool = true:
	set(value):
		if value == enabled:
			return
		enabled = value
		_mouse = Vector2.ZERO
		push = Vector3.ZERO
		_jump_queue = 0.0
		_strike_queue = 0.0
		aiming = false
		guarding = false
		if enabled:
			# Ignore the press that dismissed a page or closed a menu.
			_resume_frame = Engine.get_physics_frames()
			if is_node_ready():
				focus(Vector3.ZERO, 0.0)

var flags: Dictionary = {}
var surface: String = "soil"
var sensitivity: float = 1.0
var invert_y: bool = false
var camera: Camera3D
var model: Portrait
var aiming := false
var guarding := false
var quick_wick := false
var evading:bool:
	get: return _slip > 0.06
var perfect_guard:bool:
	get: return guarding and _guard_age < 0.2
var _guard_age := 0.0
var _slip := 0.0
var _slip_dir := Vector3.ZERO
var soot := 1.0
var facing := Vector3.FORWARD
var push := Vector3.ZERO
var parrying: bool:
	get:
		return guarding and aiming and bool(flags.get("parry", false))
var shards: int:
	get:
		return maxi(0, 3 + _rank("shard") - _spent)

var _orbit: Orbit
var _mouse := Vector2.ZERO
var _resume_frame := -1
var _fresh := true
var _coyote := 0.0
var _jump_queue := 0.0
var _cuttable := false
var _burst_used := false
var _stride := 0.0
var _ward := 1.0
var _ward_lock := 0.0
var _spent := 0
var _refill := 0.0
var _throw_cool := 0.0
var _dash := 0.0
var _dash_cool := 0.0
var _strike_queue := 0.0
var _swing := 0.0
var _combo := 0
var _combo_window := 0.0
var _recovery := 0.0


static func bind_inputs() -> void:
	Bindings.install()


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	floor_snap_length = 0.18
	floor_stop_on_slope = true
	platform_floor_layers = 1
	platform_on_leave = PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = HEIGHT
	var body := CollisionShape3D.new()
	body.shape = capsule
	body.position.y = HEIGHT * 0.5
	add_child(body)
	model = Portrait.new()
	add_child(model)
	_orbit = Orbit.new()
	camera = _orbit
	add_child(camera)
	_orbit.reset(global_position, facing.z > 0.0)
	_pose(0.0, 0.0, true)


func reset_at(at: Vector3, backward: bool = false) -> void:
	if is_inside_tree():
		global_position = at
	else:
		position = at
	facing = Vector3.BACK if backward else Vector3.FORWARD
	velocity = Vector3.ZERO
	push = Vector3.ZERO
	_mouse = Vector2.ZERO
	_fresh = true
	_coyote = 0.0
	_jump_queue = 0.0
	_cuttable = false
	_burst_used = false
	_stride = 0.0
	aiming = false
	guarding = false
	soot = 1.0
	_ward = 1.0
	_ward_lock = 0.0
	_spent = 0
	_refill = 0.0
	_throw_cool = 0.0
	_dash = 0.0
	_dash_cool = 0.0
	_slip = 0.0
	_guard_age = 0.0
	_strike_queue = 0.0
	_swing = 0.0
	_combo = 0
	_combo_window = 0.0
	_recovery = 0.0
	if is_node_ready():
		_orbit.reset(at, backward)
		_pose(0.0, 0.0, true)
		reset_physics_interpolation()


func focus(at: Vector3, weight: float) -> void:
	_orbit.focus(global_position, at, weight)
	if not enabled:
		# Keep the lantern and cloak breathing during dialogue, without
		# running movement, advancing attacks or spending soot.
		var dt := get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time()
		model.pose(dt, 0.0, 0.0, true, false, false, 0.0, soot)
	_update_visibility()


func lamp_position() -> Vector3:
	return model.lamp_position()


func suspend(direction: Vector3, fraction: float, still: bool) -> void:
	facing = direction.normalized()
	model.global_rotation = Vector3(0, atan2(-facing.x, -facing.z), 0)
	model.suspended = true
	model.arc_time = fraction
	_orbit.track_swing(facing, fraction, still)


func let_go() -> void:
	model.suspended = false
	_orbit.crossing = 0.0


func flinch(direction: Vector3, still: bool) -> void:
	model.flinch(direction, still)
	if not still:
		_orbit.recoil(direction)


func bounce(speed: float = 9.0) -> void:
	velocity.y = speed
	_burst_used = false
	_cuttable = false
	_coyote = 0.0
	_jump_queue = 0.0
	_dash = 0.0
	sound.emit("pogo")


## Call on a confirmed incoming hit. The encounter owns the projectile and
## its allegiance; the keeper returns its outgoing velocity.
func reflect(incoming: Vector3) -> Vector3:
	if not parrying:
		return incoming
	sound.emit("mirror")
	return -incoming


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	var looking := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	# The browser build keeps the cursor visible. Drag to look.
	if OS.has_feature("web"):
		looking = event is InputEventMouseMotion and event.button_mask != 0
	if not looking and not (OS.has_feature("web") and event is InputEventMouseButton):
		return
	if event is InputEventMouseMotion and looking:
		_mouse += event.screen_relative
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_orbit.zoom_by(-event.factor)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_orbit.zoom_by(event.factor)


func tick(dt: float) -> void:
	if not enabled or dt <= 0.0:
		return
	_orbit.turn(_mouse, dt, sensitivity, invert_y)
	_mouse = Vector2.ZERO
	var stick := Input.get_vector("left", "right", "forward", "back")
	var wish := _orbit.heading.cross(Vector3.UP) * stick.x - _orbit.heading * stick.y
	var grounded := is_on_floor() and velocity.y <= 0.0
	if _fresh:
		# CharacterBody retains its old floor result across a teleport.
		var floor_hit := KinematicCollision3D.new()
		grounded = velocity.y <= 0.0 and test_move(global_transform, Vector3.DOWN * 0.04, floor_hit)
		grounded = grounded and floor_hit.get_normal().y >= cos(floor_max_angle)
		_fresh = false
	_actions(dt, grounded, wish)
	if not enabled:
		return
	_steer(dt, grounded, wish)
	_jump(dt, grounded)
	_move(dt, grounded)


func _pressed(action: StringName) -> bool:
	return Engine.get_physics_frames() > _resume_frame and Input.is_action_just_pressed(action)


func _rank(kind: String) -> int:
	return clampi(int(flags.get("rank_" + kind, 0)), 0, 3)


func _actions(dt: float, grounded: bool, wish: Vector3) -> void:
	_slip = maxf(0.0, _slip - dt)
	_dash = maxf(0.0, _dash - dt)
	_dash_cool = maxf(0.0, _dash_cool - dt)
	_throw_cool = maxf(0.0, _throw_cool - dt)
	_swing = maxf(0.0, _swing - dt)
	_recovery = maxf(0.0, _recovery - dt)
	_combo_window = maxf(0.0, _combo_window - dt)
	_strike_queue = 0.16 if _pressed("strike") else maxf(0.0, _strike_queue - dt)
	if _spent > 0:
		_refill += dt
		if _refill >= 2.7:
			_spent -= 1
			_refill = 0.0

	var ready_to_act := _slip <= 0.0 and _dash <= 0.0 and _swing <= 0.0 and _recovery <= 0.0
	if ready_to_act and grounded and _pressed("dash") and _dash_cool <= 0.0 \
			and Input.is_action_pressed("guard") and not flags.get("lent_burst",false):
		_slip = 0.24
		_slip_dir = wish.normalized() if wish.length_squared() > 0.01 else -_orbit.heading
		_dash_cool = 0.82
		ready_to_act = false
		sound.emit("coat")
	var dash: bool = ready_to_act and grounded and _pressed("dash") and _dash_cool <= 0.0 \
			and flags.get("sentence", false) and not flags.get("lent_burst", false)
	var strike := ready_to_act and _strike_queue > 0.0 and not dash
	var shine := Input.is_action_pressed("lantern")
	var raised := Input.is_action_pressed("guard")
	var hands_free := ready_to_act and not strike and not dash
	if hands_free and shine:
		soot = maxf(0.0, soot - 0.2 * dt)
	elif not shine:
		soot = minf(1.0, soot + (0.17 if quick_wick else 0.12) * dt)
	var lit := hands_free and shine and soot > 0.0
	if lit and not aiming:
		sound.emit("beam_on")
	aiming = lit

	_ward_lock = maxf(0.0, _ward_lock - dt)
	var block := hands_free and raised and _ward_lock <= 0.0
	if block:
		_ward = maxf(0.0, _ward - 0.28 * (1.0 - 0.18 * _rank("ward")) * dt)
		if _ward <= 0.0:
			_ward_lock = 0.7
			block = false
	else:
		_ward = minf(1.0, _ward + 0.42 * dt)
	if block and not guarding:
		sound.emit("guard_up")
	_guard_age = _guard_age + dt if block and guarding else 0.0
	guarding = block

	if dash or strike:
		_strike_queue = 0.0
		if wish.length_squared() > 0.01:
			facing = wish.normalized()
		elif shine or raised:
			facing = _orbit.heading
		if dash:
			_dash = 0.33
			_dash_cool = 0.74
			sound.emit("page")
			struck.emit("sentence")
		else:
			_combo = (_combo + 1) % 3 if _combo_window > 0.0 else 0
			_swing = SWINGS[_combo]
			_combo_window = _swing + 0.38
			if _combo == 2:
				_recovery = _swing + 0.22
			sound.emit("strike_%d" % (_combo + 1))
			struck.emit("strike")
	elif hands_free and _pressed("throw") and not guarding and _throw_cool <= 0.0 \
			and soot >= 0.1 and shards > 0:
		facing = _orbit.heading
		_spent += 1
		soot -= 0.1
		_throw_cool = 0.42
		sound.emit("throw")
		struck.emit("throw")


func _steer(dt: float, grounded: bool, wish: Vector3) -> void:
	var pace := 2.25 if Input.is_action_pressed("walk") else RUN
	if aiming:
		pace = minf(2.7, pace)
	if guarding:
		pace = 1.05 if flags.get("quiet", false) else 2.15
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var target := wish * pace
	var accel := 37.0 if grounded else 21.0
	if wish.is_zero_approx():
		accel = 44.0 if grounded else 13.0
	elif flat.dot(wish) < 0.0:
		accel *= 1.35
	if _slip > 0.0:
		flat = _slip_dir * (6.4 + 5.1*sin(PI*_slip/0.24))
		facing = _orbit.heading
	elif _dash > 0.0:
		flat = facing * 14.0
	elif _swing > 0.0 and grounded:
		flat = flat.move_toward(Vector3.ZERO, dt * 27.0)
	else:
		flat = flat.limit_length(RUN).move_toward(target, accel * dt)
		if _swing <= 0.0:
			if aiming or guarding or _throw_cool > 0.28:
				facing = _orbit.heading
			elif not wish.is_zero_approx():
				var turn := facing.signed_angle_to(wish, Vector3.UP)
				facing = facing.rotated(Vector3.UP, clampf(turn, -17.0 * dt, 17.0 * dt)).normalized()
	velocity.x = flat.x
	velocity.z = flat.z


func _jump(dt: float, grounded: bool) -> void:
	_jump_queue = GRACE if _pressed("jump") else maxf(0.0, _jump_queue - dt)
	_coyote = GRACE if grounded else maxf(0.0, _coyote - dt)
	if grounded:
		_burst_used = false
	if _jump_queue > 0.0 and _dash <= 0.0:
		if _coyote > 0.0:
			velocity.y = LAUNCH
			_coyote = 0.0
			_jump_queue = 0.0
			_cuttable = true
			sound.emit("jump")
		elif not _burst_used and flags.get("moth_burst", false) and not flags.get("lent_burst", false):
			velocity.y = LAUNCH * (0.97 + 0.05 * _rank("moth"))
			_burst_used = true
			_jump_queue = 0.0
			_cuttable = true
			sound.emit("burst")
	if _cuttable and not Input.is_action_pressed("jump"):
		if velocity.y > 0.0:
			velocity.y *= 0.46
		_cuttable = false


func _move(dt: float, grounded: bool) -> void:
	# Integrate at the midpoint: a held jump at 60 Hz peaks at 1.55 m on
	# frame 23 and touches level ground on frame 46 (4.6 m at a full run).
	var half_gravity := GRAVITY * dt * 0.5
	if _burst_used and absf(velocity.y) < 1.6 and Input.is_action_pressed("jump"):
		half_gravity *= 1.0 - 0.16 * _rank("moth")
	velocity.y = maxf(-28.0, velocity.y - half_gravity)
	var own := velocity
	var carried := push * (0.12 if guarding else 1.0)
	velocity += carried
	push = Vector3.ZERO
	var falling := -velocity.y
	move_and_slide()
	# Don't subtract a blocked gust from the collision response: that would
	# launch a stationary keeper backwards the moment a wall stops the wind.
	if grounded and not is_on_floor():
		# Preserve the platform's take-off velocity, but not transient wind.
		own = velocity - carried
	if is_on_wall():
		var normal := get_wall_normal()
		normal.y = 0.0
		normal = normal.normalized()
		if own.dot(normal) < 0.0:
			own = own.slide(normal)
		_dash = 0.0
	velocity.x = own.x
	velocity.z = own.z
	if is_on_floor() or is_on_ceiling():
		velocity.y = 0.0
		_cuttable = false
	else:
		velocity.y = maxf(-28.0, own.y - half_gravity)

	var travel := get_position_delta() / dt
	# Count actual steps along a slope, never the motion of a moving ledge.
	var speed := Vector3(travel.x, 0.0, travel.z).length()
	var impact := 0.0
	if is_on_floor():
		speed = (travel - get_platform_velocity()).slide(get_floor_normal()).length()
		if not grounded and falling > 2.3:
			impact = smoothstep(2.3, 13.0, falling)
			sound.emit("land")
			_stride = 0.0
		elif speed > 0.22 and _dash <= 0.0:
			_stride += speed * dt
			var step := lerpf(0.74, 1.72, speed / RUN)
			if _stride >= step:
				_stride -= step
				if not (guarding and flags.get("quiet", false)):
					sound.emit("step_" + surface)
		else:
			_stride = 0.0
	_orbit.follow(dt, global_position, travel, is_on_floor(), aiming, impact)
	_pose(dt, minf(speed, RUN), is_on_floor())


func _pose(dt: float, speed: float, grounded: bool) -> void:
	var angle := atan2(-facing.x, -facing.z)
	model.global_rotation = Vector3(0.0, angle, 0.0)
	if _slip > 0.0:
		var lean := 0.22*sin(PI*_slip/0.24)
		model.rotate_object_local(Vector3.RIGHT, -lean)
		model.rotate_object_local(Vector3.BACK, -lean*_slip_dir.dot(facing.cross(Vector3.UP)))
	model.pose(dt, speed, velocity.y, grounded, aiming, guarding, _swing / SWINGS[_combo], soot)
	_update_visibility()


func _update_visibility() -> void:
	# A flush wall can push the camera inside the hood.
	var eye := camera.global_position - global_position
	model.visible = eye.y > 1.88 or Vector2(eye.x, eye.z).length() > 0.44
