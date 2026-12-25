extends Area2D

const Layers = preload("res://scripts/Layers.gd")

var power_type: String = "speed_boost"
var _float_t: float = 0.0
var _base_y: float = 0.0
var _vis: ColorRect = null

func setup(type: String) -> void:
	power_type = type
	_base_y = position.y
	collision_layer = 0
	collision_mask = Layers.PLAYER
	_build_visual()
	body_entered.connect(_on_body_entered)

func _build_visual() -> void:
	# Collision shape
	var col = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 14.0
	col.shape = circle
	add_child(col)

	# Determine color and label text by type
	var main_color: Color
	var label_text: String
	match power_type:
		"speed_boost":
			main_color = Color(0.2, 1.0, 0.5)
			label_text = "S"
		"damage_boost":
			main_color = Color(1.0, 0.4, 0.1)
			label_text = "D"
		"shield":
			main_color = Color(0.3, 0.6, 1.0)
			label_text = "\u2605"
		"mending_core", "mending_shard":
			main_color = Color(1.0, 0.35, 0.65)
			label_text = "+"
		_:
			main_color = Color(1.0, 1.0, 1.0)
			label_text = "?"

	# Main ColorRect
	_vis = ColorRect.new()
	_vis.color = main_color
	_vis.size = Vector2(24, 24)
	_vis.position = Vector2(-12, -12)
	add_child(_vis)

	# Accent ColorRect (small center)
	var accent = ColorRect.new()
	accent.color = Color(main_color.r + 0.2, main_color.g + 0.2, main_color.b + 0.2, 1.0).clamp()
	accent.size = Vector2(8, 8)
	accent.position = Vector2(-4, -4)
	add_child(accent)

	# Label
	var lbl = Label.new()
	lbl.text = label_text
	lbl.position = Vector2(-5, -8)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	add_child(lbl)

func _process(delta: float) -> void:
	_float_t += delta
	position.y = _base_y + sin(_float_t * 2.2) * 6.0
	if _vis:
		_vis.modulate.a = 0.8 + sin(_float_t * 4.0) * 0.2

func _on_body_entered(body) -> void:
	if not body.has_method("take_damage"):
		return
	if not "invincible_timer" in body:
		return

	match power_type:
		"speed_boost":
			if "_power_speed_timer" in body:
				body._power_speed_timer = 8.0
			if "_power_speed_mult" in body:
				body._power_speed_mult = 1.6
		"damage_boost":
			if "_power_damage_timer" in body:
				body._power_damage_timer = 8.0
			if "_power_damage_mult" in body:
				body._power_damage_mult = 2
		"shield":
			body.invincible_timer = max(body.invincible_timer, 4.0)

		"mending_core":
			body.add_mending(0.30, 40.0)
		"mending_shard":
			body.add_mending(0.10, 20.0)

	Sound.play("power_up")
	# HUD message
	var hud = get_node_or_null("/root/World/HUD")
	if hud and hud.has_method("show_message"):
		match power_type:
			"speed_boost":
				hud.show_message("SPEED BOOST!", Color(0.2, 1.0, 0.5))
			"damage_boost":
				hud.show_message("DAMAGE UP!", Color(1.0, 0.5, 0.1))
			"shield":
				hud.show_message("SHIELD!", Color(0.3, 0.8, 1.0))
			"mending_core", "mending_shard":
				hud.show_message("MENDING!\nFlags heal more for a while", Color(1.0, 0.6, 0.8))

	queue_free()
