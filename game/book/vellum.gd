extends Node2D
## Shared drawing surface. Work in the same safe 1600 x 900 opening on
## every screen, but carry the paint out to the actual edges of the glass.

const ART := "res://assets/paintings/"
const FONT := "res://assets/fonts/CormorantGaramond-"
const CENTER := Vector2(800.0, 450.0)
const GOLD := Color("f0c27a")
const IVORY := Color("fff1d9")
const SILVER := Color("d0cec3")
const NIGHT := Color("100a1d")
const POOL := "backgrounds/mist_pool"
const MOTH := "characters/moth_small"
const GLINT := "props/glint"

var roman: Font
var italic: Font
var options: Dictionary
var bounds: Rect2
var _paintings := {}


func _ready() -> void:
	roman = load(FONT + "Regular.ttf")
	italic = load(FONT + "Italic.ttf")
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var extent := get_viewport_rect().size
	scale = Vector2.ONE * maxf(0.01, minf(extent.x / 1600.0, extent.y / 900.0))
	position = extent * 0.5 - CENTER * scale
	bounds = Rect2(-position / scale, extent / scale)
	queue_redraw()


func painting(key: String) -> Texture2D:
	if not _paintings.has(key):
		var path := ART + key + ".png"
		_paintings[key] = load(path) if ResourceLoader.exists(path) else null
	return _paintings[key]


func paint(key: String, middle: Vector2, size: Vector2, tint := Color.WHITE) -> void:
	var tex := painting(key)
	if tex:
		draw_texture_rect(tex, Rect2(middle - size * 0.5, size), false, tint)


func backdrop(key: String, tint: Color, drift := Vector2.ZERO) -> void:
	var zoom := maxf(bounds.size.x / 1600.0, bounds.size.y / 900.0)
	paint(key, CENTER + drift, CENTER * 2.0 * zoom * 1.055, tint)


func rule(middle: Vector2, span: float, gap := 13.0) -> void:
	for side in [-1.0, 1.0]:
		var pearl := middle + Vector2(side * gap, 0.0)
		draw_line(pearl, middle + Vector2(side * span, 0.0), Color(GOLD, 0.53), 1.2, true)
		draw_circle(pearl, 2.3, GOLD, true, -1.0, true)
	if gap < 20.0:
		paint(GLINT, middle, Vector2(16, 20))


func ink(text: String, at: Vector2, px: int, tint := IVORY, slant := false, width := 1450.0,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if text.is_empty():
		return
	var face := italic if slant else roman
	var length := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if length > width:
		px = maxi(1, floori(px * width / length))
	var origin := at + Vector2(-width * 0.5, (face.get_ascent(px) - face.get_descent(px)) * 0.5)
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		origin.x = at.x
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		origin.x = at.x - width
	origin = origin.round()
	draw_string_outline(face, origin + Vector2(0, 2), text, align, width, px, 5, Color(NIGHT, 0.66 * tint.a))
	draw_string(face, origin, text, align, width, px, tint)


func passage(text: String, at: Vector2, box: Vector2, px: int, slant := false) -> void:
	var face := italic if slant else roman
	var height := face.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, box.x, px).y
	while height > box.y and px > 16:
		px -= 2
		height = face.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, box.x, px).y
	var origin := (at - Vector2(box.x, height) * 0.5 + Vector2(0, face.get_ascent(px))).round()
	draw_multiline_string_outline(face, origin, text, HORIZONTAL_ALIGNMENT_CENTER, box.x, px,
		-1, 6, Color(NIGHT, 0.83))
	draw_multiline_string(face, origin, text, HORIZONTAL_ALIGNMENT_CENTER, box.x, px, -1, IVORY)
