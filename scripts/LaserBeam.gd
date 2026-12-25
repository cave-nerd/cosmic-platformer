extends Node2D

const Layers = preload("res://scripts/Layers.gd")
const BEAM_COLOR: Color = Color(1.0, 0.2, 0.1, 0.85)
const WARN_COLOR: Color = Color(1.0, 0.9, 0.1)
const EMITTER_COLOR: Color = Color(1.0, 0.55, 0.0)
const WARN_WINDOW: float = 0.3

var _length: float = 200.0
var _angle_deg: float = 0.0
var _on_time: float = 1.8
var _off_time: float = 1.4
var _timer: float = 0.0

var _beam_rect: ColorRect
var _hit_zone: Area2D

# start_phase is the fraction of a full on/off cycle to start at.
func configure(length: float, angle_deg: float, on_time: float, off_time: float, start_phase: float) -> void:
	_length = length
	_angle_deg = angle_deg
	_on_time = on_time
	_off_time = off_time
	_timer = start_phase * (on_time + off_time)
	if is_node_ready():
		for child in get_children():
			child.queue_free()
		_build()

func _ready() -> void:
	_build()

func _build() -> void:
	var emitter = ColorRect.new()
	emitter.color = EMITTER_COLOR
	emitter.size = Vector2(16, 16)
	emitter.position = Vector2(-8, -8)
	add_child(emitter)

	_hit_zone = Area2D.new()
	_hit_zone.collision_layer = 0
	_hit_zone.collision_mask = Layers.PLAYER
	_hit_zone.rotation_degrees = _angle_deg
	add_child(_hit_zone)

	_beam_rect = ColorRect.new()
	_beam_rect.size = Vector2(_length, 6)
	_beam_rect.position = Vector2(0, -3)
	_hit_zone.add_child(_beam_rect)

	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(_length, 6)
	col.position = Vector2(_length / 2.0, 0)
	_hit_zone.add_child(col)

func is_on() -> bool:
	return _timer < _on_time

func _physics_process(delta: float) -> void:
	_timer = fmod(_timer + delta, _on_time + _off_time)
	if is_on():
		_beam_rect.visible = true
		_beam_rect.color = Color(BEAM_COLOR, 0.8 + sin(_timer * 18.0) * 0.15)
		for body in _hit_zone.get_overlapping_bodies():
			body.take_damage(1, "laser")
	else:
		_beam_rect.visible = _on_time + _off_time - _timer <= WARN_WINDOW
		_beam_rect.color = Color(WARN_COLOR, 0.9 if fmod(_timer * 8.0, 1.0) > 0.5 else 0.2)
