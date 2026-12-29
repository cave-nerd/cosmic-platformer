extends Area2D

const Layers = preload("res://scripts/Layers.gd")

# Seconds on one stretch before the player hears that they can be carried on.
const STUCK_AFTER = 90.0

var respawn_points: Array[Vector2] = []
var _reach: float = 900.0
var _reached: int = 0
var _falls: int = 0
var _stretch_time: float = 0.0

func _ready():
	collision_layer = 0
	collision_mask = Layers.PLAYER | Layers.ENEMY
	body_entered.connect(_on_body_entered)

func configure(level_width: float, points: Array[Vector2], reach: float):
	respawn_points = points
	_reach = reach
	_reached = GameManager.checkpoint
	var shape = RectangleShape2D.new()
	shape.size = Vector2(level_width + 600.0, 40)
	$DeathZoneCollision.shape = shape
	position = Vector2(level_width / 2.0, 660)

func _physics_process(delta):
	var was = _stretch_time
	_stretch_time += delta
	if was < STUCK_AFTER and _stretch_time >= STUCK_AFTER and can_carry():
		get_node("/root/World/HUD").show_message("STUCK? THE STARS CAN CARRY YOU ON\nPause the game to ask them", Color(1.0, 0.95, 0.7), 4.0)
	var pos = get_node("/root/World/Player").global_position
	for i in range(_reached + 1, respawn_points.size()):
		var point = respawn_points[i]
		if absf(pos.x - point.x) < 40.0 and pos.y < point.y + 40.0 and pos.y > point.y - _reach: _reach_spot(i)

func _reach_spot(index: int):
	_reached = index
	_falls = 0
	_stretch_time = 0.0

func can_carry() -> bool:
	return GameManager.rule("carry") > 0 and _reached + 1 < respawn_points.size()

# Sets the player down on the next stretch of solid ground.
func carry():
	_reach_spot(_reached + 1)
	get_node("/root/World/HUD").show_message("THE STARS CARRY YOU ACROSS", Color(1.0, 0.95, 0.7))
	get_node("/root/World/Player").respawn.call_deferred(respawn_points[_reached])

func _on_body_entered(body):
	if body.has_method("die"):
		body.die()
	elif body.has_method("respawn"):
		Sound.play("fall")
		PlayLog.add("fall", body.global_position.x)
		_falls += 1
		if can_carry() and _falls >= GameManager.rule("carry"): carry()
		else: body.respawn.call_deferred(respawn_points[_reached])
