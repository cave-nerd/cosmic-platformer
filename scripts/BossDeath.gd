extends Node2D
# A few blasts of the boss's element, in time with the sound of its fall.

const BossEffects = preload("res://scripts/BossEffects.gd")
const BLASTS = 5
const EVERY = 0.16

var _element: Dictionary
var _size: Vector2
var _done: int = 0
var _t: float = 0.0

func setup(element: Dictionary, size: Vector2):
	_element = element
	_size = size

func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0: return
	_t = EVERY
	_done += 1
	var last = _done == BLASTS
	var spot = Vector2(0, -_size.y / 2.0) if last else Vector2(randf_range(-0.5, 0.5) * _size.x, -randf_range(0.1, 0.9) * _size.y)
	BossEffects.blast(get_tree(), global_position + spot, _element, 60 if last else 18, 420.0 if last else 200.0, 1.5 if last else 1.0)
	if last: queue_free()
