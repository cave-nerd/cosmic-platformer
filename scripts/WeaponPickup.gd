extends Area2D

const Art = preload("res://scripts/Art.gd")
const Layers = preload("res://scripts/Layers.gd")

const BLADE_TINT = Color(2.0, 0.9, 2.4)
const GUN_TINTS = {"nebula_scatter": Color(1.0, 0.5, 0.9), "star_cannon": Color(1.0, 0.85, 0.35)}

var weapon_id: String = ""
var float_time: float = 0.0
var base_y: float     = 0.0

func setup(id: String):
	weapon_id = id
	base_y    = global_position.y
	collision_layer = 0
	collision_mask = Layers.PLAYER
	_build_visual()
	body_entered.connect(_on_body_entered)

func _build_visual():
	if weapon_id == "void_blade":
		var blade = Art.centered(Art.DAGGER, 44.0)
		blade.modulate = BLADE_TINT
		add_child(blade)
	else:
		var gun = Art.centered(Art.GUN, 34.0)
		gun.modulate = GUN_TINTS.get(weapon_id, Color.WHITE)
		add_child(gun)

	var col   = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(32, 36)
	col.shape  = shape
	add_child(col)

func _process(delta):
	if weapon_id == "": return
	float_time += delta
	global_position.y = base_y + sin(float_time * 1.8) * 7.0

func _on_body_entered(body):
	if body.has_method("collect_weapon"):
		body.collect_weapon(weapon_id)
		queue_free()
