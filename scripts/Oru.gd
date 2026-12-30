extends Node2D
# Oru, last of the Sowers. Asks for three lost lights and gives the Heartseed in return.

signal gift_given

const Burst = preload("res://scripts/Burst.gd")
const Dialogue = preload("res://scripts/Dialogue.gd")
const TALK_RANGE = 110.0
const GREETING = [
	"Footsteps? It has been nine hundred winters since I heard footsteps.",
	"I am Oru, last of the Sowers. We grew the islands you climbed to get here, back when the stars were quiet.",
	"When the Void came, we crowned our strongest gardener and gave it a door to keep. You will know it as the Guardian. It has forgotten the flowers.",
]
# It has been heard before.
const GREETING_VOID = [
	"Oh. It is you. I have heard you at the edge of the garden for nine hundred winters.",
	"You hum the third line a little flat. I never minded.",
	"Come in from there. I am Oru, and I should have said so long ago.",
]
# For a player who has found a whole set of relics, in the order of the sets.
const RELICS = [
	["And you wear our embers, all ten. We lit one on each island, so that none of them would be alone in the dark. The one without a name was mine."],
	["Are those seeds? We dropped ten when we fled the deep, and never dared go back for them. Keep them. They will light the way behind you, so that others can follow."],
	["You are humming. That is our song, every line of the chimes. I had forgotten how it ended.",
		"The dark used to come and sit at the edge of the garden while we sang. We were afraid, and we shut the gate. I have had nine hundred winters to wonder if it only wanted to hear the rest."],
	["Those hung by the forge door. So they got that far, and they went on without singing. It must have been very loud, and very quiet.",
		"And one hook left empty, you say? Polished? Then they went up, all of them, still hoping I would follow."],
	["Their letters? Read me Wren's again. Nine, with the chair they keep for me.",
		"So that is who has been shining in through the leaves. I have said goodnight to them every evening, and never once by name."],
]
const REQUEST = [
	"I can't leave these roots, and three of my lights have wandered off. One sleeps at the top of the great tree. One hides behind falling water. One is lost in the high branches past the lake.",
	"Would you bring them home?",
]
const THANKS = [
	"All three. And you walked around the flowers, too.",
	"Take this Heartseed. When your light would go out, it will burn in your place, once in every place you cross.",
	"The gate will take you back now. If you meet the Guardian, tell it the garden is still here.",
]
const REMINDERS = ["One sleeps at the top of the great tree", "One hides behind falling water", "One is lost in the high branches"]

var lights: Array = []
var _player: Node2D
var _met: bool = false
var _done: bool = false
var _talking: bool = false
var _t: float = 0.0
var _speech: Label

func setup(player: Node2D, lost: Array):
	_player = player
	lights = lost
	_speech = Label.new()
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.size.x = 420
	_speech.position = Vector2(-210, -186)
	_speech.add_theme_color_override("font_color", Color(1.0, 1.0, 0.9))
	_speech.add_theme_color_override("font_outline_color", Color(0.08, 0.2, 0.14))
	_speech.add_theme_constant_override("outline_size", 8)
	add_child(_speech)

func _process(delta: float):
	_t += delta
	queue_redraw()
	var near = global_position.distance_to(_player.global_position) < TALK_RANGE
	var missing = lights.filter(func(light): return light.leader == null)
	_speech.visible = near and not _talking
	if _done:
		_speech.text = "Go gently."
	elif _met:
		_speech.text = "\n".join(missing.map(func(light): return REMINDERS[light.number]))
	if not near or _talking or _done or not _player.is_on_floor(): return
	if missing.is_empty():
		_talk((THANKS if _met else _greeting() + THANKS), _give)
	elif not _met:
		_talk(_greeting() + REQUEST, func(): _met = true)

func _greeting() -> Array:
	if GameManager.plays_void(): return GREETING_VOID
	var pages = GREETING.duplicate()
	for i in RELICS.size():
		if GameManager.has_set(i): pages += RELICS[i]
	return pages

func _talk(pages: Array, after: Callable):
	_talking = true
	var box = Dialogue.new()
	box.setup("ORU", pages)
	box.closed.connect(func():
		_talking = false
		after.call())
	add_child(box)

func _give():
	_done = true
	for light in lights:
		light.leader = self
	Burst.at(get_tree(), global_position + Vector2(0, -70), Color(0.6, 1.0, 0.6), 40, 260.0)
	gift_given.emit()

func _draw():
	var sway = sin(_t * 0.9) * 3.0
	var bark = Color(0.42, 0.33, 0.27)
	var skin = Color(0.62, 0.78, 0.55)
	var head = Vector2(sway, -104)
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side * 10, -4), Vector2(side * 34, 0), bark, 6.0)
		draw_line(Vector2(side * 4, -4), Vector2(side * 18, 0), bark, 5.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-26, 0), Vector2(26, 0), Vector2(13 + sway * 0.6, -82), Vector2(-13 + sway * 0.6, -82)]), Color(0.2, 0.45, 0.32))
	for row in 5:
		for i in 4:
			var y = -8.0 - row * 16.0
			var half = 23.0 - row * 3.0
			var x = -half + half * 2.0 * (i + 0.5) / 4.0 + sway * row * 0.12
			draw_colored_polygon(PackedVector2Array([Vector2(x - 7, y - 9), Vector2(x + 7, y - 9), Vector2(x, y + 7)]), Color(0.32, 0.62, 0.36).lightened(0.06 * ((row + i) % 3)))
	var hand = Vector2(36 + sway, -62)
	draw_line(Vector2(10 + sway * 0.6, -74), hand, skin.darkened(0.15), 6.0)
	draw_line(hand + Vector2(0, 62), hand + Vector2(0, -56), bark.lightened(0.1), 5.0)
	draw_circle(hand + Vector2(0, -62), 16.0, Color(1.0, 0.95, 0.6, 0.22))
	draw_circle(hand + Vector2(0, -62), 7.0, Color(1.0, 0.95, 0.7))
	draw_line(Vector2(-10 + sway * 0.6, -74), Vector2(-24 + sway, -44), skin.darkened(0.15), 6.0)
	for side in [-1.0, 1.0]:
		var fork = head + Vector2(side * 16, -28)
		draw_line(head + Vector2(side * 6, -12), fork, bark, 5.0)
		draw_line(fork, fork + Vector2(side * 14, -12), bark, 3.5)
		draw_line(fork, fork + Vector2(side * 2, -19), bark, 3.5)
		draw_circle(fork + Vector2(side * 15, -13), 5.0, Color(1.0, 0.65, 0.75))
		draw_circle(fork + Vector2(side * 2, -21), 4.5, Color(1.0, 0.85, 0.5))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-14, -10), head + Vector2(0, -19), head + Vector2(14, -10), head + Vector2(10, 9), head + Vector2(0, 19), head + Vector2(-10, 9)]), skin)
	var lid = 0.6 if fposmod(_t, 4.0) < 0.15 else 3.6
	for side in [-1.0, 1.0]:
		draw_circle(head + Vector2(side * 5.5, -1), 5.5, Color(1.0, 0.95, 0.6, 0.35))
		draw_circle(head + Vector2(side * 5.5, -1), lid, Color(1.0, 0.98, 0.8))
	draw_line(head + Vector2(-3, 9), head + Vector2(3, 9), skin.darkened(0.45), 2.0)
