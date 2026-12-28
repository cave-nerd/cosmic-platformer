extends Node2D
# A vine that swings by itself. A player in the air who touches its end holds on until they jump or dash.
# The node sits where it hangs from.

const Sketch = preload("res://scripts/Sketch.gd")

const REACH = 0.75
const PERIOD = 2.6
# From the end of the vine down to the player's feet.
const GRIP = 64.0
const REST = 0.45
const LEAF = Color(0.36, 0.78, 0.42)

var _length: float
var _t: float = 0.0
var _rest: float = 0.0
var _player: Node2D

# `phase` counts in whole swings.
func setup(length: float, phase: float):
	_length = length
	_t = phase * PERIOD
	z_index = -1

static func swing(length: float) -> float:
	return sin(REACH) * length

func _angle(later: float = 0.0) -> float:
	return REACH * sin((_t + later) * TAU / PERIOD)

func _end(later: float = 0.0) -> Vector2:
	return Vector2.DOWN.rotated(-_angle(later)) * _length

# Where the feet of a player holding on are.
func feet(later: float = 0.0) -> Vector2:
	return global_position + _end(later) + Vector2(0, GRIP)

func speed() -> Vector2:
	return (feet(0.02) - feet()) / 0.02

func let_go():
	_player = null
	_rest = REST

func _physics_process(delta: float) -> void:
	_t += delta
	_rest -= delta
	if _player or _rest > 0.0: return
	var player = get_node("/root/World/Player")
	var middle = player.global_position + Vector2(0, -44)
	for share in [1.0, 0.86]:
		var away = global_position + _end() * share - middle
		if absf(away.x) < 34.0 and absf(away.y) < 50.0 and player.hold_vine(self):
			_player = player
			return

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	# As one sketch, since it is drawn again every frame.
	var sketch = Sketch.new()
	for i in 9:
		var spot = Vector2((i - 4) * 13.0, absf(i - 4) * 2.0 - 6.0)
		sketch.draw_circle(spot, 17.0 - absf(i - 4) * 2.0, LEAF.darkened(0.5 - 0.05 * (i % 3)))
	sketch.put_on(self)
	var line = PackedVector2Array()
	for i in 13:
		var share = i / 12.0
		# The end trails a little behind the rest.
		line.append(Vector2.DOWN.rotated(-lerpf(_angle(0.12), _angle(), share)) * _length * share)
	draw_polyline(line, LEAF.darkened(0.25), 6.0)
	draw_polyline(line, LEAF, 2.5)
	for i in range(2, 12):
		var side = Vector2(1.0 if i % 2 else -1.0, 0.5)
		draw_colored_polygon(PackedVector2Array([line[i], line[i] + side * 13.0 + Vector2(0, -5), line[i] + side * 11.0 + Vector2(0, 5)]), LEAF.darkened(0.1))
	draw_circle(line[-1], 15.0, Color(1.0, 0.75, 0.9, 0.22))
	for i in 5: draw_circle(line[-1] + Vector2.from_angle(i * TAU / 5.0 + _angle()) * 7.0, 5.0, Color(1.0, 0.6, 0.8))
	draw_circle(line[-1], 5.0, Color(1.0, 0.95, 0.65))
