extends "res://book/vellum.gd"
## A mask for the keeper, a lamp for soot. The short-lived ring belongs
## only to a sustained interaction, never to the keeper's health.

var hp := -1
var soot := 1.0
var hint := ""
var progress := -1.0
var speaker := ""
var line := ""
var shot := ""
var place := ""
var _age := 0.0
var _hurt := 0.0
var _source := Vector2.ZERO


func struck(source: Vector2) -> void:
	_source = source.normalized()
	_hurt = 1.0
	queue_redraw()


func status(health: int, fuel: float, prompt: String, held: float) -> void:
	if hp == health and soot == fuel and hint == prompt and progress == held:
		return
	if health < 0:
		_hurt = 0.0
	hp = health
	soot = fuel
	hint = prompt
	progress = held
	queue_redraw()


func speak(who: String, text: String, take: String) -> void:
	speaker = who
	line = text
	shot = take
	queue_redraw()


func chapter(text: String) -> void:
	place = text
	_age = 0.0
	queue_redraw()


func talking() -> bool:
	return not (speaker.is_empty() and line.is_empty() and shot.is_empty())


func _process(delta: float) -> void:
	if not visible:
		return
	if talking():
		return
	if not place.is_empty():
		_age += delta
		if _age >= 5.0:
			place = ""
		queue_redraw()
	if _hurt > 0.0:
		_hurt = maxf(0.0, _hurt - delta * 1.35)
		queue_redraw()


func _draw() -> void:
	if talking():
		_dialogue()
		return
	if hp >= 0:
		if _hurt > 0.0:
			_bleed()
		_porcelain()
		_prompt()
	if not place.is_empty():
		var opacity := smoothstep(0.0, 0.72, _age) * (1.0 - smoothstep(3.3, 5.0, _age))
		var pos := Vector2(800, 111)
		paint(POOL, pos, Vector2(1980, 325), Color(NIGHT, opacity))
		paint(MOTH, pos - Vector2(0, 54), Vector2(40, 35), Color(GOLD, opacity))
		ink(place, pos, 57, Color(IVORY, opacity), true, 1080)


func _bleed() -> void:
	# A wash on the margin nearest the source, not a flash over the scene.
	var wash := smoothstep(0, 0.88, _hurt) * (0.28 if options.reduced_motion else 0.57)
	var center := bounds.get_center()
	var extent := bounds.size * 0.5
	var clear := Color("ae233e", 0.0)
	for edge: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		var weight := 0.18 + 0.82 * maxf(0, edge.dot(_source))
		var side := edge.orthogonal() * extent
		var rim := center + edge * extent
		var inner := rim - edge * extent * 0.29
		var dye := Color(clear, wash * weight)
		draw_polygon([rim-side, rim+side, inner+side*0.71, inner-side*0.71],
				[dye, dye, clear, clear])
		if weight > 0.45:
			paint(POOL, rim, Vector2(980, 550), Color("ed6938", wash * weight))


func _porcelain() -> void:
	var pos := bounds.position + Vector2(84, 80)
	var strength := clampf(soot, 0.0, 1.0)
	var scar := clampf((4 - hp) / 4.0, 0.0, 1.0)
	paint(POOL, pos + Vector2(35, 8), Vector2(530, 347), Color(NIGHT, 0.91))
	paint("ui/mask", pos, Vector2(106, 106), Color.WHITE.lerp(Color("e3a288"), scar * 0.65))
	paint("ui/cracks", pos, Vector2(106, 106), Color(Color.WHITE, minf(1.0, scar + _hurt)))
	for i in 4:
		var spark := pos + Vector2((i - 1.5) * 19, 57 - absf(i - 1.5) * 5)
		paint(GLINT, spark, Vector2(17, 22), Color(Color.WHITE, 1.0 if i < hp else 0.16))
	var wick := pos + Vector2(73, 24)
	paint("characters/lantern", wick - Vector2(0, 26), Vector2(58, 110),
		Color.WHITE.lerp(Color("443750"), 1.0 - strength))
	paint("ui/cookie", wick, Vector2.ONE * (30.0 + strength * 126.0), Color(GOLD, strength * 0.81))
	if options.contrast or options.large_text or strength < 0.21:
		ink("Soot   %d%%" % roundi(100 * strength), wick + Vector2(33, 0),
			32 if options.large_text else 27, GOLD, true, 220, HORIZONTAL_ALIGNMENT_LEFT)


func _prompt() -> void:
	if hint.is_empty() and progress < 0.0:
		return
	var pos := Vector2(800.0, bounds.end.y - 95.0)
	if options.contrast:
		draw_rect(Rect2(bounds.position.x, pos.y - 62, bounds.size.x, 125), Color(NIGHT, 0.89))
	paint(POOL, pos, Vector2(2370, 308), Color(NIGHT, 0.97))
	if progress >= 0.0:
		var ring := pos - Vector2(0, 108)
		var amount := clampf(progress, 0.0, 1.0)
		paint(POOL, ring, Vector2(187, 159), Color(NIGHT, 0.88))
		draw_arc(ring, 40, 0, TAU, 64, Color(IVORY, 0.32), 2.0, true)
		draw_arc(ring, 40, -PI / 2, TAU * amount - PI / 2, 64, GOLD, 4.0, true)
		ink("%d%%" % roundi(amount * 100), ring, 26, IVORY)
	passage(hint, pos, Vector2(1190, 116), 45 if options.large_text else 36)


func _dialogue() -> void:
	draw_rect(Rect2(bounds.position, Vector2(bounds.size.x, 51)), Color(NIGHT, 0.88))
	if line.is_empty() and speaker.is_empty():
		return
	if not shot.is_empty():
		_subtitles()
		return
	var deep: bool = options.contrast or options.large_text or line.length() > 152
	var top := 577.0 if deep else 659.0
	var center := (top + 900.0) * 0.5
	paint(POOL, Vector2(800, center), Vector2(2650, 575), Color(NIGHT, 0.96))
	draw_rect(Rect2(bounds.position.x, top, bounds.size.x, bounds.end.y - top),
		Color(NIGHT, 0.95 if options.contrast else 0.76))
	var margin := 12.0
	if not speaker.is_empty():
		ink(speaker, Vector2(800, top + 37), 43 if options.large_text else 35, GOLD, true, 1050)
		margin = 70.0
	else:
		rule(Vector2(800, top), 145)
	var height := 879.0 - top - margin
	passage(line, Vector2(800, top + margin + height * 0.5), Vector2(1260, height),
		50 if options.large_text else 40, speaker.is_empty())
	var button := "Y" if not Input.get_connected_joypads().is_empty() else "E"
	ink(button, Vector2(1480, 848), 25, GOLD)
	paint(MOTH, Vector2(1480, 807), Vector2(41, 36), GOLD)


func _subtitles() -> void:
	# Keep the action clear above the bottom fifth of the frame. Preserve
	# readability against dawn and white water without painting over hands.
	var large: bool = options.large_text
	var top := 699.0 if large else 745.0
	if not speaker.is_empty():
		top -= 34.0
	var dark := Color(NIGHT, 0.98 if options.contrast else 0.85)
	draw_rect(Rect2(bounds.position.x, top, bounds.size.x, bounds.end.y - top), dark)
	if not speaker.is_empty():
		ink(speaker, Vector2(800,top+31), 40 if large else 32, GOLD, true, 1100)
		top += 45
	passage(line, Vector2(800,(top+891.0)*0.5), Vector2(1340,890.0-top),
		49 if large else 39, true)
	var pad := not Input.get_connected_joypads().is_empty()
	ink("Y" if pad else "E", Vector2(1530,822), 25, GOLD)
