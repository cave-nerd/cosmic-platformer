extends CanvasLayer
# Stars, a planet and two rows of distant ruins that drift slower than the level.

const Sketch = preload("res://scripts/Sketch.gd")
const TILE = 1600.0

class Row extends Node2D:
	var paint: Callable
	var drift: float
	func _draw():
		var sketch = Sketch.new()
		paint.call(sketch)
		for i in 2:
			draw_set_transform(Vector2(i * TILE, 0))
			sketch.put_on(self)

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
	if GameManager.get_zone() == 3:
		# Gardens nobody has weeded, with petals on the wind.
		_add_row(0.18, _hills(440.0, 60.0, _shade(0.10)))
		_add_row(0.28, _forest(500.0, _shade(0.17)))
		_add_row(0.42, _forest(590.0, theme["bg"].lerp(Color(theme["accent"], 1.0), 0.2)))
		_drift_past(Color(1.0, 0.6, 0.85, 0.5), 34)
		return
	if GameManager.get_zone() == 4:
		# Chimneys to the horizon, all of them lit.
		_add_row(0.18, _foundry(210.0, 400.0, 0.12))
		_add_row(0.34, _foundry(110.0, 260.0, 0.20))
		_drift_past(Color(1.0, 0.6, 0.2, 0.6), 40, Vector2(3, -14))
		return
	if GameManager.get_zone() == 5:
		# Spires that stand on nothing but cloud.
		_add_row(0.02, _stars())
		_add_row(0.20, _ruins(150.0, 360.0, 0.10))
		_add_row(0.30, _hills(560.0, 26.0, _shade(0.17)))
		_add_row(0.44, _hills(610.0, 34.0, _shade(0.24)))
		_drift_past(Color(0.9, 0.92, 1.0, 0.5), 36, Vector2(-3, 2))
		return
	_add_row(0.22, _ruins(150.0, 330.0, 0.13))
	_add_row(0.40, _ruins(70.0, 210.0, 0.21))

func setup_garden(start_y: float):
	layer = -10
	_rng.seed = 7
	_base_y = start_y
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color(0.16, 0.45, 0.68), Color(0.45, 0.75, 0.82), Color(0.98, 0.85, 0.62)])
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	var sky = TextureRect.new()
	sky.texture = texture
	sky.size = Vector2(1152, 648)
	add_child(sky)
	_add_row(0.03, _sun_and_clouds())
	_add_row(0.10, _hills(430.0, 60.0, Color(0.46, 0.68, 0.70)))
	_add_row(0.20, _hills(500.0, 42.0, Color(0.33, 0.60, 0.50)))
	_add_row(0.36, _forest(560.0, Color(0.22, 0.48, 0.36)))
	_drift_past(Color(1.0, 1.0, 0.8, 0.65), 45)

func _shade(strength: float) -> Color:
	return _theme["bg"].lerp(Color(_theme["peak"], 1.0), strength)

func _drift_past(color: Color, amount: int, wind: Vector2 = Vector2(4, -3)):
	var pollen = CPUParticles2D.new()
	pollen.amount = amount
	pollen.lifetime = 9.0
	pollen.preprocess = 9.0
	pollen.position = Vector2(576, 324)
	pollen.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pollen.emission_rect_extents = Vector2(620, 340)
	pollen.gravity = wind
	pollen.initial_velocity_min = 4.0
	pollen.initial_velocity_max = 16.0
	pollen.spread = 180.0
	pollen.scale_amount_min = 1.5
	pollen.scale_amount_max = 3.5
	pollen.color = color
	add_child(pollen)

func _sun_and_clouds() -> Callable:
	var puffs = []
	for i in 9:
		var spot = Vector2(_rng.randf() * TILE, _rng.randf_range(40.0, 260.0))
		for j in 5: puffs.append([spot + Vector2(j * 30.0 - 60.0, _rng.randf_range(-10.0, 8.0)), _rng.randf_range(17.0, 32.0)])
	return func(row):
		for i in 5: row.draw_circle(Vector2(820, 170), 58.0 + i * 24.0, Color(1.0, 0.95, 0.7, 0.10))
		row.draw_circle(Vector2(820, 170), 54.0, Color(1.0, 0.97, 0.82))
		# A far ringed world, so the sky still says where this is.
		row.draw_circle(Vector2(330, 130), 40.0, Color(0.62, 0.80, 0.88))
		row.draw_line(Vector2(262, 150), Vector2(398, 110), Color(0.80, 0.90, 0.93), 4.0)
		for puff in puffs: row.draw_circle(puff[0], puff[1], Color(0.93, 0.97, 0.98))

func _hills(height: float, swell: float, color: Color) -> Callable:
	var edge = PackedVector2Array([Vector2(0, 1500)])
	var shift = _rng.randf() * TAU
	for i in 81:
		var turn = TAU * i / 80.0
		edge.append(Vector2(TILE * i / 80.0, height + sin(turn * 2.0 + shift) * swell + sin(turn * 5.0 + shift * 2.0) * swell * 0.35))
	edge.append(Vector2(TILE, 1500))
	return func(row): row.draw_colored_polygon(edge, color)

func _forest(height: float, color: Color) -> Callable:
	var crowns = []
	for i in 34: crowns.append([Vector2(TILE * (i + 0.5) / 34.0, height + _rng.randf_range(-55.0, 15.0)), _rng.randf_range(34.0, 60.0)])
	return func(row):
		for crown in crowns:
			row.draw_rect(Rect2(crown[0].x - 6.0, crown[0].y, 12, 200), color.darkened(0.25))
			row.draw_circle(crown[0], crown[1], color)
			row.draw_circle(crown[0] + Vector2(-10, -12), crown[1] * 0.6, color.lightened(0.06))
		row.draw_rect(Rect2(0, height + 40.0, TILE, 900), color)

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

func _foundry(low: float, high: float, strength: float) -> Callable:
	var color = _shade(strength)
	var fire = _shade(strength + 0.35)
	var shapes = []
	var x = 0.0
	while x < TILE - 190.0:
		var w = _rng.randf_range(90.0, 170.0)
		shapes.append([x, w, _rng.randf_range(low, high) * 0.55, _rng.randf_range(low, high), _rng.randf_range(0.2, 0.7)])
		x += w + _rng.randf_range(0.0, 50.0)
	return func(row):
		for shape in shapes:
			var left = shape[0]
			var w = shape[1]
			var roof = 648.0 - shape[2]
			var tip = 648.0 - shape[3]
			var flue = left + w * shape[4]
			row.draw_colored_polygon(PackedVector2Array([Vector2(flue - 9, tip), Vector2(flue + 9, tip), Vector2(flue + 16, 900), Vector2(flue - 16, 900)]), color)
			row.draw_rect(Rect2(flue - 12, tip - 5, 24, 8), color)
			row.draw_circle(Vector2(flue, tip - 6), 16.0, Color(fire, 0.16))
			row.draw_rect(Rect2(flue - 8, tip - 8, 16, 4), fire)
			# A roof like the teeth of a saw.
			row.draw_rect(Rect2(left, roof, w, 900), color)
			for i in 3: row.draw_colored_polygon(PackedVector2Array([Vector2(left + w * i / 3.0, roof + 1), Vector2(left + w * i / 3.0, roof - 24), Vector2(left + w * (i + 1) / 3.0, roof + 1)]), color)
			for i in 3: row.draw_rect(Rect2(left + w * (i + 0.3) / 3.0, roof + 26, w * 0.12, 14), Color(fire, 0.7))

func _ruins(low: float, high: float, strength: float) -> Callable:
	var color = _shade(strength)
	var gap_color = _shade(strength * 0.45)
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
