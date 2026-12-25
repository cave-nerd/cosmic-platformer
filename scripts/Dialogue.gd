extends CanvasLayer
# Shows pages of speech and holds the game still until they are read.

signal closed

const LETTERS_PER_SECOND = 55.0

var _pages: Array
var _page: int = 0
var _text: Label
var _shown: float = 0.0
var _closing: bool = false

func setup(speaker: String, pages: Array):
	_pages = pages
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel = Panel.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.14, 0.11, 0.95)
	style.border_color = Color(0.6, 0.9, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(206, 116)
	panel.size = Vector2(800, 170)
	add_child(panel)
	_label(speaker, Vector2(236, 128), 18, Color(1.0, 0.85, 0.5))
	_text = _label("", Vector2(236, 160), 20, Color(0.93, 1.0, 0.92))
	_text.size = Vector2(740, 90)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("[Enter / Start]  Continue", Vector2(236, 254), 14, Color(0.6, 0.8, 0.65))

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
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton): return
	get_viewport().set_input_as_handled()
	if _closing or event.is_echo(): return
	if not ["confirm", "jump", "attack"].any(func(action): return event.is_action_pressed(action)): return
	if _shown < _pages[_page].length():
		_shown = _pages[_page].length()
	elif _page < _pages.size() - 1:
		_page += 1
		_show_page()
	else:
		_close()

func _close():
	_closing = true
	# A moment's wait, so the key that closed this doesn't also make the player jump.
	await get_tree().create_timer(0.12).timeout
	get_tree().paused = false
	closed.emit()
	queue_free()
