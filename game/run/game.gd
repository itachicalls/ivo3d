extends Node3D

const Keeper = preload("res://player/keeper.gd")
const Profile = preload("res://run/profile.gd")
const Stage = preload("res://run/stage.gd")
const ROOMS := {
	"conservatory":"hub","descent":"orchard","glade":"orchard","tombs":"orchard",
	"bridge":"bridge","pear":"bridge","weir":"aviary","nave":"aviary","loft":"aviary",
	"choir":"aviary","ink":"ink_ribs","ribs":"ink_ribs","salt":"salt_nursery",
	"nursery":"salt_nursery","canopy":"canopy"
}
const CARDS := {"descent":"I   ·   The Glass Orchard","weir":"II   ·   The Drowned Aviary",
	"ink":"III   ·   The Ink Meridian","ribs":"IV   ·   The City Under the Ribs",
	"salt":"V   ·   The Salt Theater","nursery":"VI   ·   The Nursery of Unfinished Things",
	"canopy":"VII   ·   The Blind Canopy"}

var p := Keeper.new()
var book := preload("res://book/leaf.gd").new()
var audio := preload("res://book/sound.gd").new()
var cinema := preload("res://cinema/director.gd").new()
var qa := "--qa" in OS.get_cmdline_user_args()
var profile := Profile.new(qa)
var stage:Stage
var mode := "title"
var pad := false
var hp := 4
var passage := []
var then := Callable()
var point := Vector3.INF
var focus := 0.0
var elapsed := 0.0
var target := ""
var backward := false
var continuing := false
var saved := false
var resume_mode := "play"
var cooldown := 0.0
var dissolve := 0.0

func _ready() -> void:
	Keeper.bind_inputs()
	add_child(audio)
	add_child(book)
	add_child(p)
	add_child(cinema)
	p.enabled = false
	p.hide()
	book.command.connect(command)
	book.settings_changed.connect(_options)
	p.sound.connect(func(cue): audio.play(cue,p.position))
	p.struck.connect(func(kind): stage.attack(kind))
	_options()
	saved = profile.read(ROOMS)
	_title()
	if qa and ResourceLoader.exists("res://qa/tour.gd"):
		var tour = load("res://qa/tour.gd").new()
		add_child(tour)
		tour.run.call_deferred(self)

func _options() -> void:
	audio.configure(book.options)
	p.sensitivity = book.options.sensitivity
	p.invert_y = book.options.invert_y

func _mouse(visible:bool) -> void:
	if qa or OS.has_feature("web"):
		# Pointer lock in a browser replaces the canvas with a black frame.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED

func _input(event:InputEvent) -> void:
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false

func _notification(what:int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not qa and mode in ["play","speech"]:
		_pause()

func _title() -> void:
	cinema.cut(self)
	dissolve = 0.0
	p.enabled = false
	p.hide()
	mode = "title"
	_mouse(true)
	then = Callable()
	passage.clear()
	if stage:
		stage.queue_free()
		stage = null
	book.fade(0)
	audio.region("title")
	book.title(saved,profile.endings)

func _pause() -> void:
	dissolve = 0.0
	book.fade(0)
	resume_mode = mode
	mode = "pause"
	p.enabled = false
	_mouse(true)
	book.pause_book(profile.flags,profile.pages(),profile.endings)

func command(id:String) -> void:
	match id:
		"new","continue":
			if id == "new":
				profile.begin()
			elif not profile.read(ROOMS):
				return
			hp = clampi(int(profile.flags.get("mask_health",4)),1,4)
			travel(profile.room,profile.backward,id=="continue")
		"title": _title()
		"quit": get_tree().quit()
		"resume":
			mode = resume_mode
			book.hide_book()
			_mouse(false)
			p.enabled = mode == "play"
			cooldown = 0.2
		"rank_influence","rank_ward","rank_moth","rank_shard":
			var f := profile.flags
			if f.craft_points > 0 and int(f.get(id,0)) < 3:
				f.craft_points -= 1
				f[id] = int(f.get(id,0))+1
				save()
				book.pause_book(f,profile.pages(),profile.endings)

func travel(id:String, reverse:=false, restore:=false) -> void:
	if not id in ROOMS or mode == "out":
		return
	cinema.cut(self)
	p.enabled = false
	target = id
	backward = reverse
	continuing = restore
	mode = "out"
	elapsed = 0
	audio.play("door")
	_mouse(false)

func _change() -> void:
	mode = "in"
	book.hide_book()
	book.speech("","")
	book.chapter("")
	book.hud(hp,1.0,"")
	if stage:
		stage.free()
	if not continuing:
		profile.anchor = -1
	profile.room = target
	profile.backward = backward
	stage = Stage.new()
	add_child(stage)
	stage.setup(self,target,load("res://chapters/%s.gd"%ROOMS[target]))
	p.show()
	audio.region(target,profile.flags)
	elapsed = 0
	save()

func save() -> void:
	# A revision reloads at a fruit, never at zero health. Older v1 runs
	# have no mask field and retain the old full-health default.
	profile.flags.mask_health = hp if hp > 0 else 4
	saved = profile.write()
	if not saved and stage:
		stage.note("The checkpoint could not be saved.")
		push_error("Could not write the IVO 3D save.")

func revise() -> void:
	mode = "revision"
	p.enabled = false
	elapsed = 0

func say(lines:Array, at:Vector3, after:Callable) -> void:
	if lines.is_empty() or mode != "play":
		return
	mode = "speech"
	p.enabled = false
	then = after
	passage = lines.duplicate()
	point = at
	focus = 0
	_line()

func _line() -> void:
	elapsed = 0
	if passage.is_empty():
		mode = "release"
		# Keep the subtitle band through the fade; don't flash the HUD
		# or chapter title over the last frames of the performance.
		if not cinema.take:
			book.speech("","")
		return
	var line = passage.pop_front()
	var who:String = line[0] if line is Array else ""
	var text:String = line[1] if line is Array else str(line)
	var shot:String = line[2] if line is Array and line.size()>2 else ""
	cinema.line(self,shot,who,text)
	book.speech(who,text,shot)

func _scene(dt:float) -> void:
	cinema.tick(self,dt)
	var release := mode == "release"
	focus = move_toward(focus,0.0 if release else 1.0,dt*(4.2 if release else 1.65))
	if cinema.take:
		if release:
			book.fade(1.0-smoothstep(0.0,1.0,focus))
	else:
		stage.perform(dt)
		p.focus(point,0 if point==Vector3.INF or book.options.reduced_motion else focus)
		if stage.parting and not (release and focus==0):
			stage.parting.frame()
	if release and focus == 0:
		if cinema.take:
			book.speech("","")
			dissolve = 0.32
		cinema.cut(self)
		p.focus(point,0)
		var action := then
		then = Callable()
		mode = "play"
		p.enabled = true
		if stage.parting:
			stage.parting.frame()
		stage.actions.block_until = stage.time + 0.25
		if action.is_valid():
			action.call()
		if dissolve > 0.0:
			book.fade(1)
	elif not release and elapsed > 0.16 and cooldown <= 0:
		if Input.is_action_just_pressed("dash") or Input.is_key_pressed(KEY_TAB):
			passage.clear()
			_line()
		elif Input.is_action_just_pressed("listen") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("lantern"):
			if not cinema.take:
				audio.play("page")
			_line()
		elif cinema.take and cinema.take.age >= cinema.duration:
			_line()

func finish(ending:String) -> void:
	cinema.cut(self)
	if not ending in profile.endings:
		profile.endings.append(ending)
	profile.flags["ending_"+ending] = true
	save()
	mode = "credits"
	p.enabled = false
	_mouse(true)
	audio.region("credits")
	book.finish(ending)

func _physics_process(dt:float) -> void:
	elapsed += dt
	cooldown -= dt
	if dissolve > 0 and mode != "pause":
		dissolve = maxf(0,dissolve-dt)
		book.fade(smoothstep(0,0.32,dissolve))
	if mode in ["play","speech"] and cooldown <= 0 and Input.is_action_just_pressed("pause"):
		_pause()
		return
	match mode:
		"out","revision":
			var fade_time:float = elapsed-stage.revision(dt,elapsed) if mode=="revision" else elapsed
			book.fade(smoothstep(0,0.32,fade_time))
			if fade_time >= 0.36:
				if mode == "revision":
					hp = 4
					stage.reset()
					save()
					stage.note("The page revises.")
					elapsed = 0
					mode = "in"
				else:
					_change()
		"in":
			var opening:bool = stage.chapter.has_method("opens_on_film") and stage.chapter.opens_on_film()
			book.fade(1.0 if opening else 1-smoothstep(0.05,0.55,elapsed))
			if elapsed >= 0.55:
				if opening:
					dissolve = 0.32
				p.enabled = true
				mode = "play"
				if target in CARDS and not profile.flags.get("seen_"+target,false):
					stage.set_flag("seen_"+target)
					book.chapter(CARDS[target])
		"play": stage.tick(dt)
		"speech","release": _scene(dt)

func _exit_tree() -> void:
	if qa:
		profile.clear_test()
