extends "res://scripts/Foe.gd"
# Hovers around one spot, then lunges at the player in pulses. Flies over gaps but not through walls.

const LEASH = 420.0

var _home: Vector2
var _t: float = 0.0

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
	else:
		var target = _home + Vector2(cos(_t) * 70.0, sin(_t * 2.0) * 22.0)
		var wanted = (target - position).limit_length(80.0)
		if is_alerted:
			_face_player()
			target = player.global_position + Vector2(0, -24)
			wanted = position.direction_to(target) * (45.0 + 190.0 * maxf(sin(_t * 2.6), 0.0))
		velocity = velocity.move_toward(wanted, 520.0 * delta)
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	modulate = _tint()
	move_and_slide()
	queue_redraw()
	_touch_player()

func _draw() -> void:
	var glow = Color(1.0, 0.35, 0.3) if is_alerted else Color(0.65, 0.45, 1.0)
	var mid = Vector2(0, -14)
	for i in 3:
		draw_circle(mid - velocity * 0.035 * (i + 1), 11.0 - i * 3.0, Color(glow, 0.22))
	var flap = sin(_t * 16.0) * 8.0
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([mid + Vector2(side * 8, -2), mid + Vector2(side * 27, -10 - flap), mid + Vector2(side * 18, 6)]), Color(glow, 0.6))
	draw_circle(mid, 14.0, Color(glow, 0.3))
	draw_circle(mid, 10.0, glow.darkened(0.55))
	draw_circle(mid + Vector2(direction * 3.0, -1), 5.0, Color(1.0, 0.95, 0.8))
	draw_circle(mid + Vector2(direction * 4.5, -1), 2.2, Color(0.1, 0.0, 0.15))
