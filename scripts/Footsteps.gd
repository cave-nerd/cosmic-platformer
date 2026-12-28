extends Node2D
# Flowers that open where a player who has found every chime walks, and fade again.

const STEP = 24.0
const LIFE = 2.6
const PETALS = [Color(1.0, 0.55, 0.75), Color(1.0, 0.85, 0.5), Color(0.8, 0.65, 1.0), Color(0.6, 1.0, 0.85)]

# Each is [place, age, height, colour].
var _flowers: Array = []

func _ready():
	top_level = true
	z_index = -1
	# Dark levels must not dim them.
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

func _physics_process(delta: float) -> void:
	for flower in _flowers: flower[1] += delta
	if _flowers and _flowers[0][1] > LIFE: _flowers.pop_front()
	var player = get_parent()
	var spot = player.global_position + Vector2(0, -6)
	if player.is_on_floor() and (_flowers.is_empty() or _flowers[-1][0].distance_to(spot) > STEP):
		_flowers.append([spot, 0.0, randf_range(8.0, 17.0), PETALS.pick_random()])
	queue_redraw()

func _draw() -> void:
	for flower in _flowers:
		var grown = minf(flower[1] * 5.0, 1.0)
		var fade = clampf(LIFE - flower[1], 0.0, 1.0)
		var head = flower[0] + Vector2(0, -flower[2] * grown)
		draw_line(flower[0], head, Color(0.4, 0.85, 0.5, fade), 2.0)
		for i in 5: draw_circle(head + Vector2.from_angle(i * TAU / 5.0) * 3.4 * grown, 2.8 * grown, Color(flower[3], fade))
		draw_circle(head, 2.0 * grown, Color(1.0, 0.95, 0.7, fade))
