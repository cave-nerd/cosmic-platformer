extends CanvasLayer
# Stars, a planet and two rows of distant ruins that drift slower than the level.

const TILE = 1600.0

class Row extends Node2D:
	var paint: Callable
	var drift: float
	func _draw():
		for i in 2:
			draw_set_transform(Vector2(i * TILE, 0))
			paint.call(self)

var _rows: Array[Row] = []
var _rng := RandomNumberGenerator.new()
var _theme: Dictionary
var _base_y: float

func setup(level: int, theme: Dictionary, start_y: float):
	layer = -10
	_rng.seed = level * 104729
	_theme = theme
	_base_y = start_y
	var sky = ColorRect.new()
	sky.color = theme["bg"]
	sky.size = Vector2(1152, 648)
	add_child(sky)
	_add_row(0.04, _stars())
	_add_row(0.10, _planet())
	_add_row(0.22, _ruins(150.0, 330.0, 0.13))
	_add_row(0.40, _ruins(70.0, 210.0, 0.21))

func _add_row(drift: float, paint: Callable):
	var row = Row.new()
	row.drift = drift
	row.paint = paint
	add_child(row)
	_rows.append(row)

func _process(_delta):
	var cam = get_viewport().get_camera_2d()
	if cam == null: return
	var center = cam.get_screen_center_position()
	for row in _rows:
		row.position.x = -fposmod(center.x * row.drift, TILE)
		row.position.y = clampf((_base_y - center.y) * row.drift * 0.5, -120.0, 160.0)

func _stars() -> Callable:
	var stars = []
	for i in 150:
		stars.append([Vector2(_rng.randf() * TILE, _rng.randf_range(-160.0, 640.0)), _rng.randf_range(0.6, 1.9), _rng.randf_range(0.15, 0.7)])
	return func(row):
		for star in stars: row.draw_circle(star[0], star[1], Color(0.8, 0.85, 1.0, star[2]))

func _planet() -> Callable:
	var spot = Vector2(_rng.randf_range(300.0, 1300.0), _rng.randf_range(110.0, 240.0))
	var radius = _rng.randf_range(45.0, 100.0)
	var color = _theme["bg"].lerp(_theme["peak"], 0.4)
	var ringed = _rng.randf() < 0.5
	return func(row):
		for i in 5: row.draw_circle(spot, radius + 12.0 * (5 - i), Color(_theme["peak"], 0.025))
		row.draw_circle(spot, radius, color)
		row.draw_circle(spot + Vector2(radius, -radius) * 0.18, radius * 0.78, color.lightened(0.07))
		if ringed:
			row.draw_line(spot + Vector2(-radius * 1.7, radius * 0.4), spot + Vector2(radius * 1.7, -radius * 0.4), Color(_theme["accent"], 0.35), 5.0)

func _ruins(low: float, high: float, strength: float) -> Callable:
	var color = _theme["bg"].lerp(Color(_theme["peak"], 1.0), strength)
	var gap_color = _theme["bg"].lerp(Color(_theme["peak"], 1.0), strength * 0.45)
	var shapes = []
	var x = 0.0
	while x < TILE - 170.0:
		var w = _rng.randf_range(50.0, 130.0)
		shapes.append([x, w, _rng.randf_range(low, high), _rng.randi_range(0, 3)])
		x += w + _rng.randf_range(10.0, 120.0)
	return func(row):
		for shape in shapes:
			var left = shape[0]
			var w = shape[1]
			var top = 648.0 - shape[2]
			row.draw_rect(Rect2(left, top, w, 900), color)
			match shape[3]:
				0: row.draw_colored_polygon(PackedVector2Array([Vector2(left - 8, top), Vector2(left + w / 2.0, top - w * 0.7), Vector2(left + w + 8, top)]), color)
				1: row.draw_colored_polygon(PackedVector2Array([Vector2(left, top), Vector2(left + w * 0.3, top - 34), Vector2(left + w * 0.5, top - 10), Vector2(left + w * 0.8, top - 26), Vector2(left + w, top)]), color)
				2: row.draw_circle(Vector2(left + w / 2.0, top), w / 2.0, color)
				3: row.draw_rect(Rect2(left - 8, top, w + 16, 14), color)
			row.draw_circle(Vector2(left + w / 2.0, top + 50), w * 0.16, gap_color)
			row.draw_rect(Rect2(left + w * 0.34, top + 50, w * 0.32, 40), gap_color)
