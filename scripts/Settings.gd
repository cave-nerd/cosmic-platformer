extends Node

const SafeConfig = preload("res://scripts/SafeConfig.gd")

const KEYS = {"move": "Arrows or A / D", "jump": "Space", "attack": "Z or left click", "dash": "Shift", "swap": "E or 1 to 5", "hum": "E", "spell": "F, C or right click"}
const PAD = {"move": "Left stick", "jump": "A", "attack": "X", "dash": "B", "swap": "Y", "hum": "Y", "spell": "RB"}

var file: String = "user://settings.cfg"
var values: Dictionary = {"music": 0.6, "effects": 0.8, "fullscreen": false, "shake": true, "difficulty": "normal", "as_void": false}
var using_pad: bool = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The project keeps its old name, because the save folder is named after it.
	get_window().title = "Cosmic Platformer"
	# Godot binds no gamepad buttons to these two.
	_bind_pad("ui_accept", JOY_BUTTON_A)
	_bind_pad("ui_cancel", JOY_BUTTON_B)
	load_values()

func _bind_pad(action: String, button: JoyButton):
	var event = InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button
	InputMap.action_add_event(action, event)

func load_values():
	var saved = SafeConfig.new()
	saved.read(file)
	for key in values:
		var value = saved.value("settings", key, values[key])
		change(key, clampf(value, 0.0, 1.0) if value is float else value, false)

func change(key: String, value, save: bool = true):
	values[key] = value
	match key:
		"music", "effects":
			AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(key.capitalize()), value)
		"fullscreen":
			var wanted = DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED
			if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != value:
				DisplayServer.window_set_mode(wanted)
	if save:
		var out = ConfigFile.new()
		for item in values: out.set_value("settings", item, values[item])
		out.save(file)

func control_names() -> Dictionary:
	return PAD if using_pad else KEYS

func _input(event):
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.5):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
			change("fullscreen", not values.fullscreen)
