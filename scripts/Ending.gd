extends CanvasLayer
# The last picture. Which one depends on what was done with the Void, and on what the player carried there.

const Oru = preload("res://scripts/Oru.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const SkyArt = preload("res://scripts/SkyArt.gd")
const ThroneFlower = preload("res://scripts/ThroneFlower.gd")
const VoidFigure = preload("res://scripts/VoidFigure.gd")
const GROUND = 392.0
const LINE_EVERY = 2.6
const ENDINGS = {
	"dark": {"title": "THE DARK IS GONE", "sky": [Color(0.80, 0.80, 0.84), Color(0.93, 0.93, 0.95)], "ground": Color(0.55, 0.55, 0.60), "ink": Color(0.16, 0.16, 0.24), "sowers": 0, "stars": 0,
		"lines": ["The sky goes white from one side to the other.", "There is nowhere left for a star to shine.", "It is very safe now, and very quiet."],
		"hint": "You could have stayed a while."},
	"listener": {"title": "SOMEBODY TO SIT WITH", "sky": [Color(0.03, 0.03, 0.12), Color(0.12, 0.10, 0.30)], "ground": Color(0.07, 0.06, 0.16), "ink": Color(0.88, 0.90, 1.0), "sowers": 0, "stars": 130,
		"lines": ["You hum what you know of it, and it hums the rest.", "Most of the words are wrong. Neither of you minds.", "Far above, one star leans a little closer, to hear."],
		"hint": "Ten chimes know how the song ends."},
	"song": {"title": "THE REST OF THE SONG", "sky": [Color(0.07, 0.06, 0.24), Color(0.62, 0.36, 0.50)], "ground": Color(0.12, 0.09, 0.22), "ink": Color(1.0, 0.94, 0.86), "sowers": 2, "stars": 90,
		"lines": ["It is not a line one can sing alone. With two, it is quite easy.", "Ana comes down first, then Tolle, with the stair under one arm.", "They stand at the edge of the dark for a while. Then somebody says: move over."],
		"hint": "Somebody with roots, in a hidden garden, would have liked to be here."},
	"home": {"title": "EVERYBODY HOME", "sky": [Color(0.20, 0.34, 0.62), Color(1.0, 0.74, 0.50)], "ground": Color(0.20, 0.36, 0.26), "ink": Color(1.0, 0.98, 0.90), "sowers": 8, "stars": 30,
		"lines": ["The Heartseed goes into the ground, and the dark holds the light for you while you dig.", "They come down one by one: Ana, Tolle, Wren, Dov, Ister, Kesh, Pell, Sanna.", "The ninth chair is on its way to the garden, to Oru. That evening nobody shuts the gate."],
		"hint": ""},
}

class Heavens extends Node2D:
	var stars: Array = []
	var ground: Color
	var t: float = 0.0
	func _process(delta):
		t += delta
		queue_redraw()
	func _draw():
		for star in stars: draw_circle(star[0], star[1], Color(1.0, 1.0, 0.95, 0.35 + 0.45 * absf(sin(t * star[2] + star[0].x))))
		var hill = PackedVector2Array([Vector2(0, 648)])
		for i in 49: hill.append(Vector2(i * 24.0, GROUND + 14.0 - sin(i / 48.0 * PI) * 14.0))
		hill.append(Vector2(1152, 648))
		draw_colored_polygon(hill, ground)

var _look: Dictionary
var _lines: Array[Label] = []
var _t: float = 0.0
# Each is [figure, when it sets off, where it stands].
var _arrivals: Array = []

func setup(ending: String, replay: bool = false):
	_look = ENDINGS[ending]
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray(_look.sky)
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 0.62)
	var back = TextureRect.new()
	back.texture = texture
	back.size = Vector2(1152, 648)
	add_child(back)
	var sky = Heavens.new()
	sky.ground = _look.ground
	for i in _look.stars: sky.stars.append([Vector2(randf() * 1152.0, randf() * 330.0), randf_range(0.8, 2.4), randf_range(0.4, 1.6)])
	add_child(sky)

	if ending == "home":
		var chair = SkyArt.new().setup("chair", Vector2(44, 80))
		chair.position = Vector2(1068, GROUND - 74)
		add_child(chair)
		var flower = ThroneFlower.new()
		flower.position = Vector2(576, GROUND + 2)
		flower.scale = Vector2.ONE * 1.5
		add_child(flower)
	for i in _look.sowers:
		var sower = Oru.new()
		sower.scale = Vector2.ONE * (0.72 + 0.05 * (i % 3))
		sower.modulate = Color.from_hsv(fposmod(0.02 + i * 0.13, 1.0), 0.22, 1.0)
		var column = i / 2
		var spot = Vector2(782.0 + column * 76.0 if i % 2 == 0 else 352.0 - column * 84.0, GROUND + 5.0)
		sower.position = Vector2(spot.x, -40)
		add_child(sower)
		_arrivals.append([sower, LINE_EVERY + i * 0.55, spot])
	if ending != "dark":
		var figure = VoidFigure.new()
		figure.position = Vector2(655, GROUND + 4)
		figure.scale = Vector2.ONE * 1.35
		add_child(figure)
	var hero = PlayerBody.new()
	hero.position = Vector2(500, GROUND + 4)
	hero.scale = Vector2.ONE * 1.6
	hero.hold("dagger")
	if GameManager.has_set(0): hero.turn_gold()
	hero.animate(0.0, Vector2.ZERO, true, false, false)
	add_child(hero)

	_label(_look.title, 34, 40)
	for i in _look.lines.size(): _lines.append(_label(_look.lines[i], 428 + i * 32, 20))
	var found = "Relics %d of %d      Endings %d of %d" % [GameManager.relics.size(), GameManager.RELIC_LEVELS, GameManager.endings.size(), GameManager.ENDINGS.size()]
	_lines.append(_label("\n".join(["" if replay else _how_it_went(), _look.hint, found].filter(func(line): return line != "")), 532, 15))
	var again = "      Your run waits at the last flag, if you want to see it end another way" if GameManager.mode == "adventure" and not GameManager.practice and not replay else ""
	_label("[Enter / Start]  Back to the title" + again, 614, 15)
	for line in _lines: line.modulate.a = 0.0

func _how_it_went() -> String:
	if GameManager.practice: return ""
	if GameManager.mode == "rogue": return "And all of it in one life."
	if GameManager.deaths == 0: return ""
	return "You went down once on the way, and got up again." if GameManager.deaths == 1 else "You went down %d times on the way, and got up again every time." % GameManager.deaths

func _label(text: String, y: float, font_size: int) -> Label:
	var label = Label.new()
	label.text = text
	label.position.y = y
	label.size.x = 1152
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", _look.ink)
	add_child(label)
	return label

func _ready():
	get_tree().paused = true
	# Only pictures here, with nobody to talk to. Entering the tree switched them on.
	for arrival in _arrivals: arrival[0].set_process(false)

func _process(delta: float):
	_t += delta
	for i in _lines.size(): _lines[i].modulate.a = clampf(_t - 0.8 - i * LINE_EVERY, 0.0, 1.0)
	for arrival in _arrivals:
		var share = clampf((_t - arrival[1]) / 2.4, 0.0, 1.0)
		arrival[0].position = Vector2(arrival[2].x, lerpf(-40.0, arrival[2].y, 1.0 - pow(1.0 - share, 3.0)))

func _is_told() -> bool:
	return _t > 1.8 + (_lines.size() - 1) * LINE_EVERY

func _input(event):
	if not event.is_action_pressed("confirm") or event.is_echo(): return
	get_viewport().set_input_as_handled()
	# The first press only hurries the words.
	if not _is_told():
		_t = 60.0
		return
	set_process_input(false)
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")
