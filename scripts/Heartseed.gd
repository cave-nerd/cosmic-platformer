extends Node2D
# The seed that floats behind its owner. It turns grey once it has been used on a level.

var _player: Node2D
var _t: float = 0.0

func setup(player: Node2D):
	_player = player
	position = player.position
	z_index = 1

func _process(delta: float):
	_t += delta
	var target = _player.global_position + Vector2(-26.0 * _player._facing, -66.0 + sin(_t * 2.2) * 5.0)
	position = position.lerp(target, minf(delta * 7.0, 1.0))
	queue_redraw()

func _draw():
	var color = Color(0.45, 1.0, 0.55) if _player.seed_ready else Color(0.5, 0.5, 0.5)
	if _player.seed_ready:
		for i in 3: draw_circle(Vector2.ZERO, 17.0 - i * 4.0 + sin(_t * 3.0) * 1.5, Color(color, 0.13))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0)]), color)
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(side * 10, -15), Vector2(side * 3, -14)]), color.darkened(0.25))
