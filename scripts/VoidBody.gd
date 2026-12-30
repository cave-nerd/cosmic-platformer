extends "res://scripts/PlayerBody.gd"
# The Void on its feet, in borrowed boots. It moves and holds things exactly as the player does.

const RIM = Color(0.62, 0.57, 1.0)
const RIM_GOLD = Color(1.0, 0.82, 0.38)
const DARK = Color(0.07, 0.055, 0.17)
const HEM = 11

var _cloak := Node2D.new()
var _rim: Color = RIM
var _specks: Array = []
# How far the hem trails behind.
var _trail := Vector2.ZERO
var _spread: float = 0.0

func _init():
	super()
	for piece in _suit: piece._shape.hide()
	var rng = RandomNumberGenerator.new()
	rng.seed = 50
	for i in 16: _specks.append([Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(0.1, 0.9)), rng.randf_range(0.5, 1.1), rng.randf() * TAU])
	_cloak.draw.connect(_draw_cloak)
	add_child(_cloak)
	move_child(_cloak, 0)

func turn_gold():
	_rim = RIM_GOLD

func is_gold() -> bool:
	return _rim == RIM_GOLD

func pack() -> Vector2:
	return global_transform * Vector2(-9, -26)

func animate(delta: float, speed: Vector2, on_floor: bool, sliding: bool, dashing: bool, hanging: bool = false):
	super(delta, speed, on_floor, sliding, dashing, hanging)
	_cloak.scale.y = 0.78 if sitting else 1.0
	# Falling no faster than it glides, it spreads its cloak.
	var gliding = not on_floor and not hanging and not sliding and speed.y > 60.0 and speed.y < 110.0
	_spread = move_toward(_spread, 1.0 if gliding else 0.0, delta * 6.0)
	var goal = Vector2(-minf(absf(speed.x) / 240.0, 2.0) * 9.0, clampf(-speed.y / 400.0, -1.2, 1.0) * 7.0)
	_trail = _trail.lerp(goal, 1.0 - exp(-10.0 * delta))
	_cloak.queue_redraw()

func _draw_cloak():
	var breath = sin(_t * 2.4) * 0.8
	var lean = _pose[0] * 18.0
	var neck = Vector2(lean, -41.0 + breath)
	var head = neck + Vector2(2.0 + lean * 0.3, -9.0)
	for side in [-1.0, 1.0]:
		var foot = Vector2(side * 6.0 + sin(_run * TAU) * side * 9.0, -2.0)
		_cloak.draw_line(foot + Vector2(-3, 0), foot + Vector2(5, 0), _rim.darkened(0.25), 4.0)
	var outline = PackedVector2Array([neck + Vector2(-7, 1), neck + Vector2(7, 1), Vector2(14.0 + lean * 0.4, -20)])
	for i in HEM:
		var share = i / (HEM - 1.0)
		# The back of the hem lags the most.
		var x = lerpf(15.0, -16.0, share) * (1.0 + _spread * 0.9)
		var spot = Vector2(x, -5.0 - _spread * (3.0 + absf(share - 0.5) * 16.0) + sin(_t * 5.0 + i * 1.3) * 1.6) + _trail * share
		# Above the elbows the outline would cross itself.
		outline.append(Vector2(spot.x, maxf(spot.y, -17.0)))
	outline.append(Vector2(-14.0 + lean * 0.4, -20) + _trail * 0.4)
	_cloak.draw_colored_polygon(outline, DARK)
	outline.append(outline[0])
	_cloak.draw_polyline(outline, _rim, 2.0)
	for speck in _specks:
		var half = lerpf(6.0, 13.0, speck[0].y)
		var spot = Vector2(speck[0].x * half, lerpf(-38.0, -9.0, speck[0].y)) + _trail * speck[0].y * 0.4
		_cloak.draw_circle(spot, speck[1], Color(0.85, 0.88, 1.0, 0.5 + 0.4 * sin(_t * 1.4 + speck[2])))
	if _swing <= 0.0 or not holds_blade():
		_cloak.draw_line(neck + Vector2(3, 8), _cloak.to_local(_hand.global_position), _rim, 3.0)
	_cloak.draw_circle(head, 11.0, _rim)
	_cloak.draw_circle(head, 9.2, DARK)
	var lid = 0.4 if fposmod(_t, 4.6) < 0.16 else 1.9
	for side in [-1.0, 1.0]:
		var eye = head + Vector2(3.0 + side * 3.4, 0.5)
		_cloak.draw_circle(eye, 3.4, Color(0.8, 0.85, 1.0, 0.25))
		_cloak.draw_circle(eye, lid, Color(0.95, 0.97, 1.0))
