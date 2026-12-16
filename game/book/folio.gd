extends "res://book/vellum.gd"
## Only the open leaf takes input. The run owns checkpoint, purchases,
## gameplay input and time; nothing here pauses the scene tree.

signal chosen(id: String)
signal adjusted(id: String, direction: int)

const Cover := preload("res://book/cover.gd")
const Pockets := preload("res://book/pockets.gd")
const RANKS := {
	"rank_influence": ["Influence", "Quieted fears walk with you longer."],
	"rank_ward": ["Ward", "Your cloak holds longer against a blow."],
	"rank_moth": ["Moth", "The moths lift you higher and carry you farther."],
	"rank_shard": ["Shard", "Carry one more shard of light."],
}
const SETTINGS := {
	"music": "Music", "air": "Ambience", "sfx": "Effects",
	"sensitivity": "Look sensitivity", "invert_y": "Invert vertical look",
	"quality": "Picture", "large_text": "Larger lettering",
	"contrast": "High contrast", "reduced_motion": "Still pages",
}
const CONTROLS := [
	["Move", "W A S D   /   Arrows", "Left stick   /   D-pad"],
	["Look", "Mouse", "Right stick"],
	["Zoom", "Mouse wheel", "—"],
	["Walk slowly", "Ctrl", "Left shoulder"],
	["Dash   /   evade", "Shift   /   Q + Shift", "RB   /   LT + RB"],
	["Leap   /   release", "Space", "A"],
	["Hold lantern", "Left click   /   X", "Right trigger"],
	["Hold cloak", "Right click   /   Q", "Left trigger"],
	["Strike   ·   heavy third", "F", "X"],
	["Throw shard", "R", "B"],
	["Listen", "E", "Y"],
	["Pause", "Esc", "Start"],
]
const VERBS := {
	"moth_burst":"Moth Burst", "pendulum":"Pendulum", "sentence":"Sentence",
	"quiet":"Quiet Step", "parry":"Glass Parry", "lend":"Lend",
}
const MUSIC := [
	"And Then We Rest", "In This Moment", "Memories Of Stone", "Penumbra",
	"The Weight of Air - Anabasis I", "The Weight of Air - Katabasis I",
	"Unraveling", "Wildflowers", "With These Hands",
]
const HEADINGS := {
	"pause": "The breath holds.", "settings": "Settings", "controls": "Controls",
	"cloak": "The cloak", "pages": "Pressed pages", "confirm": "Begin again?",
	"music": "Music", "credits": "Sound & lettering",
	"pockets": "The other sleeve",
}

var cover: Cover
var _frame := NinePatchRect.new()
var _page := ""
var _home := ""
var _save := false
var _ending := ""
var _history := ""
var _pages: Array = []
var _flags: Dictionary = {}
var _paper := 0
var _objects := []
var _object := 0
var _reverse := false
var _rows: Dictionary = {}
var _index := 0
var _remember := 0
var _stick := 0
var _pad := false
var _clock := 0.0
var _age := 0.0
var _cursor := 0.0


func _ready() -> void:
	super()
	_frame.texture = painting("ui/menu_frame")
	_frame.patch_margin_left = 123
	_frame.patch_margin_right = 131
	_frame.patch_margin_top = 141
	_frame.patch_margin_bottom = 163
	_frame.draw_center = false
	_frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	_frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.modulate.a = 0.57
	_frame.scale = Vector2.ONE * 0.24
	_frame.size = Vector2(1548, 854) / _frame.scale
	_frame.position = Vector2(26, 23)
	add_child(_frame)


func open(home: String, endings: Array, saved := false, flags := {}, pages := [], ending := "") -> void:
	var refreshing := visible and home == "pause" and _page == "cloak"
	_home = home
	_save = saved
	_ending = ending
	_flags = flags
	_objects = Pockets.owned(flags)
	_object = 0
	_reverse = false
	_pages = pages
	var names := PackedStringArray()
	for id in endings:
		names.append(str(id).capitalize())
	_history = "   ·   ".join(names)
	if refreshing:
		queue_redraw()
		return
	_stick = 0
	_paper = 0
	_remember = 0
	show()
	_turn("music" if home == "end" else home)


func _turn(key: String, selected := 0) -> void:
	if _page == _home:
		_remember = _index
	_page = key
	_age = 0.0
	cover.visible = key == "title"
	_frame.visible = not cover.visible
	match key:
		"title":
			_rows = {"continue": "Continue"} if _save else {}
			_rows["confirm" if _save else "new"] = "Begin again" if _save else "Begin"
			_rows.merge({"settings": "Settings", "controls": "Controls", "music": "Credits", "quit": "Quit"})
		"pause":
			_rows = {
				"resume": "Resume", "cloak": "The cloak", "pages": "Pressed pages   %d / 7" % _pages.size(),
				"pockets": "Field journal   %d / %d" % [_objects.size(), Pockets.OBJECTS.size()],
				"settings": "Settings", "controls": "Controls", "music": "Credits", "title": "Return to title",
			}
		"confirm":
			_rows = {"new": "Begin again", "back": "Keep my checkpoint"}
			selected = 1
		"settings":
			_rows = SETTINGS.duplicate()
			_rows["back"] = "Back"
		"cloak":
			_rows = {}
			for rank: String in RANKS:
				_rows[rank] = RANKS[rank][0]
			_rows["back"] = "Back"
		"pages":
			_rows = {"paper": "Page", "back": "Back"} if _pages.size() > 1 else {"back": "Back"}
		"pockets":
			_rows = {"object":"Find","turn":"Turn over","back":"Back"} if _objects else {"back":"Back"}
		"music":
			_rows = {"credits": "Sound & lettering", "back": "Back"}
		"credits":
			_rows = {"end": "The end", "music": "Music"} if _home == "end" else {"music": "Music", "back": "Back"}
		"end":
			_rows = {"title": "Return to title", "music": "Read the credits"}
		_:
			_rows = {"back": "Back"}
	_index = clampi(selected, 0, _rows.size() - 1)
	_cursor = _row_rect(_index).get_center().y
	queue_redraw()


func _row_rect(i: int) -> Rect2:
	var x := 800.0
	var y := 754.0
	var spacing := 54.0
	var w := 540.0
	match _page:
		"title":
			x = Cover.TITLE_X
			spacing = 61.0
			y = 582.0 - spacing * (_rows.size() - 1) * 0.5
		"pause":
			y = 204.0
			spacing = 73.0
		"pockets":
			y = 630.0
			spacing = 59.0
		"settings":
			y = 178.0
			spacing = 61.0
			w = 804.0
		"cloak":
			y = 305.0
			spacing = 83.0
			w = 652.0
		"confirm", "pages", "end":
			y = 614.0
			spacing = 76.0
		"music", "credits":
			y = 701.0
	return Rect2(x - w * 0.5, y + spacing * (i - 0.5), w, spacing)


func _process(delta: float) -> void:
	if not visible or _rows.is_empty():
		return
	_age += delta
	if _home == "end" and _age > 14.0 and _page in ["music", "credits"] and not options.reduced_motion:
		_turn("credits" if _page == "music" else "end")
	var dest := _row_rect(_index).get_center().y
	if options.reduced_motion:
		_cursor = dest
	else:
		_clock += delta
		_cursor = lerpf(_cursor, dest, 1.0 - exp(-21.0 * delta))
		queue_redraw()


func _draw() -> void:
	if _rows.is_empty():
		return
	if not cover.visible:
		draw_rect(bounds, NIGHT)
		var sky := "backgrounds/sky_dusk" if _page in ["music", "credits", "end"] else "ui/menu_glass"
		backdrop(sky, Color("655476") if not options.contrast else Color("2d213c"))
		paint(POOL, CENTER, Vector2(2340, 1720), Color(NIGHT, 0.96))
		draw_rect(bounds, Color(NIGHT, 0.36))
		var heading: String = HEADINGS.get(_page, _ending.capitalize())
		ink(heading, Vector2(800, 85), 75, IVORY, true, 1210)
		rule(Vector2(800, 143), 315)
	_body()
	for i in _rows.size():
		_row(i)
	_footer()
	if _age < 0.27 and not options.reduced_motion:
		draw_rect(bounds, Color(NIGHT, 0.53 * (1.0 - smoothstep(0.0, 0.27, _age))))


func _body() -> void:
	var emph := 46 if options.large_text else 39
	match _page:
		"pockets":
			_journal(emph)
		"controls":
			for i in CONTROLS.size() + 1:
				var entry: Array = ["Action", "Keyboard & mouse", "Controller"] if i == 0 else CONTROLS[i - 1]
				for col in 3:
					var center := Vector2(405 + col * 395, 184 + i * 42)
					ink(entry[col], center, 37 if options.large_text else 33,
						GOLD if i == 0 else IVORY, i == 0, 369)
		"cloak":
			ink("Threads   %d" % int(_flags.get("craft_points", 0)), Vector2(800, 212), emph, GOLD)
			var id: String = _rows.keys()[_index]
			var text: String = RANKS[id][1] if id in RANKS else "One thread for each stitch."
			ink(text, Vector2(800, 731), emph, GOLD, true, 1270)
		"pages":
			var verbs := PackedStringArray()
			for key in VERBS:
				if _flags.get(key, false):
					verbs.append(VERBS[key])
			ink("Syllables   %d       ·       Kept   %d       ·       Felled   %d" % [
				int(_flags.get("syllables",0)), int(_flags.get("calmed",0)),
				int(_flags.get("shattered",0))], Vector2(800,188), 32, GOLD)
			ink("   ·   ".join(verbs), Vector2(800,230), 31, SILVER, true, 1240)
			paint("props/pressed_page", Vector2(800, 288), Vector2(70, 81))
			var text := "No pages pressed yet."
			if not _pages.is_empty():
				text = str(_pages[_paper])
			passage(text, Vector2(800, 416), Vector2(1270, 171), emph + 6, true)
			if _pages.size() >= 7:
				ink("Seven pages. A bedtime story, left unfinished so the night could not end.",
					Vector2(800, 529), 32, GOLD, true, 1230)
		"confirm":
			paint("props/fruit", Vector2(800, 273), Vector2(124, 194))
			passage("This will replace your checkpoint.\nYour endings will stay in the book.",
				Vector2(800, 440), Vector2(1150, 190), emph + 5, true)
		"music":
			ink("Scott Buckley   ·   www.scottbuckley.com.au", Vector2(800, 190), emph, GOLD, true)
			for i in MUSIC.size():
				ink(MUSIC[i], Vector2(800, 244 + i * 38), 34 if options.large_text else 31)
			ink("CC BY 4.0   ·   https://creativecommons.org/licenses/by/4.0/",
				Vector2(800, 602), 30, GOLD, false, 1330)
			ink("Levels adjusted for the game.", Vector2(800, 640), 29, SILVER, true)
		"credits":
			ink("Recordings   ·   CC0   ·   OpenGameArt.org", Vector2(800, 211), emph, GOLD, true)
			passage("AntumDeluge   ·   artisticdude   ·   bart   ·   Independent.nu\nJaggedStone   ·   jcpmcdonald   ·   Kenney   ·   PWL\nRango Mango   ·   rubberduck   ·   SketchMan3\nTinyWorlds   ·   Wolfgang_",
				Vector2(800, 356), Vector2(1260, 222), emph - 3)
			ink("Cormorant Garamond   ·   Christian Thalmann", Vector2(800, 515), emph - 3, GOLD, true)
			ink("SIL Open Font License", Vector2(800, 565), 31)
			ink("Made with Godot Engine", Vector2(800, 633), 31, SILVER, true)
		"end":
			paint("characters/loom_moth", Vector2(800, 351), Vector2(556, 328))
			ink("Ivo and the Glass Orchard", Vector2(800, 545), emph, GOLD, true)


func _journal(px:int) -> void:
	var count := Pockets.links(_flags).size()
	var perk := "Two pairs quicken the wick. Four mend a mask after every fourth glint."
	if count >= 2:
		perk = "Quick wick   ·   " + ("Mend every fourth glint" if count >= 4 else "Two more pairs quicken mending")
	if count == 3:
		perk = "Quick wick   ·   One more pair quickens mending"
	ink("%d / 7 paired   ·   %s" % [count,perk],Vector2(800,182),px-8,GOLD,true,1260)
	if _objects.is_empty():
		paint("props/coat",Vector2(800,344),Vector2(171,227))
		ink("Look for a little brass flower off the path. Begin on the east of the Descent.",
			Vector2(800,521),px,IVORY,true,1250)
		return
	var id:String = _objects[_object]
	var item:Array = Pockets.OBJECTS[id]
	var at := Vector2(400,398)
	draw_arc(at,151,0,TAU,96,Color(GOLD,0.48),1.6,true)
	draw_arc(at,161,-2.4,1.75,80,Color(GOLD,0.30),2.0,true)
	var key:String = "props/"+item[2]
	var extent := painting(key).get_size()
	paint(key,at,extent*220.0/maxf(extent.x,extent.y))
	ink(item[1]+("   ·   reverse" if _reverse else ""),Vector2(1000,248),px-6,SILVER,true,757)
	ink(item[0],Vector2(1000,308),px+12,GOLD,false,780)
	passage(item[4 if _reverse else 3],Vector2(1000,409),Vector2(781,134),px,true)
	passage(Pockets.entry(_flags,id,_reverse),Vector2(1000,542),Vector2(803,99),px-6)


func _value(id: String) -> String:
	if id in RANKS:
		return "%d   /   3" % int(_flags.get(id, 0))
	if id == "paper":
		return "‹    %d   /   %d    ›" % [_paper + 1, _pages.size()]
	var value: Variant = options[id]
	if id == "quality":
		return "Fine" if value else "Performance"
	if value is bool:
		return "On" if value else "Off"
	return "%d%%" % roundi(float(value) * 100)


func _row(i: int) -> void:
	var id: String = _rows.keys()[i]
	var text: String = _rows[id]
	var rect := _row_rect(i)
	var at := rect.get_center()
	var chosen_row := i == _index
	var tint := GOLD if chosen_row else IVORY
	var pair := id in RANKS or (_page == "settings" and id in SETTINGS)
	var px := mini(46 if options.large_text else 40, roundi(rect.size.y * 0.72))
	if id == "paper":
		text = _value(id)
	elif id == "object":
		text = "‹    %d   /   %d    ›" % [_object+1,_objects.size()]
	elif id == "turn" and _reverse:
		text = "Read the front"
	if chosen_row:
		var width := italic.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var focus := Vector2(at.x, _cursor)
		var extent := rect.size.x if pair else width
		paint(POOL, focus, Vector2(extent + 286, 102), Color("ef9b453b"))
		var wing := focus + Vector2(-extent * 0.5 - 37, 2.5 * sin(_clock * 3.1))
		paint(MOTH, wing, Vector2(42, 33 + sin(_clock * 10) * 4), Color("ffe1ab"))
	if not pair:
		ink(text, at, px, tint, chosen_row, rect.size.x)
		return
	ink(text, Vector2(rect.position.x, at.y), px, tint, chosen_row, rect.size.x * 0.60, HORIZONTAL_ALIGNMENT_LEFT)
	var value := _value(id)
	if id in SETTINGS:
		var middle := Vector2(rect.end.x - 137, at.y)
		ink("‹", middle - Vector2(122, 0), px, tint, false, 30)
		ink(value, middle, px, tint, true, 204)
		ink("›", middle + Vector2(122, 0), px, tint, false, 30)
	else:
		ink(value, Vector2(rect.end.x, at.y), px, tint, true, rect.size.x * 0.39, HORIZONTAL_ALIGNMENT_RIGHT)


func _footer() -> void:
	var x := Cover.TITLE_X if cover.visible else CENTER.x
	var on_title := _page == "title"
	var wide := 785.0 if on_title else 1260.0
	if _page in ["title", "pause"] and not _history.is_empty():
		ink(_history, Vector2(x, 789), 29, GOLD, true, wide)
	var choose := "D-pad    Choose       A    Select" if _pad else "Up / Down    Choose       Enter    Select"
	var id: String = _rows.keys()[_index]
	if (_page == "settings" and id in SETTINGS) or id in ["paper","object"]:
		choose = "D-pad    Adjust" if _pad else "Left / Right    Adjust"
	elif id in RANKS:
		choose = "A    Spend a thread" if _pad else "Enter    Spend a thread"
		if int(_flags.get(id, 0)) >= 3:
			choose = "All three stitches are set."
		elif int(_flags.get("craft_points", 0)) <= 0:
			choose = "You need a thread to stitch the cloak."
	elif _page == "controls":
		choose = "Hold Leap for height. Leap again to release a vine."
	if not on_title:
		choose += "       B    Back" if _pad else "       Esc    Back"
	ink(choose, Vector2(x, 833), 30 if options.large_text else 26, SILVER, false, wide)


func _sound(cue: String) -> void:
	get_tree().call_group("ivo_audio", "play", cue)


func _back() -> void:
	_sound("ui_back")
	if _page != _home:
		_turn(_home, _remember)
	elif _home == "pause":
		chosen.emit("resume")
	elif _home == "end":
		chosen.emit("title")


func _select(i: int) -> void:
	i = posmod(i, _rows.size())
	if i != _index:
		_index = i
		if options.reduced_motion:
			_cursor = _row_rect(i).get_center().y
		cover.response = 1.0
		_sound("ui_move")
		queue_redraw()


func _activate(direction: int) -> void:
	var id: String = _rows.keys()[_index]
	if _page == "settings" and id in SETTINGS:
		adjusted.emit(id, direction)
		_sound("ui_ok")
	elif id == "paper":
		_paper = posmod(_paper + (-1 if direction < 0 else 1), _pages.size())
		_sound("page")
	elif id == "object":
		_object = posmod(_object + (-1 if direction < 0 else 1), _objects.size())
		_reverse = false
		_sound("page")
	elif id == "turn":
		_reverse = not _reverse
		_sound("page")
	elif direction != 0:
		return
	elif id in RANKS:
		if int(_flags.get("craft_points", 0)) > 0 and int(_flags.get(id, 0)) < 3:
			_sound("coat")
			chosen.emit(id)
		else:
			_sound("ui_back")
	elif id == "back":
		_back()
	elif id in ["new", "continue", "resume", "title", "quit"]:
		_sound("ui_ok")
		chosen.emit(id)
	else:
		_sound("page")
		_turn(id)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or _rows.is_empty():
		return
	var action := ""
	if event is InputEventKey and event.pressed:
		action = {
			KEY_W: "up", KEY_UP: "up", KEY_S: "down", KEY_DOWN: "down",
			KEY_A: "left", KEY_LEFT: "left", KEY_D: "right", KEY_RIGHT: "right",
			KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_E: "ok", KEY_SPACE: "ok", KEY_ESCAPE: "back",
		}.get(event.keycode if event.keycode != KEY_NONE else event.physical_keycode, "")
		if event.echo and action in ["ok", "back"]:
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventJoypadButton and event.pressed:
		action = {
			JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down",
			JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
			JOY_BUTTON_A: "ok", JOY_BUTTON_B: "back", JOY_BUTTON_START: "back",
		}.get(event.button_index, "")
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var bit: int = 1 << event.axis
		if absf(event.axis_value) < 0.32:
			_stick &= ~bit
		if _stick & bit or absf(event.axis_value) < 0.67:
			return
		_stick |= bit
		if event.axis == JOY_AXIS_LEFT_X:
			action = "left" if event.axis_value < 0 else "right"
		else:
			action = "up" if event.axis_value < 0 else "down"
	elif event is InputEventMouse:
		if event is InputEventMouseButton and not event.pressed:
			return
		var local := to_local(event.position)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
			action = "back"
		else:
			for i in _rows.size():
				var rect := _row_rect(i)
				if not rect.has_point(local):
					continue
				_select(i)
				if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
					action = "ok"
					if _page == "settings" and _rows.keys()[i] in SETTINGS:
						action = "left" if local.x < rect.end.x - 137 else "right"
					elif _rows.keys()[i] in ["paper","object"]:
						action = "left" if local.x < rect.get_center().x else "right"
				break
	if action.is_empty():
		return
	_pad = event is InputEventJoypadButton or event is InputEventJoypadMotion
	get_viewport().set_input_as_handled()
	match action:
		"up": _select(_index - 1)
		"down": _select(_index + 1)
		"back": _back()
		"left": _activate(-1)
		"right": _activate(1)
		"ok": _activate(0)
