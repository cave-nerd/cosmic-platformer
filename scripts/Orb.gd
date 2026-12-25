extends Area2D

const Burst = preload("res://scripts/Burst.gd")
const Art = preload("res://scripts/Art.gd")
const Layers = preload("res://scripts/Layers.gd")

var _t: float = 0.0
var _sprite: Sprite2D

func _ready():
	collision_layer = 0
	collision_mask = Layers.PLAYER
	_sprite = Art.centered(Art.ORB, 20.0)
	add_child(_sprite)
	var col = CollisionShape2D.new()
	col.shape = CircleShape2D.new()
	col.shape.radius = 11
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta):
	_t += delta
	_sprite.position.y = sin(_t * 2.5) * 5.0

func _on_body_entered(_body):
	var hud = get_node_or_null("/root/World/HUD")
	if hud: hud.add_orb()
	Sound.play("orb")
	Burst.at(get_tree(), global_position, Color(1.0, 0.85, 0.3), 6, 90.0)
	queue_free()
