extends AnimatableBody2D

const Art = preload("res://scripts/Art.gd")
const WIDTH: float = 130.0

var skin: CanvasItem = null
var travel: Vector2 = Vector2.ZERO
var speed: float = 0.8
var _t: float = 0.0
var _start_pos: Vector2

func _ready():
	_start_pos = position
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(WIDTH, 16)
	col.position = Vector2(0, -8)
	add_child(col)

	if skin:
		skin.position.y = -16.0
		add_child(skin)
		return
	var art = Art.tiles(Art.CRYSTAL, WIDTH, 26.0)
	art.position.y = -18.0
	art.modulate = Color(0.7, 1.0, 1.0)
	add_child(art)

func configure(to: Vector2, sp: float, phase: float):
	travel = to
	speed = sp
	_t = phase

func _physics_process(delta):
	_t += delta * speed
	position = _start_pos + travel * (sin(_t * PI) * 0.5 + 0.5)
