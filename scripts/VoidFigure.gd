extends Node2D
# The Void sitting down. The origin is on the ground under it.

const RIM = Color(0.55, 0.5, 0.95)

# Where it looks, from -1 to 1.
var gaze: float = -1.0
# How far it has folded in on itself, 0 to 1.
var hurt: float = 0.0
var _t: float = 0.0
var _specks: Array = []

func _init():
	var rng = RandomNumberGenerator.new()
	rng.seed = 50
	for i in 26: _specks.append([Vector2(rng.randf_range(-26, 26), rng.randf_range(-60, -6)), rng.randf_range(0.6, 1.6), rng.randf() * TAU])

func _process(delta: float):
	_t += delta
	queue_redraw()

func _draw():
	var breath = sin(_t * 1.3) * 1.5
	var head = Vector2(gaze * (4.0 + hurt * 7.0), -76 - breath + hurt * 16.0)
	# A cloak in a heap, with its knees drawn up on the side it looks to.
	var cloak = PackedVector2Array([Vector2(-36, 0), Vector2(-33, -18), Vector2(-25, -44), Vector2(-13, -64 - breath + hurt * 12.0), Vector2(13, -64 - breath + hurt * 12.0), Vector2(25, -44), Vector2(33, -18), Vector2(36, 0)])
	var knee = PackedVector2Array([Vector2(gaze * 8, 0), Vector2(gaze * 14, -34), Vector2(gaze * 26, -40), Vector2(gaze * 38, -30), Vector2(gaze * 46, 0)])
	for i in 3: draw_circle(Vector2(0, -42), 62.0 + i * 13.0, Color(0.2, 0.15, 0.45, 0.10))
	var rim = cloak.duplicate()
	draw_polyline(rim, Color(RIM, 0.75), 5.0)
	draw_colored_polygon(cloak, Color(0.05, 0.04, 0.13))
	draw_polyline(knee, Color(RIM, 0.6), 4.0)
	draw_colored_polygon(knee, Color(0.07, 0.055, 0.17))
	draw_circle(head, 18.5, Color(RIM, 0.75))
	draw_circle(head, 16.0, Color(0.05, 0.04, 0.13))
	for speck in _specks:
		if absf(speck[0].x) < 30.0 + speck[0].y * 0.3: draw_circle(speck[0], speck[1], Color(0.85, 0.88, 1.0, 0.35 + 0.35 * sin(_t * 1.4 + speck[2])))
	var lid = 0.5 if fposmod(_t, 4.6) < 0.16 else 2.8 - hurt * 1.2
	for side in [-1.0, 1.0]:
		var eye = head + Vector2(gaze * 5.0 + side * 5.5, 1)
		draw_circle(eye, 5.5, Color(0.8, 0.85, 1.0, 0.25))
		draw_circle(eye, lid, Color(0.95, 0.97, 1.0))
	draw_line(Vector2(gaze * 10, -46), Vector2(gaze * 30, -36), Color(RIM, 0.55), 5.0)
