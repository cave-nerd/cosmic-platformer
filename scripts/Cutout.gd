extends Node2D
# One piece cut out of a picture. It turns around its joint, which sits at the node's origin.

var _shape := Polygon2D.new()

func _init(tex: Texture2D, outline: Array, joint: Vector2):
	_shape.texture = tex
	_shape.polygon = PackedVector2Array(outline)
	_shape.uv = _shape.polygon
	_shape.position = -joint
	add_child(_shape)

func tint(color: Color):
	_shape.self_modulate = color

func paint(material_: Material):
	_shape.material = material_
