extends Node2D
# A cold lantern in a dark level. It wakes when the player comes near and stays lit.

signal woken

const GLOW = Color(1.0, 0.85, 0.55)
const REACH = Vector2(46, 90)

var lit: bool = false
var _t: float = randf() * TAU
var _light: PointLight2D
var _player: Node2D

static func light(radius: float, color: Color, energy: float) -> PointLight2D:
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var lamp = PointLight2D.new()
	lamp.texture = texture
	lamp.texture_scale = radius / 128.0
	lamp.color = color
	lamp.energy = energy
	return lamp

func setup(player: Node2D, already_lit: bool):
	_player = player
	_light = light(300.0, GLOW, 0.0)
	_light.position.y = -56.0
	add_child(_light)
	if already_lit:
		lit = true
		_light.energy = 1.0

func _physics_process(_delta: float) -> void:
	if lit: return
	var away = _player.global_position - global_position
	if absf(away.x) > REACH.x or away.y > 20.0 or away.y < -REACH.y: return
	lit = true
	Sound.play("lantern")
	create_tween().tween_property(_light, "energy", 1.0, 0.6)
	woken.emit()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var iron = Color(0.34, 0.36, 0.5)
	draw_line(Vector2.ZERO, Vector2(0, -44), iron, 4.0)
	draw_line(Vector2(-9, 0), Vector2(9, 0), iron, 4.0)
	var glass = GLOW if lit else Color(0.3, 0.45, 0.62)
	if lit: draw_circle(Vector2(0, -56), 20.0 + sin(_t * 5.0) * 1.5, Color(GLOW, 0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -70), Vector2(9, -56), Vector2(0, -42), Vector2(-9, -56)]), glass)
	draw_circle(Vector2(0, -56), 3.0, Color(glass.lightened(0.6), 0.9 if lit else 0.5 + 0.3 * sin(_t * 2.0)))
