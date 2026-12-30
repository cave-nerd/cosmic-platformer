extends Control

const Art = preload("res://scripts/Art.gd")
const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")
const LevelSelect = preload("res://scripts/LevelSelect.gd")
const RelicMenu = preload("res://scripts/RelicMenu.gd")
const Relics = preload("res://scripts/Relics.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const VoidBody = preload("res://scripts/VoidBody.gd")
const VoidFigure = preload("res://scripts/VoidFigure.gd")
const OptionsMenu = preload("res://scripts/OptionsMenu.gd")
const SceneMenu = preload("res://scripts/SceneMenu.gd")
const Ending = preload("res://scripts/Ending.gd")
const Intro = preload("res://scripts/Intro.gd")

const MODES = {
	"adventure": "Flags save your progress and heal you.\nDying returns you to the last one.",
	"rogue": "One life for the whole run.\nDying sends you back to level 1.",
	"watch": "Every keeper, one after another.\nOne life, against the clock.",
}
const PANEL_SIZE = Vector2(340, 120)
const GROUND = 326.0

var _hero: PlayerBody
var _guest: VoidFigure
var _panels: Dictionary = {}
# A key of MODES.
var _choice: String
var _statuses: Dictionary = {}
var _marks: Dictionary = {}
var _difficulties: Dictionary = {}
var _about: Label
var _controls: Label
var _prompt: Button
var _erase_prompt: Button
var _overlay: CanvasLayer
var _erase_armed: bool = false

func _ready():
	GameManager.practice = false
	GameManager.watch = false
	Sound.music("title")
	var wanted = Settings.values.difficulty
	GameManager.difficulty = wanted if wanted in GameManager.DIFFICULTIES else "normal"
	GameManager.mode = GameManager.last_played_mode()
	var back = ColorRect.new()
	back.color = Color(0.04, 0.03, 0.12)
	back.size = Vector2(1152, 648)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	if GameManager.relics.size() == GameManager.RELIC_LEVELS: _add_morning()
	for i in 140:
		var star = ColorRect.new()
		star.color = Color(0.8, 0.85, 1.0, randf_range(0.2, 0.9))
		star.size = Vector2.ONE * randf_range(1.0, 3.0)
		star.position = Vector2(randf() * 1152.0, randf() * 648.0)
		add_child(star)

	var portal = Art.standing(Art.PORTAL, 160.0)
	portal.position += Vector2(730, GROUND)
	add_child(portal)
	if "home" in GameManager.endings:
		_guest = VoidFigure.new()
		_guest.position = Vector2(570, GROUND)
		_guest.scale = Vector2.ONE * 1.05
		add_child(_guest)
	_add_hero()

	_label("COSMIC PLATFORMER", 60, 56, Color(0.75, 0.9, 1.0))
	var finds = "     ".join(range(Relics.SETS.size()).map(func(i): return "%s %d of %d" % [Relics.SETS[i].many, GameManager.found_in(i), Relics.SET]))
	if GameManager.garden_found: finds += "     Garden found"
	if GameManager.endings: finds += "     Endings %d of %d" % [GameManager.endings.size(), GameManager.ENDINGS.size()]
	_label(finds, 134, 18, Color(1.0, 0.85, 0.35))
	var modes = MODES.keys().filter(func(mode): return mode != "watch" or GameManager.has_beaten_all("rogue"))
	for i in modes.size(): _add_panel(modes[i], Vector2(576.0 - PANEL_SIZE.x / 2.0 + (i - (modes.size() - 1) / 2.0) * 368.0, 342))
	for key in GameManager.DIFFICULTIES:
		var x = 276 + _difficulties.size() * 150
		_difficulties[key] = _button(key.capitalize(), Vector2(x, 462), 150, 18, Color.WHITE, _pick_difficulty.bind(key))
		_marks[key] = _label("", 489, 12, Color.WHITE)
		_marks[key].position.x = x
		_marks[key].size.x = 150
	_about = _label("", 507, 15, Color(0.75, 0.78, 0.95))
	_prompt = _button("", Vector2(176, 526), 800, 19, Color(1.0, 0.9, 0.5), _continue)
	_erase_prompt = _button("", Vector2(226, 553), 700, 15, Color(0.7, 0.7, 0.95), _new_game)
	var grey = Color(0.65, 0.75, 0.95)
	_button("[P / RB]  Practice a level", Vector2(91, 580), 240, 16, grey, _open.bind(LevelSelect))
	_button("[R / X button]  Relics", Vector2(331, 580), 200, 16, grey, _open.bind(RelicMenu))
	_button("[S / L3]  Scenes", Vector2(531, 580), 170, 16, grey, _open.bind(SceneMenu))
	_button("[O / LB]  Options", Vector2(701, 580), 180, 16, grey, _open.bind(OptionsMenu))
	_button("[Q / Back]  Quit", Vector2(881, 580), 180, 16, grey, _quit)
	var version = _label("v" + PlayLog.version, 8, 14, Color(0.5, 0.55, 0.75))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.size.x = 1140
	_controls = _label("", 616, 14, Color(0.55, 0.6, 0.8))
	if GameManager.has_beaten_all("adventure"): _button("[C / R3]  Change who goes", Vector2(130, 270), 240, 16, Color(0.75, 0.7, 1.0), _change_character)
	_choose(GameManager.mode)
	if GameManager.has_beaten_all("adventure") and not GameManager.tenth_seen: _show_reward("tenth")
	elif GameManager.has_beaten_all("rogue") and not GameManager.watch_seen: _show_reward("watch")

# Its last picture comes back here by itself.
func _show_reward(scene: String):
	_overlay = Ending.new()
	_overlay.setup(scene)
	_overlay.finished.connect(GameManager.note_reward.bind(scene))
	add_child(_overlay)

func _add_hero():
	if _hero: _hero.free()
	_hero = (VoidBody if GameManager.plays_void() else PlayerBody).new()
	_hero.position = Vector2(430, GROUND)
	_hero.scale = Vector2.ONE * 1.5
	_hero.hold("void_blade" if GameManager.plays_void() else "pulse_gun")
	if GameManager.has_set(0): _hero.turn_gold()
	add_child(_hero)
	if _guest: _guest.visible = not GameManager.plays_void()

func _change_character():
	if not GameManager.has_beaten_all("adventure"): return
	Sound.play("menu")
	Settings.change("as_void", not Settings.values.as_void)
	_add_hero()
	# It has runs of its own.
	_choose(_choice)

func _add_morning():
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color(0.08, 0.10, 0.32), Color(0.55, 0.32, 0.50), Color(0.88, 0.55, 0.40)])
	gradient.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	var sky = TextureRect.new()
	sky.texture = GradientTexture2D.new()
	sky.texture.gradient = gradient
	sky.texture.fill_to = Vector2(0, 1)
	sky.size = Vector2(1152, GROUND + 2.0)
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sky)
	var ground = ColorRect.new()
	ground.color = Color(0.09, 0.07, 0.17)
	ground.position.y = GROUND - 2.0
	ground.size = Vector2(1152, 650.0 - GROUND)
	ground.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ground)

func _process(delta: float):
	_hero.animate(delta, Vector2.ZERO, true, false, false)

func _add_panel(mode: String, pos: Vector2):
	var panel = Panel.new()
	panel.position = pos
	panel.size = PANEL_SIZE
	panel.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: _choose(mode))
	add_child(panel)
	_panels[mode] = panel
	_label("THE LONG WATCH" if mode == "watch" else mode.to_upper(), 8, 22, Color(0.9, 0.95, 1.0), panel)
	_label(MODES[mode], 40, 15, Color(0.75, 0.78, 0.95), panel)
	_statuses[mode] = _label("", 90, 14, Color(0.5, 0.95, 0.8), panel)

func _label(text: String, y: float, font_size: int, color: Color, parent: Control = self) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size.x = PANEL_SIZE.x if parent != self else 1152.0
	label.position.y = y
	parent.add_child(label)
	return label

func _button(text: String, pos: Vector2, width: float, font_size: int, color: Color, action: Callable) -> Button:
	var button = Button.new()
	button.text = text
	button.flat = true
	button.focus_mode = FOCUS_NONE
	button.position = pos
	button.size.x = width
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", color)
	button.pressed.connect(action)
	add_child(button)
	return button

func _choose(mode: String):
	_choice = mode
	GameManager.mode = "rogue" if mode == "watch" else mode
	_erase_armed = false
	for key in _panels:
		var style = StyleBoxFlat.new()
		var chosen = key == mode
		style.bg_color = Color(0.16, 0.11, 0.34) if chosen else Color(0.07, 0.05, 0.17)
		style.border_color = Color(1.0, 0.9, 0.5) if chosen else Color(0.25, 0.22, 0.42)
		style.set_border_width_all(3 if chosen else 1)
		style.set_corner_radius_all(8)
		_panels[key].add_theme_stylebox_override("panel", style)
	_show_prompts()

func _pick_difficulty(key: String):
	Sound.play("menu")
	GameManager.difficulty = key
	_erase_armed = false
	Settings.change("difficulty", key)
	_show_prompts()

func _step_difficulty(step: int):
	var keys = GameManager.DIFFICULTIES.keys()
	_pick_difficulty(keys[clampi(keys.find(GameManager.difficulty) + step, 0, keys.size() - 1)])

func _show_difficulty():
	for key in _difficulties:
		var chosen = key == GameManager.difficulty
		var color = Color(1.0, 0.9, 0.5) if chosen else Color(0.5, 0.52, 0.7)
		_difficulties[key].text = "\u2022 %s \u2022" % key.capitalize() if chosen else key.capitalize()
		_difficulties[key].add_theme_color_override("font_color", color)
		var saved = GameManager.saved_level(GameManager.mode, key)
		var beaten = key in GameManager.watch_best if _choice == "watch" else key in GameManager.beaten[_choice]
		if _choice == "watch": _marks[key].text = GameManager.clock(GameManager.watch_best[key]) if beaten else ""
		else: _marks[key].text = "      ".join((["Beaten"] if beaten else []) + (["Level %d" % saved] if saved else []))
		_marks[key].add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if beaten else Color(0.5, 0.95, 0.8))
	_about.text = GameManager.rule("about")
	_controls.text = "Move: arrows or A D    Jump: Space    Attack: Z or click    Dash: Shift    %s    Pause: Esc" % ("Hum: E    Spell: F or C" if GameManager.plays_void() else "Weapon: E or 1-5")
	for mode in ["adventure", "rogue"]:
		var level = GameManager.saved_level(mode)
		_statuses[mode].text = "Saved at level %d" % level if level > 0 else "No saved run on " + GameManager.difficulty.capitalize()
	if "watch" in _statuses:
		var time = GameManager.watch_best.get(GameManager.difficulty, 0.0)
		_statuses.watch.text = "Best on %s: %s" % [GameManager.difficulty.capitalize(), GameManager.clock(time)] if time else "Not finished on " + GameManager.difficulty.capitalize()
	var best = GameManager.best_rogue_level
	if best > 0:
		_statuses.rogue.text += "      Best: " + ("all %d levels" % GameManager.LAST_LEVEL if best > GameManager.LAST_LEVEL else "level %d" % best)

func _has_run() -> bool:
	return _choice != "watch" and GameManager.saved_level(GameManager.mode) > 0

func _step_mode(step: int):
	var modes = _panels.keys()
	_choose(modes[clampi(modes.find(_choice) + step, 0, modes.size() - 1)])
	Sound.play("menu")

func _show_prompts():
	_show_difficulty()
	var has_run = _has_run()
	_prompt.text = "[Left / Right]  Mode      [Up / Down]  Difficulty      [Enter / Start]  " + ("Continue" if has_run else "Play")
	if not has_run:
		_erase_prompt.text = ""
	elif _erase_armed:
		_erase_prompt.text = "Press again to erase your %s run on %s and start over" % [GameManager.mode.capitalize(), GameManager.difficulty.capitalize()]
	else:
		_erase_prompt.text = "[N / Y button]  New game"

func _input(event):
	if event.is_echo() or is_instance_valid(_overlay): return
	if event.is_action_pressed("move_left"):
		_step_mode(-1)
	elif event.is_action_pressed("move_right"):
		_step_mode(1)
	elif event is InputEventJoypadMotion:
		# A stick sends many of these on its way, and each would be a step.
		return
	elif event.is_action_pressed("ui_up"):
		_step_difficulty(-1)
	elif event.is_action_pressed("ui_down"):
		_step_difficulty(1)
	elif event.is_action_pressed("confirm"):
		_continue()
	elif event.is_action_pressed("new_game"):
		_new_game()
	elif event.is_action_pressed("options"):
		_open(OptionsMenu)
	elif event.is_action_pressed("relics"):
		_open(RelicMenu)
	elif event.is_action_pressed("character"):
		_change_character()
	elif event.is_action_pressed("scenes"):
		_open(SceneMenu)
	elif event.is_action_pressed("level_select"):
		_open(LevelSelect)
	elif event.is_action_pressed("quit_to_title"):
		_quit()

func _continue():
	if _choice == "watch":
		GameManager.start_watch()
		_play()
	elif GameManager.load_run(): _play()
	else: _begin()

func _new_game():
	if not _has_run(): return
	if _erase_armed:
		GameManager.reset()
		_begin()
	else:
		_erase_armed = true
		_show_prompts()

func _open(screen: Script):
	Sound.play("menu")
	_overlay = screen.new()
	if screen == LevelSelect: _overlay.chosen.connect(_practice)
	if screen == SceneMenu: _overlay.chosen.connect(_watch)
	add_child(_overlay)

func _practice(level: int):
	if level == HandmadeLevels.GARDEN:
		GameManager.start_practice(7)
		GameManager.visit = "inside"
	else:
		GameManager.start_practice(level)
	_play()

func _watch(id: String):
	_overlay.queue_free()
	if id == "intro":
		_play_intro(_back_to_scenes)
		return
	_overlay = Ending.new()
	_overlay.setup(id, true)
	_overlay.closed.connect(_back_to_scenes)
	add_child(_overlay)

func _back_to_scenes():
	_overlay.queue_free()
	Sound.music("title")
	_open(SceneMenu)

func _play_intro(after: Callable):
	_overlay = Intro.new()
	_overlay.finished.connect(func():
		GameManager.note_intro()
		_overlay.queue_free()
		after.call())
	add_child(_overlay)

func _quit():
	get_tree().quit()

func _begin():
	if GameManager.intro_seen: _play()
	else: _play_intro(_play)

func _play():
	set_process_input(false)
	get_tree().change_scene_to_file.call_deferred("res://scenes/World.tscn")
