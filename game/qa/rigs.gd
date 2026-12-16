extends SceneTree

## --headless --path game --script res://qa/rigs.gd
## Use the imported meshes and the game's pose drivers, without a save or camera.
const Keeper := preload("res://keeper/portrait.gd")
const Company := preload("res://cast/company.gd")
const Fear := preload("res://combat/fear.gd")
const Ascent := preload("res://qa/ascent.gd")
const SUPPORT := ["chorister", "registrar", "rehearsal", "draft_daughter", "quill_librarian",
	"maren", "verger", "ivo", "cinder", "bell_jelly", "loom_moth", "moth", "moth_small"]
const DT := 1.0 / 60.0
const EPS := 0.0001

class Joint:
	var part: MeshInstance3D
	var parent: Node3D
	var socket: Vector3
	var initial: Quaternion
	var moved := false

var joints: Array[Joint] = []
var checked := 0
var failures := 0
var subject: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Leave a failing exit code if a script error interrupts this synchronous test.
	quit(1)
	var errors := Ascent.Errors.new()
	OS.add_logger(errors)
	_keeper()
	if failures or not errors.first.is_empty():
		return
	var company := Company.new()
	root.add_child(company)
	company.rotation.y = 0.73
	for kind: String in Fear.CAST.keys() + SUPPORT:
		_cast(company, Fear.rig(kind), Fear.CAST[kind][1] if kind in Fear.CAST else 1.7)
		if not errors.first.is_empty():
			return
	company.free()
	if failures == 0:
		print("RIGS_OK keeper + %d enemies + %d supporting cast; %d moving joints" %
			[Fear.CAST.size(), SUPPORT.size(), checked])
		quit(0)


func _fail(reason: String) -> void:
	if failures < 10:
		printerr("RIGS FAIL ", subject, ": ", reason)
	failures += 1


func _watch(parent: Node3D, key: String, socket: Vector3) -> MeshInstance3D:
	var part := parent.get_node_or_null(NodePath(key)) as MeshInstance3D
	if not part or not part.mesh or part.mesh.get_surface_count() == 0:
		_fail("missing mesh %s/%s" % [parent.name, key])
		return null
	# A correct hierarchy alone won't catch a pivot exported outside the limb.
	if not part.get_aabb().grow(0.02).has_point(Vector3.ZERO):
		_fail(key + " misses its own pivot")
	if parent is MeshInstance3D and not parent.get_aabb().grow(0.02).has_point(socket):
		_fail(key + " misses the parent mesh")
	var joint := Joint.new()
	joint.parent = parent
	joint.part = part
	joint.socket = socket
	joints.append(joint)
	return part


func _sample(frame: int) -> void:
	for joint in joints:
		var part := joint.part
		var b := part.basis
		if not part.global_transform.is_finite() or absf(b.determinant() - 1.0) > EPS \
				or not b.is_equal_approx(b.orthonormalized()):
			_fail("%s stretched or non-finite" % part.name)
		if part.global_position.distance_to(joint.parent.to_global(joint.socket)) > EPS:
			_fail("%s detached from %s" % [part.name, joint.parent.name])
		# Compare against the first driven pose, not the unanimated GLB.
		# A fixed pose or moving the whole character cannot pass this check.
		if frame == 0:
			joint.initial = b.get_rotation_quaternion()
		elif not joint.moved and b.get_rotation_quaternion().angle_to(joint.initial) > 0.01:
			joint.moved = true


func _finish() -> void:
	for joint in joints:
		if not joint.moved:
			_fail("%s never articulated" % joint.part.name)
	checked += joints.size()
	joints.clear()


func _keeper() -> void:
	subject = "keeper"
	var hero := Keeper.new()
	root.add_child(hero)
	hero.position = Vector3(2, 0, -3)
	hero.rotation.y = -0.57
	var torso := hero.find_child("Torso", true, false) as MeshInstance3D
	var hand: MeshInstance3D
	var hips: Array[Joint] = []
	for side in ["L", "R"]:
		var x := -0.17 if side == "L" else 0.17
		var sleeve := _watch(torso, "Sleeve" + side, Vector3(x, 0.406, -0.019))
		if not sleeve:
			continue
		var bracer := _watch(sleeve, "Bracer" + side, Vector3.DOWN * 0.286)
		if bracer:
			hand = _watch(bracer, "Hand" + side, Vector3.DOWN * 0.239)
		# The hips translate with the torso but do not inherit its lean.
		var hip := Vector3(-0.091 if side == "L" else 0.091, 0, 0)
		var thigh := _watch(torso.get_parent(), "Thigh" + side, hip)
		if not thigh:
			continue
		hips.append(joints.back())
		var shin := _watch(thigh, "Shin" + side, Vector3.DOWN * 0.375)
		if shin:
			_watch(shin, "Boot" + side, Vector3.DOWN * 0.347)
	if not hand or hand.name != &"HandR" or hand.get_blend_shape_count() != 1:
		_fail("missing carrying hand or finger animation")
		return
	var chain := _watch(hand, "Chain", Vector3(0, -0.081, 0.016))
	if not chain:
		return
	for frame in 180:
		var flight := frame >= 60 and frame < 90
		var strike := clampf((168.0 - frame) / 18.0, 0, 1) if frame >= 150 else 0.0
		hero.pose(DT, 5.5 if frame < 90 else 0.0, (75 - frame) * 0.5 if flight else 0.0,
			not flight, frame >= 90 and frame < 120, frame >= 120 and frame < 150, strike, 1.0)
		for hip in hips:
			hip.socket.y = torso.position.y
		_sample(frame)
		if chain.global_position.distance_to(hero.hand_position(true)) > EPS:
			_fail("lantern slipped from palm")
		if hero.lamp_position().distance_to(chain.to_global(Vector3.DOWN * 0.305)) > EPS:
			_fail("glass detached from chain")
	_finish()
	hero.perform(DT, "release", 1.0)
	if hand.get_blend_shape_value(0) < 0.99 or chain.visible:
		_fail("lantern release")
	hero.pose(0, 0, 0, true, false, false, 0, 1)
	if hand.get_blend_shape_value(0) > EPS or not chain.visible or chain.global_position.distance_to(hero.hand_position(true)) > EPS:
		_fail("lantern did not return to grip")
	hero.free()


func _chains(kind: String) -> Array:
	# Explicit contracts: a missing limb must fail, not shrink test coverage.
	match kind:
		"wickling", "ink_blot", "margin_hound":
			return ["leg_f@/shin_f@/paw_f@", "leg_b@/shin_b@/paw_b@", "trail/tail_tip"]
		"snuff_beetle": return ["leg_0@", "leg_1@", "leg_2@"]
		"mantis": return ["leg_0@", "leg_1@", "leg_2@", "claw_@", "wing_@"]
		"heron", "mask_gull", "chorister": return ["leg_@", "wing_@/tip_@", "neck/crown"]
		"husk_moth", "ink_moth", "loom_moth", "moth", "moth_small": return ["wing_@", "trail"]
		"bell_jelly": return ["trail/tail_tip"]
		"quill_librarian": return ["leg_@", "arm_@/fore_@/hand_@", "arm_aux_@/fore_aux_@/hand_aux_@"]
		_: return ["leg_@", "arm_@/fore_@/hand_@"]


func _cast(company: Company, kind: String, height: float) -> void:
	subject = kind
	var actor := company.actor(kind, Vector3(1, 2, 3), height)
	if not actor:
		_fail("missing actor")
		return
	# Read bind pivots from a separate, unmodified instance of the flat GLB.
	# The runtime reparents hands, paws, etc. into rotating local chains.
	var bind := load("res://cast/%s.glb" % kind).instantiate() as Node3D
	var portrait := actor.get_node("Stature/Motion").get_child(0) as Node3D
	for path: String in _chains(kind):
		for side in (["l", "r"] if "@" in path else [""]):
			var parent: Node3D
			var origin := Vector3.ZERO
			for key in path.replace("@", side).split("/"):
				var raw := bind.find_child(key, true, false) as MeshInstance3D
				if not raw:
					_fail("GLB lacks " + key)
					break
				if not parent:
					parent = portrait.get_node(bind.get_path_to(raw.get_parent()))
				parent = _watch(parent, key, raw.position - origin)
				if not parent:
					break
				origin = raw.position
	bind.free()
	for frame in 180:
		match frame:
			60: company.mood(actor, "wind")
			120: company.mood(actor, "strike")
			135: company.mood(actor, "hurt")
			150: company.mood(actor, "kept")
		if frame < 60:
			actor.position.z += 1.5 * height * DT
		company.tick(DT)
		_sample(frame)
	_finish()
	actor.free()
