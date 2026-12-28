extends StaticBody2D
# A step of hot light. Its anvil heats it, and it only holds the player until it has cooled.

const HOLD = 9.0
# It shivers this long before it goes out.
const WARNING = 1.4
const HEIGHT = 14.0

var anvil: Node2D
var _width: float
var _left: float = 0.0
var _collision: CollisionShape2D

func setup(width: float):
	_width = width
	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	_collision.shape.size = Vector2(width, HEIGHT)
	_collision.position.y = HEIGHT / 2.0
	# So one that lights up around the player doesn't trap them.
	_collision.one_way_collision = true
	_collision.disabled = true
	add_child(_collision)

func heat():
	_left = HOLD
	_collision.set_deferred("disabled", false)

func is_hot(later: float = 0.0) -> bool:
	return _left > later

func _physics_process(delta: float) -> void:
	if not is_hot(): return
	_left -= delta
	queue_redraw()
	if is_hot(): return
	_collision.disabled = true
	Sound.play("cool")

func _draw() -> void:
	var half = _width / 2.0
	if not is_hot():
		# Where it will be.
		for i in 5:
			var x = -half + _width * (i + 0.2) / 5.0
			draw_line(Vector2(x, 2), Vector2(x + _width * 0.12, 2), Color(1.0, 0.6, 0.3, 0.4), 2.0)
		return
	var closing = not is_hot(WARNING)
	var share = _left / HOLD
	var shiver = sin(_left * 60.0) * 1.8 if closing else 0.0
	var color = Color(0.75, 0.16, 0.08).lerp(Color(1.0, 0.62, 0.15), minf(share * 2.0, 1.0)).lerp(Color(1.0, 0.97, 0.8), maxf(share * 2.0 - 1.0, 0.0))
	# The ends burn down as the time runs out, though the whole plate holds.
	var lit = half * lerpf(0.45, 1.0, minf(_left / WARNING, 1.0))
	draw_rect(Rect2(-half - 5.0, -5, _width + 10.0, HEIGHT + 10.0), Color(color, 0.14))
	draw_rect(Rect2(-half + shiver, 0, _width, HEIGHT), Color(color.darkened(0.55), 0.9))
	draw_rect(Rect2(-lit + shiver, 0, lit * 2.0, HEIGHT), color)
	draw_rect(Rect2(-lit + shiver, 0, lit * 2.0, 3), color.lightened(0.5))
