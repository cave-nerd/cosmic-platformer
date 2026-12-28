extends Area2D
# A star that throws the player up again and gives both jumps and every dash back. Then it rests for a while.

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const Sketch = preload("res://scripts/Sketch.gd")
const RADIUS = 25.0
const FORCE = 540.0
const REST = 1.6
const COLOR = Color(1.0, 0.93, 0.62)

var rest: float = 0.0
var _t: float = randf() * TAU

func _ready():
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var col = CollisionShape2D.new()
	col.shape = CircleShape2D.new()
	col.shape.radius = RADIUS
	add_child(col)

func _physics_process(delta: float) -> void:
	rest = maxf(rest - delta, 0.0)
	if rest > 0.0: return
	for body in get_overlapping_bodies():
		if body.health <= 0: continue
		rest = REST
		body.catch_star(FORCE)
		Burst.at(get_tree(), global_position, COLOR, 14, 170.0)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var pen = Sketch.new()
	var awake = 1.0 - rest / REST
	var bob = Vector2(0, sin(_t * 1.8) * 3.0)
	var color = Color(COLOR, 1.0 if rest <= 0.0 else 0.25)
	if rest <= 0.0:
		for i in 3: pen.draw_circle(bob, 20.0 + i * 8.0 + sin(_t * 3.0) * 2.0, Color(COLOR, 0.08))
	for i in 5:
		var out = Vector2.from_angle(_t * 0.5 + i * TAU / 5.0) * lerpf(9.0, 21.0, awake)
		var side = out.orthogonal() * 0.32
		pen.draw_colored_polygon(PackedVector2Array([bob + out, bob + side, bob - out * 0.3, bob - side]), color)
	pen.draw_circle(bob, 6.0 * awake + 2.0, Color(1.0, 1.0, 0.95, color.a))
	pen.put_on(self)
