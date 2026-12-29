extends Node2D
# Flames from the player's pack while the second jump burns.

const BURN = 0.4
const LAYERS = [[1.0, Color(1.0, 0.35, 0.08, 0.75)], [0.68, Color(1.0, 0.7, 0.2, 0.9)], [0.36, Color(1.0, 0.97, 0.8)]]

var _left: float = 0.0
var _t: float = 0.0
var _embers := CPUParticles2D.new()

func _ready():
	# Fire is as bright in a dark level.
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_embers.use_parent_material = true
	_embers.emitting = false
	_embers.local_coords = false
	_embers.amount = 22
	_embers.lifetime = 0.35
	_embers.direction = Vector2.DOWN
	_embers.spread = 16.0
	_embers.gravity = Vector2(0, 120)
	_embers.initial_velocity_min = 90.0
	_embers.initial_velocity_max = 190.0
	_embers.scale_amount_min = 1.5
	_embers.scale_amount_max = 4.0
	_embers.color_ramp = Gradient.new()
	_embers.color_ramp.colors = PackedColorArray([Color(1.0, 0.75, 0.25, 0.9), Color(0.9, 0.2, 0.05, 0.0)])
	add_child(_embers)

func fire():
	_left = BURN

func stop():
	_left = 0.0

func is_burning() -> bool:
	return _left > 0.0

func _process(delta: float):
	_t += delta
	_left = maxf(_left - delta, 0.0)
	_embers.emitting = is_burning()
	queue_redraw()

func _draw():
	if not is_burning(): return
	var length = 30.0 * minf(_left / BURN * 2.0, 1.0) * (0.88 + 0.12 * sin(_t * 70.0))
	for layer in LAYERS:
		var sides = [PackedVector2Array(), PackedVector2Array()]
		for i in 9:
			var share = i / 8.0
			var wide = 7.0 * layer[0] * (1.0 - share) * (0.55 + 1.8 * share)
			var sway = sin(_t * 45.0 - share * 3.0) * 2.0 * share
			sides[0].append(Vector2(sway - wide, length * layer[0] * share))
			if i < 8: sides[1].append(Vector2(sway + wide, length * layer[0] * share))
		sides[1].reverse()
		draw_colored_polygon(sides[0] + sides[1], layer[1])
