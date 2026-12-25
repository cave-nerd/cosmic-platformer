extends Area2D
# A sleeping flower that a blade can wake. The three in level 7 want waking in order.

signal struck

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const COLORS = [Color(1.0, 0.6, 0.5), Color(1.0, 0.9, 0.45), Color(0.6, 0.85, 1.0)]

var order: int
var awake: bool = false
var _open: float = 0.0

func setup(number: int):
	order = number
	z_index = 1
	# A swing finds shots to deflect on this layer, and finds buds the same way.
	collision_layer = Layers.SHOT
	collision_mask = 0
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(38, 58)
	col.position.y = -29
	add_child(col)

func deflect():
	if awake: return
	set_awake(true)
	struck.emit()

func set_awake(on: bool):
	awake = on
	if on: Burst.at(get_tree(), global_position + Vector2(0, -46), COLORS[order], 14, 130.0)

func _process(delta: float):
	_open = move_toward(_open, 1.0 if awake else 0.0, delta * 3.0)
	queue_redraw()

func _draw():
	var head = Vector2(0, -44)
	var color = COLORS[order]
	draw_line(Vector2.ZERO, head, Color(0.45, 0.85, 0.5), 5.0)
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(side * 20, -20), Vector2(side * 6, -24)]), Color(0.5, 0.9, 0.55))
	draw_circle(head, 24.0 + 10.0 * _open, Color(color, 0.22 + 0.06 * _open))
	for i in 7:
		var angle = -PI / 2.0 + (i - 3) * lerpf(0.13, 0.62, _open)
		var tip = head + Vector2.from_angle(angle) * lerpf(20.0, 25.0, _open)
		var side = Vector2.from_angle(angle + PI / 2.0) * 6.0
		var middle = head.lerp(tip, 0.5)
		draw_colored_polygon(PackedVector2Array([head, middle + side, tip, middle - side]), color.darkened(0.12 * (1.0 - _open) + 0.06 * absf(i - 3)))
	draw_circle(head, 5.0 + 3.0 * _open, Color(1.0, 0.95, 0.7) if awake else Color(0.2, 0.45, 0.35))
