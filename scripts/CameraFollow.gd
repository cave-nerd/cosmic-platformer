extends Camera2D

var _shake: float = 0.0

func _ready():
	zoom = Vector2(1.2, 1.2)
	position_smoothing_enabled = true
	position_smoothing_speed = 5.0

func shake(strength: float):
	if Settings.values.shake: _shake = maxf(_shake, strength)

func _process(delta):
	_shake = move_toward(_shake, 0.0, delta * 25.0)
	offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	var player = get_node_or_null("/root/World/Player")
	if player:
		global_position = player.global_position + Vector2(0, -40)
