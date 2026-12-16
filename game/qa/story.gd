extends SceneTree

## --headless --fixed-fps 60 --quit-after 18000 --script res://qa/story.gd -- --qa --story
## Integration, not a traversal test. reset_at teleports and refills the keeper.
## Invoke registered listen/door callbacks, fast-forward dialogue, and accelerate
## boss strikes. Never inject progression flags, destinations, rewards or endings.

const HOME := "conservatory"
const WAYS := ["descent", "weir", "ink", "ribs", "salt", "nursery", "canopy"]

# A failed GDScript callback can return to its caller without aborting the run.
class Errors extends Logger:
	var first := ""

	func _log_error(_fn: String, file: String, line: int, code: String, rationale: String,
			_notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING and first.is_empty():
			first = "%s:%d %s %s" % [file, line, code, rationale]


var errors := Errors.new()
var game
var visited := {}
var checks := 0
var saves := 0
var failed := false
var expected_endings := []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--qa" not in args or "--story" not in args:
		printerr("STORY requires -- --qa --story; refusing to load a player save.")
		quit(1)
		return
	OS.add_logger(errors)
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if not errors.first.is_empty():
		_check(false, errors.first)
	# A coroutine interrupted by a script error must not reach --quit-after (0).
	if Engine.get_process_frames() >= 17000:
		_check(false, "campaign watchdog expired")
	return false


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok or failed:
		return
	failed = true
	printerr("STORY FAIL [%s] %s" % [game.profile.room if is_instance_valid(game) else "startup", message])
	quit(1)


func _flag(key: String, value = true) -> void:
	var actual = game.profile.flags.get(key)
	_check(actual == value, "%s: expected %s, got %s" % [key, value, actual])


func _saved() -> void:
	var disk = game.Profile.new(true)
	var live = game.profile
	_check(game.saved and disk.read(game.ROOMS), "save unreadable")
	_check(disk.room == live.room and disk.anchor == live.anchor and disk.backward == live.backward,
		"checkpoint did not round-trip")
	_check(disk.flags == JSON.parse_string(JSON.stringify(live.flags)), "saved flags differ")
	_check(disk.endings == expected_endings and live.endings == expected_endings, "ending ledger differs")
	saves += 1


func _settle(want := "play") -> void:
	# Let the real physics loop release speech, call continuations, and start
	# consecutive homecoming beats. Require several idle ticks, not one.
	var stable := 0
	for frame in 300:
		await physics_frame
		if game.mode == "speech":
			game._line()
		stable = stable + 1 if game.mode == want else 0
		if stable >= 6:
			return
	_check(false, "waiting for %s, stuck in %s" % [want, game.mode])


func _arrive(room: String) -> void:
	await _settle()
	_check(game.stage.room == room and game.profile.room == room, "expected " + room)
	visited[room] = true
	if room in WAYS:
		_flag("seen_" + room)
	if game.profile.flags.get("cinder_following", false):
		_check(is_instance_valid(game.stage.cinder), "lost companion")
	_saved()


func _resume() -> void:
	var room: String = game.profile.room
	var anchor: int = game.profile.anchor
	_saved()
	game.command("title")
	await process_frame
	game.command("continue")
	await _arrive(room)
	_check(game.profile.anchor == anchor, "continue lost checkpoint")
	if anchor >= 0:
		var rest: Vector3 = game.stage.fruit[anchor].get_meta("rest")
		_check(game.p.position.distance_to(rest) < 0.15, "continue missed fruit")


func _entry(verb: String, prompt: String, index := 0) -> Dictionary:
	for entry in game.stage.actions.entries[verb]:
		if entry.prompt.begins_with(prompt) and entry.node.is_visible_in_tree():
			if index == 0:
				return entry
			index -= 1
	_check(false, "missing %s: %s" % [verb, prompt])
	return {}


func _ask(prompt: String, index := 0, want := "play") -> void:
	var entry := _entry("listen", prompt, index)
	if entry:
		game.p.reset_at(entry.node.global_position + Vector3.BACK * 0.7)
		entry.action.call()
	await _settle(want)


func _beam(prompt: String, want := "play") -> void:
	var entry := _entry("light", prompt)
	if not entry:
		await physics_frame
		return
	game.p.reset_at(entry.node.global_position + Vector3(0, 0.02, 0.85))
	Input.action_press("lantern")
	for frame in ceili(entry.span * 60) + 45:
		await physics_frame
		if game.mode != "play" or not game.stage.actions.entries.light.has(entry):
			break
	Input.action_release("lantern")
	_check(game.mode != "play" or not game.stage.actions.entries.light.has(entry),
		"lantern did not resolve " + prompt)
	await _settle(want)


func _portal(to: String) -> Dictionary:
	# Some chapters have both an escape and a gated exit to the same hub.
	var far := {}
	for entry in game.stage.actions.entries.listen:
		if entry.node.get_meta("destination", "") == to:
			if far.is_empty() or entry.node.position.z < far.node.position.z:
				far = entry
	_check(not far.is_empty(), "no door to " + to)
	return far


func _locked(to: String) -> void:
	var door := _portal(to)
	if door:
		game.stage.toast = ""
		door.action.call()
		_check(game.mode == "play" and not game.stage.toast.is_empty(), "gate admitted " + to)


func _go(to: String, reverse := false) -> void:
	var door := _portal(to)
	if door:
		game.p.reset_at(door.node.position + Vector3.BACK * 0.7)
		door.action.call()
		_check(game.mode == "out" and game.target == to and game.backward == reverse,
			"door failed or reversed direction: " + to)
	await _arrive(to)


func _page(number: int) -> void:
	await _ask("The pressed page")
	_flag("page_%d" % number)
	_check(game.profile.pages().size() == number, "wrong page count")
	_saved()


func _orchard(keep: bool) -> void:
	await _go("descent")
	game.p.reset_at(game.stage.fruit[1].get_meta("rest") + Vector3.UP * 0.02)
	await _settle()
	_check(game.profile.anchor == 1, "fruit did not activate")
	await _resume()
	await _go("glade")
	if keep:
		# Earn the fourth calm with the keeper's lantern, not a counter edit.
		game.p.reset_at(Vector3(1.7, 0.02, -6))
		Input.action_press("lantern")
		for frame in 100:
			await physics_frame
			if game.profile.flags.calmed == 1:
				break
		Input.action_release("lantern")
		_flag("calmed", 1)
	await _page(1)
	await _go("tombs")
	_locked("bridge")
	await _ask("The moths")
	_check(not game.profile.flags.get("moth_burst", false), "shrine bypassed mantis")
	_check(game.stage.chapter.gate.collision_layer != 0, "bell gate started open")
	game.p.reset_at(game.stage.chapter.MANTIS + Vector3.BACK)
	for foe in game.stage.foes._fears:
		if foe.kind == "mantis":
			foe.hit(game.p.position, foe.hp)
	await _settle()
	_flag("mantis_defeated")
	_check(game.stage.chapter.gate.collision_layer == 0, "bell gate did not open")
	_locked("bridge")
	await _ask("The moths")
	_flag("moth_burst")
	await _ask("The amber flower", 1)
	_flag("syllables", 0)
	await _ask("The amber flower")
	_flag("shard_tombs")
	_flag("syllables", 1)
	await _go("bridge")
	for span in game.stage.chapter.spans:
		await _beam("Leave the light burning")
		_check(span.solid, "bridge seed failed")
	await _go("pear")
	_locked("bridge")
	for i in 3:
		await _beam("Hold the lantern on the glass")
		_flag("glass_%d" % i)
	_locked("bridge")
	await _ask("Ask the seed")
	_flag("cinder_following")
	_check(is_instance_valid(game.stage.cinder), "Cinder not born")
	await _go("bridge", true)
	for span in game.stage.chapter.spans:
		_check(span.solid, "return bridge not lit")
	await _ask("Cinder")
	_flag("cinder_bridge")
	await _go("tombs", true)
	await _go("glade", true)
	await _go("descent", true)
	game.p.reset_at(Vector3(0, 0.02, -8), true)
	await _settle()
	await _ask("Cinder")
	_flag("cinder_said_story")
	await _go(HOME)
	for key in ["maren_witnessed", "orchard_open", "weir_open"]:
		_flag(key)
	_locked("ink")


func _aviary(true_verse: bool) -> void:
	await _go("weir")
	_locked("choir")
	await _ask("The Verger")
	_flag("met_verger")
	await _go("nave")
	await _go("loft")
	await _page(2)
	await _go("choir")
	_locked(HOME)
	_locked("weir")
	for pane in ["Lamp", "Name", "Keeper"]:
		_check(game.stage.actions.entries.light.is_empty(), "premature Choir choice")
		await _ask("Listen  ·  " + pane)
		_flag("choir_heard_" + pane.to_lower())
	_check(game.stage.actions.entries.light.size() == 3, "missing Choir choices")
	if true_verse:
		await _beam("Put out the Lamp")
		_flag("choir_dark_lamp")
		_locked(HOME)
		await _resume()
		_check(game.stage.actions.entries.light.size() == 2, "lost partial Choir choice")
		await _beam("Put out the Keeper")
		_flag("choir_dark_keeper")
	else:
		await _beam("Put out the Name")
		_flag("choir_dark_name")
	_flag("aviary_sung")
	_flag("pendulum")
	_flag("aviary_true", true_verse)
	_flag("aviary_name_lost", not true_verse)
	_saved()
	await _go("weir")
	await _go("choir", true)
	_check(game.stage.actions.entries.light.is_empty(), "song replayable after return")
	await _go(HOME)
	_flag("aviary_told")
	_flag("aviary_true", true_verse)


func _loom(to: String) -> void:
	_locked(to)
	await _ask("Listen to the Loom-Moth")
	_flag(to + "_open")
	_saved()
	await _go(to)


func _archive() -> void:
	await _loom("ink")
	await _page(3)
	await _ask("The wet page")
	await _ask("The wet page")
	_flag("sentence")
	_flag("syllables", 2)
	await _go(HOME)
	await _loom("ribs")
	await _ask("The chapel of memory")
	_flag("quiet")
	_flag("hands_seen")
	await _page(4)
	await _go(HOME)
	await _ask("Listen to the Loom-Moth")
	_locked("salt")
	await _go("ribs")
	for i in 3:
		await _beam("Melt the wax")
		_flag("ribs_seal_%d" % i, "melted")
		if i == 0:
			await _resume()
	_flag("registrar")
	_flag("registrar_kept")
	await _go(HOME)


func _duet(keep: bool) -> void:
	var duet = game.stage.chapter.duet
	game.p.reset_at(duet.home + Vector3(0, 0.02, 1.8))
	await _settle()
	if keep:
		for frame in 1000:
			if duet.done:
				break
			if duet.state in ["dash", "winded"]:
				Input.action_press("lantern")
			else:
				Input.action_release("lantern")
			if duet.state == "dash":
				Input.action_press("guard")
			else:
				Input.action_release("guard")
			await physics_frame
		Input.action_release("guard")
		Input.action_release("lantern")
	else:
		for hit in 12:
			if duet.done:
				break
			game.stage.attack("strike")
	_check(duet.done, "duet unresolved")
	await _settle()
	_flag("rehearsal_kept" if duet.salt else "draft_kept", keep)
	_saved()


func _theater(keep: bool) -> void:
	await _loom("salt")
	_locked(HOME)
	await _page(5)
	await _duet(keep)
	_flag("parry")
	await _go(HOME)
	await _loom("nursery")
	_locked(HOME)
	await _page(6)
	await _ask("The one who asks")
	_flag("lend")
	_flag("lent_burst")
	_locked(HOME)
	await _resume()
	_check(is_instance_valid(game.stage.chapter.road), "lent road not restored")
	_flag("lent_burst")
	await _duet(keep)
	_flag("draft_done")
	_flag("nursery_settled")
	if keep:
		await _ask("The Draft")
		_flag("cinder_kind")
	await _go(HOME)
	_flag("lent_burst", false)


func _ending(which: String) -> void:
	if which == "tended":
		await _ask("Listen at the crack")
		await _beam("Seal Cinder", "credits")
	else:
		await _ask("Listen to the eye")
		var driver = preload("res://qa/breath_driver.gd").new()
		for i in 4900:
			if game.mode=="credits":
				break
			driver.step(game)
			await process_frame
		driver.release()
		_check(driver.seen==[0,1,2,3],"not all summit phases")
	_check(game.mode == "credits", "missing credits for " + which)
	_flag("ending_" + which)
	expected_endings.append(which)
	_saved()
	print("STORY credits: ", which)


func _campaign(keep: bool) -> void:
	visited.clear()
	game.command("new")
	await _arrive(HOME)
	_flag("prologue_seen")
	_flag("met_maren")
	_flag("calmed", 0)
	_check(game.profile.pages().is_empty(), "new game retained pages")
	for to in WAYS.slice(1):
		_locked(to)
	await _orchard(keep)
	await _aviary(keep)
	await _archive()
	await _theater(keep)
	await _loom("canopy")
	_flag("cinder_said_canopy")
	_flag("calmed", 4 if keep else 1)
	await _ask("Weave a walking path")
	_flag("canopy_silk")
	await _page(7)
	_check(visited.size() == 15 and visited.size() == game.ROOMS.size(), "incomplete route")
	for room in WAYS:
		_flag("seen_" + room)
	_flag("deaths", 0)
	if keep:
		await _ending("tended")
		await _resume()
		_flag("ending_tended")
		await _ending("shared")
	else:
		await _ending("spoken")


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	_check(game.qa and game.profile.path == "user://qa-%s.json" % OS.get_process_id(), "unsafe profile")
	if failed:
		return
	root.add_child(game)
	current_scene = game
	await _campaign(false)
	game.command("title")
	await process_frame
	await _campaign(true)
	# Free the scene before quitting. The dummy mixer still runs in real time
	# even with fixed FPS, and must consume the final stop requests.
	game.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(100)
	await process_frame
	OS.remove_logger(errors)
	_check(errors.first.is_empty(), errors.first)
	if not failed:
		print("STORY PASS: 2 x 15 rooms, both Choir outcomes, 3 endings; %d checks, %d save reads" % [checks, saves])
		quit(0)
