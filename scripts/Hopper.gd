extends "res://scripts/Foe.gd"
# Crouches, then leaps at the player. It won't jump where there's no ground to land on.

const REST = 1.1
const CROUCH = 0.4
const LEAP_UP = 400.0
const LEAP_SPEED = 240.0

var _wait: float = REST

func _ready() -> void:
	super()
	detection_radius = 280.0
	patrol_range = 80.0
	_build_shape(Vector2(36, 34))

func _think(delta: float) -> void:
	queue_redraw()
	if not is_on_floor(): return
	if not is_alerted:
		_wait = REST
		_patrol()
		return
	_face_player()
	velocity.x = 0.0
	_wait -= delta
	if _wait > 0.0: return
	_wait = REST / _pace
	var air_time = 2.0 * LEAP_UP / GRAVITY
	var pace = clampf((player.global_position.x - global_position.x) / air_time, -LEAP_SPEED, LEAP_SPEED)
	if _ground_at(pace * air_time) and not _spikes_at(pace * air_time):
		velocity = Vector2(pace, -LEAP_UP)
		Sound.play("hop")

func _ground_at(distance: float) -> bool:
	var from = global_position + Vector2(distance, -30.0)
	var query = PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 90), Layers.WORLD)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _draw() -> void:
	var shell = Color(0.95, 0.55, 0.2)
	var crouching = is_alerted and is_on_floor() and _wait < CROUCH
	var tall = 14.0 if crouching else (28.0 if not is_on_floor() else 22.0)
	for side in [-1.0, 1.0]:
		var knee = Vector2(side * 19.0, -tall * 0.75)
		draw_line(Vector2(side * 10.0, -tall * 0.5), knee, shell.darkened(0.4), 4.0)
		draw_line(knee, Vector2(side * 21.0, 0.0), shell.darkened(0.4), 4.0)
	var dome = PackedVector2Array()
	for i in 13:
		dome.append(Vector2(cos(PI * i / 12.0) * 17.0, -4.0 - sin(PI * i / 12.0) * tall))
	draw_colored_polygon(dome, shell.lightened(0.3) if crouching else shell)
	draw_line(Vector2(0, -4), Vector2(0, -4 - tall), shell.darkened(0.35), 2.0)
	draw_circle(Vector2(direction * 11.0, -10), 3.5, Color(1, 1, 0.85))
