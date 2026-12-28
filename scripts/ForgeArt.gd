extends "res://scripts/GardenArt.gd"
# Drawn scenery for the forge. The origin is the top centre of the thing drawn.

const IRON = Color(0.33, 0.27, 0.28)
const RUST = Color(0.52, 0.27, 0.15)
const FIRE = Color(1.0, 0.55, 0.12)

func _ready():
	set_process(kind in ["melt", "sun"])

func _rivets(y: float, gap: float):
	var half = size.x / 2.0
	var count = maxi(int(size.x / gap), 1)
	for i in count: _pen.draw_circle(Vector2(-half + size.x * (i + 0.5) / count, y), 2.0, IRON.lightened(0.35))

# A platform: a beam with braces under it.
func _draw_girder():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, 11), IRON)
	_pen.draw_rect(Rect2(-half, 0, size.x, 3), RUST.lightened(0.25))
	_pen.draw_rect(Rect2(-half + 8, 19, size.x - 16, 5), IRON.darkened(0.3))
	var braces = maxi(int(size.x / 26.0), 2)
	for i in braces:
		var x = -half + 8.0 + (size.x - 16.0) * i / braces
		var next = x + (size.x - 16.0) / braces
		_pen.draw_line(Vector2(x, 11), Vector2((x + next) / 2.0, 20), IRON.darkened(0.15), 3.0)
		_pen.draw_line(Vector2((x + next) / 2.0, 20), Vector2(next, 11), IRON.darkened(0.15), 3.0)
	_rivets(7.0, 22.0)

# A platform that moves, with warning stripes.
func _draw_hoist():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, 16), IRON.lightened(0.05))
	for i in int(size.x / 26.0):
		var x = -half + 6.0 + i * 26.0
		_pen.draw_colored_polygon(PackedVector2Array([Vector2(x + 7, 4), Vector2(x + 18, 4), Vector2(x + 11, 13), Vector2(x, 13)]), Color(0.95, 0.7, 0.2))
	_pen.draw_rect(Rect2(-half, 0, size.x, 3), IRON.lightened(0.4))

# The edge of solid ground.
func _draw_plating():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, 14), IRON)
	_pen.draw_rect(Rect2(-half, 0, size.x, 4), RUST.lightened(0.2))
	var x = -half + 64.0
	while x < half - 20.0:
		_pen.draw_rect(Rect2(x, 4, 2, 10), IRON.darkened(0.45))
		x += 64.0
	_rivets(9.0, 32.0)

func _draw_stack():
	var half = size.x / 2.0
	var brick = Color(0.26, 0.14, 0.12)
	_pen.draw_colored_polygon(PackedVector2Array([Vector2(-half * 0.72, 0), Vector2(half * 0.72, 0), Vector2(half, size.y), Vector2(-half, size.y)]), brick)
	_pen.draw_rect(Rect2(-half * 0.85, -14, half * 1.7, 20), brick.lightened(0.12))
	_pen.draw_rect(Rect2(-half * 0.6, -18, half * 1.2, 5), FIRE)
	for i in int(size.y / 34.0):
		var y = 26.0 + i * 34.0
		var wide = half * lerpf(0.72, 1.0, y / size.y)
		_pen.draw_line(Vector2(-wide, y), Vector2(wide, y), brick.darkened(0.25), 2.0)
		var shift = wide * (0.3 if i % 2 else -0.3)
		_pen.draw_line(Vector2(shift, y), Vector2(shift, minf(y + 34.0, size.y)), brick.darkened(0.25), 2.0)

func _draw_furnace():
	var half = size.x / 2.0
	var wall = Color(0.22, 0.15, 0.16)
	_pen.draw_colored_polygon(PackedVector2Array([Vector2(-half, size.y), Vector2(-half, 30), Vector2(-half * 0.6, 0), Vector2(half * 0.6, 0), Vector2(half, 30), Vector2(half, size.y)]), wall)
	var middle = Vector2(0, size.y * 0.58)
	var mouth = minf(half * 0.55, size.y * 0.3)
	_pen.draw_circle(middle, mouth + 9.0, wall.lightened(0.16))
	for i in 4: _pen.draw_circle(middle, mouth * (1.0 - i * 0.2), Color(0.55, 0.14, 0.04).lerp(Color(1.0, 0.85, 0.4), i / 3.0))
	for i in range(-2, 3):
		var x = mouth * 0.38 * i
		var tall = sqrt(maxf(mouth * mouth - x * x, 0.0))
		_pen.draw_line(middle + Vector2(x, -tall), middle + Vector2(x, tall), wall, 4.0)

func _draw_chain():
	for i in int(size.y / 14.0):
		var y = i * 14.0
		if i % 2: _pen.draw_line(Vector2(0, y - 2), Vector2(0, y + 14), IRON.lightened(0.1), 3.0)
		else:
			for side in [-4.0, 4.0]: _pen.draw_line(Vector2(side, y), Vector2(side, y + 12), IRON, 2.5)
	_pen.draw_colored_polygon(PackedVector2Array([Vector2(-3, size.y), Vector2(3, size.y), Vector2(3, size.y + 14), Vector2(-12, size.y + 14), Vector2(-12, size.y + 6), Vector2(-3, size.y + 8)]), IRON.lightened(0.15))

# Molten metal, where the gardens have water.
func _draw_melt():
	var half = size.x / 2.0
	for i in 4: _pen.draw_rect(Rect2(-half, 6.0 - i * 9.0, size.x, 12), Color(1.0, 0.45, 0.1, 0.10 - i * 0.02))
	_pen.draw_rect(Rect2(-half, 6, size.x, size.y), Color(0.80, 0.25, 0.05))
	var crest = PackedVector2Array()
	for i in int(size.x / 16.0) + 1: crest.append(Vector2(-half + i * 16.0, 6.0 + sin(_t * 1.1 + i * 0.6) * 2.5))
	_pen.draw_polyline(crest, Color(1.0, 0.85, 0.4), 5.0)
	for i in 9:
		var x = -half + fposmod(_rng.randf() * size.x + _t * 7.0, size.x - 70.0)
		var y = _rng.randf_range(22.0, 90.0)
		_pen.draw_line(Vector2(x, y), Vector2(x + 60.0, y), Color(0.45, 0.12, 0.05, 0.8), 4.0)

# The sun they never finished: half a shell of plates around a fire that won't catch.
func _draw_sun():
	var radius = size.x / 2.0
	var middle = Vector2(0, radius)
	var pulse = 0.5 + 0.5 * sin(_t * 0.9)
	for i in 5: _pen.draw_circle(middle, radius * (0.95 - i * 0.13), Color(1.0, 0.45, 0.1, 0.05 + 0.03 * pulse))
	_pen.draw_circle(middle, radius * (0.30 + 0.03 * pulse), Color(0.62, 0.22, 0.08))
	_pen.draw_circle(middle, radius * 0.22, Color(0.42, 0.12, 0.07))
	for i in 16:
		# What is missing is missing at the top right.
		if i in [12, 13, 14]: continue
		var from = i * TAU / 16.0 + 0.03
		var to = (i + 1) * TAU / 16.0 - 0.03
		var plate = PackedVector2Array([middle + Vector2.from_angle(from) * radius, middle + Vector2.from_angle((from + to) / 2.0) * radius * 1.02, middle + Vector2.from_angle(to) * radius, middle + Vector2.from_angle(to) * radius * 0.86, middle + Vector2.from_angle(from) * radius * 0.86])
		_pen.draw_colored_polygon(plate, RUST.darkened(0.35 + 0.08 * (i % 3)))
		if i % 2 == 0: _pen.draw_line(middle + Vector2.from_angle(from) * radius * 0.86, middle + Vector2.from_angle(from) * radius * 0.34, IRON.darkened(0.2), 5.0)
