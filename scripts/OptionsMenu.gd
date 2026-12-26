extends CanvasLayer

signal closed

var _rows: VBoxContainer
var _switches: Dictionary = {}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	var back = ColorRect.new()
	back.color = Color(0.03, 0.02, 0.1)
	back.size = Vector2(1152, 648)
	add_child(back)
	_rows = VBoxContainer.new()
	_rows.position = Vector2(336, 110)
	_rows.size = Vector2(480, 0)
	_rows.add_theme_constant_override("separation", 18)
	add_child(_rows)

	var title = Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	_rows.add_child(title)
	_add_slider("Music", "music")
	_add_slider("Sound effects", "effects")
	_add_switch("Fullscreen (F11)", "fullscreen")
	_add_switch("Screen shake", "shake")
	_add_button("Open the play log folder", func(): OS.shell_open(ProjectSettings.globalize_path("user://")))
	_add_button("Back (Esc / B)", _close)
	_rows.get_child(1).get_child(1).grab_focus()

func _add_slider(text: String, key: String):
	var row = HBoxContainer.new()
	var label = Label.new()
	label.text = text
	label.custom_minimum_size.x = 200
	row.add_child(label)
	var slider = HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.values[key]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_entered.connect(label.add_theme_color_override.bind("font_color", Color(1.0, 0.9, 0.5)))
	slider.focus_exited.connect(label.remove_theme_color_override.bind("font_color"))
	slider.value_changed.connect(func(value):
		Settings.change(key, value)
		Sound.play("menu"))
	row.add_child(slider)
	_rows.add_child(row)

func _add_switch(text: String, key: String):
	var switch = CheckButton.new()
	switch.text = text
	switch.button_pressed = Settings.values[key]
	switch.toggled.connect(func(on):
		Settings.change(key, on)
		Sound.play("menu"))
	_rows.add_child(switch)
	_switches[key] = switch

# F11 can change a setting from outside this menu.
func _process(_delta):
	for key in _switches: _switches[key].set_pressed_no_signal(Settings.values[key])

func _add_button(text: String, action: Callable):
	var button = Button.new()
	button.text = text
	button.pressed.connect(action)
	_rows.add_child(button)

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _close():
	closed.emit()
	queue_free()
