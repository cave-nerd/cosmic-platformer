extends CanvasLayer

const OptionsMenu = preload("res://scripts/OptionsMenu.gd")

var _active: bool = false
var _template: String
var _label: Label
var _options: CanvasLayer
var _ease_armed: bool = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	layer = 10
	var back = ColorRect.new()
	back.color = Color(0.02, 0.01, 0.08, 0.88)
	back.size = Vector2(1152, 648)
	add_child(back)
	var label = Label.new()
	var adventure = GameManager.mode == "adventure"
	label.text = "PAUSED\n%s, %s\n\n[Esc / Start]  Resume\n[O / LB]  Options{carry}{ease}\n[Q / Back]  Quit to title\n\n%s\n\nMove: {move}    Jump: {jump}    Attack: {attack}\nDash: {dash}    %s" % [
		"The Long Watch" if GameManager.watch else "Practice" if GameManager.practice else GameManager.mode.capitalize() + " mode",
		GameManager.difficulty.capitalize(),
		"The watch ends when you quit." if GameManager.watch
		else "Practice runs end when you quit. Your saved runs are not touched." if GameManager.practice
		else "Quitting now takes you back to your last flag in level 7." if GameManager.visit == "inside" and adventure
		else "You will continue from the last checkpoint." if adventure else "This level starts over when you continue the run.\nHealth you lost on it stays lost.",
		"Hum: {hum}    Spell: {spell}\nGlide: hold jump" if GameManager.plays_void() else "Swap weapon: {swap}"]
	_template = label.text
	_label = label
	label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	label.add_theme_font_size_override("font_size", 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = back.size
	add_child(label)

func _input(event):
	if is_instance_valid(_options): return
	if event.is_action_pressed("pause"):
		# The shop and the victory screen pause the game themselves.
		if _active or not get_tree().paused or _speech():
			_set_active(not _active)
			get_viewport().set_input_as_handled()
	elif _active and event.is_action_pressed("options"):
		_options = OptionsMenu.new()
		add_child(_options)
	elif _active and event.is_action_pressed("new_game") and not _speech() and _death_zone().can_carry():
		PlayLog.add("carried", get_node("/root/World/Player").global_position.x)
		_set_active(false)
		_death_zone().carry()
		get_viewport().set_input_as_handled()
	elif _active and event.is_action_pressed("ease") and not event.is_echo() and GameManager.easier():
		if _ease_armed: _ease()
		else:
			_ease_armed = true
			_write()
	elif _active and event.is_action_pressed("quit_to_title"):
		PlayLog.add("quit")
		_set_active(false)
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")

func _ease():
	PlayLog.add("eased")
	GameManager.ease_run()
	_set_active(false)
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()

func _death_zone() -> Node:
	return get_node("/root/World/DeathZone")

func _set_active(on: bool):
	_active = on
	_ease_armed = false
	_write()
	visible = on
	var speech = _speech()
	if speech: speech.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_ALWAYS
	get_tree().paused = on or speech != null

func _write():
	var names = Settings.control_names().duplicate()
	names.carry = "\n[N / Y button]  Let the stars carry you on" if _death_zone().can_carry() else ""
	names.ease = _about_easing()
	_label.text = _template.format(names)

func _about_easing() -> String:
	var easier = GameManager.easier()
	if not easier: return ""
	if not _ease_armed: return "\n[L / X button]  Move this run down to %s" % easier.capitalize()
	var level = GameManager.saved_level("adventure", easier)
	return "\n[L / X button]  Again to go on from your last flag on %s. There is no way back up%s" % [easier.capitalize(), ",\nand it replaces your %s run at level %d" % [easier.capitalize(), level] if level else ""]

# A speech holds the game still too, and waits behind this menu.
func _speech() -> Node:
	return get_tree().get_first_node_in_group("dialogue")
