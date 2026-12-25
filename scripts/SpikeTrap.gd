extends Area2D

const Layers = preload("res://scripts/Layers.gd")
const BASE_COLOR: Color = Color(0.45, 0.45, 0.6)
const TIP_COLOR: Color = Color(0.85, 0.85, 0.95)
const TIP_W: float = 12.0
const TIP_H: float = 14.0

var _width: float = 48.0
var _height: float = 12.0

func configure(w: float, h: float) -> void:
	_width = w
	_height = h
	if is_node_ready():
		for child in get_children():
			child.queue_free()
		_build()

func _ready() -> void:
	collision_layer = Layers.SPIKE
	collision_mask = Layers.PLAYER
	_build()

func _build() -> void:
	var base = ColorRect.new()
	base.color = BASE_COLOR
	base.size = Vector2(_width, _height)
	base.position = Vector2(-_width / 2.0, -_height / 2.0)
	add_child(base)

	var count = int(_width / TIP_W)
	var step = _width / count
	for i in count:
		var tip = Polygon2D.new()
		tip.color = TIP_COLOR
		var x = -_width / 2.0 + step * i
		var y = -_height / 2.0
		tip.polygon = PackedVector2Array([Vector2(x, y), Vector2(x + step / 2.0, y - TIP_H), Vector2(x + step, y)])
		add_child(tip)

	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(_width - 6.0, _height + TIP_H - 4.0)
	col.position.y = -TIP_H / 2.0 + 2.0
	add_child(col)

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		body.take_damage(1, "spikes")
