extends Area2D

const Layers = preload("res://scripts/Layers.gd")

var respawn_points: Array[Vector2] = []
var _reach: float = 900.0
var _reached: int = 0
var _falls: int = 0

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

func _physics_process(_delta):
	var pos = get_node("/root/World/Player").global_position
	for i in range(_reached + 1, respawn_points.size()):
		var point = respawn_points[i]
		if absf(pos.x - point.x) < 40.0 and pos.y < point.y + 40.0 and pos.y > point.y - _reach: _reach_spot(i)

func _reach_spot(index: int):
	_reached = index
	_falls = 0

func _on_body_entered(body):
	if body.has_method("die"):
		body.die()
	elif body.has_method("respawn"):
		Sound.play("fall")
		PlayLog.add("fall", body.global_position.x)
		_falls += 1
		if GameManager.rule("carry") > 0 and _falls >= GameManager.rule("carry") and _reached + 1 < respawn_points.size():
			_reach_spot(_reached + 1)
			get_node("/root/World/HUD").show_message("THE STARS CARRY YOU ACROSS", Color(1.0, 0.95, 0.7))
		body.respawn.call_deferred(respawn_points[_reached])
