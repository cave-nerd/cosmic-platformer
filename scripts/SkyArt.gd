extends "res://scripts/GardenArt.gd"
# Drawn scenery for the sanctum above the sky. The origin is the top centre of the thing drawn.

const MARBLE = Color(0.62, 0.62, 0.74)
const GOLD = Color(0.92, 0.76, 0.38)
const STARS = Color(0.85, 0.9, 1.0)

func _ready():
	set_process(false)

# The edge of solid ground.
func _draw_marble():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, 14), MARBLE.darkened(0.25))
	_pen.draw_rect(Rect2(-half, 0, size.x, 4), MARBLE.lightened(0.3))
	_pen.draw_rect(Rect2(-half, 11, size.x, 3), GOLD.darkened(0.2))
	var x = -half + 72.0
	while x < half - 20.0:
		_pen.draw_rect(Rect2(x, 4, 2, 7), MARBLE.darkened(0.5))
		x += 72.0

func _draw_pillar():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half * 0.72, 16, half * 1.44, size.y - 28), MARBLE.darkened(0.3))
	for i in 4: _pen.draw_rect(Rect2(-half * 0.72 + half * 1.44 * (i + 0.35) / 4.0, 20, half * 0.12, size.y - 36), MARBLE.darkened(0.45))
	_pen.draw_rect(Rect2(-half, 0, size.x, 8), GOLD.darkened(0.15))
	_pen.draw_rect(Rect2(-half * 0.86, 8, half * 1.72, 9), MARBLE.darkened(0.1))
	_pen.draw_rect(Rect2(-half, size.y - 12, size.x, 12), MARBLE.darkened(0.15))

func _draw_arch():
	var half = size.x / 2.0
	var thick = 26.0
	var middle = Vector2(0, half)
	for side in [-1.0, 1.0]:
		_pen.draw_rect(Rect2(side * half - (thick if side > 0.0 else 0.0), half, thick, size.y - half), MARBLE.darkened(0.32))
		_pen.draw_rect(Rect2(side * (half - thick / 2.0) - thick * 0.7, size.y - 14, thick * 1.4, 14), MARBLE.darkened(0.15))
	for i in 13:
		var from = Vector2.from_angle(PI + i * PI / 13.0)
		var to = Vector2.from_angle(PI + (i + 1) * PI / 13.0)
		var color = GOLD.darkened(0.2) if i == 6 else MARBLE.darkened(0.26 + 0.08 * (i % 2))
		_pen.draw_colored_polygon(PackedVector2Array([middle + from * half, middle + to * half, middle + to * (half - thick), middle + from * (half - thick)]), color)

# One of nine, all facing the same way.
func _draw_chair():
	var half = size.x / 2.0
	var wood = MARBLE.darkened(0.2)
	_pen.draw_rect(Rect2(-half, 6, 7, size.y - 6), wood)
	_pen.draw_circle(Vector2(-half + 3.5, 4), 5.0, GOLD)
	_pen.draw_rect(Rect2(-half, 14, 5, size.y * 0.45), wood.lightened(0.15))
	_pen.draw_rect(Rect2(-half, size.y * 0.6, size.x, 7), wood.lightened(0.12))
	_pen.draw_rect(Rect2(half - 7, size.y * 0.6, 7, size.y * 0.4), wood.darkened(0.12))
	_pen.draw_rect(Rect2(half - 6, size.y * 0.38, 5, size.y * 0.24), wood.darkened(0.12))
	_pen.draw_rect(Rect2(-half, size.y * 0.38, size.x, 5), wood)

func _draw_cloud():
	var half = size.x / 2.0
	var count = int(size.x / 34.0) + 2
	for row in 2:
		for i in count:
			var x = lerpf(-half, half, (i + 0.5) / count) + _rng.randf_range(-9.0, 9.0)
			var rise = 1.0 - absf(x) / half
			var radius = size.y * (0.28 + 0.24 * rise) * _rng.randf_range(0.85, 1.1)
			_pen.draw_circle(Vector2(x, size.y * 0.62 - rise * size.y * 0.16 + row * size.y * 0.16), radius, Color(0.42, 0.42, 0.62).lightened(0.12 - row * 0.08))

# Somebody drawn in stars: a head, two arms, and a hand full of seeds.
func _draw_constellation():
	var points = [Vector2(0, 0.06), Vector2(0, 0.26), Vector2(-0.24, 0.40), Vector2(-0.40, 0.60), Vector2(0.24, 0.38), Vector2(0.44, 0.24), Vector2(-0.14, 0.72), Vector2(-0.20, 0.97), Vector2(0.16, 0.72), Vector2(0.24, 0.97)]
	var spots = points.map(func(p): return Vector2(p.x * size.x, p.y * size.y) + Vector2(_rng.randf_range(-0.03, 0.03) * size.x, 0))
	for pair in [[0, 1], [1, 2], [2, 3], [1, 4], [4, 5], [1, 6], [6, 7], [1, 8], [8, 9], [6, 8]]: _pen.draw_line(spots[pair[0]], spots[pair[1]], Color(STARS, 0.22), 2.0)
	for i in 5: spots.append(spots[5] + Vector2(0.05 + i * 0.035, 0.05 + i * i * 0.022) * size)
	for i in spots.size():
		var radius = 5.0 if i == 0 else _rng.randf_range(2.0, 3.6)
		_pen.draw_circle(spots[i], radius * 2.6, Color(STARS, 0.12))
		_pen.draw_circle(spots[i], radius, Color(STARS, 0.85))
