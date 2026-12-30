extends CanvasLayer
# The story scenes seen so far, to watch again.

const Ending = preload("res://scripts/Ending.gd")

signal closed
signal chosen(id: String)

# Arrow keys only move between buttons that share a parent.
var _page := Control.new()

func _ready():
	layer = 20
	add_child(_page)
	var back = ColorRect.new()
	back.color = Color(0.03, 0.02, 0.1)
	back.size = Vector2(1152, 648)
	_page.add_child(back)
	_label("SCENES", 60, 36, Color(0.75, 0.9, 1.0))
	_label("The story so far, to watch again", 112, 16, Color(0.7, 0.75, 0.9))
	_add_row("intro", "HOW IT BEGAN", 168.0, true)
	for i in GameManager.ENDINGS.size():
		var ending = GameManager.ENDINGS[i]
		_add_row(ending, Ending.ENDINGS[ending].title, 232.0 + i * 60.0, ending in GameManager.endings)
	# Nothing says that these are missing.
	var rewards = (["tenth"] if GameManager.tenth_seen else []) + (["watch"] if GameManager.watch_seen else [])
	for i in rewards.size(): _add_row(rewards[i], Ending.ENDINGS[rewards[i]].title, 484.0 + i * 52.0, true)
	_label("[Enter / A]  Watch      [Esc / B]  Back", 590, 16, Color(0.65, 0.75, 0.95))
	_page.get_children().filter(func(n): return n is Button)[0].grab_focus()

func _add_row(id: String, title: String, y: float, seen: bool):
	var button = Button.new()
	button.text = title if seen else "An ending not seen yet"
	button.position = Vector2(376, y)
	button.size = Vector2(400, 46)
	button.disabled = not seen
	button.focus_mode = Control.FOCUS_ALL if seen else Control.FOCUS_NONE
	button.pressed.connect(func(): chosen.emit(id))
	_page.add_child(button)

func _label(text: String, y: float, font_size: int, color: Color):
	var label = Label.new()
	label.text = text
	label.position.y = y
	label.size.x = 1152
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_page.add_child(label)

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
