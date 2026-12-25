extends Area2D

const Layers = preload("res://scripts/Layers.gd")

var speed: float       = 580.0
var direction: float   = 1.0
var damage: int        = 1
var proj_color: Color  = Color(0.1, 0.95, 0.7)
var proj_size: Vector2 = Vector2(18, 5)
var from_player: bool  = false
var angle: float       = 0.0
var pierce: bool       = false
var life: float        = 2.2
var _vis: ColorRect

func _ready():
	_set_side()
	_vis = _rect(proj_size, proj_color)
	_rect(proj_size * Vector2(1.6, 2.5), Color(proj_color, 0.35))

	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = proj_size
	add_child(col)
	body_entered.connect(_on_hit)

func _rect(size: Vector2, color: Color) -> ColorRect:
	var rect = ColorRect.new()
	rect.color = color
	rect.size = size
	rect.position = -size / 2.0
	add_child(rect)
	return rect

func _set_side():
	collision_layer = 0 if from_player else Layers.SHOT
	collision_mask = Layers.WORLD | (Layers.ENEMY if from_player else Layers.PLAYER)

func _physics_process(delta):
	position += Vector2(direction * cos(angle), sin(angle)) * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func deflect():
	if from_player: return
	Sound.play("deflect")
	from_player = true
	direction *= -1
	speed *= 1.2
	damage *= 2
	life = 2.2
	_vis.color = Color(0.3, 1.0, 0.4)
	_set_side.call_deferred()

func _on_hit(body):
	if is_queued_for_deletion(): return
	if body.has_method("take_damage"):
		if body.collision_layer == Layers.PLAYER:
			body.take_damage(damage, "shot")
		else:
			body.take_damage(damage)
		if pierce: return
	queue_free()
