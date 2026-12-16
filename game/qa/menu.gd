extends SceneTree

## --headless --fixed-fps 60 --quit-after 7000 --script res://qa/menu.gd -- --qa --menu
## Drive both the book's event handlers and the game's physical input bindings.
class Errors extends Logger:
	var first := ""

	func _log_error(_fn: String, file: String, line: int, code: String, rationale: String,
			_notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING and first.is_empty():
			first = "%s:%d %s %s" % [file, line, code, rationale]


var errors := Errors.new()
var g
var menu
var phase := "startup"
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--qa" not in args or "--menu" not in args:
		printerr("MENU requires -- --qa --menu")
		quit(2)
		return
	OS.add_logger(errors)
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if not errors.first.is_empty():
		_check(false, errors.first)
	# A stalled coroutine must fail before --quit-after returns success.
	if Engine.get_process_frames() >= 1200:
		_check(false, "timeout")
	return false


func _check(ok: bool, reason: String) -> void:
	if ok or failed:
		return
	failed = true
	printerr("MENU FAIL [%s] %s at tick %d" % [phase, reason, Engine.get_physics_frames()])
	if is_instance_valid(menu):
		printerr("mode=", g.mode, " page=", menu._page, " visible=", menu.visible,
			" index=", menu._index, " rows=", menu._rows.keys())
	quit(1)


func _page(home: String, page: String, selected: String) -> void:
	_check(g.mode == home and menu.is_visible_in_tree() and menu._page == page
		and menu._rows.keys()[menu._index] == selected,
		"expected %s > %s on %s" % [home, page, selected])


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func _run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	menu = g.book._menu
	await process_frame
	_check(g.qa and g.book._qa and g.profile.path == "user://qa-%s.json" % OS.get_process_id(),
		"expected isolated QA profile and options")
	_page("title", "title", "new")
	_check(not g.saved and not menu._rows.has("continue"), "unexpected initial save")
	await _title()
	await _begin()
	await _pause()
	await _continue()
	if failed:
		return
	var ticks := Engine.get_physics_frames()
	var path: String = g.profile.path
	g.queue_free()
	await process_frame
	# Give the real-time dummy audio driver time to retire stopped streams.
	for mix in 6:
		OS.delay_msec(20)
		await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		_check(not FileAccess.file_exists(path + suffix), "QA save not cleaned up")
	if not failed:
		print("MENU PASS: keyboard, controller, prologue, pause and Continue in ", ticks, " ticks")
		quit(0)


func _title() -> void:
	phase = "title settings"
	await _key(KEY_DOWN)
	_page("title", "title", "settings")
	await _key(KEY_ENTER)
	_page("title", "settings", "music")
	await _key(KEY_LEFT)
	_check(is_equal_approx(g.book.options.music, 0.9) and is_equal_approx(g.audio._music_gain, 0.9),
		"Music did not change the volume")
	await _key(KEY_ENTER)
	_page("title", "settings", "music")
	_check(is_equal_approx(g.book.options.music, 1.0), "selecting Music did not adjust volume")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(is_equal_approx(g.book.options.music, 0.9), "D-pad did not lower Music")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(is_equal_approx(g.book.options.music, 1.0), "D-pad did not restore Music")
	await _pad(JOY_BUTTON_B)
	_page("title", "title", "settings")

	phase = "Credits vs Music"
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_page("title", "title", "music")
	_check(menu._rows.music == "Credits", "expected Credits on title")
	await _pad(JOY_BUTTON_A)
	_page("title", "music", "credits")
	await _key(KEY_ENTER)
	_page("title", "credits", "music")
	await _key(KEY_ENTER)
	_page("title", "music", "credits")
	_check(is_equal_approx(g.book.options.music, 1.0), "Credits changed the volume")
	await _key(KEY_ESCAPE)
	_page("title", "title", "music")
	for i in 3:
		await _key(KEY_UP)
	_page("title", "title", "new")


func _begin() -> void:
	phase = "Begin and advance prologue"
	await _key(KEY_ENTER)
	while g.mode != "speech" or g.elapsed < 0.25:
		await process_frame
	var hud = g.book._margins
	_check(not menu.visible and hud.visible and hud.shot == "field" and g.cinema.take
		and root.get_camera_3d() == g.cinema.take.camera, "missing first live shot")
	await _key(KEY_ESCAPE)
	_page("pause","pause","resume")
	var frozen:float = g.cinema.take.time
	for i in 16:
		await process_frame
	_check(frozen == g.cinema.take.time, "film advanced under pause menu")
	await _key(KEY_ENTER)
	for i in 18:
		await process_frame
	_check(g.cinema.take.time > frozen and hud.visible, "film did not resume")
	await _key(KEY_E)
	_check(g.mode == "speech" and hud.shot == "keepers" and g.cinema.key == "keepers",
		"expected exactly one shot advance")
	while g.elapsed < 0.25:
		await process_frame
	phase = "skip prologue and greeting"
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	while g.mode != "speech" or g.elapsed < 0.25:
		await process_frame
	_check(g.profile.flags.get("prologue_seen", false) and hud.speaker == "Maren",
		"skip did not reach Maren")
	_check(not g.cinema.take and g.stage.visible and root.get_camera_3d() == g.p.camera
		and g.cinema.speaker != null, "missing live Maren performance after skip")
	await _key(KEY_TAB)
	while g.mode != "play" or not g.p.is_on_floor():
		await process_frame
	_check(not hud.talking() and g.p.enabled, "greeting did not release control")
	_saved()


func _saved() -> void:
	var disk = g.Profile.new(true)
	_check(g.saved and FileAccess.file_exists(disk.path) and disk.read(g.ROOMS), "missing save")
	_check(disk.room == "conservatory" and disk.anchor == g.profile.anchor
		and disk.backward == g.profile.backward and disk.flags.get("prologue_seen", false)
		and disk.flags.get("met_maren", false), "incomplete checkpoint")
	_check(disk.flags == JSON.parse_string(JSON.stringify(g.profile.flags)), "saved flags differ")


func _pause() -> void:
	phase = "keyboard pause and resume"
	await _key(KEY_ESCAPE)
	_page("pause", "pause", "resume")
	var frozen: float = g.stage.time
	await _key(KEY_ENTER)
	for i in 18:
		await process_frame
	_check(g.mode == "play" and not menu.visible and g.p.enabled and g.stage.time > frozen,
		"Resume did not restart gameplay")

	phase = "controller pause and Controls"
	await _pad(JOY_BUTTON_START)
	_page("pause", "pause", "resume")
	frozen = g.stage.time
	for i in 3:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_page("pause", "pause", "pockets")
	await _pad(JOY_BUTTON_A)
	_page("pause", "pockets", "back")
	await _pad(JOY_BUTTON_B)
	_page("pause", "pause", "pockets")
	for i in 2:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_page("pause", "pause", "controls")
	await _pad(JOY_BUTTON_A)
	_page("pause", "controls", "back")
	await _pad(JOY_BUTTON_B)
	_page("pause", "pause", "controls")

	phase = "Escape from paused Settings"
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	_page("pause", "settings", "music")
	await _key(KEY_ESCAPE)
	for i in 18:
		await process_frame
	_page("pause", "pause", "settings")
	_check(not g.p.enabled and g.stage.time == frozen, "submenu input leaked into gameplay")


func _continue() -> void:
	phase = "return to title"
	for i in 3:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_page("pause", "pause", "title")
	await _pad(JOY_BUTTON_A)
	_page("title", "title", "continue")
	_check(g.stage == null and not g.p.enabled, "stage still active at title")
	_saved()
	phase = "Continue saved game"
	await _key(KEY_ENTER)
	while g.mode != "play":
		await process_frame
	# A fresh game also enters play briefly before starting the prologue.
	for i in 30:
		await process_frame
	_check(g.continuing and g.mode == "play" and g.stage.room == "conservatory" and g.p.enabled
		and not menu.visible and not g.book._margins.talking(), "Continue replayed the opening")
	_saved()
