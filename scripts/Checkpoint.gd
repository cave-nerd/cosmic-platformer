extends Area2D

const Layers = preload("res://scripts/Layers.gd")

signal reached

var lit: bool = false
var reach: float = 900.0
var _t: float = 0.0

func _ready():
	z_index = -1
	collision_layer = 0
	collision_mask = Layers.PLAYER
	# Tall enough that jumping over the flag still counts.
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(40, reach)
	col.position.y = -reach / 2.0
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta):
	if lit:
		_t += delta
		queue_redraw()

func _draw():
	var color = Color(0.4, 1.0, 0.8) if lit else Color(0.45, 0.45, 0.6)
	draw_rect(Rect2(-14, -6, 28, 6), Color(0.3, 0.3, 0.42))
	draw_rect(Rect2(-2, -72, 4, 68), Color(0.6, 0.6, 0.75))
	var tip = 32.0 + sin(_t * 5.0) * 4.0
	draw_colored_polygon(PackedVector2Array([Vector2(2, -72), Vector2(tip, -60), Vector2(2, -46)]), color)
	if lit:
		draw_circle(Vector2(0, -74), 10.0 + sin(_t * 3.0) * 2.0, Color(color, 0.3))
	draw_circle(Vector2(0, -74), 5.0, color)

func _on_body_entered(_body):
	if lit: return
	lit = true
	queue_redraw()
	reached.emit()
