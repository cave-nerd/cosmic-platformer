extends StaticBody2D
# A flower that opens and closes to a slow beat. Only the open flower can be stood on.

const CYCLE = 5.0
const OPEN = 3.4
# It swells this long before opening, and shivers and curls up this long before closing.
const WARNING = 0.6
const HEIGHT = 18.0
const PETALS = [Color(1.0, 0.45, 0.75), Color(0.85, 0.5, 1.0), Color(1.0, 0.65, 0.55)]

var _width: float = 120.0
var _t: float = 0.0
var _spread: float = 0.0
var _was_still: bool = false
var _was_closing: bool = false
var _color: Color
var _collision: CollisionShape2D

# `delay` counts in quarters of the cycle.
func setup(width: float, delay: float):
	_width = width
	_t = -delay * CYCLE / 4.0
	_color = PETALS[posmod(int(delay), PETALS.size())]
	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	_collision.shape.size = Vector2(width, HEIGHT)
	_collision.position.y = HEIGHT / 2.0
	# So a flower that opens around the player doesn't trap them.
	_collision.one_way_collision = true
	_collision.disabled = not is_open()
	_spread = 1.0 if is_open() else 0.0
	add_child(_collision)

func is_open(later: float = 0.0) -> bool:
	return fposmod(_t + later, CYCLE) < OPEN

func _physics_process(delta: float) -> void:
	_t += delta
	if _collision.disabled == is_open(): _collision.disabled = not is_open()
	var closing = is_closing()
	if closing and not _was_closing and _carries_player(): Sound.play("rustle")
	_was_closing = closing

func is_closing() -> bool:
	return is_open() and not is_open(WARNING)

func _carries_player() -> bool:
	var player = get_node("/root/World/Player")
	# The feet are 7 above the player's position.
	var away = player.global_position - Vector2(0, 7) - global_position
	return player.is_on_floor() and absf(away.x) < _width / 2.0 + 14.0 and absf(away.y) < 6.0

func _process(delta: float) -> void:
	var goal = 1.0 if is_open() else 0.0
	# Only drawn again while it moves or gives warning.
	var still = _spread == goal and is_open() == is_open(WARNING)
	_spread = move_toward(_spread, goal, delta * 7.0)
	if not still or not _was_still: queue_redraw()
	_was_still = still

func _draw() -> void:
	var leaf = Color(0.25, 0.6, 0.4)
	draw_polyline(PackedVector2Array([Vector2(0, 10), Vector2(5, 40), Vector2(-4, 72), Vector2(2, 100)]), leaf.darkened(0.2), 5.0)
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(0, 50), Vector2(side * 26, 34), Vector2(side * 12, 56)]), leaf)
	var closing = is_closing()
	var swelling = not is_open() and is_open(WARNING)
	var shiver = sin(_t * 60.0) * 1.6 if closing else 0.0
	var half = lerpf(13.0, _width / 2.0, _spread) + (4.0 + sin(_t * 18.0) * 2.0 if swelling else 0.0)
	var color = _color.lerp(Color.WHITE, 0.35) if closing else _color
	if not is_open(): color = color.darkened(0.15 if swelling else 0.4)
	# The outer petals rise first, quickly at the start so it shows from the corner of an eye.
	var curl = 0.0
	if closing: curl = minf((WARNING - OPEN + fposmod(_t, CYCLE)) * 6.0, 1.0)
	elif not is_open(): curl = _spread
	# Closed the petals stand up, open they lie flat with their tips on the edges.
	for i in 7:
		var place = (i - 3) / 3.0
		var tip = Vector2(place * half + shiver, lerpf(-34.0 + absf(place) * 14.0, 2.0, _spread) - 20.0 * curl * place * place)
		var root = Vector2(place * half * 0.35, 16.0)
		var wide = lerpf(5.0, half * 0.24, _spread)
		draw_colored_polygon(PackedVector2Array([root, tip + Vector2(-wide, 5.0), tip, tip + Vector2(wide, 5.0)]), color.darkened(0.09 * absf(i - 3)))
	if _spread > 0.5:
		var flat = half * (1.0 - 0.45 * curl)
		draw_rect(Rect2(-flat + shiver, 0, flat * 2.0, 5), color.lightened(0.25))
		draw_circle(Vector2(shiver, 5), 7.0, Color(1.0, 0.9, 0.5))
	draw_colored_polygon(PackedVector2Array([Vector2(-half * 0.4, 13), Vector2(half * 0.4, 13), Vector2(5, 25), Vector2(-5, 25)]), leaf)
