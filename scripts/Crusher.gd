extends Node2D
# A stone that hangs from a ceiling and slams down when the player walks underneath. It flattens enemies too.

const Art = preload("res://scripts/Art.gd")
const Burst = preload("res://scripts/Burst.gd")
const Layers = preload("res://scripts/Layers.gd")
const SIZE = Vector2(64, 48)
const WARNING = 0.45
const REST = 0.7
const RISE_SPEED = 95.0

enum State { WAITING, SHAKING, FALLING, RESTING, RISING }

var state: State = State.WAITING
var _drop: float
var _timer: float = 0.0
var _speed: float = 0.0
var _stone: Node2D
var _hit_zone: Area2D

# The node sits on the ceiling's underside; drop is how far the floor is below it.
func setup(floor_distance: float):
	_drop = floor_distance - SIZE.y - 10.0
	_stone = Node2D.new()
	add_child(_stone)
	_stone.add_child(Art.tiles(Art.GROUND, SIZE.x, 24.0, 2))
	_stone.modulate = Color(1.5, 1.15, 1.15)
	for i in 4:
		var tooth = Polygon2D.new()
		var x = -SIZE.x / 2.0 + i * 16.0
		tooth.polygon = PackedVector2Array([Vector2(x, SIZE.y), Vector2(x + 16, SIZE.y), Vector2(x + 8, SIZE.y + 10)])
		tooth.color = Color(0.75, 0.75, 0.9)
		_stone.add_child(tooth)
	_hit_zone = Area2D.new()
	_hit_zone.collision_layer = 0
	_hit_zone.collision_mask = Layers.PLAYER | Layers.ENEMY
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = SIZE - Vector2(8, 0)
	col.position.y = SIZE.y / 2.0 + 5.0
	_hit_zone.add_child(col)
	_stone.add_child(_hit_zone)

func _physics_process(delta: float) -> void:
	_timer -= delta
	match state:
		State.WAITING:
			var player = get_node("/root/World/Player")
			var away = player.global_position - global_position
			if absf(away.x) < SIZE.x / 2.0 and away.y > 0.0 and away.y < _drop + SIZE.y + 30.0:
				state = State.SHAKING
				_timer = WARNING
				Sound.play("crumble")
		State.SHAKING:
			_stone.position.x = randf_range(-2.0, 2.0)
			if _timer <= 0.0:
				state = State.FALLING
				_stone.position.x = 0.0
				_speed = 150.0
		State.FALLING:
			_speed += 2600.0 * delta
			_stone.position.y = minf(_stone.position.y + _speed * delta, _drop)
			_hit()
			if _stone.position.y >= _drop:
				state = State.RESTING
				_timer = REST
				Sound.play("slam")
				_shake(4.0)
				Burst.at(get_tree(), global_position + Vector2(0, _drop + SIZE.y), Color(0.6, 0.6, 0.75), 14)
		State.RESTING:
			_hit()
			if _timer <= 0.0: state = State.RISING
		State.RISING:
			_stone.position.y = move_toward(_stone.position.y, 0.0, RISE_SPEED * delta)
			if _stone.position.y == 0.0: state = State.WAITING

func _hit() -> void:
	for body in _hit_zone.get_overlapping_bodies():
		if body.collision_layer == Layers.PLAYER: body.take_damage(1, "crusher")
		# Only the slam itself, or guards would die by walking into a stone at rest.
		elif (state == State.FALLING or _timer > REST - 0.1) and not body.is_in_group("bosses"):
			body.die()
			_shake(7.0)

func _shake(strength: float) -> void:
	get_node("/root/World/Camera2D").shake(strength)
