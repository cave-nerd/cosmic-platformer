extends "res://scripts/Foe.gd"

var display_name: String = ""
var defeat_message: String = ""
var phase: int = 1
var _bar_fg: ColorRect
var _bar_width: float = 60.0
var _home: Vector2

func _ready() -> void:
	super()
	set_physics_process(false)

func _build_bar(width: float, y: float, color: Color) -> void:
	_bar_width = width
	for c in [Color(0.12, 0.0, 0.08), color]:
		_bar_fg = ColorRect.new()
		_bar_fg.color = c
		_bar_fg.size = Vector2(width, 8)
		_bar_fg.position = Vector2(-width / 2.0, y)
		add_child(_bar_fg)

func activate(hp: int) -> void:
	max_health = hp
	health = hp
	_home = position
	add_to_group("bosses")
	set_physics_process(true)
	_hud().show_boss_bar(display_name)

func restart() -> void:
	health = max_health
	position = _home
	velocity = Vector2.ZERO
	_show_health()

func _show_health() -> void:
	_bar_fg.size.x = _bar_width * max(health, 0) / float(max_health)
	_hud().update_boss_health(health, max_health)

func _hud() -> Node:
	return get_node("/root/World/HUD")

func _update_alert(_delta: float) -> void:
	is_alerted = true

func _ignores_veil() -> bool:
	return true

func knock_back(_push: float) -> void:
	pass

func take_damage(amount: int) -> void:
	super(amount)
	_show_health()

func die() -> void:
	if _dead: return
	remove_from_group("bosses")
	Sound.play("boss_die")
	get_node("/root/World/Camera2D").shake(14.0)
	if get_tree().get_nodes_in_group("bosses").is_empty():
		Sound.play("unlock")
		Sound.music("zone%d" % GameManager.get_zone())
	_hud().update_boss_health(0, max_health)
	_hud().show_message(defeat_message, Color(1.0, 0.75, 0.1))
	super()
