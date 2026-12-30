extends "res://scripts/Projectile.gd"
# One of the Sowers' old words, cast by the Void. It bends towards whoever is awake, and leaves the sleeping be.

const SPEED = 400.0
const SIGHT = 340.0
# How fast it can turn, in radians a second.
const TURN = 6.0
const TAIL = 9
const GLOW = Color(0.5, 1.0, 0.7)
const EDGE = Color(0.72, 0.62, 1.0)
# Strokes of each word, carved like those on the stones.
const WORDS = [
	[[Vector2(0, 7), Vector2(0, -7)], [Vector2(0, 1), Vector2(-5, -4)], [Vector2(0, 1), Vector2(5, -4)]],
	[[Vector2(0, -7), Vector2(5, -1)], [Vector2(5, -1), Vector2(0, 5)], [Vector2(0, 5), Vector2(-5, -1)], [Vector2(-5, -1), Vector2(0, -7)], [Vector2(0, -2), Vector2(0, 8)]],
	[[Vector2(0, 7), Vector2(0, -2)], [Vector2(0, -2), Vector2(-4, -6)], [Vector2(-4, -6), Vector2(4, -6)], [Vector2(4, -6), Vector2(0, -2)]],
]

var word: int = 0
var _t: float = 0.0
var _path: Array = []

func _init():
	speed = SPEED
	from_player = true
	proj_color = GLOW
	proj_size = Vector2(16, 16)
	life = 1.5

func _ready():
	super()
	for rect in get_children().filter(func(n): return n is ColorRect): rect.hide()

func _physics_process(delta: float):
	_t += delta
	_path.push_front(global_position)
	if _path.size() > TAIL: _path.pop_back()
	# A moment to spread out first.
	var target = _nearest() if _t > 0.12 else null
	if target:
		var way = global_position.direction_to(target.global_position + Vector2(0, -24))
		way.x *= direction
		angle = rotate_toward(angle, way.angle(), TURN * delta)
	super(delta)
	queue_redraw()

func _nearest() -> Node2D:
	var best: Node2D = null
	var reach = SIGHT
	for foe in get_node("/root/World/Enemies").get_children():
		if not foe.has_method("is_asleep") or foe.is_asleep(): continue
		var away = foe.global_position.distance_to(global_position)
		if away < reach:
			reach = away
			best = foe
	return best

func _draw():
	for i in range(1, _path.size()):
		draw_line(_path[i - 1] - global_position, _path[i] - global_position, Color(EDGE, 0.5 * (1.0 - float(i) / TAIL)), 7.0 * (1.0 - float(i) / TAIL))
	draw_circle(Vector2.ZERO, 17.0, Color(GLOW, 0.14))
	draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color(EDGE, 0.9), 1.6)
	for stroke in WORDS[word]: draw_line(stroke[0], stroke[1], GLOW, 2.0)
