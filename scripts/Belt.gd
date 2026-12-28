extends StaticBody2D
# A conveyor belt. It carries whoever stands on it, and drawn arrows show which way.

const Sketch = preload("res://scripts/Sketch.gd")
const HEIGHT = 18.0
const GAP = 26.0
const IRON = Color(0.27, 0.23, 0.25)
const ARROW = Color(1.0, 0.68, 0.22)

var _width: float
var _push: float
var _t: float = 0.0

# The node sits at the middle of the top. `push` is in pixels a second, to the right if positive.
func setup(width: float, push: float):
	_width = width
	_push = push
	constant_linear_velocity = Vector2(push, 0)
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(width, HEIGHT)
	col.position.y = HEIGHT / 2.0
	add_child(col)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# As one sketch, since it is drawn again every frame.
	var pen = Sketch.new()
	var half = _width / 2.0
	pen.draw_rect(Rect2(-half, 0, _width, HEIGHT), IRON)
	pen.draw_rect(Rect2(-half, 0, _width, 3), IRON.lightened(0.3))
	pen.draw_rect(Rect2(-half, HEIGHT - 3, _width, 3), IRON.darkened(0.35))
	var way = signf(_push)
	for i in ceili(_width / GAP) + 1:
		var x = -half + fposmod(i * GAP + _t * _push, ceilf(_width / GAP) * GAP)
		# Arrows fold away at the ends, where the belt turns under.
		var size = clampf(minf(x + half, half - x) / 8.0 - 1.0, 0.0, 1.0) * 4.5
		if size <= 0.0: continue
		for side in [-1.0, 1.0]:
			pen.draw_line(Vector2(x + way * size, 9), Vector2(x - way * size, 9 + side * size), ARROW, 2.5)
	for x in [-half + 8.0, half - 8.0]:
		pen.draw_circle(Vector2(x, 12), 9.0, IRON.lightened(0.12))
		var spoke = Vector2.from_angle(_t * _push / 9.0) * 7.0
		pen.draw_line(Vector2(x, 12) - spoke, Vector2(x, 12) + spoke, IRON.darkened(0.4), 2.5)
	pen.put_on(self)
