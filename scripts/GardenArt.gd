extends Node2D
# Drawn scenery for the gardens. The origin is the top centre of the thing drawn.

const Sketch = preload("res://scripts/Sketch.gd")
const LEAF = Color(0.30, 0.66, 0.30)
const MOSS = Color(0.42, 0.74, 0.32)
const SOIL = Color(0.36, 0.25, 0.18)
const PETALS = [Color(1.0, 0.55, 0.65), Color(1.0, 0.85, 0.4), Color(0.75, 0.6, 1.0), Color(1.0, 1.0, 0.95)]

var kind: String
var size: Vector2
var _rng := RandomNumberGenerator.new()
var _t: float = 0.0
# What moves is drawn directly, the rest as one sketch.
var _pen

func setup(what: String, extent: Vector2):
	kind = what
	size = extent
	return self

# Not in setup: entering the tree switches processing on.
func _ready():
	set_process(kind in ["water", "waterfall"])

func _process(delta: float):
	_t += delta
	queue_redraw()

func _draw():
	_rng.seed = int(size.x * 31.0 + size.y) + kind.hash()
	_pen = self if is_processing() else Sketch.new()
	call("_draw_" + kind)
	if _pen != self: _pen.put_on(self)
	_pen = null

func _draw_ground():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, size.y), SOIL)
	for i in int(size.x * size.y / 5000.0):
		var spot = Vector2(_rng.randf_range(-half + 12.0, half - 12.0), _rng.randf_range(34.0, size.y - 8.0))
		_pen.draw_circle(spot, _rng.randf_range(3.0, 8.0), SOIL.lightened(_rng.randf_range(0.05, 0.16)))
	_draw_grass()

func _draw_grass():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, 14), MOSS.darkened(0.15))
	_pen.draw_rect(Rect2(-half, 0, size.x, 6), MOSS)
	var x = -half
	while x < half:
		_pen.draw_colored_polygon(PackedVector2Array([Vector2(x, 13), Vector2(x + 6, 13 + _rng.randf_range(6.0, 17.0)), Vector2(x + 12, 13)]), MOSS.darkened(0.15))
		var lean = _rng.randf_range(-4.0, 4.0)
		_pen.draw_line(Vector2(x + 4, 1), Vector2(x + 4 + lean, -_rng.randf_range(5.0, 13.0)), MOSS.lightened(0.1), 2.0)
		if _rng.randf() < 0.13: _flower(Vector2(x, 0), _rng.randf_range(12.0, 26.0))
		x += 11.0

func _flower(foot: Vector2, height: float):
	var head = foot + Vector2(_rng.randf_range(-3.0, 3.0), -height)
	var petal = PETALS[_rng.randi() % PETALS.size()]
	_pen.draw_line(foot, head, LEAF.darkened(0.2), 2.0)
	for i in 5: _pen.draw_circle(head + Vector2.from_angle(i * TAU / 5.0) * 3.6, 3.0, petal)
	_pen.draw_circle(head, 2.4, Color(1.0, 0.8, 0.3))

func _draw_moss():
	var half = size.x / 2.0
	var stone = Color(0.55, 0.55, 0.48)
	_pen.draw_colored_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half - 8, 14), Vector2(half * 0.4, 25), Vector2(-half * 0.5, 22), Vector2(-half + 9, 13)]), stone)
	_pen.draw_rect(Rect2(-half, 0, size.x, 7), MOSS)
	for i in int(size.x / 16.0):
		var x = -half + 8.0 + i * 16.0
		_pen.draw_line(Vector2(x, 6), Vector2(x + _rng.randf_range(-4.0, 4.0), _rng.randf_range(16.0, 46.0)), LEAF.darkened(0.15), 2.0)
	if size.x > 100.0: _flower(Vector2(-half + 16.0, 0), 16.0)

func _draw_leaf():
	var half = size.x / 2.0
	var top = PackedVector2Array()
	var bottom = PackedVector2Array()
	for i in 13:
		var share = i / 12.0
		top.append(Vector2(-half + size.x * share, 0))
		bottom.append(Vector2(half - size.x * share, 3.0 + sin(PI * share) * 15.0))
	_pen.draw_colored_polygon(top + bottom, LEAF)
	_pen.draw_line(Vector2(-half, 1), Vector2(half, 1), LEAF.lightened(0.35), 3.0)
	for i in range(1, 7):
		var x = -half + size.x * i / 7.0
		_pen.draw_line(Vector2(x, 2), Vector2(x + 7, 12), LEAF.darkened(0.25), 1.5)

func _draw_mushroom():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-9, -14, 18, 15), Color(0.95, 0.9, 0.8))
	var cap = PackedVector2Array()
	for i in 13: cap.append(Vector2(-cos(PI * i / 12.0) * (half + 5.0), -9.0 - sin(PI * i / 12.0) * 24.0))
	_pen.draw_colored_polygon(cap, Color(0.93, 0.36, 0.42))
	for spot in [Vector2(-half * 0.5, -21), Vector2(2, -27), Vector2(half * 0.55, -19)]: _pen.draw_circle(spot, 4.5, Color(1.0, 0.93, 0.88))

func _draw_tree():
	var bark = Color(0.33, 0.27, 0.27)
	var half = size.x / 2.0
	_pen.draw_colored_polygon(PackedVector2Array([Vector2(-half * 0.5, 0), Vector2(half * 0.5, 0), Vector2(half * 0.65, size.y * 0.75), Vector2(half * 1.5, size.y), Vector2(-half * 1.5, size.y), Vector2(-half * 0.65, size.y * 0.75)]), bark)
	for i in 5:
		var x = -half * 0.35 + half * 0.17 * i
		_pen.draw_line(Vector2(x, 20), Vector2(x * 1.3, size.y - 30.0), bark.lightened(0.07), 3.0)
	# Dark leaves low and wide, lighter ones towards the top.
	for i in 60:
		var height = i / 59.0
		var spread = half * lerpf(3.4, 1.3, height)
		var spot = Vector2(_rng.randf_range(-spread, spread), lerpf(30.0, -170.0, height) + _rng.randf_range(-20.0, 20.0))
		_pen.draw_circle(spot, _rng.randf_range(40.0, 66.0) * maxf(half / 80.0, 1.0), Color(0.16, 0.40, 0.28).lightened(height * 0.16 + _rng.randf_range(0.0, 0.03)))

func _draw_waterfall():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 0, size.x, size.y), Color(0.62, 0.88, 0.95))
	for i in int(size.x / 9.0):
		var x = -half + 4.0 + i * 9.0
		var y = fposmod(_t * _rng.randf_range(330.0, 480.0) + _rng.randf() * size.y, size.y)
		_pen.draw_line(Vector2(x, y), Vector2(x, minf(y + 110.0, size.y)), Color(1, 1, 1, 0.75), 3.0)
	for i in 9:
		_pen.draw_circle(Vector2(-half + size.x * i / 8.0, size.y - 4.0 + sin(_t * 7.0 + i) * 4.0), 13.0, Color(1, 1, 1, 0.8))

func _draw_water():
	var half = size.x / 2.0
	_pen.draw_rect(Rect2(-half, 6, size.x, size.y), Color(0.16, 0.52, 0.62))
	var crest = PackedVector2Array()
	for i in int(size.x / 16.0) + 1: crest.append(Vector2(-half + i * 16.0, 6.0 + sin(_t * 1.8 + i * 0.7) * 3.0))
	_pen.draw_polyline(crest, Color(0.75, 0.95, 0.97), 4.0)
	for i in 7:
		var x = -half + fposmod(_rng.randf() * size.x + _t * 12.0, size.x - 50.0)
		var y = _rng.randf_range(24.0, 90.0)
		_pen.draw_line(Vector2(x, y), Vector2(x + 40.0, y), Color(0.45, 0.78, 0.83, 0.7), 2.0)
