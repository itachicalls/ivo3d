extends Node3D
## Stage calls attack from Keeper.struck and tick after Keeper.tick. Combat
## owns neither input nor physics time, and never writes health or XP.

const Fear := preload("res://combat/fear.gd")
const Flight := preload("res://combat/flight.gd")
const Signs := preload("res://combat/signs.gd")
const WORLD := 1
const PLAYER := 2
const CHEST := Vector3.UP * 0.84

class Shot:
	var node: Flight
	var velocity: Vector3
	var origin: Vector3
	var reflected := false
	var friendly := false
	var ground := false
	var target: Fear
	var life: float

var s
var fx := Signs.new()
var interval := 0.0
var _fears: Array[Fear] = []
var _shots: Array[Shot] = []
var _cue := ""
var _priority := 0
var _progress := -1.0
var _feedback := ""
var _feedback_left := 0.0
var _swing := 0.0
var _hit: Array[Fear] = []
var _combo := 0
var _chain := 0.0
var _bounced := false
var _riposte := 0.0
var _counter := false
signal returned_glass


func setup(stage) -> void:
	s = stage
	add_child(fx)


func spawn(kind: String, at: Vector3, key: String) -> Node3D:
	if not Fear.CAST.has(kind):
		push_warning("Unknown fear: " + kind)
		return null
	if key.is_empty():
		key = "%s_%s_%s" % [s.room, kind, at]
	if s.f.get(key, false) or s.f.get(key + "_kept", false):
		return null
	if kind == "mantis" and s.f.get("mantis_defeated", false):
		return null
	for fear in _fears:
		if fear.key == key and fear.state != "gone":
			return fear.body
	var fear := Fear.new(self, kind, at, key)
	_fears.append(fear)
	return fear.body


func quiet_all() -> void:
	for fear in _fears:
		if fear.state != "kept":
			fear.dismiss()
	for shot in _shots:
		shot.node.hide()
		shot.node.queue_free()
	_shots.clear()
	_swing = 0.0
	_riposte = 0.0
	_counter = false
	_hit.clear()
	_priority = 0
	_feedback_left = 0.0


func rank(thread: String) -> int:
	return clampi(int(s.f.get("rank_" + thread, 0)), 0, 3)


func resolve(fear: Fear, kept: bool) -> void:
	if not fear.wild():
		return
	s.f[fear.key] = true
	s.f[fear.key + "_kept"] = kept
	if fear.kind == "mantis":
		s.f["mantis_defeated"] = true
	var at := fear.center()
	s.sound("calm" if kept else ("mantis_die" if fear.kind == "mantis" else "shatter"), at)
	fx.burst(at, Signs.GOLD if kept else Signs.GLASS, clampf(fear.height, 0.85, 1.7))
	if kept:
		fear.keep()
	else:
		fear.dismiss(true)
	# Persist both the key and the outcome in the reward's single save.
	s.reward(kept)


func chest() -> Vector3:
	return s.p.global_position + CHEST


func _ray(a: Vector3, b: Vector3, mask: int = WORLD) -> Dictionary:
	if a.is_equal_approx(b):
		return {}
	var query := PhysicsRayQueryParameters3D.create(a, b, mask)
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func clear(a: Vector3, b: Vector3) -> bool:
	return _ray(a, b).is_empty()


func floor_at(at: Vector3) -> Dictionary:
	var hit := _ray(at + Vector3.UP * 0.36, at + Vector3.DOWN * 0.52)
	if hit.is_empty() or hit.normal.y < 0.64:
		return {}
	return hit


func offer(text: String, priority: int, progress: float = -1.0) -> void:
	if priority in [5, 7]:
		_feedback = text
		_feedback_left = 0.65
	if priority > _priority or (priority == _priority and progress > _progress):
		_priority = priority
		_cue = text
		_progress = progress


func quarry(ally: Fear) -> Fear:
	var best: Fear
	var reach := 8.4
	for other in _fears:
		if not other.wild() or other.charge > 0.05:
			continue
		var distance := ally.center().distance_to(other.center())
		if distance < reach and clear(ally.center(), other.center()):
			best = other
			reach = distance
	return best


func attack(kind: String) -> void:
	match kind:
		"strike":
			_counter = _riposte > 0.0
			_riposte = 0.0
			_combo = (_combo + 1) % 3 if _chain > 0.0 else 0
			_chain = 0.72 if _combo == 2 else 0.6
			_swing = 0.18 if _combo == 2 else 0.13
			_bounced = false
			_hit.clear()
			fx.sweep(2 if _counter else _combo, chest(), s.p.facing)
			_sweep()
		"throw":
			var lamp: Vector3 = s.p.lamp_position()
			fire(lamp if clear(chest(), lamp) else chest(), s.p.facing, true)


func _sweep() -> void:
	var reach := 2.56 if _combo == 2 or _counter else 2.15
	var grounded: bool = s.p.is_on_floor()
	for fear in _fears:
		if not fear.wild() or fear in _hit:
			continue
		var offset := fear.center() - chest()
		var vertical := offset.y
		offset.y = 0.0
		var distance := offset.length()
		var above: bool = not grounded and s.p.global_position.y > fear.feet.y + 0.45 \
				and vertical < -0.12 and vertical > -2.25 and distance <= 1.47
		var facing: bool = offset.dot(s.p.facing) > distance * 0.28 or distance < 0.44
		if not above and (not facing or distance > reach or vertical < -1.15 or vertical > 1.78):
			continue
		if not clear(chest(), fear.center()):
			continue
		_hit.append(fear)
		fear.hit(s.p.global_position, 2 if _combo == 2 or _counter else 1, above)
		if above and not _bounced:
			s.p.bounce()
			_bounced = true


func _guard(at: Vector3) -> bool:
	if s.p.evading:
		return true
	if not s.p.guarding:
		return false
	var toward := at - chest()
	toward.y = 0.0
	if toward.length() > 0.12 and toward.dot(s.p.facing) < 0.0:
		return false
	var glass: bool = s.p.parrying
	fx.burst(chest() + s.p.facing * 0.48, Signs.GLASS if glass else Signs.GOLD, 0.91, s.p.facing)
	offer("Glass Parry" if glass else "Caught on the cloak", 7)
	if s.p.perfect_guard:
		_riposte = 0.9
		offer("Perfect catch   ·   Strike to answer", 8)
	s.sound("guard_block", chest())
	return true


func contact(fear: Fear) -> void:
	if s.p.evading:
		return
	if _guard(fear.feet):
		fear.stagger()
		if s.p.parrying:
			s.sound("mirror", chest())
			fear.hit(s.p.global_position, 1)
	elif fear.kind == "borrower":
		s.p.soot = 0.0
		s.sound("beam_on", fear.feet)
		fx.burst(chest(), Signs.GOLD, 0.7)
		s.note("It took the glow. Lower the lantern to refill it.", 2.6)
	else:
		s.hurt(fear.feet)


func _launch(shot: Shot, at: Vector3, kind: int) -> void:
	shot.node = Flight.new(kind)
	add_child(shot.node)
	shot.node.launch(at, shot.velocity)


func fire(at: Vector3, direction: Vector3, friendly: bool) -> void:
	var shot := Shot.new()
	shot.origin = at
	shot.friendly = friendly
	shot.life = 0.95 if friendly else 1.55
	if friendly:
		var best := 11.8
		for fear in _fears:
			if not fear.wild():
				continue
			var aim := fear.center() - at
			var forward := fear.center() - chest()
			forward.y = 0.0
			if forward.dot(direction) < 0.82 * forward.length() or absf(aim.y) > 4.2:
				continue
			if aim.length() < best and clear(at, fear.center()):
				shot.target = fear
				best = aim.length()
		if shot.target != null:
			direction = shot.target.center() - at
	if direction.is_zero_approx():
		direction = s.p.facing
	shot.velocity = direction.normalized() * (16.8 if friendly else 8.3)
	_launch(shot, at, Flight.LANCET if friendly else Flight.THORN)
	_shots.append(shot)


func roots(at: Vector3, heading: Vector3, quick: bool) -> void:
	for side in [-1.0, 1.0]:
		var shot := Shot.new()
		shot.ground = true
		shot.life = 1.1
		shot.velocity = heading * side * (8.5 if quick else 6.9)
		_launch(shot, at, Flight.BRIAR)
		_shots.append(shot)


func _root_step(shot: Shot, dest: Vector3, dt: float) -> bool:
	var floor_hit := floor_at(dest)
	if floor_hit.is_empty() or not clear(shot.node.global_position + Vector3.UP * 0.2, dest + Vector3.UP * 0.2):
		return false
	shot.node.advance(floor_hit.position, shot.velocity, dt)
	var delta: Vector3 = s.p.global_position - shot.node.global_position
	var side := shot.velocity.normalized().cross(Vector3.UP)
	if absf(delta.y) < 0.45 and absf(side.dot(delta)) < 1.06 and absf(shot.velocity.normalized().dot(delta)) < 0.4:
		if not _guard(dest):
			s.hurt(dest)
		return false
	return true


# The actors have no physics bodies. Sweep against their vertical axes,
# truncating the segment at the first world hit and rejecting occluded axes.
func _strike_along(start: Vector3, end: Vector3) -> bool:
	var first: Fear
	var distance := INF
	for fear in _fears:
		if not fear.wild():
			continue
		var axis := Vector3.UP * fear.height
		var base := fear.center() - axis * 0.5
		var pair := Geometry3D.get_closest_points_between_segments(start, end, base + axis * 0.24, base + axis * 0.76)
		var d := start.distance_squared_to(pair[0])
		if d < distance and pair[0].distance_to(pair[1]) < 0.48 and clear(start, pair[1]):
			first = fear
			distance = d
	if first == null:
		return false
	first.hit(start, 1)
	return true


func _shot_step(shot: Shot, dt: float) -> bool:
	shot.life -= dt
	if shot.life <= 0.0:
		return false
	var at := shot.node.global_position
	if shot.target != null and shot.target.wild():
		var wish := (shot.target.center() - at).normalized()
		shot.velocity = shot.velocity.normalized().lerp(wish, minf(dt * 8.0, 0.45)).normalized() * 16.8
	var dest := at + shot.velocity * dt
	if shot.ground:
		return _root_step(shot, dest, dt)
	var hit := _ray(at, dest, WORLD if shot.friendly else WORLD | PLAYER)
	if not hit.is_empty():
		dest = hit.position
	if shot.friendly and _strike_along(at, dest):
		return false
	if shot.reflected and returned_glass.has_connections() and \
			Geometry3D.get_closest_point_to_segment(shot.origin,at,dest).distance_to(shot.origin)<0.36:
		returned_glass.emit()
		return false
	if hit.is_empty():
		shot.node.advance(dest, shot.velocity, dt)
		return true
	if hit.collider == s.p:
		if _guard(at):
			if s.p.parrying:
				shot.friendly = true
				shot.velocity = s.p.reflect(shot.velocity)
				shot.life = 1.55
				shot.node.queue_free()
				_launch(shot, at, Flight.PARRY)
				shot.reflected = true
				return true
		else:
			s.hurt(at)
	else:
		s.sound("shard_hit", dest)
		fx.burst(dest, Signs.GOLD if shot.friendly else Signs.ROSE, 0.36)
	return false


func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	fx.tick(dt)
	interval = maxf(0.0, interval - dt)
	_chain = maxf(0.0, _chain - dt)
	_riposte = maxf(0.0, _riposte - dt)
	if _riposte > 0.0:
		offer("Perfect catch   ·   Strike to answer", 4)
	if _swing > 0.0:
		_sweep()
		_swing = maxf(0.0, _swing - dt)
		if _swing == 0.0:
			_hit.clear()
	for i in range(_fears.size() - 1, -1, -1):
		var fear := _fears[i]
		fear.tick(dt)
		if fear.state == "gone":
			_fears.remove_at(i)
	for i in range(_shots.size() - 1, -1, -1):
		var shot := _shots[i]
		if not _shot_step(shot, dt):
			shot.node.queue_free()
			_shots.remove_at(i)
	if _priority > 0:
		s.hint(_cue, _progress)
	elif _feedback_left > 0.0:
		s.hint(_feedback)
	_feedback_left = maxf(0.0, _feedback_left - dt)
	_priority = 0
	_progress = -1.0
