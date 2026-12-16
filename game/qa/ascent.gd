extends SceneTree

## --fixed-fps 60 --quit-after 30000 --script res://qa/ascent.gd -- --qa --ascent
## Isolate rooms with travel and quiet_all. From each spawn, drive only through
## the input map. No repositioning, manual refills or direct interaction calls.

# A script error in an awaited room test can otherwise resume its caller.
class Errors extends Logger:
	var first := ""

	func _log_error(_fn: String, file: String, line: int, code: String, rationale: String,
			_notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING and first.is_empty():
			first = "%s:%d %s %s" % [file, line, code, rationale]


var errors := Errors.new()
var g
var phase := "startup"
var deadline := 600
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--qa" not in args or "--ascent" not in args:
		printerr("ASCENT requires -- --qa --ascent")
		quit(2)
		return
	OS.add_logger(errors)
	_run.call_deferred()


func _process(_delta: float) -> bool:
	# Catch stalled coroutines before --quit-after can give a false pass.
	if not errors.first.is_empty():
		_fail(errors.first)
	elif Engine.get_physics_frames() > deadline:
		_fail("timeout")
	elif g and g.profile.flags.get("deaths", 0) != 0:
		_fail("unexpected revision")
	return false


func _start(label: String, budget := 300) -> void:
	phase = label
	deadline = Engine.get_physics_frames() + budget


func _fail(reason: String) -> void:
	if failed:
		return
	failed = true
	printerr("ASCENT FAIL: ", phase, ": ", reason, " at tick ", Engine.get_physics_frames())
	if g and g.stage:
		printerr(g.stage.room, " ", g.mode, " feet=", g.p.position, " velocity=", g.p.velocity,
			" floor=", g.p.is_on_floor(), " soot=", g.p.soot, " prompt=", g.stage.prompt)
	quit(1)


func _run() -> void:
	seed(314159)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.profile.begin()
	g.profile.flags.moth_burst = true
	print("ASCENT setup: direct room entries, ordinary foes dismissed, moth burst unlocked")
	await _ink()
	await _ribs()
	await _salt()
	await _nursery()
	await _canopy()
	if failed:
		return
	_start("shutdown")
	var ticks := Engine.get_physics_frames()
	g.queue_free()
	g = null
	# Allow the real-time dummy audio driver to retire stopped streams.
	for mix in 6:
		await process_frame
		OS.delay_msec(20)
	print("ASCENT PASS: five rooms, zero revisions in ", ticks, " ticks")
	quit(0)


func _enter(room: String) -> void:
	_start("enter " + room)
	g.travel(room)
	while g.mode != "play" or g.stage.room != room or g.stage.time == 0 or not g.p.is_on_floor():
		await process_frame
	g.stage.foes.quiet_all()


# Forward is -Z at every room spawn. Keep running between successive depths
# for full-speed takeoffs. For the bends, point the stick at the next root.
func _advance(depth: float, x := 0.0) -> void:
	_start("reach depth %.2f" % depth, 500)
	while -g.p.position.z < depth:
		var direction := Vector2(x - g.p.position.x, depth + g.p.position.z).normalized()
		Input.action_release("left")
		Input.action_release("right")
		if direction.x:
			Input.action_press("right" if direction.x > 0 else "left", absf(direction.x))
		Input.action_press("forward", direction.y)
		await process_frame
	if not g.p.is_on_floor():
		_fail("not grounded at waypoint")


func _stop() -> void:
	for action in ["left", "right", "forward"]:
		Input.action_release(action)
	for frame in 12:
		await process_frame


func _listen() -> void:
	Input.action_press("listen")
	await process_frame
	Input.action_release("listen")
	await process_frame


func _talk(label: String) -> void:
	_start(label)
	await _listen()
	for line in 2:
		while g.mode != "speech" or g.elapsed < 0.25:
			await process_frame
		await _listen()
	while g.mode != "play":
		await process_frame


func _ink() -> void:
	await _enter("ink")
	var writing = g.stage.chapter.writing
	await _advance(14)
	Input.action_press("lantern")
	for seam in writing.joins:
		await _advance(-seam.body.position.z)
		if seam.wet <= 0 or not seam.body.collision_layer or absf(g.p.position.y - seam.body.position.y) > 0.12:
			_fail("missed wet line")
	await _advance(35.5)
	Input.action_release("lantern")
	if writing.joins.size() != 4 or g.profile.flags.get("sentence", false):
		_fail("expected four seams before learning Sentence")
	print("ASCENT Ink: crossed four wet lines with one lantern hold")
	await _advance(47.8)
	await _stop()
	await _talk("learn Sentence at wet page")
	if not g.profile.flags.get("sentence", false) or not writing.written.is_empty():
		_fail("Sentence not learned or already cast")
	await _advance(51.4)
	Input.action_press("dash")
	await process_frame
	Input.action_release("dash")
	await _advance(55)
	if writing.written.size() != 1 or writing.written[0].life <= 0:
		_fail("missing dash line over gap")
	await _advance(64.8)
	await _stop()
	_start("write the counterprint",3000)
	await preload("res://qa/way_driver.gd").new().cross(g,_fail)
	if not "The Conservatory" in g.stage.prompt:
		_fail("far Ink door not reachable")
	print("ASCENT Ink: Sentence dash and run to far door")


func _leap(takeoff: float, landing: float) -> void:
	await _advance(takeoff)
	_start("jump from %.2f to height %.2f" % [takeoff, landing])
	Input.action_press("jump")
	await process_frame
	if g.p.is_on_floor() or g.p.velocity.y <= 0:
		_fail("jump did not launch")
	while not g.p.is_on_floor():
		await process_frame
	Input.action_release("jump")
	if absf(g.p.position.y - landing) > 0.08:
		_fail("wrong landing height")


func _ribs() -> void:
	await _enter("ribs")
	await _leap(21.4, 0.65)
	await _leap(27.2, 0)
	await _leap(45.4, 0.48)
	await _stop()
	_start("ride Ribs ledge hands off")
	var raft = g.stage.chapter.raft
	var offset: Vector3 = g.p.position - raft.position
	var start: float = raft.position.z
	var drift := 0.0
	for frame in 300:
		await process_frame
		drift = maxf(drift, absf(raft.position.z - start))
		if not g.p.is_on_floor() or (g.p.position - raft.position).distance_to(offset) > 0.08:
			_fail("ledge did not carry keeper")
	if drift < 0.8:
		_fail("ledge never moved through its cycle")
	await _leap(50.7, 0)
	await _advance(56.5)
	await _stop()
	if g.profile.anchor != 2:
		_fail("missed Ribs checkpoint")
	print("ASCENT Ribs: stepping stone, full 5 s ledge ride and far checkpoint")


func _salt() -> void:
	await _enter("salt")
	await _leap(16.4, 0.95)
	await _leap(22.2, 0)
	await _leap(32.2, 0)
	await _advance(38)
	await _stop()
	if g.profile.anchor != 1:
		_fail("missed Salt checkpoint")
	print("ASCENT Salt: all three gaps with single running jumps")


func _nursery() -> void:
	await _enter("nursery")
	await _advance(14.6)
	await _stop()
	if g.stage.chapter.road or g.profile.flags.get("lend", false):
		_fail("road already present")
	await _talk("borrower at Nursery lip")
	if not g.profile.flags.get("lend", false) or not g.profile.flags.lent_burst:
		_fail("Lend or its cost missing")
	await _advance(26.5)
	await _advance(38)
	await _stop()
	if g.profile.anchor != 1 or not g.stage.chapter.road or not g.profile.flags.lent_burst:
		_fail("missing Lend crossing or loan ended early")
	print("ASCENT Nursery: Lend dialogue and 19 m road on foot")


func _canopy() -> void:
	await _enter("canopy")
	var canopy = g.stage.chapter
	if g.profile.flags.lent_burst or canopy.walking:
		_fail("loan not restored or walking path already enabled")
	Input.action_press("walk")
	await _advance(4.3, 2.65)
	await _stop()
	await _listen()
	if not canopy.walking or not g.profile.flags.get("canopy_silk", false):
		_fail("flower did not weave walking path")
	await _advance(5.5, 1.0)
	for i in range(1, 19):
		var at: Vector3 = canopy._root(i)
		await _advance(-at.z, at.x)
		if g.p.position.distance_to(at) > 0.18:
			_fail("missed Canopy root %d" % i)
	for depth in [117,133,149,164,-canopy.EYE.z-1.0]:
		await _advance(depth)
	await _stop()
	Input.action_release("walk")
	if g.profile.anchor != 4 or not "Listen to the eye" in g.stage.prompt:
		_fail("summit eye not reachable")
	print("ASCENT Canopy: flower, 18 rises, High Exhale at walk speed and eye prompt")
