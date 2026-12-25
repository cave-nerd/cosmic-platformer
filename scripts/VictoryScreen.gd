extends CanvasLayer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var back = ColorRect.new()
	back.color = Color(0.02, 0.01, 0.08, 0.9)
	back.size = Vector2(1152, 648)
	add_child(back)
	var label = Label.new()
	label.text = "THE COSMOS IS SAVED\n\nYou cleared all %d levels.\n\n[Enter / Start]  %s" % [GameManager.LAST_LEVEL, "Back to the title" if GameManager.practice else "Play again"]
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	label.add_theme_font_size_override("font_size", 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = back.size
	add_child(label)

func _input(event):
	var key = event is InputEventKey and event.pressed and not event.echo \
		and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	var pad = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if key or pad:
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		GameManager.reset()
		if GameManager.practice: get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")
		else: get_tree().reload_current_scene.call_deferred()
