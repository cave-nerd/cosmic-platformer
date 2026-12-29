extends "res://scripts/BossBase.gd"

# Only the last one does this instead of falling.
signal sat_down(spot: Vector2)

const ThroneFlower = preload("res://scripts/ThroneFlower.gd")
const SLAM_EVERY: float = 4.5
const CROUCH: float = 0.55

var _shoot_timer: float = 2.0
var _slam_timer: float = SLAM_EVERY
var _slamming: bool = false
var _remembers: bool = false
var _is_void: bool = GameManager.current_level == GameManager.LAST_LEVEL
var _t: float = 0.0

func _ready() -> void:
	super()
	display_name = "Void Guardian"
	defeat_message = "BOSS DEFEATED!"
	_remembers = GameManager.heartseed and GameManager.current_level == 10
	if _remembers:
		defeat_message = "THE GUARDIAN REMEMBERS THE GARDEN"
		death_color = Color(0.5, 1.0, 0.55)
	_take_own_name()
	orb_drops = 0 if _is_void else 5
	hit_color = Color(1.6, 0.4, 0.4)
	_build_body(Art.BOSS, Vector2(56, 88))
	_build_effects("Boss", Art.BOSS, Vector2(56, 88), [
		[Vector2(97, 22), 6.0, 16, 0.9, 1],
		[Vector2(28, 172), 8.0, 12, 0.7, 1],
		[Vector2(165, 145), 6.0, 12, 0.7, 2],
		[Vector2(140, 55), 10.0, 18, 0.9, 2],
		[Vector2(70, 60), 8.0, 14, 0.9, 3],
		[Vector2(105, 232), 24.0, 26, 1.0, 3],
	], Vector2(105, 240))
	_build_bar(90.0, -104.0, Color(1.0, 0.1, 0.1))

func _think(delta: float) -> void:
	var pct = health / float(max_health)
	var was = phase
	phase = 3 if pct < 0.3 else (2 if pct < 0.6 else 1)
	# Every new phase opens with a slam, so even a quick fight shows it.
	if phase > was and not _slamming: _slam_timer = CROUCH
	contact_damage = 1 if phase < 3 else 2
	if phase >= 2:
		if _slam(delta): return
	_chase((70.0 + phase * 35.0) * minf(_pace, 1.1))

	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		for i in phase:
			var spread = (i - (phase - 1) * 0.5) * 14.0
			_shoot(300.0 + phase * 50.0, Vector2(36, -34 + spread), Color(1.0, 0.25, 0.05), Vector2(24, 8))
		_shoot_timer = (2.8 - phase * 0.6) / _pace

# From the second phase it leaps and sends a shockwave along the floor both ways. Any ledge is safe.
func _slam(delta: float) -> bool:
	_slam_timer -= delta
	if _slamming:
		if is_on_floor() and velocity.y >= 0.0:
			_slamming = false
			_slam_timer = (SLAM_EVERY - phase * 0.5) / _pace
			Sound.play("slam")
			get_node("/root/World/Camera2D").shake(9.0)
			BossEffects.blast(get_tree(), global_position + Vector2(0, -8), _effects.element, 44, 340.0, 1.2)
			for side in [-1.0, 1.0]:
				direction = side
				_shoot(270.0, Vector2(40, -14), Color(1.0, 0.7, 0.2), Vector2(18, 26))
		return true
	if _slam_timer > CROUCH: return false
	velocity.x = 0.0
	if _slam_timer <= 0.0 and is_on_floor():
		_slamming = true
		velocity.y = -430.0
	return true

func _is_charging() -> bool:
	return phase >= 2 and _slam_timer < CROUCH and not _slamming

func _is_thrusting() -> bool:
	return _slamming

func _process(delta: float) -> void:
	super(delta)
	# It hovers on its slab, and trembles before a slam.
	_t += delta
	_sprite.position = Vector2(randf_range(-1.5, 1.5) if _is_charging() else 0.0, -_size.y / 2.0 - 3.0 + sin(_t * 2.2) * 2.5)

func _tint() -> Color:
	if _is_charging(): return Color(1.7, 1.3, 0.5)
	if _is_void and _flash_timer <= 0.0: return Color(0.42, 0.38, 0.8)
	return super()

func die() -> void:
	if _dead: return
	if _remembers:
		Sound.play("bloom")
		Burst.at(get_tree(), global_position + Vector2(0, -44), death_color, 40, 280.0)
		Burst.at(get_tree(), global_position + Vector2(0, -44), ThroneFlower.PETAL, 40, 280.0)
		var flower = ThroneFlower.new()
		# On the floor, even if it falls in the middle of a leap.
		flower.position = Vector2(global_position.x, _home.y + 4.0)
		get_tree().current_scene.add_child.call_deferred(flower)
	super()
	if _is_void: sat_down.emit(Vector2(global_position.x, _home.y + 4.0))

# A Guardian that remembers goes in petals instead.
func _fall_apart() -> void:
	if not _remembers and not _is_void: super()

func restart() -> void:
	super()
	_slamming = false
	_slam_timer = SLAM_EVERY
	_shoot_timer = 2.0
