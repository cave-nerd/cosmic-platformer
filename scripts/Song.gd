extends Node2D
# The Void hums: a ring runs outwards, puts foes to sleep and takes their shots out of the air.

const Projectile = preload("res://scripts/Projectile.gd")

const REACH = 250.0
const TIME = 0.55
const SLEEP = 4.0
const COLORS = [Color(0.75, 0.6, 1.0), Color(1.0, 0.62, 0.85), Color(0.8, 0.84, 1.0)]

var _t: float = 0.0
var _heard: Array = []

func _ready():
	z_index = 4
	Sound.play("hum_low")

func _physics_process(delta: float):
	_t += delta
	var reach = _reach()
	for foe in get_node("/root/World/Enemies").get_children():
		if foe in _heard or not foe.has_method("lull"): continue
		if foe.global_position.distance_to(global_position) < reach:
			_heard.append(foe)
			foe.lull(SLEEP)
	for shot in get_tree().current_scene.get_children():
		if shot is Projectile and not shot.from_player and shot.global_position.distance_to(global_position) < reach: shot.queue_free()
	queue_redraw()
	if _t > TIME * 1.6: queue_free()

func _reach() -> float:
	return REACH * minf(_t / TIME, 1.0)

func _draw():
	var reach = _reach()
	var strength = 1.0 - _t / (TIME * 1.6)
	for i in 3: draw_arc(Vector2.ZERO, maxf(reach - i * 14.0, 1.0), 0.0, TAU, 64, Color(COLORS[i], strength * (0.8 - i * 0.22)), 3.0)
	for i in 10:
		var spot = Vector2.from_angle(i * TAU / 10.0 + _t) * reach * 0.86
		draw_circle(spot, 8.0, Color(COLORS[i % 3], 0.18 * strength))
		draw_circle(spot, 3.2, Color(COLORS[i % 3], strength))
