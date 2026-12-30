extends StaticBody2D
# What is left of the last boss once the fight has gone out of it. It will not get up again.
# Striking it ends the game one way, staying with it another.

signal ended(ending: String)

const Burst = preload("res://scripts/Burst.gd")
const Dialogue = preload("res://scripts/Dialogue.gd")
const Layers = preload("res://scripts/Layers.gd")
const Projectile = preload("res://scripts/Projectile.gd")
const VoidFigure = preload("res://scripts/VoidFigure.gd")
const NEAR = 120.0
const STAY = 4.0
const STRIKES = 3
const STRIKE_GAP = 0.6
# Weapons must rest this long first, so the last blows of the fight decide nothing.
const CALM = 1.0
const GREETING = [
	"You put it away. Nobody has done that before.",
	"They used to sing, down in the garden. I sat at the edge, where I would not be in the way. I know every line but the last.",
	"Do you know how it ends?",
]
const WORDS = {
	"listener": ["Not all of it? No. Nobody does, now.",
		"Then sit a while. I will hum you what I have, and you can tell me which words are wrong."],
	"song": ["\"If you have found this, hum along.\" So that is the line. I always thought it was meant for somebody else.",
		"Again? With both of us, this time. Louder. They are a long way up."],
	"home": ["\"If you have found this, hum along.\" So that is the line. I always thought it was meant for somebody else.",
		"And that is one of their seeds, still warm. I have only ever planted things when nobody was looking. Would you show me how?"],
}

# For the Void itself, come back to the one it used to be.
const GREETING_VOID = [
	"You put it away. I did not know we could.",
	"I have been sitting here the whole time. You are the part that got up.",
	"Did you find out how it ends?",
]
const WORDS_VOID = {
	"listener": ["Not all of it? No. Then it is still the two of us.",
		"Sit a while. I will hum what I have. You know which words are wrong."],
	"song": ["\"If you have found this, hum along.\" They left it for us after all.",
		"Again? With both of us, this time. Louder. They are a long way up."],
	"home": ["\"If you have found this, hum along.\" They left it for us after all.",
		"And that is one of their seeds, still warm. We only ever planted things when nobody was looking. Shall we?"],
}

var _player: Node2D
var _figure := VoidFigure.new()
var _speech := Label.new()
var _strikes: int = 0
var _since_strike: float = STRIKE_GAP
var _calm: float = 0.0
var _stayed: float = 0.0
var _done: bool = false

static func ending_of_staying() -> String:
	if not GameManager.has_set(2): return "listener"
	return "home" if GameManager.heartseed else "song"

func setup(player: Node2D):
	_player = player
	# Swings and shots look for enemies, and only they touch it.
	collision_layer = Layers.ENEMY
	collision_mask = 0
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(64, 88)
	col.position.y = -44
	add_child(col)
	add_child(_figure)
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.size.x = 420
	_speech.position = Vector2(-210, -190)
	_speech.add_theme_color_override("font_color", Color(0.86, 0.88, 1.0))
	_speech.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.15))
	_speech.add_theme_constant_override("outline_size", 8)
	add_child(_speech)

func _ready():
	for node in get_parent().get_children():
		if node is Projectile: node.queue_free()

func _is_calm() -> bool:
	return _calm >= CALM

func _physics_process(delta: float):
	if _done: return
	_since_strike += delta
	if not _is_calm(): _calm = 0.0 if Input.is_action_pressed("attack") else _calm + delta
	var away = _player.global_position.x - global_position.x
	if absf(away) > 10.0: _figure.gaze = signf(away)
	var near = global_position.distance_to(_player.global_position) < NEAR
	var at_rest = near and _is_calm() and _player.is_on_floor() and not Input.is_action_pressed("attack") and _since_strike > 1.5
	_stayed = _stayed + delta if at_rest else maxf(_stayed - delta * 2.0, 0.0)
	_speech.text = _what_to_say(near)
	queue_redraw()
	if _stayed >= STAY: _finish(ending_of_staying())

func _what_to_say(near: bool) -> String:
	if _strikes > 0 and _since_strike < 3.0: return ["", "It does not lift a hand.", "It thought you might."][_strikes]
	if not near: return "It has stopped fighting."
	return "Stay with it a while\nor strike, and end it ({attack})".format(Settings.control_names())

func take_damage(_amount: int):
	if _done or not _is_calm() or _since_strike < STRIKE_GAP: return
	_since_strike = 0.0
	_stayed = 0.0
	_strikes += 1
	_figure.hurt = float(_strikes) / STRIKES
	Sound.play("hit")
	Burst.at(get_tree(), global_position + Vector2(0, -50), Color(0.6, 0.55, 1.0), 16, 160.0)
	if _strikes >= STRIKES: _finish("dark")

func knock_back(_push: float):
	pass

func _finish(ending: String):
	_done = true
	_speech.hide()
	queue_redraw()
	if ending == "dark":
		ended.emit(ending)
		return
	var box = Dialogue.new()
	if GameManager.plays_void(): box.setup("WHAT YOU WERE", GREETING_VOID + WORDS_VOID[ending])
	else: box.setup("THE VOID", GREETING + WORDS[ending])
	box.closed.connect(func(): ended.emit(ending))
	add_child(box)

func _draw():
	if _stayed <= 0.0 or _done: return
	var share = _stayed / STAY
	draw_arc(Vector2(0, -122), 11.0, 0.0, TAU, 32, Color(0.8, 0.85, 1.0, 0.25), 3.0)
	draw_arc(Vector2(0, -122), 11.0, -PI / 2.0, -PI / 2.0 + TAU * share, 32, Color(1.0, 0.95, 0.7), 3.0)
