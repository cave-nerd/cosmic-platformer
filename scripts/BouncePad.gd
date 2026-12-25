extends Area2D

const Layers = preload("res://scripts/Layers.gd")
const BASE_H: float = 14.0
const BASE_COLOR: Color = Color(0.2, 0.85, 0.4)
const SPRING_COLOR: Color = Color(0.5, 1.0, 0.6, 0.9)
const ARROW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.8)

var skin: Node2D = null
var _pad_width: float = 80.0
var _bounce_force: float = 900.0
var _bounce_anim: float = 0.0
var _spring_rect: ColorRect

func configure(w: float, bounce_force: float) -> void:
	_pad_width = w
	_bounce_force = bounce_force
	if is_node_ready():
		for child in get_children():
			if child != skin: child.queue_free()
		_build()

func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	_build()

func _build() -> void:
	_rect(Vector2(_pad_width, BASE_H), Vector2(-_pad_width / 2.0, -BASE_H / 2.0), BASE_COLOR)
	var spring_w = _pad_width - 10.0
	_spring_rect = _rect(Vector2(spring_w, 10), Vector2(-spring_w / 2.0, -BASE_H / 2.0 - 10.0), SPRING_COLOR)
	_rect(Vector2(8, 20), Vector2(-4, -BASE_H / 2.0 - 30.0), ARROW_COLOR)

	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(_pad_width, BASE_H)
	add_child(col)
	if skin:
		for part in get_children():
			if part is ColorRect: part.hide()
		if not skin.get_parent(): add_child(skin)

func _rect(size: Vector2, pos: Vector2, color: Color) -> ColorRect:
	var rect = ColorRect.new()
	rect.color = color
	rect.size = size
	rect.position = pos
	add_child(rect)
	return rect

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body.velocity.y >= 0.0:
			body.bounce(_bounce_force)
			_bounce_anim = 0.3

func _process(delta: float) -> void:
	_bounce_anim = max(_bounce_anim - delta, 0.0)
	_spring_rect.scale.y = 1.0 - _bounce_anim * 2.0
	if skin: skin.scale.y = 1.0 - _bounce_anim * 1.5
