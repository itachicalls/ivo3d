extends Node

## One actor owns the mark. The target is committed at takeoff, not tracked
## through a dodge. Movement, telegraphs and contact all use the chapter clock.
signal resolved(kept: bool)

const Signs = preload("res://combat/signs.gd")
const LINES := ["Say it.", "The name is already in your mouth.", "She was afraid you would."]
const CATCHES := 3

var w
var salt: bool
var body: Node3D
var glow: OmniLight3D
var signs: Signs
var tell: Node3D
var home: Vector3
var facing := Vector3.BACK
var launch: Vector3
var landing: Vector3
var state := "wait"
var left := 0.0
var turn := 0
var hp: int
var catches := 0
var calm := 0.0
var held := 0.0
var flash := 0.0
var done := false


func place(s, at: Vector3) -> void:
	w = s
	home = at
	salt = w.room == "salt"
	hp = 9 if salt else 12
	left = 1.4 if salt else 1.2
	body = w.actor("rehearsal" if salt else "draft_daughter", home, 2.18 if salt else 2.9)
	glow = w.light(home + Vector3.UP * 1.6, "7ee0d0" if salt else "f0d0a0", 0.7, 4.8)
	signs = Signs.new()
	add_child(signs)
	tell = signs.tell()
	if w.f.get("parry" if salt else "draft_done", false):
		_rest(w.f.get("rehearsal_kept" if salt else "draft_kept", false))
	else:
		w.hit(body, _hit, 2.7)


func _rest(kept: bool) -> void:
	done = true
	tell.hide()
	glow.light_energy = 0.12 if salt else (1.25 if kept else 0.0)
	if salt:
		body.rotation.x = 0.36
		body.scale.y *= 0.78
		for mesh in body.find_children("*", "GeometryInstance3D", true, false):
			mesh.transparency = 0.55
	elif kept:
		body.rotation.x = 0.0
	else:
		body.hide()


func _settle(kept: bool) -> void:
	if done:
		return
	w.forget(body)
	_rest(kept)
	var at := body.position + Vector3.UP * 1.2
	if kept and not salt:
		w.sound("calm", at)
		w.sound("flower", at)
	else:
		w.sound("glass_fall", at)
	signs.burst(at, Signs.GOLD if kept else Signs.PEARL, 2.6)
	resolved.emit(kept)


func _hit(_kind: String) -> void:
	if done:
		return
	var power := 2 if state in ["recover", "stagger", "winded"] else 1
	hp -= power
	flash = 1.0
	w.sound("wick_hurt", body.position)
	if hp <= 0:
		_settle(false)
	else:
		var away: Vector3 = body.global_position - w.p.global_position
		away.y = 0.0
		w.cast.impact(body, away, power)
		signs.burst(body.position + Vector3.UP, Signs.ROSE, 0.55)


func _phase(next: String, seconds: float) -> void:
	state = next
	left = seconds


func _on_stage(point: Vector3) -> Vector3:
	return home + (point - home).limit_length(6.2 if salt else 5.2)


func _aim(feet: Vector3) -> void:
	var direction := feet - body.position
	if direction.length_squared() > 0.01:
		facing = direction.normalized()
		body.rotation.y = atan2(facing.x, facing.z)


func tick(dt: float) -> void:
	signs.tick(dt)
	var feet: Vector3 = w.p.global_position
	var height := absf(feet.y - home.y)
	feet.y = home.y
	if done:
		if not salt and body.visible:
			_aim(feet)
		return
	# A revision must not put a live attack on the checkpoint. Neither the
	# stage nor the daughter can be drawn off the edge of the bank.
	if feet.distance_to(home) > 9.2 or height > 4.0:
		_phase("wait", 1.4 if salt else 1.2)
		body.position = body.position.move_toward(home, 3.5 * dt)
		body.rotation.x = 0.0
		glow.position = body.position + Vector3.UP * 1.6
		glow.light_energy = 0.7
		tell.hide()
		return
	if state != "dash":
		_aim(feet)
	var distance := feet.distance_to(body.position)
	if state == "wait" and distance > (7.6 if salt else 7.0):
		body.position = body.position.move_toward(home, 2.0 * dt)
		left = maxf(left, 0.8)
	else:
		left -= dt
		if state == "dash":
			_dash(feet, height)
		elif salt:
			_rehearse(feet, dt)
		else:
			_draft(distance, dt)
	if not done:
		_pose(dt)


func _rehearse(feet: Vector3, dt: float) -> void:
	match state:
		"wait":
			# Hold the other side of the pool until the line is spoken.
			var mark := _on_stage(feet - facing * 3.4)
			body.position = body.position.move_toward(mark, 1.8 * dt)
			if left <= 0.0:
				_phase("line", 0.85)
				w.note("“%s”" % LINES[turn % LINES.size()], 1.5)
				turn += 1
		"line":
			if left <= 0.0:
				_phase("wind", 0.5)
				w.sound("pear_groan", body.position)
		"wind":
			w.hint("Raise the cloak with the lantern lit.", float(catches) / CATCHES)
			if left <= 0.0:
				_commit(feet)
		"recover", "stagger":
			if w.p.soot < 0.15:
				w.hint("Lower the lantern between lines. Let it fill.")
			if left <= 0.0:
				_phase("wait", 0.9 if state == "stagger" else 1.5 - 0.25 * catches)


func _draft(distance: float, dt: float) -> void:
	# Light can linger across two guarded reaches, but cannot be charged by
	# simply standing outside her reach and shining through the wail.
	held = maxf(0.0, held - dt)
	if state == "winded" and w.lit(body, 4.3):
		held = 0.25
		calm = minf(1.0, calm + 0.62 * dt)
		if calm >= 1.0:
			_settle(true)
			return
	elif held <= 0.0:
		calm = maxf(0.0, calm - 0.05 * dt)
	match state:
		"wait":
			if left <= 0.0:
				turn += 1
				if turn % 3 == 0:
					_phase("inhale", 0.8)
					w.sound("pear_groan", body.position)
				else:
					_phase("reach", 0.55)
					w.sound("wick_voice", body.position)
		"reach":
			w.hint("Raise the cloak. She reaches for the glow.")
			if left <= 0.0:
				var feet: Vector3 = w.p.global_position
				feet.y = home.y
				_commit(feet)
		"winded":
			w.hint("She is winded. Hold the lantern on her.", calm)
			if left <= 0.0:
				_phase("wait", 0.8)
		"inhale":
			w.hint("She draws breath. Raise the cloak.")
			if left <= 0.0:
				_phase("wail", 1.5)
				w.sound("chor_cry", body.position)
		"wail":
			# Keeper applies the cloak's wind reduction in its next move.
			if distance < 9.0:
				w.p.push += facing * 4.8 * clampf(1.15 - distance / 11.0, 0.35, 1.0)
			if left <= 0.0:
				_phase("wait", 1.3)


func _commit(feet: Vector3) -> void:
	launch = body.position
	landing = _on_stage(feet - facing * (0.95 if salt else 1.18))
	_phase("dash", 0.2 if salt else 0.3)
	w.sound("mantis_swing" if salt else "wick_pounce", launch)


func _dash(feet: Vector3, height: float) -> void:
	var t := clampf(left / (0.2 if salt else 0.3), 0.0, 1.0)
	body.position = launch.lerp(landing, 1.0 - t * t)
	if left > 0.0:
		return
	var close := height < 1.7 and feet.distance_to(landing) < (1.75 if salt else 1.7)
	if salt:
		_phase("recover", 0.95)
	else:
		_phase("wait", 0.9)
	if not close:
		return
	var toward := landing - feet
	if not w.p.guarding or (toward.length() > 0.12 and toward.dot(w.p.facing) < 0.0):
		if not salt:
			w.p.soot = 0.0
			w.note("She took the glow. Lower the lantern to refill it.", 2.6)
			_phase("wait", 1.1)
		w.hurt(body.position)
		return
	w.sound("guard_block", body.position)
	signs.burst(feet + Vector3.UP, Signs.GLASS, 1.1, facing)
	if not salt:
		_phase("winded", 2.6)
		w.sound("beetle_flip", body.position)
		return
	# The keeper's parrying getter requires the very verb being learned.
	# The cloak alone only blocks. Test both live hands on the impact frame.
	if w.p.guarding and w.p.aiming:
		catches += 1
		_phase("stagger", 1.5)
		w.sound("mirror", body.position)
		if catches >= CATCHES:
			_settle(true)
		else:
			w.note("A line caught in the glass.  %d / %d" % [catches, CATCHES], 1.5)


func _pose(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 3.5)
	var lean := 0.0
	var energy := 0.7 + calm
	tell.hide()
	match state:
		"line":
			lean = 0.035 * sin(left * 16.0)
			energy = 1.55
		"wind", "reach", "inhale":
			var duration := 0.5 if salt else (0.8 if state == "inhale" else 0.55)
			var charge := 1.0 - left / duration
			lean = 0.22 * charge
			energy = 1.5 + 2.0 * charge
			signs.warning(tell, body.position + Vector3.UP * 0.06, facing, charge, 1.25)
		"dash":
			lean = -0.27
			energy = 3.0
		"stagger", "winded":
			lean = -0.25 + sin(left * 10.0) * 0.04
			energy = 1.4 + calm * 1.6
		"wail":
			lean = -0.18 + sin(left * 40.0) * 0.025
			var wave := fposmod(1.5 - left, 0.5) * 2.0
			signs.warning(tell, body.position + Vector3.UP * 0.08, facing, wave, 1.0 + 6.5 * wave)
	# The cast reads this lean as the reach cue. Recoil lives below it.
	body.rotation.x = lerpf(body.rotation.x, -lean, 1.0 - exp(-17.0 * dt))
	glow.position = body.position + Vector3.UP * 1.6 + facing * 0.6
	glow.light_energy = energy + flash * 1.4
