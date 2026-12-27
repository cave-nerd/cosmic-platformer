extends Area2D
# A column of rising air. It carries the player to its top and gives both jumps back.

const Layers = preload("res://scripts/Layers.gd")
const RISE = 290.0
const COLOR = Color(0.45, 0.85, 1.0)

var _size: Vector2
var _streaks: Array = []
var _t: float = 0.0
var _riding: bool = false

# The node sits at the middle of the top.
func setup(size: Vector2):
	_size = size
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = size
	col.position.y = size.y / 2.0
	add_child(col)
	for i in int(size.x * size.y / 2600.0) + 4:
		_streaks.append([randf_range(-0.46, 0.46) * size.x, randf(), randf_range(0.7, 1.3), randf_range(18.0, 46.0)])

func _physics_process(delta: float) -> void:
	var bodies = get_overlapping_bodies()
	# Weaker near the top, so the player hovers there.
	for body in bodies: body.lift(clampf((body.global_position.y - global_position.y) * 5.0, 0.0, RISE), delta)
	if not bodies.is_empty() and not _riding: Sound.play("updraft")
	_riding = not bodies.is_empty()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var half = _size.x / 2.0
	var clear = Color(COLOR, 0.0)
	var haze = Color(COLOR, 0.13)
	draw_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half, _size.y), Vector2(-half, _size.y)]), PackedColorArray([clear, clear, haze, haze]))
	for streak in _streaks:
		var way = fposmod(streak[1] + _t * RISE * streak[2] / _size.y, 1.0)
		var spot = Vector2(streak[0] + sin(_t * 1.5 + streak[1] * TAU) * 4.0, (1.0 - way) * _size.y)
		draw_line(spot, spot + Vector2(0, minf(streak[3], _size.y - spot.y)), Color(COLOR.lightened(0.4), 0.5 * sin(way * PI)), 2.0)
