extends Node2D
# A carved stone left by the Sowers. Its text is shown by a Hint above it.

func _draw():
	var stone = Color(0.36, 0.38, 0.46)
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(20, 0), Vector2(17, -46), Vector2(6, -60), Vector2(-9, -57), Vector2(-17, -42)]), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(-9, -57), Vector2(-17, -42)]), stone.lightened(0.15))
	var glow = Color(0.5, 1.0, 0.7)
	draw_circle(Vector2(0, -34), 13.0, Color(glow, 0.12))
	draw_line(Vector2(0, -18), Vector2(0, -44), glow, 2.0)
	for side in [-1.0, 1.0]:
		draw_line(Vector2(0, -28), Vector2(side * 9, -37), glow, 2.0)
		draw_line(Vector2(0, -20), Vector2(side * 7, -27), glow, 2.0)
	draw_circle(Vector2(0, -46), 2.5, glow)
