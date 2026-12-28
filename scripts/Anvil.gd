extends StaticBody2D
# Any weapon can strike it. Its plates glow and hold the player until they have cooled.

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const IRON = Color(0.38, 0.36, 0.42)
const HOT = Color(1.0, 0.62, 0.2)

var plates: Array = []
var _glow: float = 0.0
var _t: float = 0.0

func _ready():
	# Swings and shots look for enemies, and only they touch it.
	collision_layer = Layers.ENEMY
	collision_mask = 0
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(44, 40)
	col.position.y = -20
	add_child(col)

func take_damage(_amount: int):
	for plate in plates: plate.heat()
	_glow = 1.0
	Sound.play("anvil")
	Burst.at(get_tree(), global_position + Vector2(0, -38), Color(1.0, 0.8, 0.35), 18, 200.0)

func knock_back(_push: float):
	pass

func _process(delta: float):
	_t += delta
	_glow = move_toward(_glow, 0.0, delta * 1.5)
	queue_redraw()

func _draw():
	# A soft pulse while its plates are cold.
	var waiting = plates.any(func(plate): return not plate.is_hot())
	if waiting: draw_circle(Vector2(0, -24), 34.0 + sin(_t * 3.0) * 3.0, Color(HOT, 0.10))
	var color = IRON.lerp(HOT, _glow * 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(18, 0), Vector2(8, -12), Vector2(9, -20), Vector2(-9, -20), Vector2(-8, -12)]), color.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(-30, -36), Vector2(20, -38), Vector2(20, -20), Vector2(-12, -20)]), color)
	draw_line(Vector2(-28, -36), Vector2(20, -38), color.lightened(0.35), 3.0)
	if waiting: draw_line(Vector2(-10, -37), Vector2(12, -38), Color(HOT, 0.6 + 0.4 * sin(_t * 3.0)), 3.0)
