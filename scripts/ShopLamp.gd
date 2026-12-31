extends Node2D
# Keeps the shop. The Sowers hung one by every gate, and it has been talking to itself since.

# Three for each zone.
const GREETINGS = [
	"The Sowers hung a lamp by every gate. I am the lamp.",
	"Orbs in, useful things out. It is not a hard job.",
	"You came through that door on purpose? Good for you.",
	"It gets dark from here on. That is good for a lamp.",
	"Somebody has been waking the lanterns. Was that you?",
	"I would come along, but I am hung here.",
	"Mind the flowers. They were here first.",
	"Nobody has watered any of this in nine hundred years. Look at it.",
	"There is a petal on your head. Leave it, it suits you.",
	"Warm, isn't it? I hardly need to glow.",
	"Careful, that is still hot. Most things here are.",
	"All that hammering, and nobody left to ask for quiet.",
	"Not much sky left after this. Take what you need.",
	"I can see a long way from here. You are nearly there.",
	"I have liked having somebody to talk to.",
]
const THANKS = {
	"health": "There. More of you to go around.",
	"plate": "It takes one hit for you. Then it is only scrap.",
	"speed": "Off you go, then. No running in the shop.",
	"dash": "One more push in the pack. Aim before you use it.",
	"damage": "Sharp. Only until the next gate, mind.",
}
const WATCH = "All of them, one after another? Do take something."
const TO_THE_VOID = "You! You used to blow me out. Well, come in."

const BODY = Color(0.30, 0.27, 0.42)
const FLAME = Color(1.0, 0.82, 0.42)
const LETTERS_PER_SECOND = 60.0

var goal_x: float = 0.0
var _t: float = 0.0
var _cheer: float = 0.0
var _shown: float = 0.0
var _speech := Label.new()

static func greeting() -> String:
	if GameManager.watch: return WATCH
	if GameManager.plays_void() and GameManager.current_level % 5 == 1: return TO_THE_VOID
	var zone = (GameManager.current_level - 1) / 10
	return GREETINGS[zone * 3 + (GameManager.current_level - 1) % 10 % 3]

func _ready():
	_speech.add_theme_font_size_override("font_size", 17)
	_speech.add_theme_color_override("font_color", Color(0.16, 0.10, 0.20))
	add_child(_speech)
	goal_x = position.x

func say(text: String, cheerful: bool = false):
	_speech.text = text
	_speech.reset_size()
	_shown = 0.0
	if cheerful: _cheer = 1.0

func _process(delta: float):
	_t += delta
	_shown += delta * LETTERS_PER_SECOND
	_cheer = move_toward(_cheer, 0.0, delta * 1.2)
	position.x = lerpf(position.x, goal_x, 1.0 - exp(-4.0 * delta))
	_speech.visible_characters = int(_shown)
	var half = _speech.size.x / 2.0
	_speech.position = Vector2(clampf(position.x, half + 30.0, 1122.0 - half) - position.x - half, -98)
	queue_redraw()

func _draw():
	var box = Rect2(_speech.position, _speech.size).grow_individual(14, 7, 14, 7)
	var paper = StyleBoxFlat.new()
	paper.bg_color = Color(1.0, 0.95, 0.82)
	paper.set_corner_radius_all(10)
	draw_style_box(paper, box)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, box.end.y - 1), Vector2(8, box.end.y - 1), Vector2(0, box.end.y + 10)]), paper.bg_color)

	var lean = (goal_x - position.x) * 0.0012
	draw_set_transform(Vector2(0, sin(_t * 2.0) * 4.0 - absf(sin(_t * 12.0)) * 12.0 * _cheer), clampf(lean, -0.35, 0.35) + sin(_t * 1.3) * 0.05)
	var warmth = 1.0 + sin(_t * 7.0) * 0.05 + _cheer * 0.5
	for i in 3: draw_circle(Vector2.ZERO, (34.0 + i * 20.0) * warmth, Color(FLAME, 0.10 - i * 0.025))
	draw_arc(Vector2(0, -30), 7.0, PI, TAU, 12, BODY.lightened(0.3), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -30), Vector2(8, -30), Vector2(24, -17), Vector2(-24, -17)]), BODY.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -17), Vector2(18, -17), Vector2(21, 19), Vector2(-21, 19)]), FLAME)
	draw_circle(Vector2(0, 3), 13.0, Color(1.0, 0.95, 0.75))
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side * 18, -17), Vector2(side * 21, 19), BODY, 3.0)
		# It blinks now and then, and squints when it is pleased.
		if _cheer > 0.0: draw_arc(Vector2(side * 7, 2), 3.5, PI, TAU, 8, BODY.darkened(0.5), 2.2)
		else: draw_circle(Vector2(side * 7 + clampf(lean * 20.0, -3.0, 3.0), 0), 3.0 if fmod(_t, 3.7) > 0.12 else 0.8, BODY.darkened(0.5))
	draw_colored_polygon(PackedVector2Array([Vector2(-24, 19), Vector2(24, 19), Vector2(17, 27), Vector2(-17, 27)]), BODY.lightened(0.15))
	draw_set_transform(Vector2.ZERO)
