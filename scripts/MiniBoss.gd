extends "res://scripts/BossBase.gd"

const DASH_SPEED: float = 320.0
# How long before a dash it shows.
const WARNING: float = 0.45

var _dash_timer: float = 3.5
var _shield_timer: float = 0.0

func _ready() -> void:
	super()
	display_name = "Nebula Sentinel"
	defeat_message = "SENTINEL DEFEATED!"
	if GameManager.current_level == 25:
		display_name = "Grown Watchman"
		defeat_message = "THE WATCHMAN RESTS"
	orb_drops = 3
	hit_color = Color(1.5, 0.5, 1.5)
	_build_body(Art.MINIBOSS, Vector2(40, 60))
	_build_effects("MiniBoss", Art.MINIBOSS, Vector2(40, 60), [
		[Vector2(6, 92), 2.0, 8, 0.45, 1],
		[Vector2(136, 14), 3.0, 10, 0.6, 1],
		[Vector2(62, 24), 4.0, 10, 0.6, 2],
		[Vector2(90, 172), 12.0, 16, 0.6, 2],
	], Vector2(150, 60))
	_build_bar(60.0, -78.0, Color(0.75, 0.1, 1.0))

func _think(delta: float) -> void:
	var was = phase
	phase = 2 if health < max_health * 0.4 else 1
	# The second phase opens with a shielded dash, so even a quick fight shows it.
	if phase > was: _dash_timer = 0.0
	_shield_timer = max(_shield_timer - delta, 0.0)

	_dash_timer -= delta
	if _dash_timer <= 0.0:
		_face_player()
		velocity.x = direction * DASH_SPEED
		_dash_timer = 2.5 if phase == 1 else 1.7
		if phase == 2:
			_shield_timer = 0.8
	elif abs(velocity.x) <= 110.0:
		_face_player()

	var walk = 80.0 if phase == 1 else 110.0
	velocity.x = move_toward(velocity.x, direction * walk, 400.0 * delta)

func _is_charging() -> bool:
	return _dash_timer < WARNING

func _is_thrusting() -> bool:
	return absf(velocity.x) > 130.0

func _shield_left() -> float:
	return _shield_timer

func _tint() -> Color:
	if _shield_timer > 0.0:
		return Color(1.35, 1.35, 1.2)
	return super()

func take_damage(amount: int) -> void:
	if _shield_timer <= 0.0:
		super(amount)
	else:
		Sound.play("blocked")

func restart() -> void:
	super()
	_dash_timer = 3.5
	_shield_timer = 0.0
