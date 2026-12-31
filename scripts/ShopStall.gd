extends Node2D
# One thing for sale, floating over its stone. The origin is on the floor.

const Art = preload("res://scripts/Art.gd")

const TOP = -74.0
const ITEM_Y = -136.0
const GOLD = Color(1.0, 0.88, 0.35)

var kind: String
var color: Color
var lit: bool = false
var affordable: bool = true
# While what was bought is on its way.
var empty: bool = false
var _t: float = randf() * TAU
var _glow: float = 0.0
var _shake: float = 0.0
var _tag := Label.new()
var _coin: Sprite2D

func _ready():
	_coin = Art.centered(Art.ORB, 24.0)
	_coin.position = Vector2(-18, TOP / 2.0)
	add_child(_coin)
	_tag.add_theme_font_size_override("font_size", 20)
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_tag)

func show_price(price: int, note: String):
	_coin.visible = note == ""
	_tag.text = note if note else str(price)
	_tag.position = Vector2(-50, TOP / 2.0 - 15) if note else Vector2(-6, TOP / 2.0 - 15)
	_tag.size = Vector2(100 if note else 40, 30)
	_tag.add_theme_color_override("font_color", Color(0.6, 0.62, 0.75) if note else GOLD if affordable else Color(1.0, 0.45, 0.45))
	empty = note == "SOLD"

func shake():
	_shake = 1.0

func item_spot() -> Vector2:
	return position + Vector2(0, ITEM_Y)

func _process(delta: float):
	_t += delta
	_glow = move_toward(_glow, 1.0 if lit else 0.0, delta * 6.0)
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	_tag.rotation = sin(_t * 50.0) * 0.08 * _shake
	queue_redraw()

func _draw():
	var beam = [Vector2(-20, -290), Vector2(20, -290), Vector2(62, TOP), Vector2(-62, TOP)]
	draw_polygon(PackedVector2Array(beam), PackedColorArray([Color(color, 0.0), Color(color, 0.0), Color(color, 0.05 + 0.22 * _glow), Color(color, 0.05 + 0.22 * _glow)]))
	var stone = Color(0.17, 0.16, 0.29).lerp(color, 0.10 + 0.10 * _glow)
	draw_colored_polygon(PackedVector2Array([Vector2(-44, TOP), Vector2(44, TOP), Vector2(52, 0), Vector2(-52, 0)]), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(-44, TOP), Vector2(-30, TOP), Vector2(-36, 0), Vector2(-52, 0)]), stone.lightened(0.10))
	draw_rect(Rect2(-54, TOP - 8, 108, 10), stone.lightened(0.18))
	draw_rect(Rect2(-54, TOP - 8, 108, 2), color.lerp(stone, 0.6 - 0.6 * _glow))
	if empty: return
	var shade = Color.WHITE if affordable else Color(0.55, 0.55, 0.65)
	var spot = Vector2(sin(_t * 50.0) * 6.0 * _shake, ITEM_Y + sin(_t * 2.2) * 5.0)
	draw_circle(spot, 40.0, Color(color, 0.07 + 0.12 * _glow))
	draw_set_transform(spot, 0.0, Vector2.ONE * (1.0 + 0.2 * _glow))
	paint(self, kind, color * shade)
	draw_set_transform(Vector2.ZERO)

# About 50 pixels across, around the origin.
static func paint(canvas: CanvasItem, what: String, tint: Color):
	var shine = tint.lightened(0.5)
	match what:
		"health":
			for side in [-1.0, 1.0]: canvas.draw_circle(Vector2(side * 11, -8), 13.0, tint)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-22.5, -2), Vector2(0, -8), Vector2(22.5, -2), Vector2(0, 24)]), tint)
			canvas.draw_circle(Vector2(-13, -11), 4.0, shine)
			canvas.draw_rect(Rect2(-2, -7, 4, 16), Color.WHITE)
			canvas.draw_rect(Rect2(-8, -1, 16, 4), Color.WHITE)
		"plate":
			var outline = PackedVector2Array([Vector2(0, -26), Vector2(21, -18), Vector2(19, 6), Vector2(0, 26), Vector2(-19, 6), Vector2(-21, -18)])
			canvas.draw_colored_polygon(outline, tint)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -26), Vector2(0, 26), Vector2(-19, 6), Vector2(-21, -18)]), tint.lightened(0.25))
			outline.append(outline[0])
			canvas.draw_polyline(outline, shine, 2.5)
		"speed":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8, -22), Vector2(8, -22), Vector2(8, 2), Vector2(25, 9), Vector2(26, 18), Vector2(-9, 18)]), tint)
			canvas.draw_rect(Rect2(-10, 18, 37, 5), shine)
			canvas.draw_rect(Rect2(-10, -25, 20, 5), shine)
			for i in 3: canvas.draw_colored_polygon(PackedVector2Array([Vector2(-7, -8 + i * 7), Vector2(-30 + i * 5, -18 + i * 8), Vector2(-8, -1 + i * 7)]), shine)
		"dash":
			for i in 3:
				var x = -24.0 + i * 16.0
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, -20), Vector2(x + 9, -20), Vector2(x + 23, 0), Vector2(x + 9, 20), Vector2(x, 20), Vector2(x + 13, 0)]), Color(tint.lerp(shine, i / 2.0), 0.45 + i * 0.275))
		"damage":
			for side in [-1.0, 1.0]:
				var along = Vector2(side, -1.0).normalized()
				var across = along.orthogonal()
				var hilt = -along * 15.0
				var metal = tint if side < 0.0 else shine
				canvas.draw_colored_polygon(PackedVector2Array([hilt + across * 5.0, along * 24.0 + across * 4.0, along * 34.0, along * 24.0 - across * 4.0, hilt - across * 5.0]), metal)
				canvas.draw_line(hilt, along * 26.0, metal.lightened(0.5), 1.5)
				canvas.draw_line(hilt + across * 11.0, hilt - across * 11.0, tint.darkened(0.25), 5.0)
				canvas.draw_line(hilt, hilt - along * 13.0, tint.darkened(0.45), 5.0)
