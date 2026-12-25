extends Area2D
# The flower gate between level 7 and the garden. Closed, it is only a great bud.

signal entered

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")

var is_open: bool = false
var _grown: float = 0.0
var _t: float = 0.0
var _used: bool = false

func _ready():
	z_index = 1
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(40, 80)
	col.position.y = -40
	add_child(col)

func open():
	is_open = true
	Sound.play("bloom")
	Burst.at(get_tree(), global_position + Vector2(0, -50), Color(0.6, 1.0, 0.6), 30, 240.0)

func _physics_process(_delta: float):
	if not is_open or _used or _grown < 1.0: return
	for body in get_overlapping_bodies():
		if body.health <= 0: continue
		_used = true
		body.invincible_timer = maxf(body.invincible_timer, 1.0)
		entered.emit()

func _process(delta: float):
	_t += delta
	if is_open: _grown = move_toward(_grown, 1.0, delta * 1.2)
	queue_redraw()

func _draw():
	var mid = Vector2(0, -48)
	draw_line(Vector2.ZERO, mid, Color(0.2, 0.5, 0.3), 9.0)
	for i in 12:
		var angle = i * TAU / 12.0 + sin(_t * 0.6) * 0.06
		var out = Vector2.from_angle(angle)
		var tip = mid + out * lerpf(20.0, 58.0, _grown)
		var side = out.orthogonal() * lerpf(7.0, 13.0, _grown)
		var root = mid + out * lerpf(2.0, 26.0, _grown)
		var petal = Color(0.3, 0.5, 0.35).lerp(Color(1.0, 0.6, 0.75) if i % 2 == 0 else Color(1.0, 0.8, 0.55), _grown)
		draw_colored_polygon(PackedVector2Array([root, root.lerp(tip, 0.5) + side, tip, root.lerp(tip, 0.5) - side]), petal)
	if _grown > 0.0:
		for i in 4:
			draw_circle(mid, (32.0 - i * 7.0) * _grown, Color(0.55, 0.95, 0.75).lerp(Color(1.0, 1.0, 0.85), i / 3.0))
		for i in 6:
			draw_circle(mid + Vector2.from_angle(_t * 1.5 + i * TAU / 6.0) * 22.0 * _grown, 2.5, Color(1, 1, 1, 0.9))
