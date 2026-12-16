extends Camera3D

## A free orbit. The movement frame is yaw alone, never the composed shot.
const REST_PITCH := -0.235
const REST_FOV := 57.0
const CHEST := Vector3(0.0, 1.12, 0.0)

var heading := Vector3.FORWARD
var _yaw := 0.0
var _pitch := REST_PITCH
var _zoom := 5.1
var _distance := _zoom
var _follow_y := 0.0
var _lead := Vector3.ZERO
var _shoulder := 0.0
var _arm := 0.0
var _dip := 0.0
var _view := Transform3D.IDENTITY
var _lens := REST_FOV
var _probe := PhysicsShapeQueryParameters3D.new()
var crossing := 0.0
var _track_side := -1.0
var _impact_age := 1.0
var _impact_side := 0.0


func _ready() -> void:
	top_level = true
	current = true
	near = 0.06
	var sphere := SphereShape3D.new()
	sphere.radius = 0.19
	_probe.shape = sphere
	_probe.collision_mask = 1
	_probe.collide_with_areas = false


func reset(feet: Vector3, backward: bool) -> void:
	_yaw = PI if backward else 0.0
	_pitch = REST_PITCH
	heading = Vector3.BACK if backward else Vector3.FORWARD
	_follow_y = feet.y
	_distance = _zoom
	_shoulder = 0.0
	_lead = Vector3.ZERO
	_dip = 0.0
	crossing = 0.0
	_impact_age = 1.0
	_lens = REST_FOV
	_arm = _distance
	_compose(feet, 0.0)
	reset_physics_interpolation()


func zoom_by(notches: float) -> void:
	_zoom = clampf(_zoom + 0.45 * notches, 2.45, 7.6)


func recoil(push: Vector3) -> void:
	_impact_age = 0.0
	_impact_side = push.dot(heading.cross(Vector3.UP))


func track_swing(direction: Vector3, fraction: float, still: bool) -> void:
	if fraction == 0.0:
		# Choose once, so panning mid-flight never flips the camera.
		_track_side = 1.0 if direction.dot(heading.cross(Vector3.UP)) > 0.72 else -1.0
	crossing = 0.0 if still else pow(sin(PI * fraction), 2)


func turn(mouse: Vector2, dt: float, sensitivity: float, inverted: bool) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	var motion := mouse * 0.0026 + stick * stick.length() * dt * 2.9
	motion *= sensitivity
	_yaw = wrapf(_yaw - motion.x, -PI, PI)
	_pitch = clampf(_pitch + motion.y * (1.0 if inverted else -1.0), -1.21, 0.48)
	heading = Vector3.FORWARD.rotated(Vector3.UP, _yaw)


func follow(dt: float, feet: Vector3, travel: Vector3, grounded: bool,
		aiming: bool, impact: float) -> void:
	# Let the keeper rise in frame, then catch up quickly on the way down.
	var lift_rate := 14.0 if grounded or travel.y < 0.0 else 6.0
	_follow_y = lerpf(_follow_y, feet.y, 1.0 - exp(-lift_rate * dt))
	_follow_y = clampf(_follow_y, feet.y - 0.68, feet.y + 0.5)
	_dip = maxf(_dip * exp(-10.0 * dt), 0.085 * impact)
	var flat := Vector3(travel.x, 0.0, travel.z)
	var speed := smoothstep(2.5, 6.0, flat.length())
	var lead := Vector3.ZERO if aiming else flat.limit_length(6.0) * 0.052
	_lead = _lead.lerp(lead, 1.0 - exp(-5.0 * dt))
	var ease := 1.0 - exp(-8.0 * dt)
	_shoulder = lerpf(_shoulder, 0.54 if aiming else 0.0, ease)
	_distance = lerpf(_distance, _zoom * (0.81 if aiming else 1.0), ease)
	_lens = lerpf(_lens, 50.0 if aiming else REST_FOV + speed * 4.0, ease)
	_impact_age = minf(1.0, _impact_age + dt)
	_compose(feet, dt)


func _compose(feet: Vector3, dt: float) -> void:
	# A shallow tracking arc separates the raised hand from the bonnet.
	var track := crossing if absf(_pitch) < 0.48 else crossing * (1.0 - smoothstep(0.48, 0.9, absf(_pitch)))
	var axes := Basis(Vector3.UP, _yaw + _track_side * 0.5 * track) * Basis(Vector3.RIGHT, _pitch + 0.13 * track)
	var kick := smoothstep(0.0, 0.072, _impact_age) * (1.0 - smoothstep(0.072, 0.39, _impact_age))
	var pivot := feet + CHEST
	var offset := _lead + axes.x * _shoulder
	offset.y = _follow_y - feet.y - _dip
	offset += (axes.x * _impact_side - Vector3.UP * 0.6) * kick * 0.103
	var boom := axes.z * (_distance - track * minf(0.78, _distance * 0.16)) + offset
	# Cast from the actual body, including the shoulder and anticipation offsets.
	# Pull in immediately, ease back out after a corner or low arch.
	var safe := _clear_length(pivot, boom)
	_arm = minf(safe, lerpf(_arm, safe, 1.0 - exp(-9.0 * dt)))
	_view = Transform3D(axes, pivot + boom.normalized() * _arm)
	global_transform = _view
	fov = _lens - kick * 2.6


func _clear_length(origin: Vector3, offset: Vector3) -> float:
	_probe.transform = Transform3D(Basis.IDENTITY, origin)
	_probe.motion = offset
	var sweep := get_world_3d().direct_space_state.cast_motion(_probe)
	if sweep[0] >= 1.0:
		return offset.length()
	return maxf(0.0, offset.length() * sweep[0] - 0.04)


func focus(feet: Vector3, at: Vector3, weight: float) -> void:
	# Always sample from the frozen gameplay shot. Scrubbing back to zero
	# must exactly restore it, even after a long conversation.
	var t := smoothstep(0.0, 1.0, weight)
	if t <= 0.0:
		global_transform = _view
		fov = _lens
		return
	var pivot := feet + CHEST
	var slide := _view.basis.x * 0.85 - _view.basis.z * 0.72 - Vector3.UP * 0.2
	var boom := _view.origin - pivot + slide * t
	var eye := pivot + boom.normalized() * _clear_length(pivot, boom)
	var axes := _view.basis
	var look := (at - eye).normalized()
	if look.length_squared() > 0.0 and absf(look.y) < 0.9999:
		axes = axes.slerp(Basis.looking_at(look), t)
	global_transform = Transform3D(axes, eye)
	fov = lerpf(_lens, 43.0, t)
