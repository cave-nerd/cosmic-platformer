extends "res://scripts/Foe.gd"

func _ready() -> void:
	super()
	_build_body(Art.SOLDIER, Vector2(28, 48))
