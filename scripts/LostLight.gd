extends Area2D
# One of Oru's lights. It drifts around its hiding place until found, then follows the player.

signal found

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")

var number: int
var leader: Node2D = null
var _home: Vector2
var _t: float = 0.0

func _ready():
	collision_layer = 0
	collision_mask = Layers.PLAYER
	z_index = 2
	_home = position
	_t = number * 2.1
	var col = CollisionShape2D.new()
	col.shape = CircleShape2D.new()
	col.shape.radius = 20
	add_child(col)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if leader: return
	leader = body
	Sound.play("light")
	Burst.at(get_tree(), global_position, Color(1.0, 0.95, 0.6), 16, 150.0)
	found.emit()

func _process(delta: float):
	_t += delta
	var target = _home + Vector2(cos(_t) * 14.0, sin(_t * 1.7) * 9.0)
	if leader:
		target = leader.global_position + Vector2(0, -44) + Vector2.from_angle(_t * 1.6 + number * TAU / 3.0) * Vector2(40, 22)
	position = position.lerp(target, minf(delta * 5.0, 1.0))
	queue_redraw()

func _draw():
	var pulse = 1.0 + sin(_t * 4.0) * 0.12
	for i in 3: draw_circle(Vector2.ZERO, (24.0 - i * 6.0) * pulse, Color(1.0, 0.92, 0.5, 0.16))
	draw_circle(Vector2.ZERO, 6.0, Color(1.0, 0.98, 0.8))
	for side in [-1.0, 1.0]:
		draw_line(Vector2.ZERO, Vector2(side * 11.0, -5.0 - sin(_t * 22.0) * 5.0), Color(1, 1, 1, 0.7), 2.0)
