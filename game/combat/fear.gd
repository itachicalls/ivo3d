extends RefCounted
## One encounter participant. The rig is owned by Stage; feet stay on the
## supporting bank even during the Wickling's spring and the beetle's roll.

const Signs := preload("res://combat/signs.gd")
const Halo := preload("res://combat/halo.gd")
const Quills := preload("res://combat/quills.gd")

# Name, height, blows, seconds of steady light, notice radius, pace, voice.
const CAST := {
	"wickling": ["Wickling", 0.84, 2, 0.68, 7.8, 2.35, "wick_voice"],
	"snuff_beetle": ["Snuff Beetle", 1.15, 3, 0.8, 8.0, 1.1, "beetle_voice"],
	"husk_moth": ["Husk Moth", 0.95, 1, 0.9, 5.8, 2.8, "moth_voice"],
	"mantis": ["Bell-Mantis", 2.85, 7, 0.3, 11.0, 1.6, "mantis_voice"],
	"mask_gull": ["Mask Gull", 1.36, 2, 1.3, 9.0, 4.5, "gull_cry"],
	"heron": ["Weir Heron", 2.55, 3, 2.2, 8.0, 1.2, "heron_voice"],
	"ink_blot": ["Ink Blot", 0.85, 2, 0.72, 6.5, 1.8, "wick_voice"],
	"quillback": ["Quillback", 1.02, 2, 0.84, 6.5, 1.62, "page"],
	"ink_moth": ["Ink Moth", 1.05, 2, 0.87, 7.0, 3.9, "flutter"],
	"erratum": ["Erratum", 1.68, 5, 1.05, 8.2, 3.9, "page"],
	"margin_hound": ["Margin Hound", 1.32, 2, 1.42, 8.0, 3.2, "beetle_voice"],
	"auditor": ["Auditor", 3.15, 4, 1.18, 5.4, 1.48, "page"],
	"salt_mannequin": ["Salt Mannequin", 2.12, 3, 0.84, 4.0, 0.0, "coat"],
	"borrower": ["Borrower", 1.14, 2, 0.77, 5.8, 4.0, "whisper"],
}

# Warning, windup, active time, travel speed, contact reach, recovery.
const MOVES := {
	"spit": ["Glass incoming", 0.64, 0.0, 0.0, 0.0, 1.2],
	"spring": ["Pounce", 0.57, 0.38, 8.6, 0.88, 1.1],
	"charge": ["Catch the charge on the cloak", 0.82, 1.02, 8.7, 1.05, 1.5],
	"dart": ["Dart", 0.52, 0.42, 7.8, 0.72, 1.1],
	"lunge": ["Lunge", 0.72, 0.4, 10.6, 1.5, 1.3],
	"ring": ["Roots  ·  jump", 0.86, 0.0, 0.0, 0.0, 1.5],
	"dive": ["Dive", 0.78, 1.0, 12.0, 0.88, 1.55],
	"thrust": ["Long reach", 0.72, 0.21, 0.0, 3.3, 1.45],
	"smear": ["Low rush", 0.46, 0.34, 7.0, 0.86, 0.8],
	"rule": ["Quillback   ·   Leap the line or interrupt with light", 1.12, 0.0, 0.0, 0.0, 1.65],
	"fall": ["Swoop", 0.59, 0.92, 8.4, 0.8, 0.76],
	"bite": ["Bite", 0.49, 0.36, 9.3, 1.1, 0.82],
	"stamp": ["Stamp", 0.78, 0.22, 0.0, 1.94, 1.4],
	"clap": ["Clap", 0.5, 0.18, 0.0, 1.55, 0.98],
	"take": ["Hide the flame", 0.48, 0.36, 4.6, 0.88, 1.4],
	"cross_out": ["Crossed lines", 0.91, 0.0, 0.0, 0.0, 2.42],
}

var arena
var s
var kind: String
var key: String
var title: String
var body: Node3D
var sign: Node3D
var halo: Halo
var quills: Quills
var home: Vector3
var feet: Vector3
var heading := Vector3.BACK
var height: float
var hp: int
var hold: float
var sight: float
var speed: float
var voice: String
var flying: bool
var state := "idle"
var move := ""
var left := 0.0
var duration := 0.0
var charge := 0.0
var cool := 0.0
var kept_for := 0.0
var aim := Vector3.ZERO
var phase := 0.0
var lift := 0.0
var roll := 0.0
var beat := 0
var chained := false
var patrolling := 1.0
var _last_mood := ""
var _support: Node3D
var _anchor := Vector3.ZERO
var _first := true


static func rig(species:String) -> String:
	if species=="quillback":
		return "ink_blot"
	return "ink_moth" if species=="erratum" else species

func _init(host, species: String, at: Vector3, id: String) -> void:
	arena = host
	s = host.s
	kind = species
	key = id
	var traits: Array = CAST[kind]
	title = traits[0]
	height = traits[1]
	hp = traits[2]
	hold = traits[3]
	sight = traits[4]
	speed = traits[5]
	voice = traits[6]
	flying = kind in ["mask_gull", "husk_moth", "ink_moth","erratum"]
	home = at
	feet = at
	phase = at.x * 0.7 + at.z
	cool = 0.45 + 0.25 * absf(sin(phase))
	body = s.actor(rig(kind), at, height)
	if kind=="quillback":
		quills = Quills.new()
		body.get_node("Stature/Motion").add_child(quills)
	if kind=="erratum":
		var seal = s.prop("wax_seal",at+Vector3.UP*0.74,0.52)
		seal.reparent(body)
	sign = arena.fx.tell()
	_pose(0.0)


func center() -> Vector3:
	return feet + Vector3.UP * (lift + height * 0.49 + sin(roll) * 0.26)


func wild() -> bool:
	return state != "gone" and state != "kept" and is_instance_valid(body) and body.is_visible_in_tree()


func dismiss(shattering := false) -> void:
	state = "gone"
	for node in [body, sign, halo]:
		if is_instance_valid(node):
			if node == body and shattering:
				# The target is already gone for gameplay. Only the portrait
				# remains for the last few frames of its break-up.
				arena.fx.retire(body)
				continue
			node.hide()
			node.queue_free()


func keep() -> void:
	kept_for = 36.0 + 18.0 * arena.rank("influence")
	_change("kept", 0.4)
	halo = Halo.new()
	arena.fx.add_child(halo)
	_pose(0.0)


func _change(next: String, seconds: float = 0.0) -> void:
	state = next
	left = seconds
	duration = seconds
	sign.hide()
	if next != "attack":
		lift = 0.0
	if kind == "mantis":
		charge = 0.0


func _face(direction: Vector3) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.001:
		heading = direction.normalized()


func _pose(dt: float) -> void:
	var mood := "idle"
	match state:
		"wind": mood = "wind"
		"attack": mood = "strike"
		"hurt", "open", "turned": mood = "hurt"
		"kept": mood = "strike" if left > 0.78 else "kept"
	roll = move_toward(roll, PI if state == "turned" else 0.0, dt * 12.0)
	body.global_position = feet + Vector3.UP * (lift + height * (1.0 - cos(roll)) * 0.5 + sin(roll) * 0.26)
	body.rotation = Vector3(0.0, atan2(heading.x, heading.z), roll)
	if mood != _last_mood:
		s.cast.mood(body, mood)
		_last_mood = mood
	if is_instance_valid(halo):
		halo.follow(dt,feet,height,phase,left > 0.78,s.g.book.options.reduced_motion)
	if quills:
		quills.pose(dt,state=="wind" and move=="rule",1.0-left/maxf(duration,0.001),s.g.book.options.reduced_motion)


func stagger() -> void:
	chained = false
	if kind == "snuff_beetle":
		_change("turned", 2.8)
		s.sound("beetle_flip", feet)
	else:
		_change("open", (1.5 if kind == "mask_gull" else 1.05) + arena.rank("ward") * 0.12)
	_step(-heading * 0.28)


func hit(source: Vector3, power: int, over: bool = false) -> void:
	if not wild():
		return
	var away := feet - source
	away.y = 0.0
	if kind=="erratum" and state not in ["recover","open"]:
		arena.offer("Wait for the wax to cool",5)
		arena.fx.burst(center(),Signs.ROSE,0.47)
		return
	if kind == "snuff_beetle" and state != "turned":
		if over:
			stagger()
			return
		if heading.dot(away) <= 0.0:
			arena.fx.burst(center(), Signs.GLASS, 0.38)
			s.sound("clang", feet)
			arena.offer("Shell  ·  strike from behind or above", 5)
			return
	if state == "open" and kind in ["mantis", "heron"]:
		power *= 2
	hp -= power
	s.cast.impact(body, away, power, hp <= 0)
	if hp <= 0:
		arena.resolve(self, false)
		return
	s.sound("clang" if kind == "mantis" else "hit", feet)
	arena.fx.burst(center() - away.normalized()*0.14, Signs.PEARL, 0.5 if power==1 else 0.79, away)
	if kind not in ["mantis","erratum"] and state not in ["open", "turned"]:
		_change("hurt", 0.35 if not flying else 0.48)
		_step(away.normalized() * 0.19)


func _light(dt: float) -> bool:
	if kind=="erratum" and state not in ["recover","open"]:
		charge = 0
		return false
	if not s.lit(body, 4.3) or not arena.clear(s.p.lamp_position(), center()):
		charge = maxf(0.0, charge - dt * 0.24)
		return false
	if kind == "snuff_beetle" and state != "turned":
		arena.offer("Catch the charge on the cloak first", 3)
		return false
	if kind == "mantis" and state != "wind":
		arena.offer("Strike while it reels" if state == "open" else "Light in its eyes as it winds up", 3)
		return false
	charge = minf(1.0, charge + dt / hold)
	arena.offer("Dazzle the bell" if kind == "mantis" else "Quiet the " + title, 6, charge)
	if charge >= 1.0:
		if kind == "mantis":
			_change("open", 1.25)
			s.sound("bell", feet)
			arena.fx.burst(center(), Signs.GLASS)
		else:
			arena.resolve(self, true)
	elif state == "wind" and (flying or kind in ["heron", "ink_blot", "quillback", "margin_hound"]):
		_change("idle")
		cool = 0.4
	return true


# Floor probes are deferred until a physics tick: banks may be built after
# the actor. Carry a local point, not velocity, on moving ledges.
func _ground() -> bool:
	if is_instance_valid(_support):
		feet = _support.to_global(_anchor)
	var floor_hit: Dictionary = arena.floor_at(feet)
	if floor_hit.is_empty():
		_support = null
		feet = home
		floor_hit = arena.floor_at(home)
		if state != "kept":
			_change("idle")
			cool = 0.7
		if floor_hit.is_empty():
			body.hide()
			if is_instance_valid(halo):
				halo.hide()
			return false
		body.reset_physics_interpolation()
	body.show()
	if is_instance_valid(halo):
		halo.show()
	_land(floor_hit)
	return true


func _land(floor_hit: Dictionary) -> void:
	feet = floor_hit.position
	_support = floor_hit.collider
	_anchor = _support.to_local(feet)


func _step(delta: Vector3) -> bool:
	if delta.is_zero_approx():
		return true
	var dest := feet + delta
	var lead := delta.normalized() * 0.24
	var chest := feet + Vector3.UP * minf(0.65, height * 0.5)
	if not arena.clear(chest, chest + delta + lead):
		return false
	if flying:
		if not arena.clear(feet + Vector3.UP * 0.06, dest + Vector3.UP * 0.03):
			return false
		feet = dest
		return true
	if arena.floor_at(dest + lead).is_empty():
		return false
	var floor_hit: Dictionary = arena.floor_at(dest)
	if floor_hit.is_empty():
		return false
	_land(floor_hit)
	return true


func _fly_to(target: Vector3, pace: float, dt: float) -> void:
	var delta := (target - feet).limit_length(pace * dt)
	_face(delta)
	_step(delta)


func _ally(dt: float) -> void:
	if arena.rank("influence") < 3:
		kept_for -= dt
		if kept_for <= 0.0:
			arena.fx.burst(center(), Signs.GOLD, 0.5)
			dismiss()
			return
	var quarry = arena.quarry(self)
	var target: Vector3 = s.p.global_position - s.p.facing * 1.5
	var reach := 1.18
	if quarry != null:
		target = quarry.center()
		if center().distance_to(target) < 1.65 and left <= 0.0:
			_face(target - feet)
			quarry.hit(feet, 1)
			left = 0.98
			return
		# A high flyer must descend into a ground ally's reach.
		reach = 0.86
	elif flying:
		target.y += 1.25 + sin(phase * 2.0) * 0.14
	if flying:
		_fly_to(target - Vector3.UP * height * 0.45, 4.6, dt)
	else:
		var delta := target - feet
		delta.y = 0.0
		if delta.length() > reach:
			_face(delta)
			_step(heading * dt * maxf(2.8, speed))


func _patrol(dt: float) -> void:
	if flying:
		if kind == "husk_moth":
			_fly_to(home, 2.4, dt)
		else:
			var circle := Vector3(cos(phase) * 1.6, sin(phase * 1.7) * 0.24, sin(phase) * 1.1)
			_fly_to(home + circle, speed, dt)
	elif kind in ["wickling", "snuff_beetle", "ink_blot", "margin_hound", "auditor", "borrower"]:
		var toward := home + Vector3.RIGHT * patrolling * 1.55 - feet
		_face(toward)
		if toward.length() < 0.22 or not _step(heading * dt * 0.68):
			patrolling *= -1.0
	elif kind != "salt_mannequin" and feet.distance_to(home) > 0.22:
		_face(home - feet)
		_step(heading * speed * dt)


func _choose(distance: float) -> String:
	match kind:
		"wickling":
			if distance > 3.8 and beat % 2 == 0:
				return "spit"
			if distance < 3.85:
				return "spring"
		"snuff_beetle": return "charge"
		"husk_moth":
			if distance < 2.65:
				return "dart"
		"mantis":
			if distance > 5.1:
				return "spit" if beat % 2 == 0 else "lunge"
			return "ring" if beat % 2 else "lunge"
		"mask_gull": return "dive"
		"heron":
			if distance < 3.25:
				return "thrust"
		"ink_blot":
			if distance < 3.0:
				return "smear"
		"quillback":
			return "smear" if distance < 1.8 else "rule"
		"ink_moth": return "fall"
		"erratum": return "cross_out"
		"margin_hound":
			if distance < 4.15:
				return "bite"
		"auditor":
			if distance < 1.9:
				return "stamp"
		"salt_mannequin":
			if distance < 1.53:
				return "clap"
		"borrower":
			if distance < 2.1:
				return "take"
	return ""


func _hunt(dt: float, lit: bool) -> void:
	var delta: Vector3 = s.p.global_position - feet
	var rise := delta.y
	delta.y = 0.0
	var distance := delta.length()
	if distance > sight or absf(rise) > (6.0 if flying else 2.0) or not arena.clear(center(), arena.chest()):
		_patrol(dt)
		return
	if kind == "borrower" and s.p.soot <= 0.2:
		_patrol(dt)
		return
	_face(delta)
	if lit and kind not in ["wickling", "auditor", "borrower", "salt_mannequin"]:
		return
	var plan := _choose(distance)
	if plan != "":
		if cool <= 0.0 and arena.interval <= 0.0:
			_wind(plan)
		return
	if flying:
		var sway := heading.cross(Vector3.UP) * sin(phase * 4.0) * 0.68
		_fly_to(s.p.lamp_position() + sway - Vector3.UP * height * 0.35, speed, dt)
	elif kind != "heron" or home.distance_to(feet) < 2.7:
		_step(heading * dt * speed * (0.38 if lit else 1.0))


func _wind(plan: String) -> void:
	move = plan
	beat += 1
	var warning: float = MOVES[move][1]
	if kind == "mantis" and hp <= 3:
		warning *= 0.79
	_change("wind", warning)
	arena.interval = 0.43
	aim = arena.chest()
	_face(aim - feet)
	s.sound(voice, feet)


func _release() -> void:
	var spec: Array = MOVES[move]
	match move:
		"cross_out":
			# The middle stroke follows the recorded position. The two
			# outer strokes converge on either side, leaving narrow gaps.
			var across := heading.cross(Vector3.UP)
			for side:float in [-1.0,0.0,1.0]:
				var tip := center()+across*side*1.25
				arena.fire(tip,aim+across*side*0.64-tip,false)
			s.sound("throw",feet)
		"spit":
			arena.fire(center(), aim - center(), false)
			s.sound("wick_spit", feet)
		"ring":
			arena.roots(feet, heading, hp <= 3)
			s.sound("bell", feet)
		"rule":
			arena.roots(feet, heading, false)
			s.sound("page", feet)
		_:
			_change("attack", spec[2])
			if flying:
				aim = (aim - center()).normalized()
				if aim.is_zero_approx():
					aim = heading
			match move:
				"charge": s.sound("beetle_charge", feet)
				"thrust": s.sound("heron_thrust", feet)
				"lunge": s.sound("mantis_swing", feet)
				"dive": s.sound("gull_dive", feet)
				"dart", "fall": s.sound("flutter", feet)
				_: s.sound("wick_pounce", feet)
			return
	_change("recover", spec[5])


func _rush(dt: float) -> void:
	var spec: Array = MOVES[move]
	var travel := aim if flying else heading
	var moved := _step(travel * float(spec[3]) * dt)
	if move == "spring":
		lift = 0.47 * sin(PI * left / duration)
	var delta: Vector3 = s.p.global_position - feet
	var vertical := delta.y
	delta.y = 0.0
	var reach: float = spec[4]
	var close := delta.length() < reach and vertical < minf(1.4, height * 0.86) + lift and vertical > -1.25
	if flying:
		close = center().distance_to(arena.chest()) < reach
	elif move == "thrust":
		close = close and absf(delta.dot(heading.cross(Vector3.UP))) < 0.73
	if close and (flying or delta.dot(heading) > -0.12) and arena.clear(center(), arena.chest()):
		arena.contact(self)
		if state != "attack":
			return
		left = 0.0
	if not moved and move == "charge":
		stagger()
		return
	if left > 0.0 and moved:
		return
	if move == "lunge" and hp <= 3 and not chained and moved:
		chained = true
		_wind("lunge")
		return
	chained = false
	if move == "take":
		heading = -heading
		_change("flee", 1.3)
	else:
		_change("recover", spec[5])


func tick(dt: float) -> void:
	if state == "gone":
		return
	if not is_instance_valid(body) or body.is_queued_for_deletion():
		dismiss()
		return
	if _first:
		_first = false
		# Chapter authors can place a flyer on its bank or over a gap.
		# Raise bank-level spawns only; respect authored aerial positions.
		if flying and not arena.floor_at(home).is_empty():
			var perch := home + Vector3.UP * (2.0 if kind == "mask_gull" else 1.48)
			if arena.clear(center(), perch + Vector3.UP * height):
				home = perch
				feet = perch
				_pose(0.0)
				body.reset_physics_interpolation()
	phase += dt
	left = maxf(0.0, left - dt)
	cool = maxf(0.0, cool - dt)
	if not flying and not _ground():
		return
	if state == "kept":
		_ally(dt)
		if state != "gone":
			_pose(dt)
		return
	var lit := _light(dt)
	if not wild():
		return
	if kind == "auditor" and s.f.get("quiet", false) and s.p.guarding and s.p.velocity.length() < 1.6:
		if state in ["attack", "wind", "idle"]:
			_change("idle")
			_patrol(dt)
			_pose(dt)
			return
	match state:
		"idle":
			_hunt(dt, lit)
		"wind":
			var progress := 1.0 - left / duration
			if left > 0.32:
				aim = arena.chest()
				_face(aim - feet)
			arena.fx.warning(sign, feet + Vector3.UP * 0.09, heading, progress, clampf(height * 0.55, 0.63, 1.14))
			var cue: String = MOVES[move][0]
			if move not in ["charge", "ring", "take", "rule"]:
				cue += "  ·  cloak"
			arena.offer(cue, 4, progress)
			if left <= 0.0:
				_release()
		"attack":
			_rush(dt)
		_:
			if state == "flee":
				if not _step(heading * dt * 4.3):
					heading = -heading
			elif state == "turned":
				arena.offer("Shell open  ·  hold light or strike", 3)
			elif state == "open" and kind == "mantis":
				arena.offer("The bell is still  ·  strike", 3)
			elif state == "recover" and kind=="erratum":
				if not lit:
					arena.offer("The wax cools   ·   Light or strike",3)
				var perch:Vector3 = s.p.position-heading*1.54+Vector3.UP*0.47
				_fly_to(home+(perch-home).limit_length(4.8),speed,dt)
			elif state == "recover" and flying and not lit:
				if kind != "mask_gull" or left < 0.36:
					_fly_to(home, speed, dt)
			if left <= 0.0:
				cool = 1.1 if state == "flee" else 0.24
				_change("idle")
	if state != "gone":
		_pose(dt)
