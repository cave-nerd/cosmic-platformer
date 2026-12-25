extends CanvasLayer

const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")

signal closed
signal chosen(level: int)

# Arrow keys only move between buttons that share a parent.
var _page := Control.new()

func _ready():
	layer = 20
	add_child(_page)
	var back = ColorRect.new()
	back.color = Color(0.03, 0.02, 0.1)
	back.size = Vector2(1152, 648)
	_page.add_child(back)
	_label("PRACTICE ANY LEVEL", 50, 36)
	_label("You get the weapons and some of the extra health you would have by then.\nYour saved runs are not touched.", 105, 16)
	for zone in range(1, 6):
		var y = 125 + zone * 72
		var theme = GameManager.get_zone_theme(zone)
		var zone_name = _label(theme["name"], y + 10, 18)
		zone_name.position.x = 90
		zone_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		for step in range(1, 11):
			var level = (zone - 1) * 10 + step
			var button = Button.new()
			button.text = str(level) + ("\u2605" if level in GameManager.relics else "")
			button.position = Vector2(230 + step * 70, y)
			button.size = Vector2(58, 48)
			if step % 5 == 0:
				button.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
			button.pressed.connect(func(): chosen.emit(level))
			_page.add_child(button)
			if level == 1: button.grab_focus()
	if GameManager.garden_found:
		var garden = Button.new()
		garden.text = HandmadeLevels.NAMES[HandmadeLevels.GARDEN]
		garden.position = Vector2(476, 545)
		garden.size = Vector2(200, 36)
		garden.add_theme_color_override("font_color", Color(0.6, 1.0, 0.65))
		garden.pressed.connect(func(): chosen.emit(HandmadeLevels.GARDEN))
		_page.add_child(garden)
	_label("Red numbers are boss levels, a star means you found its relic      [Esc / B]  Back", 590, 16)

func _label(text: String, y: float, font_size: int) -> Label:
	var label = Label.new()
	label.text = text
	label.position.y = y
	label.size.x = 1152
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_page.add_child(label)
	return label

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
