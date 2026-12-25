extends Node2D
# Grows where the Guardian of level 10 falls, if the player carries the Heartseed.

const PETAL = Color(1.0, 0.85, 0.4)
const LEAF = Color(0.45, 0.85, 0.5)

var _grown: float = 0.0

func _process(delta: float):
	_grown = move_toward(_grown, 1.0, delta * 0.7)
	queue_redraw()

func _draw():
	var head = Vector2(0, -46.0 * _grown)
	for i in 3: draw_circle(head, (18.0 + i * 12.0) * _grown, Color(PETAL, 0.1))
	draw_line(Vector2.ZERO, head, LEAF, 4.0)
	if _grown < 0.2: return
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([head * 0.2, head * 0.4 + Vector2(side * 18.0 * _grown, 0), head * 0.55]), LEAF)
	for i in 8:
		var out = Vector2.from_angle(i * TAU / 8.0) * 17.0 * _grown
		draw_circle(head + out * 0.65, 6.5 * _grown, PETAL.darkened(0.12 * (i % 2)))
	draw_circle(head, 6.0 * _grown, Color(1.0, 1.0, 0.9))
