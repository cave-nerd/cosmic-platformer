extends Label

const SHOW_WITHIN = 260.0
const PLAIN = Color(1.0, 0.95, 0.75)
# The words on the Sowers' stones.
const CARVED = Color(0.7, 1.0, 0.82)

var _template: String
var _spot: Vector2
var _player: Node2D

func setup(text: String, spot: Vector2, player: Node2D, color: Color = PLAIN):
	_template = text
	_spot = spot
	_player = player
	modulate.a = 0.0
	z_index = 5
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.15))
	add_theme_constant_override("outline_size", 8)

func _process(delta):
	text = _template.format(Settings.control_names())
	size = get_minimum_size()
	position = _spot - Vector2(size.x / 2.0, size.y)
	var near = abs(_player.global_position.x - _spot.x) < SHOW_WITHIN
	modulate.a = move_toward(modulate.a, 1.0 if near else 0.0, delta * 3.0)
