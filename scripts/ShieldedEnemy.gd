extends "res://scripts/Foe.gd"

const SHIELD_ON_TIME: float = 3.0
const SHIELD_OFF_TIME: float = 2.0

var _shield_active: bool = true
var _shield_cycle_timer: float = SHIELD_ON_TIME
var _shield: ColorRect

func _ready() -> void:
	super()
	_speed = 55.0
	detection_radius = 180.0
	alert_time = 4.0
	mending_chance = 0.25
	_build_body(Art.SOLDIER, Vector2(28, 48))
	_sprite.modulate = Color(0.6, 0.75, 1.0)

	_shield = ColorRect.new()
	_shield.color = Color(0.7, 0.85, 1.0, 0.8)
	_shield.size = Vector2(6, 50)
	add_child(_shield)

func _think(delta: float) -> void:
	if is_alerted:
		_chase(_speed)
	else:
		_patrol()

	_shield_cycle_timer -= delta
	if _shield_cycle_timer <= 0.0:
		_shield_active = not _shield_active
		_shield_cycle_timer = SHIELD_ON_TIME if _shield_active else SHIELD_OFF_TIME
	_shield.visible = _shield_active
	_shield.position = Vector2(18.0 if direction > 0.0 else -24.0, -49.0)

func _tint() -> Color:
	if _flash_timer > 0.0 and _shield_active:
		return Color(1.5, 1.5, 1.5)
	return super()

func take_damage(amount: int) -> void:
	var in_front = (player.global_position.x - global_position.x) * direction >= 0.0
	if _shield_active and in_front and not is_asleep():
		_flash_timer = 0.1
		Sound.play("blocked")
		return
	super(amount)
