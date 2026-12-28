extends Node2D
# Small stars that circle a player who has found every letter.

const COUNT = 5

var _t: float = 0.0

func _ready():
	# Dark levels must not dim them.
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

func _process(delta: float):
	_t += delta
	queue_redraw()

func _draw():
	for i in COUNT:
		var turn = _t * 1.5 + i * TAU / COUNT
		var spot = Vector2(cos(turn) * 25.0, -60.0 + sin(turn) * 6.0)
		# Dimmer on the far side.
		var shine = 0.65 + 0.35 * sin(turn)
		draw_circle(spot, 5.0, Color(1.0, 0.95, 0.7, 0.16 * shine))
		for side in [Vector2(4.2, 0), Vector2(0, 4.2)]: draw_line(spot - side, spot + side, Color(1.0, 0.97, 0.8, shine), 1.6)
