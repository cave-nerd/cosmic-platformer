extends RefCounted
# Collects shapes and draws them all at once. Hundreds of shapes drawn one by one slow every frame down,
# even when they never change. The methods work like those of CanvasItem.

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _corners := PackedInt32Array()

func draw_colored_polygon(outline: PackedVector2Array, color: Color):
	_add(outline, Geometry2D.triangulate_polygon(outline), color)

func draw_rect(rect: Rect2, color: Color):
	_add([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)], [0, 1, 2, 0, 2, 3], color)

func draw_line(from: Vector2, to: Vector2, color: Color, width: float):
	var side = from.direction_to(to).orthogonal() * width / 2.0
	_add([from + side, to + side, to - side, from - side], [0, 1, 2, 0, 2, 3], color)

func draw_circle(middle: Vector2, radius: float, color: Color):
	var count = clampi(int(radius * 1.2), 10, 48)
	var rim = PackedVector2Array()
	var fan = PackedInt32Array()
	for i in count:
		rim.append(middle + Vector2.from_angle(i * TAU / count) * radius)
		if i > 1: fan.append_array([0, i - 1, i])
	_add(rim, fan, color)

func _add(outline: PackedVector2Array, corners: PackedInt32Array, color: Color):
	var start = _points.size()
	_points.append_array(outline)
	for i in outline.size(): _colors.append(color)
	for corner in corners: _corners.append(start + corner)

func put_on(item: CanvasItem):
	if _corners.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), _corners, _points, _colors)
