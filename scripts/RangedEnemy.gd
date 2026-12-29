extends "res://scripts/Foe.gd"

const SHOOT_RANGE: float = 350.0

var _shoot_timer: float = 1.0

func _ready() -> void:
	super()
	_speed = 40.0
	detection_radius = 260.0
	patrol_range = 100.0
	alert_time = 4.0
	mending_chance = 0.25
	_build_body(Art.SOLDIER, Vector2(26, 44))
	_sprite.modulate = Color(1.0, 0.85, 0.35)

func _think(delta: float) -> void:
	if not is_alerted:
		_patrol()
		return
	_chase(_speed)
	_shoot_timer -= delta
	if _shoot_timer <= 0.0 and global_position.distance_to(player.global_position) < SHOOT_RANGE:
		_shoot(260.0, Vector2(18, -22), Color(1.0, 0.55, 0.1), Vector2(16, 5))
		_shoot_timer = (1.5 if health <= 1 else 2.2) / _pace
