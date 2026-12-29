extends "res://scripts/Foe.gd"
# Hovers around one spot. Drifts at a player it sees, flares, then darts in a straight line.
# Flies over gaps but not through walls.

const LEASH = 420.0
const DRIFT_SPEED = 60.0
const DART_RANGE = 260.0
const DART_SPEED = 340.0
const DART_TIME = 0.45
const FLARE_TIME = 0.35
# It stops aiming this long before the dart, so a quick dodge isn't followed.
const AIM_LOCK = 0.14
const REST = 1.1

enum State { DRIFTING, FLARING, DARTING }

var _home: Vector2
var _t: float = 0.0
var state: State = State.DRIFTING
var _wait: float = 0.3
var _aim: Vector2

func _ready() -> void:
	super()
	motion_mode = MOTION_MODE_FLOATING
	detection_radius = 240.0
	alert_time = 2.0
	_home = position
	_t = randf() * TAU
	_build_shape(Vector2(28, 28))

func _physics_process(delta: float) -> void:
	_t += delta
	_update_alert(delta)
	if position.distance_to(_home) > LEASH: is_alerted = false
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		_enter(State.DRIFTING, REST)
	elif is_alerted:
		_hunt(delta)
	else:
		_enter(State.DRIFTING, 0.3)
		var target = _home + Vector2(cos(_t) * 70.0, sin(_t * 2.0) * 22.0)
		velocity = velocity.move_toward((target - position).limit_length(80.0), 520.0 * delta)
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	modulate = _tint()
	move_and_slide()
	queue_redraw()
	_touch_player()

func _hunt(delta: float) -> void:
	_wait -= delta
	var target = player.global_position + Vector2(0, -24)
	match state:
		State.DRIFTING:
			_face_player()
			velocity = velocity.move_toward(position.direction_to(target) * DRIFT_SPEED, 900.0 * delta)
			if _wait <= 0.0 and position.distance_to(target) < DART_RANGE:
				_enter(State.FLARING, FLARE_TIME)
				Sound.play("wisp")
		State.FLARING:
			if _wait > AIM_LOCK:
				_face_player()
				_aim = position.direction_to(target)
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			if _wait <= 0.0:
				_enter(State.DARTING, DART_TIME)
				velocity = _aim * DART_SPEED
		State.DARTING:
			if _wait <= 0.0 or get_slide_collision_count() > 0: _enter(State.DRIFTING, REST / _pace)

func _enter(next: State, time: float) -> void:
	state = next
	_wait = time

func _draw() -> void:
	var glow = Color(1.0, 0.35, 0.3) if is_alerted else Color(0.65, 0.45, 1.0)
	var mid = Vector2(0, -14)
	if state == State.FLARING:
		glow = Color(1.0, 0.9, 0.5)
		draw_circle(mid, 24.0, Color(glow, 0.3))
		draw_arc(mid, 18.0 + 90.0 * _wait, 0.0, TAU, 28, glow, 3.0)
	for i in 3:
		draw_circle(mid - velocity * 0.035 * (i + 1), 11.0 - i * 3.0, Color(glow, 0.22))
	var flap = sin(_t * 16.0) * 8.0
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([mid + Vector2(side * 8, -2), mid + Vector2(side * 27, -10 - flap), mid + Vector2(side * 18, 6)]), Color(glow, 0.6))
	draw_circle(mid, 14.0, Color(glow, 0.3))
	draw_circle(mid, 10.0, glow.darkened(0.55))
	draw_circle(mid + Vector2(direction * 3.0, -1), 5.0, Color(1.0, 0.95, 0.8))
	draw_circle(mid + Vector2(direction * 4.5, -1), 2.2, Color(0.1, 0.0, 0.15))
