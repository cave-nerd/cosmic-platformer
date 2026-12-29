extends Area2D

const Anvil = preload("res://scripts/Anvil.gd")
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
var trail: CPUParticles2D
var _vis: ColorRect
var _skin: Sprite2D

func _ready():
	_set_side()
	_vis = _rect(proj_size, proj_color)
	_rect(proj_size * Vector2(1.6, 2.5), Color(proj_color, 0.35))

	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	# The glow of the player's own shots counts too.
	col.shape.size = Vector2(proj_size.x, maxf(proj_size.y, 12.0)) if from_player else proj_size
	add_child(col)
	body_entered.connect(_on_hit)

func _rect(size: Vector2, color: Color) -> ColorRect:
	var rect = ColorRect.new()
	rect.color = color
	rect.size = size
	rect.position = -size / 2.0
	add_child(rect)
	return rect

# Shows the shot as one picture of a strip instead of a bar.
func wear(strip: Texture2D, pictures: int, which: int):
	for rect in get_children().filter(func(n): return n is ColorRect): rect.hide()
	_skin = _picture(strip, pictures, which, proj_color)
	_skin.scale = Vector2(minf(proj_size.x, proj_size.y) * 2.2, maxf(proj_size.x, proj_size.y) * 1.7) / strip.get_height()
	add_child(_skin)
	var core = _picture(strip, pictures, which, Color(1.0, 1.0, 0.9))
	core.scale = Vector2.ONE * 0.55
	_skin.add_child(core)
	_aim_skin()

func _picture(strip: Texture2D, pictures: int, which: int, color: Color) -> Sprite2D:
	var picture = Sprite2D.new()
	picture.texture = strip
	picture.hframes = pictures
	picture.frame = which
	picture.self_modulate = color
	return picture

# The tip of a flying flame points back the way it came.
func _aim_skin():
	if proj_size.x > proj_size.y: _skin.rotation = -direction * PI / 2.0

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
	if trail: trail.modulate = Color(0.3, 1.0, 0.4)
	if _skin:
		_skin.self_modulate = Color(0.3, 1.0, 0.4)
		_aim_skin()
	_set_side.call_deferred()

func _on_hit(body):
	if is_queued_for_deletion(): return
	if body.has_method("take_damage"):
		if body.collision_layer == Layers.PLAYER:
			body.take_damage(damage, "shot")
		else:
			body.take_damage(damage)
		# An anvil rings but doesn't stop a shot, or it would shelter whoever is behind it.
		if pierce or body is Anvil: return
	queue_free()
