extends RefCounted
## Input only. Both campaign routes and the staged retry suite use this.
var last := -100
var seen := []

func release() -> void:
	for key in ["forward","back","left","right","guard","lantern","strike","listen","jump"]:
		Input.action_release(key)

func go(g,at:Vector3) -> bool:
	var forward:Vector3 = g.p.camera.heading
	var delta:Vector3 = at-g.p.position
	var stick := Vector2(delta.dot(forward.cross(Vector3.UP)),delta.dot(forward))
	if stick.length()<0.23:
		return true
	stick = stick.limit_length(1.0)*0.8+stick.normalized()*0.2
	if stick.x:
		Input.action_press("right" if stick.x>0 else "left",absf(stick.x))
	if stick.y:
		Input.action_press("forward" if stick.y>0 else "back",absf(stick.y))
	return false

func step(g) -> void:
	release()
	var boss = g.stage.chapter.breath
	var frame := Engine.get_physics_frames()
	if g.mode=="speech" and g.elapsed>0.26:
		Input.action_press("listen")
		return
	if g.mode!="play" or not boss.active:
		return
	if not boss.phase in seen:
		seen.append(boss.phase)
		print("BREATH ",boss.phase," hp=",g.hp," tick=",frame)
	if boss.transition>0.0 or boss.phase==3:
		return
	var delta:Vector3 = g.p.position-boss.eye
	var distance := Vector2(delta.x,delta.z).length()
	var wave:float = boss.ring
	var danger:bool = wave>0 and absf(wave-0.84-distance/6.4)<0.22
	match boss.phase:
		0:
			var pin:int = boss.exposed
			var ready := go(g,boss.points[pin]+Vector3.BACK*1.15)
			if danger:
				Input.action_press("guard")
			elif ready and frame-last>16:
				Input.action_press("strike")
				last = frame
		1:
			go(g,boss.eye+Vector3.BACK*4.32)
			if boss.next-boss.clock<0.22 or boss.shot_pending and boss.next-boss.clock>1.25:
				Input.action_press("guard")
				Input.action_press("lantern")
		2:
			var ready := go(g,boss.points[boss.focus]+Vector3.BACK*1.12)
			if ready:
				Input.action_press("lantern")
			if danger or boss.rain>0.9:
				Input.action_press("guard")
