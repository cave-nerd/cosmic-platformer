extends CanvasLayer

signal shop_closed

const SPEED_COST = 6
const DAMAGE_COST = 10
const ORIGIN = Vector2(336, 154)
const ITEMS = [
	["1 / Up", "+1 Max HP", Color(0.5, 1.0, 0.6)],
	["2 / Left", "+30% speed, next level", Color(0.3, 0.9, 0.5)],
	["3 / Right", "+1 Dash charge", Color(0.4, 0.8, 1.0)],
	["4 / Down", "Double damage, next level", Color(1.0, 0.65, 0.2)],
]

# With all the health there is, the first slot sells shield plates instead.
var _sells_plates: bool = has_all_health()
var _orb_label: Label
var _info_label: Label
var _item_labels: Array = []
# Each item sells once per visit, so orbs from one good level can't buy everything.
var _sold: Array = []
# The arrows also move and jump, so keys pressed on the way in must not buy anything.
var _wait: float = 0.4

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
	for i in ITEMS.size():
		_item_labels.append(_label("", 85 + 34 * i, ITEMS[i][2]))
	_info_label = _label("", 235, Color(1.0, 0.9, 0.4))
	var results = "Time %d:%02d     Deaths %d" % [int(PlayLog.seconds) / 60, int(PlayLog.seconds) % 60, PlayLog.deaths]
	if GameManager.watch:
		results = "The Long Watch: %s so far" % GameManager.clock(GameManager.watch_time)
	elif GameManager.current_level <= GameManager.RELIC_LEVELS:
		results += "     Relic " + ("found" if GameManager.current_level in GameManager.relics else "still hidden")
	_label(results, 265, Color(0.7, 0.85, 1.0))
	_label("[Enter / Start]  Continue to next level", 295, Color(0.6, 0.6, 0.8))
	_refresh()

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

func _refresh():
	_orb_label.text = "Your orbs: " + str(GameManager.orb_count)
	for i in ITEMS.size():
		var option = i + 1
		var state = "most you can carry" if is_maxed(option) else "sold" if option in _sold else "%d orbs" % price(option)
		var item = ITEMS[i][1]
		if i == 0 and _sells_plates: item = "+1 Shield plate" if is_maxed(1) else "+1 Shield plate, blocks one hit"
		_item_labels[i].text = "[%s]  %s  —  %s" % [ITEMS[i][0], item, state]
		_item_labels[i].modulate.a = 0.45 if is_maxed(option) or option in _sold or GameManager.orb_count < price(option) else 1.0

func _process(delta):
	_wait -= delta

func _input(event):
	if event is InputEventJoypadButton and event.pressed:
		# Otherwise Start would close the shop and open the pause menu.
		get_viewport().set_input_as_handled()
		if _wait > 0.0: return
		match event.button_index:
			JOY_BUTTON_DPAD_UP: _buy(1)
			JOY_BUTTON_DPAD_LEFT: _buy(2)
			JOY_BUTTON_DPAD_RIGHT: _buy(3)
			JOY_BUTTON_DPAD_DOWN: _buy(4)
			JOY_BUTTON_START: _close()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo or _wait > 0.0: return
	match event.physical_keycode:
		KEY_1, KEY_KP_1, KEY_UP: _buy(1)
		KEY_2, KEY_KP_2, KEY_LEFT: _buy(2)
		KEY_3, KEY_KP_3, KEY_RIGHT: _buy(3)
		KEY_4, KEY_KP_4, KEY_DOWN: _buy(4)
		KEY_ENTER, KEY_KP_ENTER: _close()
		_: return
	get_viewport().set_input_as_handled()

static func has_all_health() -> bool:
	return GameManager.player_max_health >= GameManager.MAX_HEALTH

# What the lasting upgrades cost goes up with every one bought.
static func price(option: int) -> int:
	match option:
		1 when has_all_health(): return 12 + 6 * GameManager.plates
		1: return 8 + 3 * (GameManager.player_max_health - GameManager.START_HEALTH)
		2: return SPEED_COST
		3: return 12 + 6 * (GameManager.max_dash_charges - GameManager.START_DASHES)
	return DAMAGE_COST

static func is_maxed(option: int) -> bool:
	return option == 1 and has_all_health() and GameManager.plates >= GameManager.MAX_PLATES or option == 3 and GameManager.max_dash_charges >= GameManager.MAX_DASHES

func _buy(option: int):
	if not _pay(option): return
	match option:
		1 when _sells_plates:
			GameManager.plates += 1
			_info_label.text = "A shield plate! It lasts until something hits you."
		1:
			GameManager.player_max_health += 1
			GameManager.player_health += 1
			_info_label.text = "Max HP increased!"
		2:
			GameManager.next_speed_mult = 1.3
			_info_label.text = "Faster on the next level!"
		3:
			GameManager.max_dash_charges += 1
			_info_label.text = "Extra dash charge!"
		4:
			GameManager.next_damage_mult = 2
			_info_label.text = "Double damage on the next level!"
	_refresh()

func _pay(option: int) -> bool:
	var problem = ""
	if is_maxed(option): problem = "You already have the most you can carry."
	elif option in _sold: problem = "Sold out until the next shop."
	elif GameManager.orb_count < price(option): problem = "Not enough orbs (need %d)" % price(option)
	if problem:
		Sound.play("deny")
		_info_label.text = problem
		return false
	GameManager.orb_count -= price(option)
	_sold.append(option)
	Sound.play("buy")
	return true

func _close():
	get_tree().paused = false
	shop_closed.emit()
	queue_free()
