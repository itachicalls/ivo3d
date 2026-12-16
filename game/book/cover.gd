extends "res://book/vellum.gd"
## The frontispiece is a close portrait, not a view through the game camera.
## The chain, its light and the travelling moth share one moving point.

const TITLE_X := 437.0
var time := 0.0
var response := 0.0
var look := Vector2.ZERO


func _process(delta: float) -> void:
	if not visible or options.reduced_motion:
		return
	time += delta
	response = move_toward(response, 0.0, delta * 1.65)
	var aim := ((get_local_mouse_position() - CENTER) / CENTER).limit_length()
	look = look.lerp(aim, 1.0 - exp(-2.4 * delta))
	queue_redraw()


func _draw() -> void:
	var t := 0.0 if options.reduced_motion else time
	var drift := Vector2.ZERO if options.reduced_motion else look * 9.0
	var lift := sin(1.55 * t + sin(0.77 * t) * 0.28)
	var answer := 0.0 if options.reduced_motion else response
	var tint := Color("897389") if not options.contrast else Color("443657")
	draw_rect(bounds, NIGHT)
	backdrop("backgrounds/conservatory", tint, drift)
	paint("backgrounds/mist", Vector2(980 + 106 * sin(t * 0.25), 724),
		Vector2(2170, 510), Color("de92b13b"))
	paint(POOL, Vector2(TITLE_X, 465), Vector2(1760, 1960), Color(NIGHT, 0.96))
	paint(POOL, Vector2(TITLE_X, 676), Vector2(1200, 1050), Color(NIGHT, 0.65))

	# Portrait anchors are in source pixels, measured from Ivo's hood.
	var hood := Vector2(1205, 88 - 3.4 * lift) - drift * 0.72
	paint("ui/cookie", hood + Vector2(-47, 214), Vector2(835, 835), Color("ef9f85a1"))
	draw_set_transform(hood, 0.0, Vector2(-1.08, 1.08 + 0.005 * lift))
	paint("characters/ivo_cloak", Vector2(51, 489), Vector2(864, 1152), Color("e9dcf9"))
	draw_set_transform(Vector2.ZERO)
	var chain := hood + Vector2(-108, 468 - 3 * lift)
	var sway := 0.28 + 0.052 * sin(1.76 * t - 0.8) + answer * 0.05
	draw_set_transform(chain, sway)
	paint("characters/lantern", Vector2(0, 150), Vector2(158, 300))
	draw_set_transform(Vector2.ZERO)
	var wick := chain + Vector2(0, 219).rotated(sway)
	var breath := 0.94 + 0.038 * sin(t * 4.3) + 0.025 * sin(t * 10.1) + 0.22 * answer
	paint("ui/cookie", wick, Vector2.ONE * 738 * breath, Color("fa8e4273"))
	paint("ui/cookie", wick, Vector2.ONE * 187 * breath, Color("ffce8baf"))
	var wing := wick + Vector2(-113 + 33 * sin(t * 0.92), -149 + 28 * sin(t * 1.62) + 5 * sin(t * 4.5))
	draw_set_transform(wing, -0.26 + 0.17 * sin(t * 1.3))
	paint(MOTH, Vector2.ZERO, Vector2(57, 40 + 13 * sin(t * 16.7)), Color("ffe5c2"))
	draw_set_transform(Vector2.ZERO)

	# Staggered spirals drift up through the warm part of the oil.
	for i in 46:
		var u := fposmod(i * 0.618 + t * (0.026 + (i % 4) * 0.004), 1.0)
		var x := 1142 + 367 * sin(i * 23.04) + 26.0 * sin(u * 8 + i)
		var mote := Vector2(x, 930 - 913 * u) - drift * float(i % 3)
		paint("ui/mote", mote, Vector2.ONE * (6 + i % 11), Color(GOLD, 0.84 * sin(PI * u)))
	var fringe := Color("3c2746ed")
	paint("backgrounds/fg_leaves_a", bounds.position + Vector2(48, 13) - drift * 2, Vector2(630, 368), fringe)
	paint("backgrounds/fg_leaves_b", Vector2(bounds.end.x - 68, bounds.position.y + 6) - drift * 2,
		Vector2(629, 367), fringe)
	paint("backgrounds/fg_grass_b", bounds.end - Vector2(160, 16) - drift, Vector2(760, 517), fringe)

	ink("Ivo", Vector2(TITLE_X, 128), 199, IVORY, true)
	rule(Vector2(TITLE_X, 230), 185, 72)
	ink("and the", Vector2(TITLE_X, 228), 38, GOLD, true)
	ink("Glass Orchard", Vector2(TITLE_X, 305), 102, IVORY, false, 727)
