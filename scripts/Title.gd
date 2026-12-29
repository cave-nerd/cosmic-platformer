extends Control

const Art = preload("res://scripts/Art.gd")
const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")
const LevelSelect = preload("res://scripts/LevelSelect.gd")
const RelicMenu = preload("res://scripts/RelicMenu.gd")
const Relics = preload("res://scripts/Relics.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const VoidFigure = preload("res://scripts/VoidFigure.gd")
const OptionsMenu = preload("res://scripts/OptionsMenu.gd")
const SceneMenu = preload("res://scripts/SceneMenu.gd")
const Ending = preload("res://scripts/Ending.gd")
const Intro = preload("res://scripts/Intro.gd")

const MODES = {
	"adventure": "Flags save your progress and heal you.\nDying returns you to the last one.",
	"rogue": "One life for the whole run.\nDying sends you back to level 1.",
}
const PANEL_SIZE = Vector2(340, 120)
const GROUND = 326.0

var _hero := PlayerBody.new()
var _panels: Dictionary = {}
var _rogue_status: Label
var _difficulties: Dictionary = {}
var _about: Label
var _prompt: Button
var _erase_prompt: Button
var _overlay: CanvasLayer
var _erase_armed: bool = false

func _ready():
	GameManager.practice = false
	Sound.music("title")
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
	_hero.position = Vector2(430, GROUND)
	_hero.scale = Vector2.ONE * 1.5
	_hero.hold("pulse_gun")
	if GameManager.has_set(0): _hero.turn_gold()
	add_child(_hero)
	if "home" in GameManager.endings:
		var guest = VoidFigure.new()
		guest.position = Vector2(570, GROUND)
		guest.scale = Vector2.ONE * 1.05
		add_child(guest)

	_label("COSMIC PLATFORMER", 60, 56, Color(0.75, 0.9, 1.0))
	var finds = "     ".join(range(Relics.SETS.size()).map(func(i): return "%s %d of %d" % [Relics.SETS[i].many, GameManager.found_in(i), Relics.SET]))
	if GameManager.garden_found: finds += "     Garden found"
	if GameManager.endings: finds += "     Endings %d of %d" % [GameManager.endings.size(), GameManager.ENDINGS.size()]
	_label(finds, 134, 18, Color(1.0, 0.85, 0.35))
	_add_panel("adventure", Vector2(222, 342))
	_add_panel("rogue", Vector2(590, 342))
	for key in GameManager.DIFFICULTIES:
		_difficulties[key] = _button(key.capitalize(), Vector2(376 + _difficulties.size() * 100, 466), 100, 18, Color.WHITE, _pick_difficulty.bind(key))
	_about = _label("", 498, 15, Color(0.75, 0.78, 0.95))
	_prompt = _button("", Vector2(176, 520), 800, 20, Color(1.0, 0.9, 0.5), _continue)
	_erase_prompt = _button("", Vector2(226, 550), 700, 16, Color(0.7, 0.7, 0.95), _new_game)
	var grey = Color(0.65, 0.75, 0.95)
	_button("[P / RB]  Practice a level", Vector2(91, 580), 240, 16, grey, _open.bind(LevelSelect))
	_button("[R / X button]  Relics", Vector2(331, 580), 200, 16, grey, _open.bind(RelicMenu))
	_button("[S / L3]  Scenes", Vector2(531, 580), 170, 16, grey, _open.bind(SceneMenu))
	_button("[O / LB]  Options", Vector2(701, 580), 180, 16, grey, _open.bind(OptionsMenu))
	_button("[Q / Back]  Quit", Vector2(881, 580), 180, 16, grey, _quit)
	var version = _label("v" + PlayLog.version, 8, 14, Color(0.5, 0.55, 0.75))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.size.x = 1140
	_label("Move: arrows or A D    Jump: Space    Attack: Z or click    Dash: Shift    Weapon: E or 1-5    Pause: Esc", 616, 14, Color(0.55, 0.6, 0.8))
	_choose(GameManager.mode)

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
	var level = GameManager.saved_level(mode)
	var status = "Saved at level %d" % level if level > 0 else "No saved run"
	_label(mode.to_upper(), 8, 22, Color(0.9, 0.95, 1.0), panel)
	_label(MODES[mode], 40, 15, Color(0.75, 0.78, 0.95), panel)
	var line = _label(status, 90, 14, Color(0.5, 0.95, 0.8), panel)
	if mode == "rogue": _rogue_status = line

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
	GameManager.mode = mode
	_erase_armed = false
	var wanted = Settings.values.difficulty
	GameManager.difficulty = GameManager.saved_difficulty(mode) if GameManager.saved_level(mode) > 0 else wanted if wanted in GameManager.DIFFICULTIES else "normal"
	for key in _panels:
		var style = StyleBoxFlat.new()
		var chosen = key == mode
		style.bg_color = Color(0.16, 0.11, 0.34) if chosen else Color(0.07, 0.05, 0.17)
		style.border_color = Color(1.0, 0.9, 0.5) if chosen else Color(0.25, 0.22, 0.42)
		style.set_border_width_all(3 if chosen else 1)
		style.set_corner_radius_all(8)
		_panels[key].add_theme_stylebox_override("panel", style)
	_show_prompts()

# A rogue run that is under way keeps its difficulty.
func _is_locked() -> bool:
	return GameManager.mode == "rogue" and GameManager.saved_level("rogue") > 0 and not _erase_armed

func _pick_difficulty(key: String):
	if _is_locked():
		Sound.play("deny")
		_about.text = "This Rogue run stays on %s until it ends. Start a new game to change it." % GameManager.difficulty.capitalize()
		return
	Sound.play("menu")
	GameManager.difficulty = key
	Settings.change("difficulty", key)
	_show_prompts()

func _step_difficulty(step: int):
	var keys = GameManager.DIFFICULTIES.keys()
	_pick_difficulty(keys[clampi(keys.find(GameManager.difficulty) + step, 0, keys.size() - 1)])

func _show_difficulty():
	for key in _difficulties:
		var chosen = key == GameManager.difficulty
		var color = Color(1.0, 0.9, 0.5) if chosen else Color(0.5, 0.52, 0.7, 0.4 if _is_locked() else 1.0)
		_difficulties[key].text = "\u2022 %s \u2022" % key.capitalize() if chosen else key.capitalize()
		_difficulties[key].add_theme_color_override("font_color", color)
	_about.text = GameManager.rule("about")
	var level = GameManager.saved_level("rogue")
	var best = GameManager.best_rogue_level
	_rogue_status.text = "Saved at level %d" % level if level > 0 else "No saved run"
	var under_way = GameManager.saved_difficulty("rogue")
	if level > 0 and under_way != GameManager.difficulty:
		_rogue_status.text += " on " + under_way.capitalize()
	elif best > 0:
		_rogue_status.text += "      Best on %s: " % GameManager.difficulty.capitalize() + ("all %d levels" % GameManager.LAST_LEVEL if best > GameManager.LAST_LEVEL else "level %d" % best)

func _show_prompts():
	_show_difficulty()
	var has_run = GameManager.saved_level(GameManager.mode) > 0
	_prompt.text = "[Left / Right]  Mode      [Up / Down]  Difficulty      [Enter / Start]  " + ("Continue" if has_run else "Play")
	if not has_run:
		_erase_prompt.text = ""
	elif _erase_armed:
		_erase_prompt.text = "Press again to erase your %s run and start over on %s" % [GameManager.mode.capitalize(), GameManager.difficulty.capitalize()]
	else:
		_erase_prompt.text = "[N / Y button]  New game"

func _input(event):
	if event.is_echo() or is_instance_valid(_overlay): return
	if event.is_action_pressed("move_left"):
		_choose("adventure")
		Sound.play("menu")
	elif event.is_action_pressed("move_right"):
		_choose("rogue")
		Sound.play("menu")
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
	elif event.is_action_pressed("scenes"):
		_open(SceneMenu)
	elif event.is_action_pressed("level_select"):
		_open(LevelSelect)
	elif event.is_action_pressed("quit_to_title"):
		_quit()

func _continue():
	var wanted = GameManager.difficulty
	var has_run = GameManager.load_run()
	if has_run and GameManager.mode == "adventure": GameManager.change_difficulty(wanted)
	if has_run: _play()
	else: _begin()

func _new_game():
	if GameManager.saved_level(GameManager.mode) == 0: return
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
