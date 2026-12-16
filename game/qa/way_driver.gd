extends RefCounted
## Used in the full title-to-credits runs as well as the crossing tests.
## Only sends controller actions. No direct movement, flags or puzzle calls.
var g
var c
var p
var tree: SceneTree
var fail: Callable
var task := ""
var stop := 0
var broken := false

func cross(game, failure: Callable, alternate := false) -> void:
	g = game
	tree = g.get_tree()
	c = g.stage.crossing
	p = g.p
	fail = failure
	var begin := Engine.get_physics_frames()
	match g.stage.room:
		"descent": await _sap(alternate)
		"loft": await _tide()
		"ink": await _press()
		"ribs": await _iron(alternate)
		"salt": await _footlights()
		"nursery": await _mobile()
		"canopy": await _wind()
	if not broken:
		await walk(c.at(0,57 if g.stage.room=="canopy" else 55.25))
	if not broken:
		print("WAY ",g.stage.room," crossed in ",Engine.get_physics_frames()-begin," ticks, hp=",g.hp)

func watch(label: String, ticks := 400) -> void:
	task = label
	stop = Engine.get_physics_frames()+ticks

func active() -> bool:
	if not broken and (Engine.get_physics_frames()>stop or g.mode!="play"):
		broken = true
		fail.call("crossing %s: %s at %s (%s)" % [g.stage.room,task,p.position,g.mode])
	return not broken

func wait(n: int) -> void:
	for i in n:
		await tree.process_frame

func aim(delta: Vector3) -> void:
	var f: Vector3 = p.camera.heading
	var pad := Vector2(delta.dot(f.cross(Vector3.UP)),delta.dot(f))
	for key in ["left","right","forward","back"]:
		Input.action_release(key)
	if pad.length() < 0.04:
		return
	pad = pad.limit_length(1.0)*0.8+pad.normalized()*0.2
	if pad.x:
		Input.action_press("right" if pad.x>0 else "left",absf(pad.x))
	if pad.y:
		Input.action_press("forward" if pad.y>0 else "back",absf(pad.y))

func walk(target: Vector3, leap := false, burst := false, riding: Node3D = null) -> void:
	watch("reach "+str(target))
	if leap:
		Input.action_press("jump")
	var ticks := 0
	while active():
		var delta: Vector3 = (riding.position if riding else target) - p.position
		if delta.length()<0.16 and p.velocity.length()<1 and p.is_on_floor() and ticks>0:
			break
		if burst and ticks==26:
			Input.action_release("jump")
		elif burst and ticks==27:
			Input.action_press("jump")
		aim(delta)
		ticks += 1
		await tree.process_frame
	aim(Vector3.ZERO)
	Input.action_release("jump")
	await wait(3)

func tap(verb: String) -> void:
	Input.action_press(verb)
	await wait(1)
	Input.action_release(verb)
	await wait(1)

func _sap(low: bool) -> void:
	if not low:
		await walk(c.at(-5,-0.45))
		await walk(c.at(-6,4.3,1),true)
		await walk(c.at(-7.7,6.13,1))
		await walk(c.at(-9,10.2,2),true)
		await walk(c.at(-8,12,2))
		await walk(c.at(-8,16.4,2.65),true)
		await walk(c.at(-6.5,18.18,2.65))
		await walk(c.at(-6,22,1.6),true)
		await walk(c.at(-4.5,25.5,0.55),true)
	else:
		await walk(c.at(5,-0.36))
		await walk(c.at(5,5),true)
		await walk(c.at(6.3,7.64))
		await walk(c.at(8,12,0.58),true)
		await walk(c.at(7,14.35,0.58))
		await walk(c.at(6,19),true)
		await walk(c.at(5,21.32))
		await walk(c.at(4.5,25.5,0.55),true)
	await walk(c.at(0,26.84,0.55))
	watch("tip the seed")
	Input.action_press("lantern")
	while active() and not c.span.collision_layer:
		await tree.process_frame
	Input.action_release("lantern")
	await walk(c.at(0,30.3,0.55))
	watch("time the comb")
	while active() and fposmod(c.clock,3.85)<3.43:
		await tree.process_frame
	await walk(c.at(0,35,0.55))
	await walk(c.at(0,43.7,0.55),true)
	await walk(c.at(-1.6,46.22,0.55))
	await walk(c.at(-1.6,51.3),true)

func _ride(i: int, jump: bool) -> void:
	var s: Dictionary = c.stations[i]
	await walk(s.body.position,jump,false,s.body)
	watch("ride to far stop",465)
	while active() and s.phase<1.0:
		if g.stage.room=="loft" and s.phase>0.18 and s.phase<0.78:
			Input.action_press("guard")
		else:
			Input.action_release("guard")
		await tree.process_frame
	Input.action_release("guard")

func _tide() -> void:
	await walk(c.at(-4,-1.0))
	await walk(c.at(-4,6.2))
	await _ride(0,false)
	await walk(c.at(6,28.6,1.7))
	await walk(c.at(3.15,31.6,1.7))
	await walk(c.stations[1].p,true,true,c.stations[1].body)
	await walk(c.at(-3,41.7,1.56),true,true)
	await walk(c.at(-3.8,43.35,1.56))
	await walk(c.at(-4.6,47.1,0.62),true)
	await walk(c.at(-3.6,51.4),true)

func _press() -> void:
	await walk(c.at(-4,-0.55))
	aim(Vector3.FORWARD)
	await tap("dash")
	await walk(c.at(-4,9))
	await walk(c.at(-1.65,9))
	aim(Vector3.RIGHT)
	await tap("dash")
	await walk(c.at(7,9))
	await walk(c.at(6.5,11.62))
	await walk(c.at(6.5,16.6,0.9),true)
	await walk(c.at(5,18.55,0.9))
	await walk(c.at(4.8,23.3),true)
	# The first, wrong impression must not raise any of the bridge.
	var count := 0
	for x: float in [6.5,0,6.5,-6.5]:
		await walk(c.at(x,26.27))
		await tap("listen")
		if c.printed!=count or (count<3 and c.chase.collision_layer!=0):
			fail.call("wrong impression accepted or bridge raised early")
			return
		count += 1
	watch("read the imprint")
	while active() and not c.chase.collision_layer:
		await tree.process_frame
	await walk(c.at(-5,30.55))
	await walk(c.at(-5,46.56))
	await walk(c.at(-4,51.5),true)

func _iron(double: bool) -> void:
	var lanes := [Vector2(-4,5.7),Vector2(4,21.3)]
	if not double:
		lanes.append(Vector2(-4,35))
	for pass_at: Vector2 in lanes:
		var x := pass_at.x
		var d := pass_at.y
		await walk(c.at(x,d-6.05))
		await walk(c.at(x,d-1.42))
		Input.action_press("guard")
		await walk(c.at(x,d+1.32))
		Input.action_release("guard")
		await walk(c.at(x,d+7.1))
	# The right runner has two bells. Cross it on the backswing, without
	# Quiet or the cloak. Follow the actual clappers, not a global timer.
	if double:
		var health: int = g.hp
		for i in [3,4]:
			var bell: Dictionary = c.bells[i]
			var d: float = -bell.p.z+c.origin.z
			await walk(c.at(4,d-1.45))
			watch("watch bell "+str(i))
			while active() and absf(bell.pivot.rotation.z)>0.28:
				await tree.process_frame
			while active() and absf(bell.pivot.rotation.z)<0.51:
				await tree.process_frame
			await walk(c.at(4,d+1.46))
		if g.hp!=health:
			fail.call("double bell hit on a clear crossing")
			return
	var side := 1.0 if double else -1.0
	await walk(c.at(side*4,43.05))
	await walk(c.at(side*2.8,46.65,0.98),true)
	await walk(c.at(side*2.8,48,0.98))
	await walk(c.at(side*2.8,51.5),true)

func _return_calls(i: int) -> void:
	var b: Dictionary = c.stages[i]
	await walk(b.p)
	watch("return both footlights",1050)
	while active() and not b.bridge.collision_layer:
		if b.sent and b.timer<2.4:
			Input.action_press("lantern")
			Input.action_press("guard")
		else:
			Input.action_release("lantern")
			Input.action_release("guard")
		await tree.process_frame
	Input.action_release("guard")
	Input.action_release("lantern")

func _footlights() -> void:
	await _return_calls(0)
	await walk(c.at(-3,15))
	await walk(c.at(-0.35,17.4))
	await walk(c.at(3.6,20.9,0.93),true,true)
	await walk(c.at(4,22.58,0.93))
	await walk(c.at(5,26.5),true)
	await _return_calls(1)
	await walk(c.at(5,45.95))
	await walk(c.at(3.2,51.8),true,true)

func _mobile() -> void:
	await walk(c.at(3,-0.36))
	await _ride(0,true)
	await walk(c.at(7,16,4.25),true)
	await walk(c.at(5.4,19.55,4.25))
	await walk(c.at(3.4,22.8,3.65),true)
	await walk(c.at(2,24.6,3.65))
	await walk(c.at(0,28,2.85),true)
	await walk(c.at(-4,29.1,2.85))
	await tap("listen")
	watch("wind the key")
	while active() and c.unwound<1.0:
		await tree.process_frame
	await walk(c.at(-5,31.77,2.85))
	await _ride(1,true)
	await walk(c.at(-5.6,47.15,0.65),true)
	await walk(c.at(-4,51.55),true)

func _lull(index: int) -> void:
	watch("wait out gust")
	while active() and absf(fposmod(c.time+index*2.4,5.4)-2.85)>0.16:
		await tree.process_frame

func _wind() -> void:
	await walk(c.at(3.6,-0.42))
	await walk(c.at(4.6,4,0.9),true)
	await _lull(0)
	await walk(c.at(7.7,10,2.02),true,true)
	await walk(c.at(8,16,2.6),true,true)
	await walk(c.stations[0].p,true,true,c.stations[0].body)
	await walk(c.at(3.25,27.6),true,true)
	await walk(c.at(-4,30.63))
	await _lull(1)
	await walk(c.at(-4.9,34,1),true)
	await walk(c.stations[1].p,true,true,c.stations[1].body)
	await walk(c.at(-5.57,46,0.85),true,true)
	await walk(c.at(-4,52),true,true)
