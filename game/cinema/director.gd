extends Node3D
## No timers, deferred continuations or independent animation clocks. A cut
## never triggers a story event: the run alone advances the passage.

const StageSet = preload("set.gd")
const Opening = preload("opening.gd")
const Memory = preload("memories.gd")
const Spoken = preload("spoken.gd")
const Shared = preload("shared.gd")
const Tended = preload("tended.gd")
const SHOTS := {
	"field":Opening, "keepers":Opening, "lantern":Opening, "crack":Opening,
	"hands":Memory, "verse":Memory,
	"end_voice":Spoken, "end_dawn":Spoken, "end_children":Spoken,
	"end_moths":Shared, "end_rain":Shared, "end_door":Shared,
	"turn":Tended, "end_glass":Tended, "end_keeper":Tended
}
const SPEAKERS := {
	"Maren":"maren", "Cinder":"cinder", "The Draft":"draft_daughter",
	"Verger":"verger", "Chorister":"chorister", "Registrar":"registrar"
}

var take:StageSet
var key := ""
var duration := 0.0
var speaker:Node3D
var reply:Node3D
var action := ""
var age := 0.0

func line(game, id:String, who:String, text:String) -> void:
	_reset_cast(game)
	if id.is_empty():
		cut(game)
		var troupe = game.stage.cast
		speaker = troupe.get_node_or_null(SPEAKERS[who]) if who in SPEAKERS else null
		if speaker:
			reply = game.stage.cinder if who == "Maren" else troupe.get_node_or_null("maren")
			action = "speak"
			if text.ends_with("?"):
				action = "reach"
			elif text.length() < 12 or text.ends_with("—"):
				action = "mourn"
			elif "lantern" in text or "light" in text:
				action = "offer"
		return
	# Preserve reading time even for the shortest lines, e.g. “Lark.”
	duration = maxf(4.15, 2.0 + text.length() / 14.0)
	if game.book.options.large_text:
		duration *= 1.55
	if take and key == id:
		take.next_line()
		return
	if take:
		take.free()
	game.p.hide()
	game.stage.hide()
	key = id
	take = StageSet.new()
	take.position.y = 512
	take.audio = game.audio
	take.fine = game.book.options.quality
	take.still = game.book.options.reduced_motion
	add_child(take)
	take.stage(SHOTS[id],id)

func tick(game,dt:float) -> void:
	if take:
		take.still = game.book.options.reduced_motion
		take.step(dt)
	elif speaker:
		age += dt
		var inflection := smoothstep(0.0,0.65,age) * (1.0 - 0.74*smoothstep(1.45,3.8,age))
		game.stage.cast.gesture(speaker,action,inflection)
		if reply:
			game.stage.cast.gesture(reply,"listen",smoothstep(0.22,1.24,age)*0.8)

func _reset_cast(game) -> void:
	for member in [speaker,reply]:
		if is_instance_valid(member):
			game.stage.cast.gesture(member,"idle",0.0)
	speaker = null
	reply = null
	age = 0

func cut(game) -> void:
	_reset_cast(game)
	if take:
		game.p.camera.make_current()
		take.free()
		take = null
		game.p.show()
		game.stage.show()
		key = ""
		game.book.fade(0)
