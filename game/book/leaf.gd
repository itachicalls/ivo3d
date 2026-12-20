extends CanvasLayer
## Public boundary of the book. Add one instance to the run, then connect
## command and settings_changed. Only the run may spend a thread.

signal command(id: String)
signal settings_changed()

const Cover := preload("res://book/cover.gd")
const Folio := preload("res://book/folio.gd")
const Margins := preload("res://book/margins.gd")
const PATH := "user://options.cfg"

var options: Dictionary = {
	"music": 1.0, "air": 1.0, "sfx": 1.0, "sensitivity": 1.0, "invert_y": false,
	"quality": true, "large_text": false, "contrast": false, "reduced_motion": false,
}
var _cover := Cover.new()
var _menu := Folio.new()
var _margins := Margins.new()
var _curtain := ColorRect.new()
var _paused := false
var _qa := false


func _ready() -> void:
	layer = 30
	_qa = "--qa" in OS.get_cmdline_user_args() or "--qa" in OS.get_cmdline_args()
	_load_options()
	_menu.cover = _cover
	_menu.chosen.connect(command.emit)
	_menu.adjusted.connect(_adjust)
	for sheet in [_margins, _cover, _menu]:
		sheet.options = options
		sheet.visible = sheet == _margins
		add_child(sheet)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade(0.0)
	_apply_picture()


func title(has_save: bool, endings: Array) -> void:
	_paused = false
	_clear_story()
	_menu.open("title", endings, has_save)
	_focus()


func pause_book(flags: Dictionary, pages: Array, endings: Array) -> void:
	_paused = true
	_margins.hide()
	_menu.open("pause", endings, false, flags, pages)
	_focus()


func hide_book() -> void:
	_paused = false
	_cover.hide()
	_menu.hide()
	_margins.show()
	_focus()


func hud(hp: int, soot: float, hint: String, progress: float = -1.0) -> void:
	_margins.status(hp, clampf(soot, 0.0, 1.0), hint, progress)


func struck(source: Vector2) -> void:
	_margins.struck(source)


func speech(speaker: String, line: String, shot: String = "") -> void:
	_margins.speak(speaker, line, shot)
	_focus()


func fade(amount: float) -> void:
	_curtain.visible = amount > 0.0
	_curtain.color = Color(0.033, 0.016, 0.061, clampf(amount, 0.0, 1.0))


func chapter(text: String) -> void:
	_margins.chapter(text)


func finish(ending: String) -> void:
	_paused = false
	_clear_story()
	_menu.open("end", [], false, {}, [], ending)
	_focus()


func _clear_story() -> void:
	_margins.hide()
	_margins.status(-1, 1.0, "", -1.0)
	_margins.speak("", "", "")
	_margins.chapter("")


func _focus() -> void:
	get_tree().call_group("ivo_audio", "book_focus", _paused, _margins.talking())


func _load_options() -> void:
	var config := ConfigFile.new()
	if _qa or config.load(PATH) != OK:
		return
	for key: String in options:
		var value: Variant = config.get_value("book", key, options[key])
		if options[key] is bool:
			if value is bool:
				options[key] = value
		elif (value is float or value is int) and is_finite(float(value)):
			options[key] = clampf(value, 0.3, 2.5) if key == "sensitivity" else clampf(value, 0.0, 1.0)


func _adjust(id: String, direction: int) -> void:
	if options[id] is bool:
		options[id] = not options[id]
	else:
		var low := 0.3 if id == "sensitivity" else 0.0
		var high := 2.5 if id == "sensitivity" else 1.0
		var changed := snappedf(float(options[id]) + (-0.1 if direction < 0 else 0.1), 0.1)
		options[id] = low if direction == 0 and changed > high else clampf(changed, low, high)
	if id == "quality":
		_apply_picture()
	_margins.queue_redraw()
	_cover.queue_redraw()
	_menu.queue_redraw()
	settings_changed.emit()
	if not _qa:
		var config := ConfigFile.new()
		for key: String in options:
			config.set_value("book", key, options[key])
		if config.save(PATH) != OK:
			push_warning("Could not save Ivo’s settings.")


func _apply_picture() -> void:
	var viewport := get_viewport()
	var web := OS.has_feature("web")
	# MSAA, SMAA and an HDR buffer fail closed on WebGL and present black.
	viewport.use_hdr_2d = not web
	viewport.scaling_3d_scale = 0.75 if web else (1.0 if options.quality else 0.75)
	viewport.msaa_3d = Viewport.MSAA_DISABLED if web or not options.quality else Viewport.MSAA_4X
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if web or not options.quality else Viewport.SCREEN_SPACE_AA_SMAA
