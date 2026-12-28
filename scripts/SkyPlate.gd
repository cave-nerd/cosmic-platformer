extends StaticBody2D
# A slab of day or of night. They trade places with the first jump after standing on something.

const Sketch = preload("res://scripts/Sketch.gd")
const HEIGHT = 14.0
const DAY = Color(1.0, 0.84, 0.42)
const NIGHT = Color(0.55, 0.5, 1.0)

var _width: float
var _is_day: bool
var _solid: bool
var _shown: float
var _collision: CollisionShape2D

# Every level starts by day.
func setup(width: float, is_day: bool, player: Node):
	_width = width
	_is_day = is_day
	_solid = is_day
	_shown = 1.0 if is_day else 0.0
	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	_collision.shape.size = Vector2(width, HEIGHT)
	_collision.position.y = HEIGHT / 2.0
	# So one that arrives around the player doesn't trap them.
	_collision.one_way_collision = true
	_collision.disabled = not _solid
	add_child(_collision)
	player.jumped.connect(_turn)

func is_solid() -> bool:
	return _solid

func _turn():
	_solid = not _solid
	_collision.set_deferred("disabled", not _solid)
	set_process(true)

func _process(delta: float) -> void:
	var goal = 1.0 if _solid else 0.0
	_shown = move_toward(_shown, goal, delta * 8.0)
	queue_redraw()
	if _shown == goal: set_process(false)

func _draw() -> void:
	var pen = Sketch.new()
	var half = _width / 2.0
	var color = DAY if _is_day else NIGHT
	var faint = Color(color, 0.55)
	for i in 6:
		var x = -half + _width * (i + 0.15) / 6.0
		for y in [1.0, HEIGHT - 1.0]: pen.draw_line(Vector2(x, y), Vector2(x + _width * 0.11, y), faint, 2.0)
	for side in [-1.0, 1.0]: pen.draw_line(Vector2(side * half, 0), Vector2(side * half, HEIGHT), faint, 2.0)
	if _shown > 0.0:
		pen.draw_rect(Rect2(-half - 4.0, -4, _width + 8.0, HEIGHT + 8.0), Color(color, 0.13 * _shown))
		pen.draw_rect(Rect2(-half, 0, _width, HEIGHT), Color(color.darkened(0.35), _shown))
		pen.draw_rect(Rect2(-half, 0, _width, 5), Color(color.lightened(0.35), _shown))
	# A sun or a moon, so they can be told apart without the colours.
	var middle = Vector2(0, HEIGHT + 13.0)
	var mark = Color(color, lerpf(0.5, 1.0, _shown))
	if _is_day:
		pen.draw_circle(middle, 4.5, mark)
		for i in 8: pen.draw_line(middle + Vector2.from_angle(i * TAU / 8.0) * 6.5, middle + Vector2.from_angle(i * TAU / 8.0) * 9.5, mark, 2.0)
	else:
		var moon = PackedVector2Array()
		for i in 9: moon.append(middle + Vector2.from_angle(PI * 0.35 + i * PI * 1.3 / 8.0) * 8.0)
		for i in range(7, 0, -1): moon.append(middle + Vector2(3.5, -1.2) + Vector2.from_angle(PI * 0.35 + i * PI * 1.3 / 8.0) * 6.0)
		pen.draw_colored_polygon(moon, mark)
	pen.put_on(self)
