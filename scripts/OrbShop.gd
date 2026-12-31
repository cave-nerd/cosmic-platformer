extends CanvasLayer
# A stop between two gates. The player walks from stall to stall, and through the gate to go on.

signal shop_closed

const Art = preload("res://scripts/Art.gd")
const Backdrop = preload("res://scripts/Backdrop.gd")
const Burst = preload("res://scripts/Burst.gd")
const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const VoidBody = preload("res://scripts/VoidBody.gd")
const ShopStall = preload("res://scripts/ShopStall.gd")
const ShopLamp = preload("res://scripts/ShopLamp.gd")

const SPEED_COST = 6
const DAMAGE_COST = 10
const FLOOR = 440.0
const GATE_X = 576.0
# How far beside a stall the player stops, and how fast they get there.
const BESIDE = 82.0
const WALK = 620.0
const SCALE = 1.5
# Between items 2 and 3.
const GATE = 0
const ORDER = [1, 2, GATE, 3, 4]
const COUNTER = Vector2(1000, 40)
const ITEMS = [
	{"kind": "health", "x": 130.0, "name": "Stronger heart", "about": "One more point of health, filled.", "lasts": "For the rest of the run", "color": Color(1.0, 0.42, 0.55)},
	{"kind": "speed", "x": 330.0, "name": "Winged boots", "about": "Run 30% faster.", "lasts": "For the next level", "color": Color(0.35, 0.95, 0.6)},
	{"kind": "dash", "x": 822.0, "name": "Dash charge", "about": "One more dash before you have to wait.", "lasts": "For the rest of the run", "color": Color(0.4, 0.8, 1.0)},
	{"kind": "damage", "x": 1022.0, "name": "Keen edge", "about": "Every hit counts double.", "lasts": "For the next level", "color": Color(1.0, 0.65, 0.25)},
]
const PLATE = {"kind": "plate", "x": 130.0, "name": "Shield plate", "about": "Blocks one whole hit, then breaks.", "lasts": "Until something hits you", "color": Color(0.75, 0.65, 1.0)}

# With all the health there is, the first stall sells shield plates instead.
var _sells_plates: bool = has_all_health()
# Each item sells once per visit, so orbs from one good level can't buy everything.
var _sold: Array = []
# Keys pressed on the way in must not do anything.
var _wait: float = 0.4
# Jumping or striking through the exit must not lead straight out of the shop either.
var _gate_wait: float = 1.2
var _choice: int = GATE
var _stick: int = 0
var _t: float = 0.0
var _orbs_shown: float = GameManager.orb_count
var _stage := Node2D.new()
var _hero: PlayerBody
var _lamp := ShopLamp.new()
var _portal: Sprite2D
var _stalls: Dictionary = {}
var _status := Node2D.new()
var _orb_label: Label
var _name_label: Label
var _about_label: Label
var _lasts_label: Label
var _action_label: Label
var _panel_style := StyleBoxFlat.new()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 6
	get_tree().paused = true
	var backdrop = Backdrop.new()
	backdrop.setup(GameManager.current_level, GameManager.get_zone_theme(), 0.0)
	# Over the level, under the stalls.
	backdrop.layer = layer - 1
	add_child(backdrop)
	add_child(_stage)
	_build_stage()
	_build_panel()
	_build_status()
	_lamp.say(ShopLamp.greeting())
	_choose(GATE, true)
	_refresh()

func _build_stage():
	var ground = Art.tiles(Art.GROUND, 1152.0, 64.0, 4)
	ground.position = Vector2(0, FLOOR)
	ground.modulate = Color.WHITE.lerp(Color(GameManager.get_zone_theme()["peak"], 1.0), 0.35)
	_stage.add_child(ground)
	_portal = Art.standing(Art.PORTAL, 150.0)
	_portal.position += Vector2(GATE_X, FLOOR)
	_stage.add_child(_portal)
	for i in ITEMS.size():
		var stall = ShopStall.new()
		var item = _item(i + 1)
		stall.kind = item.kind
		stall.color = item.color
		stall.position = Vector2(item.x, FLOOR)
		_stage.add_child(stall)
		_stalls[i + 1] = stall
	_hero = (VoidBody if GameManager.plays_void() else PlayerBody).new()
	_hero.position = Vector2(GATE_X, FLOOR)
	_hero.scale = Vector2.ONE * SCALE
	_hero.hold(GameManager.owned_weapons[-1])
	if GameManager.has_set(0): _hero.turn_gold()
	_stage.add_child(_hero)
	_lamp.position = Vector2(GATE_X, 208)
	_stage.add_child(_lamp)

func _build_panel():
	var panel = Panel.new()
	_panel_style.bg_color = Color(0.05, 0.04, 0.15, 0.94)
	_panel_style.set_border_width_all(2)
	_panel_style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", _panel_style)
	panel.position = Vector2(226, 470)
	panel.size = Vector2(700, 128)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_name_label = _label(panel, Vector2(0, 8), 700, 24, Color.WHITE)
	_about_label = _label(panel, Vector2(0, 42), 700, 17, Color(0.88, 0.9, 1.0))
	_lasts_label = _label(panel, Vector2(0, 66), 700, 14, Color(0.65, 0.7, 0.9))
	_action_label = _label(panel, Vector2(0, 92), 700, 18, Color(1.0, 0.9, 0.5))
	_label(self, Vector2(0, 610), 1152, 14, Color(0.72, 0.76, 0.95)).text = "[Left / Right]  Walk      [Enter / A]  Buy, or go through the gate      [1 to 4]  Buy at once      [Start]  Go on"

func _build_status():
	add_child(_status)
	_status.draw.connect(_draw_status)
	var results = "Time %s     Deaths %d" % [GameManager.clock(PlayLog.seconds), PlayLog.deaths]
	if GameManager.watch:
		results = "The Long Watch: %s so far" % GameManager.clock(GameManager.watch_time)
	elif GameManager.current_level <= GameManager.RELIC_LEVELS:
		results += "     Relic " + ("found" if GameManager.current_level in GameManager.relics else "still hidden")
	_label(self, Vector2(326, 14), 500, 24, Color(0.85, 0.92, 1.0)).text = "LEVEL %d CLEARED" % GameManager.current_level
	_label(self, Vector2(326, 48), 500, 16, Color(0.75, 0.85, 1.0)).text = results
	var coin = Art.centered(Art.ORB, 38.0)
	coin.position = COUNTER
	add_child(coin)
	_orb_label = _label(self, COUNTER + Vector2(28, -21), 100, 28, ShopStall.GOLD)
	_orb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

func _label(parent: Node, pos: Vector2, width: float, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.position = pos
	label.size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.1))
	label.add_theme_constant_override("outline_size", 5)
	parent.add_child(label)
	return label

func _item(option: int) -> Dictionary:
	return PLATE if option == 1 and _sells_plates else ITEMS[option - 1]

# What the player has, with what the chosen stall would add blinking behind it.
func _draw_status():
	var kind = "" if _choice == GATE or _choice in _sold or is_maxed(_choice) else _item(_choice).kind
	_draw_row(24.0, "health", GameManager.player_max_health, GameManager.MAX_HEALTH, kind, Color(0.35, 0.95, 1.0))
	_draw_row(48.0, "dash", GameManager.max_dash_charges, GameManager.MAX_DASHES, kind, Color(0.45, 1.0, 0.85))
	if _sells_plates or GameManager.plates: _draw_row(72.0, "plate", GameManager.plates, GameManager.MAX_PLATES, kind, Color(0.8, 0.7, 1.0))

func _draw_row(y: float, what: String, has: int, most: int, wanted: String, color: Color):
	_status.draw_set_transform(Vector2(34, y), 0.0, Vector2.ONE * 0.36)
	ShopStall.paint(_status, what, color)
	_status.draw_set_transform(Vector2.ZERO)
	for i in most:
		var pip = Rect2(56 + i * 24, y - 6, 20, 12)
		_status.draw_rect(pip, Color(0.16, 0.17, 0.3, 0.9))
		var fill = clampf(GameManager.player_health - i, 0.0, 1.0) if what == "health" else 1.0
		if i < has:
			_status.draw_rect(pip, Color(color, 0.3))
			_status.draw_rect(Rect2(pip.position, Vector2(pip.size.x * fill, pip.size.y)), color)
		elif i == has and what == wanted: _status.draw_rect(pip, Color(1.0, 1.0, 1.0, 0.45 + 0.4 * sin(_t * 7.0)))

func _refresh():
	for option in _stalls:
		var stall = _stalls[option]
		stall.affordable = GameManager.orb_count >= price(option) and not is_maxed(option)
		stall.show_price(price(option), "SOLD" if option in _sold else "FULL" if is_maxed(option) else "")
	if _choice == GATE:
		var next = GameManager.current_level + (GameManager.WATCH_STEP if GameManager.watch else 1)
		_name_label.text = "The gate"
		_about_label.text = "On to level %d: %s" % [next, HandmadeLevels.NAMES[next]]
		_lasts_label.text = "Your orbs come along" if GameManager.watch else "Orbs you don't spend stay behind" if GameManager.orb_count > 0 else ""
		_action_label.text = "[Enter / A]  Go on"
	else:
		var item = _item(_choice)
		_name_label.text = item.name
		_about_label.text = item.about
		_lasts_label.text = item.lasts
		var missing = price(_choice) - GameManager.orb_count
		_action_label.text = "Sold out until the next shop" if _choice in _sold else "You carry the most you can" if is_maxed(_choice) \
			else "%d more orb%s needed" % [missing, "" if missing == 1 else "s"] if missing > 0 else "[Enter / A]  Buy for %d orbs" % price(_choice)
	var color = Color(0.6, 0.55, 1.0) if _choice == GATE else _item(_choice).color
	_name_label.add_theme_color_override("font_color", color.lightened(0.35))
	_panel_style.border_color = color

func _process(delta: float):
	_wait -= delta
	_gate_wait -= delta
	_t += delta
	_orbs_shown = move_toward(_orbs_shown, GameManager.orb_count, delta * maxf(18.0, absf(_orbs_shown - GameManager.orb_count) * 5.0))
	_orb_label.text = str(roundi(_orbs_shown))
	var pulse = 0.85 + sin(_t * 3.0) * 0.15
	_portal.modulate = Color(pulse, pulse, 1.0) * (1.15 if _choice == GATE else 0.8)
	_portal.modulate.a = 1.0
	_walk(delta)
	_status.queue_redraw()

func _walk(delta: float):
	var goal = _stand_at()
	var before = _hero.position.x
	_hero.position.x = move_toward(before, goal, WALK * delta)
	var moved = _hero.position.x - before
	if moved != 0.0: _hero.scale.x = signf(moved) * SCALE
	elif _choice != GATE: _hero.scale.x = signf(_item(_choice).x - goal) * SCALE
	_hero.animate(delta, Vector2(absf(moved) / delta / SCALE if delta > 0.0 else 0.0, 0), true, false, false)

func _stand_at() -> float:
	if _choice == GATE: return GATE_X
	var x = _item(_choice).x
	return x + BESIDE * signf(GATE_X - x)

func _choose(option: int, quietly: bool = false):
	if option == _choice and not quietly: return
	_choice = option
	for key in _stalls: _stalls[key].lit = key == option
	_lamp.goal_x = GATE_X if option == GATE else _item(option).x
	if not quietly: Sound.play("menu")
	_refresh()

func _step(way: int):
	_choose(ORDER[clampi(ORDER.find(_choice) + way, 0, ORDER.size() - 1)])

func _confirm():
	if _choice == GATE: _close()
	else: _buy(_choice)

func _input(event):
	if event is InputEventMouse: _on_mouse(event)
	elif event is InputEventJoypadButton: _on_pad(event)
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		# A stick held on the way in has to come back first.
		var way = 0 if absf(event.axis_value) < 0.5 else int(signf(event.axis_value))
		if way != _stick and way != 0 and _wait <= 0.0: _step(way)
		_stick = way
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and _wait <= 0.0: _on_key(event)

func _on_key(event: InputEventKey):
	match event.physical_keycode:
		KEY_LEFT, KEY_A: _step(-1)
		KEY_RIGHT, KEY_D: _step(1)
		KEY_1, KEY_KP_1: _buy(1)
		KEY_2, KEY_KP_2: _buy(2)
		KEY_3, KEY_KP_3: _buy(3)
		KEY_4, KEY_KP_4: _buy(4)
		KEY_ENTER, KEY_KP_ENTER: _confirm()
		KEY_SPACE: _confirm_late()
		_: return
	get_viewport().set_input_as_handled()

func _on_pad(event: InputEventJoypadButton):
	# Otherwise Start would close the shop and open the pause menu.
	get_viewport().set_input_as_handled()
	if not event.pressed or _wait > 0.0: return
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT: _step(-1)
		JOY_BUTTON_DPAD_RIGHT: _step(1)
		JOY_BUTTON_A: _confirm_late()
		JOY_BUTTON_START: _close()

func _confirm_late():
	if _choice != GATE or _gate_wait <= 0.0: _confirm()

# Pointing at a stall walks there, and a click on it buys.
func _on_mouse(event: InputEventMouse):
	if _wait > 0.0: return
	var click = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not click and not (event is InputEventMouseMotion and event.relative.length() > 1.0): return
	for option in ORDER:
		var x = GATE_X if option == GATE else _item(option).x
		if not Rect2(x - 80, 230, 160, 220).has_point(event.position): continue
		if click and option == _choice: _confirm_late()
		else: _choose(option)
	if click: get_viewport().set_input_as_handled()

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
	var item = _item(option)
	match item.kind:
		"plate": GameManager.plates += 1
		"health":
			GameManager.player_max_health += 1
			GameManager.player_health += 1
		"speed": GameManager.next_speed_mult = 1.3
		"dash": GameManager.max_dash_charges += 1
		"damage": GameManager.next_damage_mult = 2
	_lamp.say(ShopLamp.THANKS[item.kind], true)
	_refresh()
	_hand_over(option)

func _pay(option: int) -> bool:
	var problem = ""
	if is_maxed(option): problem = "You already carry the most you can."
	elif option in _sold: problem = "That was the only one. Try the next lamp."
	elif GameManager.orb_count < price(option): problem = "That one is %d orbs. You have %d." % [price(option), GameManager.orb_count]
	if problem:
		Sound.play("deny")
		_lamp.say(problem)
		_stalls[option].shake()
		return false
	GameManager.orb_count -= price(option)
	_sold.append(option)
	Sound.play("buy")
	return true

# Orbs fly to the stall, and what they paid for flies to the player.
func _hand_over(option: int):
	var stall = _stalls[option]
	var spot = stall.item_spot()
	for i in 6:
		var orb = Art.centered(Art.ORB, 20.0)
		orb.position = COUNTER
		_stage.add_child(orb)
		var flight = create_tween()
		flight.tween_interval(i * 0.04)
		flight.tween_property(orb, "position", spot, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flight.tween_callback(orb.queue_free)
	var item = _item(option)
	var gift = Node2D.new()
	gift.draw.connect(func(): ShopStall.paint(gift, item.kind, item.color))
	gift.position = spot
	gift.scale = Vector2.ONE * 1.2
	_stage.add_child(gift)
	var move = create_tween()
	move.tween_interval(0.35)
	move.tween_method(func(share): _carry(gift, spot, share), 0.0, 1.0, 0.45)
	move.tween_callback(func():
		var burst = Burst.new()
		burst.position = gift.position
		burst.color = item.color
		burst.amount = 26
		burst.initial_velocity_max = 220.0
		_stage.add_child(burst)
		gift.queue_free())

func _carry(gift: Node2D, from: Vector2, share: float):
	var to = _hero.position + Vector2(0, -44)
	gift.position = from.lerp(to, share * share) + Vector2(0, -sin(share * PI) * 50.0)
	gift.scale = Vector2.ONE * lerpf(1.2, 0.5, share)

func _close():
	get_tree().paused = false
	shop_closed.emit()
	queue_free()
