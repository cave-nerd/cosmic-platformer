extends CanvasLayer
# A story told by the clock: every picture follows from the time alone, so it can jump ahead.
# A press goes on to the next words, holding skips the rest.

signal finished

const GardenArt = preload("res://scripts/GardenArt.gd")
const Oru = preload("res://scripts/Oru.gd")

const HURRY = ["confirm", "jump", "attack", "ui_accept"]
const HOLD = 0.8
const FADE = 0.5
const BAR = 72.0

# Pictures that change all the time, drawn by whoever owns them.
class Canvas extends Node2D:
	var paint: Callable
	func _process(_delta): queue_redraw()
	func _draw(): paint.call(self)

# [from, to, words]
var captions: Array = []
# [when, sound]
var cues: Array = []
# [when, music], nothing for silence, which may name the seconds it takes
var tracks: Array = []
# When one picture gives way to the next, through black.
var cuts: Array = []
var length: float = 0.0
var fades_out: bool = true

var _t: float = 0.0
var _held: float = -1.0
var _track: int = -1
var _done: bool = false
var _stage := Node2D.new()
var _black := ColorRect.new()
var _words: Label
var _hint: Label
var _bars: Array = []

func _ready():
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_stage)
	_black.color = Color.BLACK
	_black.size = Vector2(1152, 648)
	add_child(_black)
	for y in [0.0, 648.0 - BAR]:
		var bar = ColorRect.new()
		bar.color = Color.BLACK
		bar.position.y = y
		bar.size = Vector2(1152, BAR)
		add_child(bar)
		_bars.append(bar)
	_words = _label(588, 23, Color(0.93, 0.95, 1.0))
	_hint = _label(626, 13, Color(0.5, 0.55, 0.75))
	_build()
	_update(0.0)

# For each story to fill in.
func _build():
	pass

func _show_at(_time: float, _delta: float):
	pass

func _label(y: float, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.position.y = y
	label.size.x = 1152
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func _process(delta: float):
	if _done: return
	if _held >= 0.0:
		_held += delta
		if _held >= HOLD:
			_finish()
			return
	var before = _t
	_t += delta
	for cue in cues:
		if cue[0] > before and cue[0] <= _t: Sound.play(cue[1])
	_update(delta)
	if _t >= length: _finish()

func _update(delta: float):
	for i in range(tracks.size() - 1, _track, -1):
		if tracks[i][0] > _t: continue
		_track = i
		if tracks[i][1]: Sound.music(tracks[i][1])
		else: Sound.hush.callv(tracks[i].slice(2))
		break
	_words.modulate.a = 0.0
	for caption in captions:
		if _t < caption[0] or _t > caption[1]: continue
		_words.text = caption[2]
		_words.modulate.a = minf(minf(_t - caption[0], caption[1] - _t) / FADE, 1.0)
	_hint.text = "[%s]  Next      Hold to skip" % ("A" if Settings.using_pad else "Enter")
	_hint.modulate.a = 1.0 if _held >= 0.0 else 0.6
	_black.color.a = maxf(1.0 - _t / FADE, 1.0 - (length - _t) / FADE if fades_out else 0.0)
	for cut in cuts: _black.color.a = maxf(_black.color.a, 1.0 - absf(_t - cut) / FADE)
	_show_at(_t, delta)

# How far something that lasts from one time to another has come, 0 to 1.
func _share(from: float, to: float) -> float:
	return smoothstep(from, to, _t)

func _sky(top: Color, bottom: Color) -> TextureRect:
	var sky = TextureRect.new()
	sky.texture = _fade(top, bottom, Vector2(0, 1))
	sky.size = Vector2(1152, 648)
	return sky

func _fade(from: Color, to: Color, towards: Vector2) -> GradientTexture2D:
	var texture = GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([from, to])
	texture.fill_to = towards
	return texture

func _canvas(paint: Callable, parent: Node2D):
	var canvas = Canvas.new()
	canvas.paint = paint
	parent.add_child(canvas)

func _sower(number: int, size: float, foot: Vector2, parent: Node2D) -> Node2D:
	var sower = Oru.new()
	sower.scale = Vector2.ONE * size
	sower.position = foot
	sower.modulate = Color.from_hsv(fposmod(0.02 + number * 0.13, 1.0), 0.22, 1.0)
	parent.add_child(sower)
	# Nobody to talk to here. Entering the tree switched it on.
	sower.set_process(false)
	return sower

# Notes rising from a singer, for as long as the song lasts.
func _draw_notes(canvas: Node2D, mouth: Vector2, from: float, to: float, voice: int):
	for j in 7:
		var age = fposmod(_t * 0.32 + j / 7.0 + voice * 0.13, 1.0)
		var sung = _t - age / 0.32
		if sung < from or sung > to: continue
		var spot = mouth + Vector2(sin(age * 7.0 + j * 2.0 + voice) * 26.0, -age * 150.0)
		var color = GardenArt.PETALS[(voice + j) % 4]
		var strength = sin(age * PI)
		canvas.draw_circle(spot, 10.0, Color(color, 0.16 * strength))
		canvas.draw_circle(spot, 3.6, Color(color, 0.95 * strength))

func _hurry():
	for caption in captions:
		if caption[0] > _t:
			var jump = caption[0] - _t
			_t = caption[0]
			_update(jump)
			return
	_finish()

func _input(event):
	var ours = HURRY.any(func(action): return event.is_action(action))
	if ours or event.is_action("ui_cancel"): get_viewport().set_input_as_handled()
	if _done or event.is_echo(): return
	if event.is_action_pressed("ui_cancel"):
		_finish()
	elif ours and event.is_pressed():
		_held = 0.0
		_hurry()
	elif ours:
		_held = -1.0

func _finish():
	if _done: return
	_done = true
	finished.emit()
