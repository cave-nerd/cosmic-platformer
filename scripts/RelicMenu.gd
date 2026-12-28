extends CanvasLayer
# Every relic by name. The one in focus tells its story below.

const Relics = preload("res://scripts/Relics.gd")

signal closed

# Of each column.
const WIDTH = 210

# Arrow keys only move between buttons that share a parent.
var _page := Control.new()
var _title: Label
var _story: Label

func _ready():
	layer = 20
	add_child(_page)
	var back = ColorRect.new()
	back.color = Color(0.03, 0.02, 0.1)
	back.size = Vector2(1152, 648)
	_page.add_child(back)
	_label("RELICS OF THE SOWERS", Vector2(0, 22), 1152, 32, Color(0.75, 0.9, 1.0))
	for number in Relics.SETS.size():
		var kind = Relics.SETS[number]
		var x = 31 + number * (WIDTH + 10)
		var found = GameManager.found_in(number)
		var done = found == Relics.SET
		_label("%s  %d of %d" % [kind.many.to_upper(), found, Relics.SET], Vector2(x, 70), WIDTH, 17, kind.color)
		_label(kind.reward if done else kind.about, Vector2(x, 96), WIDTH, 12, kind.color if done else Color(0.7, 0.75, 0.9)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for level in Relics.levels(number): _add_row(level, Vector2(x, 138 + ((level - 1) % Relics.SET) * 37), kind.color)
	_title = _label("", Vector2(0, 524), 1152, 20, Color.WHITE)
	_story = _label("", Vector2(0, 554), 1152, 18, Color(0.93, 0.95, 1.0))
	_label("Arrows or mouse to read      [Esc / B]  Back", Vector2(0, 606), 1152, 16, Color(0.65, 0.75, 0.95))
	_page.get_children().filter(func(n): return n is Button)[0].grab_focus()

func _add_row(level: int, spot: Vector2, color: Color):
	var found = level in GameManager.relics
	var story = Relics.STORIES[level - 1]
	var button = Button.new()
	button.text = story[0] if found else "Level %d" % level
	button.position = spot
	button.size = Vector2(WIDTH, 32)
	button.add_theme_color_override("font_color", color if found else Color(0.42, 0.44, 0.6))
	button.focus_entered.connect(func():
		_title.text = story[0] if found else "Not found yet"
		_title.add_theme_color_override("font_color", color if found else Color(0.6, 0.62, 0.8))
		_story.text = story[1] if found else "Something is hidden in level %d." % level)
	button.mouse_entered.connect(button.grab_focus)
	_page.add_child(button)

func _label(text: String, spot: Vector2, width: float, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.position = spot
	label.size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_page.add_child(label)
	return label

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
