extends RefCounted

## One target per verb. Resolve a callback only after leaving the search;
## the callback is allowed to replace its own interaction or change rooms.
var stage
var entries := {"listen": [], "light": [], "strike": []}
var block_until := 0.0

func _init(owner) -> void:
	stage = owner

func bind_action(verb, node, prompt, action, reach, span := 0.0) -> void:
	entries[verb].append({"node":node, "prompt":prompt, "action":action,
		"reach":reach, "amount":0.0, "span":span})

func forget(node) -> void:
	for group in entries.values():
		for i in range(group.size() - 1, -1, -1):
			if not is_instance_valid(group[i].node) or group[i].node == node:
				group.remove_at(i)

func beam_progress(node: Node3D) -> float:
	for entry in entries.light:
		if entry.node==node:
			return entry.amount
	return 0.0

func score(node, reach:float, cone:float) -> float:
	if not is_instance_valid(node) or not node.is_visible_in_tree():
		return INF
	var p = stage.p
	var delta: Vector3 = node.global_position - p.global_position
	var distance := delta.length()
	if distance > reach:
		return INF
	delta.y = 0.0
	var dot:float = p.facing.dot(delta.normalized())
	if delta.length() > 1.35 and dot < cone:
		return INF
	var eye:Vector3 = p.global_position + Vector3.UP * 1.02
	var aim:Vector3 = node.global_position + Vector3.UP * 0.8
	if not stage.foes.clear(eye, aim):
		return INF
	return distance - dot * 0.65

func best(verb:String, cone:float, ranged := false) -> Dictionary:
	var pick := {}
	var least := INF
	for entry in entries[verb]:
		var cost = score(entry.node, 12.0 if ranged else entry.reach, cone)
		if cost < least:
			pick = entry
			least = cost
	return pick

func hit(kind:String) -> void:
	var ranged := kind == "throw"
	var target = best("strike", 0.90 if ranged else -0.1, ranged)
	if target:
		target.action.call(kind)

func tick(dt:float) -> void:
	var p = stage.p
	var listen := best("listen", -1.01) if p.is_on_floor() else {}
	var light := best("light", 0.38)
	if listen and Input.is_action_just_pressed("listen") and stage.time > block_until:
		block_until = stage.time + 0.3
		listen.action.call()
		return
	for entry in entries.light:
		if not light or entry.node != light.node or not p.aiming:
			entry.amount = maxf(0, entry.amount - 0.45 * dt)
	if light and p.aiming:
		light.amount += dt / light.span
		stage.hint(light.prompt, minf(light.amount, 1.0))
		if light.amount >= 1:
			light.amount = 0
			light.action.call()
	elif stage.meter >= 0:
		# Keep a live attack or puzzle countdown above passive object labels.
		return
	elif listen:
		stage.hint(("Y" if stage.g.pad else "E") + "    " + listen.prompt)
	elif light:
		stage.hint(("RT" if stage.g.pad else "X") + "    " + light.prompt)
