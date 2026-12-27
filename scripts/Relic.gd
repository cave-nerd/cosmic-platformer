extends Area2D

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const EMBER = Color(1.0, 0.85, 0.35)
const SEED = Color(0.6, 0.95, 1.0)

var _is_seed: bool = GameManager.current_level > GameManager.RELIC_SET
var _color: Color = SEED if _is_seed else EMBER

var _t: float = 0.0

func _ready():
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var col = CollisionShape2D.new()
	col.shape = CircleShape2D.new()
	col.shape.radius = 18
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta):
	_t += delta
	queue_redraw()

func _draw():
	var bob = Vector2(0, sin(_t * 2.0) * 5.0)
	for i in 3: draw_circle(bob, 18.0 + i * 7.0 + sin(_t * 3.0) * 2.0, Color(_color, 0.09))
	if _is_seed: _draw_seed(bob)
	else: _draw_ember(bob)

func _draw_ember(bob: Vector2):
	var star = PackedVector2Array()
	for i in 10:
		star.append(bob + Vector2.from_angle(_t * 0.8 + i * PI / 5.0) * (15.0 if i % 2 == 0 else 6.5))
	draw_colored_polygon(star, _color)
	draw_circle(bob, 4.0, Color(1.0, 1.0, 0.9))

func _draw_seed(bob: Vector2):
	var tilt = sin(_t * 1.3) * 0.25
	var husk = PackedVector2Array()
	for i in 24:
		var angle = i * TAU / 24.0
		husk.append(bob + Vector2(sin(angle) * 10.0 * sin(angle / 2.0), -cos(angle) * 16.0).rotated(tilt))
	draw_colored_polygon(husk, _color)
	draw_line(bob + Vector2(0, 11).rotated(tilt), bob + Vector2(0, -8).rotated(tilt), Color(0.25, 0.55, 0.85), 2.0)
	draw_circle(bob + Vector2(0, 5).rotated(tilt), 3.5, Color(1.0, 1.0, 1.0))

func _on_body_entered(_body):
	GameManager.find_relic(GameManager.current_level)
	Sound.play("relic")
	PlayLog.add("relic", position.x)
	Burst.at(get_tree(), position, _color, 24, 220.0)
	var found = GameManager.seeds() if _is_seed else GameManager.embers()
	var text = "RELIC FOUND\nA Sower %s, %d of %d" % ["seed" if _is_seed else "ember", found, GameManager.RELIC_SET]
	if found == GameManager.RELIC_SET: text = "EVERY SEED FOUND\nStarlight follows you" if _is_seed else "EVERY EMBER FOUND\nYour suit turns to gold"
	get_node("/root/World/HUD").show_message(text, _color)
	get_node("/root/World/Player").show_suit()
	queue_free()
