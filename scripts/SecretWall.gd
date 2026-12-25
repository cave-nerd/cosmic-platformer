extends Area2D
# Looks like stone, but the player can walk through it, and it fades to show what's behind.

const Art = preload("res://scripts/Art.gd")
const Layers = preload("res://scripts/Layers.gd")

var _crack: PackedVector2Array
var _size: Vector2
var _t: float = 0.0

func setup(size: Vector2, tint: Color, skin: CanvasItem = null):
	collision_layer = 0
	collision_mask = Layers.PLAYER
	z_index = 3
	var art = skin if skin else Art.tiles(Art.GROUND, size.x, 32.0, roundi(size.y / 32.0))
	art.position.y = -size.y / 2.0
	art.modulate = tint
	add_child(art)
	# Stone gets a hairline crack and a little dust, for anyone who looks closely.
	if not skin:
		art.show_behind_parent = true
		_size = size
		for i in 6: _crack.append(Vector2([4, -5, 3, -3, 6, 0][i], size.y * (i * 0.12 - 0.35)))
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = size
	add_child(col)

func _process(delta: float) -> void:
	if _crack.is_empty(): return
	_t += delta
	queue_redraw()

func _draw() -> void:
	if _crack.is_empty(): return
	draw_polyline(_crack, Color(0.0, 0.0, 0.05, 0.6), 2.0)
	for i in 3:
		var fall = fmod(_t * 0.22 + i / 3.0, 1.0)
		var spot = Vector2((i - 1) * _size.x * 0.28 + sin(_t + i * 2.0) * 5.0, (fall - 0.5) * _size.y)
		draw_circle(spot, 1.6, Color(0.85, 0.9, 1.0, 0.45 * sin(fall * PI)))

func _physics_process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 0.2 if has_overlapping_bodies() else 1.0, delta * 4.0)
