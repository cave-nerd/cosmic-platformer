extends CharacterBody2D

const Burst = preload("res://scripts/Burst.gd")
const Art = preload("res://scripts/Art.gd")
const Layers = preload("res://scripts/Layers.gd")
const Orb = preload("res://scripts/Orb.gd")
const PowerUp = preload("res://scripts/PowerUp.gd")
const Walker = preload("res://scripts/Walker.gd")
const Projectile = preload("res://scripts/Projectile.gd")

const GRAVITY = 980.0
const KNOCKBACK_TIME = 0.18

var health: int = 2
var max_health: int = 2
var direction: float = 1.0
var start_x: float = 0.0
var is_alerted: bool = false

var detection_radius: float = 200.0
var patrol_range: float = 120.0
var alert_time: float = 3.0
var contact_damage: int = 1
var orb_drops: int = 1
var mending_chance: float = 0.0
var hit_color: Color = Color(1.5, 0.5, 0.5)
var death_color: Color = Color(1.0, 0.4, 0.45)

var player: Node2D = null
var _speed: float = 60.0
var _alert_linger: float = 0.0
var _flash_timer: float = 0.0
var _knockback_timer: float = 0.0
var _half_width: float = 12.0
var _dead: bool = false
# How many songs it still sleeps from.
var _songs: int = 0
var _sprite: Node2D
var _hurt_area: Area2D

var _pace: float = GameManager.rule("pace")

func _ready() -> void:
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD
	start_x = global_position.x
	player = get_node_or_null("/root/World/Player")

func _build_body(tex: Texture2D, size: Vector2) -> void:
	_sprite = Walker.new(tex, size.y) if tex in Walker.CUTS else Art.standing(tex, size.y)
	add_child(_sprite)
	_build_shape(size)

func _build_shape(size: Vector2) -> void:
	_half_width = size.x / 2.0 - 2.0
	var col = CollisionShape2D.new()
	col.shape = CapsuleShape2D.new()
	col.shape.radius = _half_width
	col.shape.height = size.y - 2.0
	col.position.y = -col.shape.height / 2.0
	add_child(col)

	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 0
	_hurt_area.collision_mask = Layers.PLAYER
	var hurt_col = CollisionShape2D.new()
	hurt_col.shape = RectangleShape2D.new()
	hurt_col.shape.size = size
	hurt_col.position.y = -size.y / 2.0
	_hurt_area.add_child(hurt_col)
	add_child(_hurt_area)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	_update_alert(delta)

	if _knockback_timer > 0.0:
		_knockback_timer -= delta
	else:
		_think(delta)
		if is_on_floor() and velocity.x != 0.0 and not _floor_ahead(sign(velocity.x)):
			velocity.x = 0.0
			if not is_alerted:
				direction *= -1.0

	if _flash_timer > 0.0:
		_flash_timer -= delta
	modulate = _tint()

	move_and_slide()
	if _sprite is Walker: _sprite.animate(delta, velocity.x, is_on_floor(), direction)
	elif _sprite: _sprite.flip_h = direction > 0.0
	_touch_player()

func _think(_delta: float) -> void:
	if is_alerted:
		_chase(_speed * 1.5)
	else:
		_patrol()

func _patrol() -> void:
	var offset = global_position.x - start_x
	if abs(offset) > patrol_range and sign(offset) == direction:
		direction *= -1.0
	elif is_on_wall():
		direction = sign(get_wall_normal().x)
	velocity.x = direction * _speed

func _chase(speed: float) -> void:
	_face_player()
	var close = abs(player.global_position.x - global_position.x) < 4.0
	velocity.x = 0.0 if close else direction * speed

func _face_player() -> void:
	direction = -1.0 if player.global_position.x < global_position.x else 1.0

func _update_alert(delta: float) -> void:
	var seen = not player.misty_veil_active \
		and global_position.distance_to(player.global_position) < detection_radius
	if seen:
		is_alerted = true
		_alert_linger = alert_time
	elif is_alerted:
		_alert_linger -= delta
		is_alerted = _alert_linger > 0.0

func _floor_ahead(dir: float) -> bool:
	var from = global_position + Vector2(dir * (_half_width + 4.0), -10.0)
	var query = PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 40), Layers.WORLD)
	if get_world_2d().direct_space_state.intersect_ray(query).is_empty(): return false
	return not _spikes_at(dir * (_half_width + 4.0)) or _spikes_at(0.0)

func _spikes_at(offset: float) -> bool:
	var from = global_position + Vector2(offset, -40.0)
	var query = PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 40), Layers.SPIKE)
	query.collide_with_areas = true
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _ignores_veil() -> bool:
	return false

func _touch_player() -> void:
	if player.misty_veil_active and not _ignores_veil():
		return
	if _hurt_area.overlaps_body(player):
		player.take_damage(contact_damage, "touched " + get_script().resource_path.get_file().get_basename())

func _tint() -> Color:
	return hit_color if _flash_timer > 0.0 else Color.WHITE

func _shoot(speed: float, offset: Vector2, color: Color, size: Vector2) -> Node2D:
	Sound.play("enemy_shot")
	var proj = Projectile.new()
	proj.speed = speed * _pace
	proj.direction = direction
	proj.proj_color = color
	proj.proj_size = size
	proj.position = global_position + Vector2(offset.x * direction, offset.y)
	get_tree().current_scene.add_child(proj)
	return proj

func knock_back(push: float) -> void:
	velocity.x = push
	_knockback_timer = KNOCKBACK_TIME

# Hummed to sleep: it neither moves nor hurts, until it is struck or the song wears off.
func lull(seconds: float) -> void:
	if _dead: return
	_songs += 1
	velocity = Vector2.ZERO
	set_physics_process(false)
	modulate = Color(0.5, 0.5, 0.95)
	get_tree().create_timer(seconds, false, true).timeout.connect(_stir)

func _stir() -> void:
	_songs -= 1
	if _songs == 0: set_physics_process(true)

func is_asleep() -> bool:
	return not _dead and _songs > 0 and not is_physics_processing()

func take_damage(amount: int) -> void:
	if _dead: return
	if is_asleep():
		amount *= 2
		set_physics_process(true)
		# What it dreamt does the Void good.
		if health <= amount: player.mend(0.25)
	health -= amount
	is_alerted = true
	_alert_linger = alert_time
	_flash_timer = 0.1
	Sound.play("hit")
	Burst.at(get_tree(), global_position + Vector2(0, -22), Color(1.0, 0.9, 0.7), 5, 110.0)
	if health <= 0:
		die()

func die() -> void:
	if _dead: return
	_dead = true
	Sound.play("enemy_die")
	Burst.at(get_tree(), global_position + Vector2(0, -20), death_color, 18, 200.0)
	var collectibles = get_node("/root/World/Collectibles")
	for i in orb_drops:
		var orb = Orb.new()
		var spread = Vector2(randf_range(-40, 40), randf_range(-20, 0)) if orb_drops > 1 else Vector2.ZERO
		orb.position = global_position + Vector2(0, -16) + spread
		collectibles.add_child.call_deferred(orb)
	if GameManager.mode == "adventure" and randf() < mending_chance:
		var shard = PowerUp.new()
		shard.position = global_position + Vector2(0, -44)
		shard.setup("mending_shard")
		get_node("/root/World/PowerUps").add_child.call_deferred(shard)
	queue_free()
