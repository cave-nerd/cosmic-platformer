extends CanvasLayer

signal shop_closed

const MAX_HEALTH = 8
const MAX_DASHES = 4
const ORIGIN = Vector2(336, 154)

var _orb_label: Label
var _info_label: Label

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_build_ui()

func _build_ui():
	_rect(Vector2.ZERO, Vector2(1152, 648), Color(0.0, 0.0, 0.05, 0.78))
	_rect(ORIGIN - Vector2(2, 2), Vector2(484, 344), Color(0.4, 0.3, 0.8, 0.9))
	_rect(ORIGIN, Vector2(480, 340), Color(0.06, 0.04, 0.18))

	_label("=== COSMIC SHOP ===", 15, Color(0.8, 0.75, 1.0))
	_orb_label = _label("", 45, Color(1.0, 0.88, 0.3))
	_label("[1 / Up]  +1 Max HP  —  5 orbs", 85, Color(0.5, 1.0, 0.6))
	_label("[2 / Left]  +30% speed, next level  —  3 orbs", 119, Color(0.3, 0.9, 0.5))
	_label("[3 / Right]  +1 Dash charge  —  4 orbs", 153, Color(0.4, 0.8, 1.0))
	_label("[4 / Down]  Double damage, next level  —  4 orbs", 187, Color(1.0, 0.65, 0.2))
	_info_label = _label("", 235, Color(1.0, 0.9, 0.4))
	var results = "Time %d:%02d     Deaths %d" % [int(PlayLog.seconds) / 60, int(PlayLog.seconds) % 60, PlayLog.deaths]
	if GameManager.current_level <= GameManager.RELIC_LEVELS:
		results += "     Relic " + ("found" if GameManager.current_level in GameManager.relics else "still hidden")
	_label(results, 265, Color(0.7, 0.85, 1.0))
	_label("[Enter / Start]  Continue to next level", 295, Color(0.6, 0.6, 0.8))
	_refresh_orb_count()

func _rect(pos: Vector2, size: Vector2, color: Color):
	var rect = ColorRect.new()
	rect.position = pos
	rect.size = size
	rect.color = color
	add_child(rect)

func _label(text: String, y: float, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.position = ORIGIN + Vector2(35, y)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func _refresh_orb_count():
	_orb_label.text = "Your orbs: " + str(GameManager.orb_count)

func _input(event):
	if event is InputEventJoypadButton and event.pressed:
		# Otherwise Start would close the shop and open the pause menu.
		get_viewport().set_input_as_handled()
		match event.button_index:
			JOY_BUTTON_DPAD_UP: _buy(1)
			JOY_BUTTON_DPAD_LEFT: _buy(2)
			JOY_BUTTON_DPAD_RIGHT: _buy(3)
			JOY_BUTTON_DPAD_DOWN: _buy(4)
			JOY_BUTTON_START: _close()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_1: _buy(1)
		KEY_2: _buy(2)
		KEY_3: _buy(3)
		KEY_4: _buy(4)
		KEY_ENTER, KEY_KP_ENTER: _close()
		_: return
	get_viewport().set_input_as_handled()

func _buy(option: int):
	match option:
		1:
			if _pay(5, GameManager.player_max_health >= MAX_HEALTH):
				GameManager.player_max_health += 1
				GameManager.player_health += 1
				_info_label.text = "Max HP increased!"
		2:
			if _pay(3, GameManager.next_speed_mult > 1.0):
				GameManager.next_speed_mult = 1.3
				_info_label.text = "Faster on the next level!"
		3:
			if _pay(4, GameManager.max_dash_charges >= MAX_DASHES):
				GameManager.max_dash_charges += 1
				_info_label.text = "Extra dash charge!"
		4:
			if _pay(4, GameManager.next_damage_mult > 1):
				GameManager.next_damage_mult = 2
				_info_label.text = "Double damage on the next level!"
	_refresh_orb_count()

func _pay(cost: int, already_maxed: bool) -> bool:
	if already_maxed:
		Sound.play("deny")
		_info_label.text = "You already have the most you can carry."
		return false
	if GameManager.orb_count < cost:
		Sound.play("deny")
		_info_label.text = "Not enough orbs (need %d)" % cost
		return false
	GameManager.orb_count -= cost
	Sound.play("buy")
	return true

func _close():
	get_tree().paused = false
	shop_closed.emit()
	queue_free()
