extends Area2D

const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const Relics = preload("res://scripts/Relics.gd")

var _set: int = Relics.set_of(GameManager.current_level)
var _color: Color = Relics.SETS[_set].color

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
	[_draw_ember, _draw_seed, _draw_chime, _draw_keepsake, _draw_letter][_set].call(bob)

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

func _draw_chime(bob: Vector2):
	var tilt = sin(_t * 2.6) * 0.3
	var bell = PackedVector2Array()
	for spot in [Vector2(-3, -14), Vector2(3, -14), Vector2(8, -6), Vector2(9, 4), Vector2(15, 11), Vector2(7, 9), Vector2(0, 13), Vector2(-7, 9), Vector2(-15, 11), Vector2(-9, 4), Vector2(-8, -6)]:
		bell.append(bob + spot.rotated(tilt))
	draw_line(bob + Vector2(0, -13).rotated(tilt), bob + Vector2(4, -22).rotated(tilt), Color(0.4, 0.8, 0.45), 3.0)
	draw_circle(bob + Vector2(0, 14).rotated(-tilt), 3.5, Color(1.0, 0.95, 0.7))
	draw_colored_polygon(bell, _color)
	draw_line(bob + Vector2(-3, -9).rotated(tilt), bob + Vector2(-5, 5).rotated(tilt), Color(1.0, 0.9, 0.97), 2.0)

# A name tag on a hook.
func _draw_keepsake(bob: Vector2):
	var tilt = sin(_t * 2.0) * 0.22
	var hook = bob + Vector2(0, -17)
	draw_arc(hook + Vector2(0, -4), 5.0, -PI, PI / 2.0, 10, Color(0.75, 0.75, 0.85), 2.5)
	var tag = PackedVector2Array()
	for spot in [Vector2(-5, 3), Vector2(5, 3), Vector2(11, 10), Vector2(11, 32), Vector2(-11, 32), Vector2(-11, 10)]: tag.append(hook + spot.rotated(tilt))
	draw_colored_polygon(tag, _color)
	draw_circle(hook + Vector2(0, 8).rotated(tilt), 2.6, Color(0.25, 0.12, 0.08))
	for y in [17.0, 22.0, 27.0]:
		draw_line(hook + Vector2(-6, y).rotated(tilt), hook + Vector2(6.0 if y < 25.0 else 1.0, y).rotated(tilt), Color(0.45, 0.2, 0.1), 2.0)

func _draw_letter(bob: Vector2):
	var tilt = sin(_t * 1.6) * 0.16
	var corner = func(x: float, y: float): return bob + Vector2(x, y).rotated(tilt)
	var ink = Color(0.35, 0.36, 0.6)
	draw_colored_polygon(PackedVector2Array([corner.call(-17, -11), corner.call(17, -11), corner.call(17, 12), corner.call(-17, 12)]), _color)
	draw_polyline(PackedVector2Array([corner.call(-17, -11), corner.call(0, 3), corner.call(17, -11)]), ink, 2.0)
	for side in [-1.0, 1.0]: draw_line(corner.call(side * 17, 12), corner.call(side * 5, 0), Color(ink, 0.5), 1.5)
	draw_circle(corner.call(0, 3), 4.5, Color(1.0, 0.8, 0.4))

func _on_body_entered(_body):
	GameManager.find_relic(GameManager.current_level)
	Sound.play("relic")
	PlayLog.add("relic", position.x)
	Burst.at(get_tree(), position, _color, 24, 220.0)
	var kind = Relics.SETS[_set]
	var story = Relics.STORIES[GameManager.current_level - 1]
	var count = "%s %d of %d" % [kind.one, GameManager.found_in(_set), Relics.SET]
	if GameManager.has_set(_set): count = "EVERY %s FOUND\n%s" % [kind.one.to_upper(), kind.reward]
	if GameManager.relics.size() == GameManager.RELIC_LEVELS: count += "\nThat is all fifty. It is morning on the title screen"
	get_node("/root/World/HUD").show_message("%s\n%s\n%s" % [story[0].to_upper(), story[1], count], _color, 4.0)
	get_node("/root/World/Player").show_suit()
	queue_free()
