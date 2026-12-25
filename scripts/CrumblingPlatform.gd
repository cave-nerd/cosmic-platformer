extends StaticBody2D

const Layers = preload("res://scripts/Layers.gd")
const SHAKE_DURATION: float = 1.2
const GRAVITY: float = 600.0
const FALL_DISTANCE: float = 500.0
const RESPAWN_TIME: float = 3.0

enum State { IDLE, SHAKING, FALLING, GONE }

var _state: State = State.IDLE
var _timer: float = 0.0
var _fall_velocity: float = 0.0
var _base_pos: Vector2
var _width: float = 130.0
var _height: float = 16.0
var _color: Color = Color(0.35, 0.25, 0.4)
var _collision: CollisionShape2D
var _stand_area: Area2D

func configure(w: float, h: float, color: Color) -> void:
	_width = w
	_height = h
	_color = color
	if is_node_ready():
		for child in get_children():
			child.queue_free()
		_build()

func _ready() -> void:
	_base_pos = position
	_build()

func _build() -> void:
	var visual = ColorRect.new()
	visual.color = _color
	visual.size = Vector2(_width, _height)
	visual.position = -visual.size / 2.0
	add_child(visual)
	for i in 3:
		var crack = ColorRect.new()
		crack.color = _color.darkened(0.5)
		crack.size = Vector2(3, _height * (0.5 + 0.2 * i))
		crack.position = Vector2(_width * (0.25 * (i + 1) - 0.5), -_height / 2.0)
		add_child(crack)

	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	_collision.shape.size = Vector2(_width, _height)
	add_child(_collision)

	_stand_area = Area2D.new()
	_stand_area.collision_layer = 0
	_stand_area.collision_mask = Layers.PLAYER
	var area_col = CollisionShape2D.new()
	area_col.shape = RectangleShape2D.new()
	area_col.shape.size = Vector2(_width, 8)
	area_col.position.y = -_height / 2.0 - 4.0
	_stand_area.add_child(area_col)
	add_child(_stand_area)

func _physics_process(delta: float) -> void:
	_timer -= delta
	match _state:
		State.IDLE:
			for body in _stand_area.get_overlapping_bodies():
				if body.is_on_floor():
					_state = State.SHAKING
					Sound.play("crumble")
					_timer = SHAKE_DURATION
		State.SHAKING:
			position = _base_pos + Vector2(randf_range(-2, 2), 0)
			if _timer <= 0.0:
				_state = State.FALLING
				_fall_velocity = 0.0
				_collision.disabled = true
		State.FALLING:
			_fall_velocity += GRAVITY * delta
			position.y += _fall_velocity * delta
			if position.y > _base_pos.y + FALL_DISTANCE:
				_state = State.GONE
				_timer = RESPAWN_TIME
				visible = false
		State.GONE:
			if _timer <= 0.0 and not _is_player_in_the_way():
				_state = State.IDLE
				position = _base_pos
				visible = true
				_collision.disabled = false

func _is_player_in_the_way() -> bool:
	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = _collision.shape
	query.transform = Transform2D(0.0, get_parent().to_global(_base_pos))
	query.collision_mask = Layers.PLAYER
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
