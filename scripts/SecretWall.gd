extends Area2D
# Looks like stone, but the player can walk through it, and it fades to show what's behind.

const Art = preload("res://scripts/Art.gd")
const Layers = preload("res://scripts/Layers.gd")

func setup(size: Vector2, tint: Color, skin: CanvasItem = null):
	collision_layer = 0
	collision_mask = Layers.PLAYER
	z_index = 3
	var art = skin if skin else Art.tiles(Art.GROUND, size.x, 32.0, roundi(size.y / 32.0))
	art.position.y = -size.y / 2.0
	art.modulate = tint
	add_child(art)
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = size
	add_child(col)

func _physics_process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 0.2 if has_overlapping_bodies() else 1.0, delta * 4.0)
