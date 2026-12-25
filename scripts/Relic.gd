extends Area2D

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const COLOR = Color(1.0, 0.85, 0.35)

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
	for i in 3: draw_circle(bob, 18.0 + i * 7.0 + sin(_t * 3.0) * 2.0, Color(COLOR, 0.09))
	var star = PackedVector2Array()
	for i in 10:
		star.append(bob + Vector2.from_angle(_t * 0.8 + i * PI / 5.0) * (15.0 if i % 2 == 0 else 6.5))
	draw_colored_polygon(star, COLOR)
	draw_circle(bob, 4.0, Color(1.0, 1.0, 0.9))

func _on_body_entered(_body):
	GameManager.find_relic(GameManager.current_level)
	Sound.play("relic")
	PlayLog.add("relic", position.x)
	Burst.at(get_tree(), position, COLOR, 24, 220.0)
	var found = GameManager.relics.size()
	var text = "RELIC FOUND\nA Sower ember, %d of %d" % [found, GameManager.RELIC_LEVELS]
	if found == GameManager.RELIC_LEVELS: text = "EVERY RELIC FOUND\nYour suit turns to gold"
	get_node("/root/World/HUD").show_message(text, COLOR)
	get_node("/root/World/Player").show_suit()
	queue_free()
