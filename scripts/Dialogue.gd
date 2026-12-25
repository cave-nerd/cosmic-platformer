extends CanvasLayer
# Shows pages of speech and holds the game still until they are read.

signal closed

const ACTIONS = ["confirm", "jump", "attack"]

const LETTERS_PER_SECOND = 55.0

var _pages: Array
var _page: int = 0
var _text: Label
var _shown: float = 0.0
var _closing: bool = false

func setup(speaker: String, pages: Array):
	_pages = pages
	layer = 8
	add_to_group("dialogue")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel = Panel.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.14, 0.11, 0.95)
	style.border_color = Color(0.6, 0.9, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(196, 116)
	panel.size = Vector2(760, 170)
	add_child(panel)
	_label(speaker, Vector2(224, 128), 18, Color(1.0, 0.85, 0.5))
	_text = _label("", Vector2(224, 160), 20, Color(0.93, 1.0, 0.92))
	_text.size = Vector2(704, 90)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("[Enter / Space / A]  Continue", Vector2(224, 254), 14, Color(0.6, 0.8, 0.65))

func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func _ready():
	get_tree().paused = true
	_show_page()

func _show_page():
	_text.text = _pages[_page]
	_shown = 0.0
	_text.visible_characters = 0
	Sound.play("talk")

func _process(delta: float):
	_shown += delta * LETTERS_PER_SECOND
	_text.visible_characters = int(_shown)

func _input(event):
	if not ACTIONS.any(func(action): return event.is_action(action)): return
	get_viewport().set_input_as_handled()
	if _closing or event.is_echo() or not event.is_pressed(): return
	if _shown < _pages[_page].length():
		_shown = _pages[_page].length()
	elif _page < _pages.size() - 1:
		_page += 1
		_show_page()
	else:
		_close()

func _close():
	_closing = true
	remove_from_group("dialogue")
	hide()
	# Wait for the key to come up, or it would also make the player jump or attack.
	while ACTIONS.any(func(action): return Input.is_action_pressed(action)):
		await get_tree().process_frame
	await get_tree().physics_frame
	get_tree().paused = false
	closed.emit()
	queue_free()
