extends Node2D
# The visible part of a melee swing: a blade sweeping through a fading arc.

const Art = preload("res://scripts/Art.gd")
const SWEEP = 2.2

var _reach: float
var _time: float
var _color: Color
var _facing: float
var _age: float = 0.0
var _blade: Sprite2D

func setup(reach: float, seconds: float, color: Color, facing: float):
	_reach = reach
	_time = seconds
	_color = color
	_facing = facing
	_blade = Art.centered(Art.DAGGER, reach * 0.8)
	add_child(_blade)
	_process(0.0)

func _process(delta: float):
	_age += delta
	if _age >= _time * 1.6:
		queue_free()
		return
	var angle = _angle()
	_blade.position = _point(angle, _reach * 0.62)
	# The picture points up and to the right.
	_blade.rotation = _blade.position.angle() + PI / 4.0
	_blade.modulate.a = 1.0 - maxf(_age - _time, 0.0) / (_time * 0.6)
	queue_redraw()

func _angle() -> float:
	return -SWEEP / 2.0 + SWEEP * minf(_age / _time, 1.0)

func _point(angle: float, distance: float) -> Vector2:
	return Vector2(cos(angle) * _facing, sin(angle)) * distance

func _draw():
	if _age < 0.01: return
	var fade = 1.0 - _age / (_time * 1.6)
	var tip = _angle()
	var outer = PackedVector2Array()
	var inner = PackedVector2Array()
	for i in 13:
		var share = i / 12.0
		var angle = lerpf(-SWEEP / 2.0, tip, share)
		outer.append(_point(angle, _reach))
		inner.append(_point(angle, _reach * (1.0 - 0.45 * share)))
	for i in range(1, 12):
		draw_colored_polygon(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]), Color(_color, 0.75 * fade * (i + 1) / 12.0))
	draw_polyline(outer, Color(1, 1, 1, 0.9 * fade), 2.0)
