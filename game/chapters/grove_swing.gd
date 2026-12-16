extends RefCounted

## The endpoints are on *solid ground*, inset from the two lips. A rider
## can wait over either bank. A second leap in transit queues the dismount.
const REST_HEIGHT := 1.83
const LIFT := 0.94
const FLIGHT := 1.95

var a: Vector3
var b: Vector3
var crown: Vector3
var gold: bool
var stem: Node3D
var grip: Node3D
var bar: Node3D
var pool: OmniLight3D
var phase := 0.0
var riding := false
var _from_b := false
var _elapsed := 0.0
var _catch_offset := Vector3.ZERO
var _last_feet := Vector3.ZERO
var _release := false
var _land_first := false
var _return := 0.0
var _depart := Transform3D.IDENTITY


func _init(s, first: Vector3, second: Vector3, ring := false) -> void:
	a = first
	b = second
	gold = ring
	crown = a.lerp(b, 0.5)
	crown.y = maxf(a.y, b.y) + 10.8
	stem = s.prop("tether", crown, 1.0)
	bar = s.prop("stirrup", a, 1.0)
	grip = s.prop("ring_gold" if gold else "fruit", a, 0.86 if gold else 0.49)
	pool = s.light(a, "ffd27a" if gold else "9aebdd", 1.2, 4.2)
	_pose(s, _arc(0.0))


func _arc(t: float) -> Vector3:
	# Keep the climb away from the lips. Even on the higher side of the
	# gold ring the capsule clears the stone before dipping into the gulf.
	var at := a.lerp(b, t)
	at.y = lerpf(a.y, b.y, smoothstep(0.19, 0.81, t)) + LIFT - 4.6 * t * (1.0 - t)
	return at


func _pose(s, feet: Vector3) -> void:
	var active: bool = not gold or s.f.get("pendulum", false)
	var side := (b - a).cross(Vector3.UP).normalized()
	var hand := feet + Vector3.UP * REST_HEIGHT
	var axis := side
	if riding:
		# The controller has already posed the glove for this physics frame.
		# Meet the open palm in flight, then lock both bar position and axis.
		var model = s.p.model
		var contact: float = model.contact_weight()
		hand = _depart.origin
		hand = hand.lerp(model.hand_position(false), contact)
		var across: Vector3 = model.bar_axis()
		if across.dot(side) < 0:
			across = -across
		axis = side.lerp(across, contact).normalized()
	var up := (crown - hand).normalized()
	var normal := axis.cross(up).normalized()
	var mount := Transform3D(Basis(axis, normal.cross(axis), normal), hand)
	bar.global_transform = mount.interpolate_with(_depart, smoothstep(0, 1, _return))
	var swivel := bar.to_global(Vector3.UP * 0.158)
	var line := (crown - swivel).normalized()
	var face := side.cross(line).normalized()
	grip.global_transform = Transform3D(Basis(line.cross(face), line, face), swivel)
	var knot := swivel + line * (0.79 if gold else 0.42)
	var rope := crown - knot
	stem.global_transform = Transform3D(grip.global_basis.scaled_local(Vector3(1, rope.length(), 1)), knot)
	pool.position = swivel + line * 0.21
	pool.light_energy = (1.45 + 0.32 * sin(s.time * 4.4)) if active else 0.0
	s.art.charge(grip, 1.0 if active else 0.0)


func tick(s, dt: float, jump: String, free: bool) -> void:
	var feet: Vector3 = s.p.global_position
	if riding:
		# Revision replaces the player's position; never pull them back out.
		if not s.p.model.suspended or feet.distance_squared_to(_last_feet) > 1.0:
			riding = false
			s.p.let_go()
			return
		_ride(s, dt, jump)
		return
	if s.p.is_on_floor():
		_land_first = false
	var reverse := feet.distance_squared_to(b) < feet.distance_squared_to(a)
	var edge := b if reverse else a
	var offset := feet - edge
	var along := ((a - b) if reverse else (b - a)) * Vector3(1, 0, 1)
	var depth := offset.dot(along.normalized())
	var lateral := absf(offset.dot(along.normalized().cross(Vector3.UP)))
	var near_lip := free and absf(offset.y) < 1.85 and lateral < 3.15 and absf(depth) < 3.25
	var rest := 0.5 + 0.47 * sin(s.time * 1.12 + a.z)
	if near_lip:
		rest = 1.0 if reverse else 0.0
	phase = move_toward(phase, rest, dt * (2.7 if near_lip else 0.65))
	_return = maxf(0.0, _return - dt * 3.5)
	_pose(s, _arc(phase))
	if not near_lip or _land_first:
		return
	if gold and not s.f.get("pendulum", false):
		s.hint("A ring of gold. The lantern does not know how to catch it.")
		return
	if s.p.is_on_floor():
		s.hint(("Leap with %s to grasp the ring." if gold else
			"Leap with %s. The vine will catch you.") % jump)
		return
	# Catch the jump, not a walk off the bank or a leap back into the room.
	if s.p.velocity.y <= 0.0 or s.p.velocity.dot(along.normalized()) < -1.0:
		return
	if depth > 2.25 or offset.y < 0.08:
		return
	riding = true
	_depart = bar.global_transform
	s.p.suspend(along, 0.0, s.g.book.options.reduced_motion)
	_return = 0.0
	_from_b = reverse
	_release = false
	_elapsed = 0.0
	phase = 1.0 if reverse else 0.0
	_last_feet = feet
	_catch_offset = feet - _arc(phase)
	s.p.velocity = Vector3.ZERO
	s.sound("ring_catch" if gold else "vine_catch", feet)
	_pose(s, feet)


func _ride(s, dt: float, jump: String) -> void:
	_elapsed += dt
	var t := clampf(_elapsed / FLIGHT, 0.0, 1.0)
	phase = 0.5 - 0.5 * cos(PI * t)
	if _from_b:
		phase = 1.0 - phase
	_last_feet = _arc(phase) + _catch_offset * (1.0 - smoothstep(0.0, 0.32, _elapsed))
	s.p.global_position = _last_feet
	s.p.velocity = Vector3.ZERO
	var direction := ((a - b) if _from_b else (b - a)) * Vector3(1, 0, 1)
	s.p.suspend(direction, t, s.g.book.options.reduced_motion)
	_pose(s, _last_feet)
	if Input.is_action_just_pressed("jump"):
		_release = true
	if t < 1.0:
		s.hint("Hold on. The ring is carrying you." if gold else "Hold on. The vine is carrying you.")
		return
	if not _release:
		s.hint("Leap with %s to let go." % jump)
		return
	riding = false
	s.p.let_go()
	_depart = bar.global_transform
	_return = 1.0
	_land_first = true
	s.p.bounce(3.8 if gold else 2.0)
	s.p.velocity += direction.normalized() * (4.2 if gold else 2.0)
	s.sound("ring_let" if gold else "vine_let", _last_feet)
