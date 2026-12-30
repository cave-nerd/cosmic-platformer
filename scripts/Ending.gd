extends "res://scripts/Cutscene.gd"
# How it ends, then a last picture that stays. Which one depends on what was done with the Void,
# and on what the player carried there.

signal closed

const Art = preload("res://scripts/Art.gd")
const BossEffects = preload("res://scripts/BossEffects.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const Sketch = preload("res://scripts/Sketch.gd")
const SkyArt = preload("res://scripts/SkyArt.gd")
const ThroneFlower = preload("res://scripts/ThroneFlower.gd")
const VoidBody = preload("res://scripts/VoidBody.gd")
const VoidFigure = preload("res://scripts/VoidFigure.gd")
const GROUND = 392.0
const HERO_X = 520.0
const VOID_X = 655.0
const LINE_EVERY = 1.6
const NIGHT = [Color(0.03, 0.03, 0.12), Color(0.12, 0.10, 0.30)]
const NIGHT_GROUND = Color(0.07, 0.06, 0.16)
const PALE = Color(0.90, 0.90, 0.93)
const GOLD = Color(1.0, 0.86, 0.5)
# When one place gives way to another.
const ABOVE = 13.0
const BELOW = 23.6
const GARDEN = 31.4
const ENDINGS = {
	"dark": {"title": "THE DARK IS GONE", "sky": NIGHT, "ground": NIGHT_GROUND, "ink": Color(0.16, 0.16, 0.24), "length": 29.0,
		"line": "It is very safe now, and very quiet.",
		"hint": "You could have stayed a while."},
	"listener": {"title": "SOMEBODY TO SIT WITH", "sky": NIGHT, "ground": NIGHT_GROUND, "ink": Color(0.88, 0.90, 1.0), "length": 33.0,
		"line": "It is a long night, and neither of you is in it alone.",
		"hint": "Ten chimes know how the song ends."},
	"song": {"title": "THE REST OF THE SONG", "sky": [Color(0.07, 0.06, 0.24), Color(0.62, 0.36, 0.50)], "ground": Color(0.12, 0.09, 0.22), "ink": Color(1.0, 0.94, 0.86), "length": 47.0,
		"line": "In the morning the stair is still there. Nobody takes it up.",
		"hint": "Somebody with roots, in a hidden garden, would have liked to be here."},
	"home": {"title": "EVERYBODY HOME", "sky": [Color(0.20, 0.34, 0.62), Color(1.0, 0.74, 0.50)], "ground": Color(0.17, 0.32, 0.22), "ink": Color(1.0, 0.98, 0.90), "length": 59.0,
		"line": "That evening nobody shuts the gate.",
		"hint": ""},
	# Not endings. For beating every difficulty in Adventure, and in Rogue.
	"tenth": {"title": "THE TENTH CHAIR", "sky": [Color(0.10, 0.10, 0.34), Color(0.86, 0.48, 0.50)], "ground": Color(0.13, 0.25, 0.20), "ink": Color(1.0, 0.98, 0.90), "length": 37.0,
		"line": "The Void can make the journey now.",
		"hint": "On the title, [C / R3] changes who goes."},
	"watch": {"title": "THE LONG WATCH", "sky": [Color(0.05, 0.05, 0.20), Color(0.46, 0.30, 0.46)], "ground": Color(0.10, 0.09, 0.20), "ink": Color(0.95, 0.93, 1.0), "length": 33.0,
		"line": "Every keeper is waiting, one after another.",
		"hint": "The Long Watch is on the title, past Rogue."},
}

# Where Ana, Tolle, Wren and so on stand in the garden.
const SPOTS = [380.0, 444.0, 166.0, 104.0, 508.0, 776.0, 44.0, 838.0]

var _ending: String
var _look: Dictionary
var _closing: Array
var _replay: bool
var _lines: Array[Label] = []
# Seconds since the story was told and the last picture stayed, or less than nothing.
var _after: float = -1.0
var _stars: Array = []
var _place := Node2D.new()
var _elsewhere: Node2D
var _dawn: TextureRect
var _void := VoidFigure.new()
var _hero: PlayerBody
var _keepers: Array = []
var _sowers: Array = []
var _flower: ThroneFlower
var _oru: Node2D
var _chair: Node2D
var _tenth_chair: Node2D
var _guest: VoidBody

func setup(ending: String, replay: bool = false):
	_ending = ending
	_look = ENDINGS[ending]
	_replay = replay
	var found = "Relics %d of %d      Endings %d of %d" % [GameManager.relics.size(), GameManager.RELIC_LEVELS, GameManager.endings.size(), GameManager.ENDINGS.size()]
	var plain = replay or ending not in GameManager.ENDINGS
	var again = "      Your run waits at the last flag, if you want to see it end another way" if GameManager.mode == "adventure" and not GameManager.practice and not plain else ""
	_closing = [
		[_look.title, 34, 40],
		[_look.line, 436, 22],
		["\n".join(["" if plain else _how_it_went(), _look.hint, found].filter(func(line): return line != "")), 490, 15],
		["[Enter / A]  Back to the %s" % ("scenes" if replay else "title") + again, 614, 15],
	]

func _how_it_went() -> String:
	if GameManager.practice: return ""
	if GameManager.mode == "rogue": return "And all of it in one life."
	if GameManager.deaths == 0: return ""
	return "You went down once on the way, and got up again." if GameManager.deaths == 1 else "You went down %d times on the way, and got up again every time." % GameManager.deaths

func _ready():
	get_tree().paused = true
	super()

func _build():
	length = _look.length
	fades_out = false
	var rng = RandomNumberGenerator.new()
	rng.seed = 50
	for i in 130: _stars.append([Vector2(rng.randf() * 1152.0, rng.randf() * 340.0), rng.randf_range(0.8, 2.4), rng.randf() * TAU])
	_stage.add_child(_place)
	_place.add_child(_sky(NIGHT[0], NIGHT[1]))
	_dawn = _sky(_look.sky[0], _look.sky[1])
	_dawn.size.y = GROUND + 18.0
	_place.add_child(_dawn)
	_canvas(_draw_stars, _place)
	_canvas(_draw_hill, _place)
	_void.position = Vector2(VOID_X, GROUND + 4)
	_void.scale = Vector2.ONE * 1.35
	_place.add_child(_void)
	_hero = (VoidBody if GameManager.plays_void() and _ending != "tenth" else PlayerBody).new()
	_hero.position = Vector2(HERO_X, GROUND + 4)
	_hero.scale = Vector2.ONE * 1.6
	_hero.hold("dagger" if _ending in ["dark", "watch"] else "")
	if GameManager.has_set(0): _hero.turn_gold()
	call("_build_" + _ending)
	_place.add_child(_hero)
	for line in _closing:
		var label = _label(line[1], line[2], _look.ink)
		label.text = line[0]
		label.modulate.a = 0.0
		_lines.append(label)

func _show_at(time: float, delta: float):
	call("_show_" + _ending, time, delta)

# Moves closer to one spot, without looking past the edge of the picture.
func _watch(spot: Vector2, zoom: float):
	_stage.scale = Vector2.ONE * zoom
	_stage.position = (Vector2(576, 324) - spot * zoom).clamp(Vector2(1152, 648) * (1.0 - zoom), Vector2.ZERO)

func _walk_hero(from: float, to: float, start: float, end: float, delta: float):
	var walking = _t > start and _t < end
	var speed = (to - from) / (end - start) / _hero.scale.y if walking else 0.0
	_hero.position.x = lerpf(from, to, clampf((_t - start) / (end - start), 0.0, 1.0))
	_hero.animate(minf(delta, 0.5), Vector2(absf(speed), 0), true, false, false)

# A Sower on foot, with a little spring in the step.
func _walk(who: Node2D, from: Vector2, to: Vector2, start: float, end: float):
	var share = clampf((_t - start) / (end - start), 0.0, 1.0)
	who.position = from.lerp(to, share) - Vector2(0, absf(sin(_t * 6.0 + start)) * 3.0 if share > 0.0 and share < 1.0 else 0.0)

# They sway slowly, so half of them can wait for the next frame.
func _sway(who: Node2D, number: int):
	who._t = _t + number * 1.7
	if (Engine.get_process_frames() + number) % 2 == 0: who.queue_redraw()

func _draw_stars(canvas: Node2D):
	var fade = 1.0 - 0.75 * _dawn.modulate.a if _ending == "home" else 1.0
	for star in _stars: canvas.draw_circle(star[0], star[1], Color(1.0, 1.0, 0.95, (0.45 + 0.35 * sin(_t * 1.3 + star[2])) * fade))
	if _ending == "listener": _draw_near_star(canvas)

func _draw_hill(canvas: Node2D):
	var hill = PackedVector2Array([Vector2(0, 648)])
	for i in 49: hill.append(Vector2(i * 24.0, GROUND + 14.0 - sin(i / 48.0 * PI) * 14.0))
	hill.append(Vector2(1152, 648))
	canvas.draw_colored_polygon(hill, NIGHT_GROUND.lerp(_look.ground, _dawn.modulate.a))

# Striking it: the light takes the stars, then the ground, and leaves one person.
func _build_dark():
	captions = [
		[1.0, 4.6, "It goes out quietly, like a lamp in another room."],
		[5.6, 9.2, "Where it sat, there is light."],
		[10.0, 13.8, "The sky goes white from one side to the other."],
		[14.6, 18.2, "There is nowhere left for a star to shine."],
		[20.4, 24.0, "Nobody is hiding any more. Nobody is there."],
	]
	cues = [[0.1, "fall"], [2.2, "cool"], [5.4, "light"]]
	tracks = [[0.0, "garden"], [8.0, "", 9.0]]
	_void.hurt = 1.0
	_canvas(_draw_light, _place)

func _show_dark(time: float, delta: float):
	_watch(Vector2(590, 330), lerpf(1.6, 1.0, _share(6.0, 17.0)))
	var gone = _share(1.5, 5.2)
	_void.scale = Vector2.ONE * 1.35 * (1.0 - gone * 0.75)
	_void.modulate.a = 1.0 - gone
	# Over to where it sat, after looking both ways for somebody.
	_hero.scale.x = -1.6 if time > 18.6 and time < 20.4 else 1.6
	_walk_hero(500.0, 600.0, 22.0, 25.0, delta)

func _draw_light(canvas: Node2D):
	var heart = Vector2(VOID_X, GROUND - 40.0)
	var spark = _share(2.5, 5.4)
	var reach = 8.0 * spark + 1250.0 * pow(clampf((_t - 5.4) / 12.0, 0.0, 1.0), 2.4)
	for i in 5: canvas.draw_circle(heart, reach * (1.0 + 0.06 * (i + 1)) + i * 7.0 * spark, Color(PALE, 0.16 * spark))
	canvas.draw_circle(heart, reach, PALE)
	var shadow = PackedVector2Array()
	for i in 24: shadow.append(Vector2(_hero.position.x, GROUND + 7.0) + Vector2.from_angle(i * TAU / 24.0) * Vector2(40, 6))
	canvas.draw_colored_polygon(shadow, Color(0.4, 0.4, 0.5, 0.35 * _share(13.0, 17.0)))

# Staying, without knowing how the song ends.
func _build_listener():
	captions = [
		[1.0, 4.6, "You put the blade away, and walk over."],
		[5.4, 8.8, "It pulls in its cloak, to make room."],
		[10.2, 14.4, "You hum what you know of it, and it hums the rest."],
		[18.2, 22.2, "Most of the words are wrong. Neither of you minds."],
		[24.6, 29.4, "Far above, one star leans a little closer, to hear."],
	]
	cues = [[9.6, "hum"], [12.6, "hum_low"], [19.0, "hum"], [22.0, "hum_low"]]
	tracks = [[0.0, ""], [15.5, "garden"]]
	_canvas(func(canvas):
		for start in [9.6, 19.0]:
			_draw_notes(canvas, Vector2(HERO_X, GROUND - 96), start, start + 2.4, 1)
			_draw_notes(canvas, Vector2(VOID_X, GROUND - 120), start + 3.0, start + 5.4, 2), _place)

func _show_listener(_time: float, delta: float):
	_watch(Vector2(590, 330 - 60.0 * _share(23.0, 28.0)), 1.6 - 0.6 * _share(23.0, 31.0))
	_void.position.x = VOID_X - 16.0 * (1.0 - _share(5.4, 6.6))
	_hero.sitting = _t > 5.8
	_walk_hero(330.0, HERO_X, 1.4, 5.2, delta)

func _draw_near_star(canvas: Node2D):
	var near = _share(23.5, 30.5)
	var spot = Vector2(640, 86).lerp(Vector2(588, 212), near)
	var size = lerpf(2.0, 7.0, near) * (1.0 + 0.06 * sin(_t * 2.0))
	for i in 4: canvas.draw_circle(spot, size * (1.8 + i * 1.5), Color(1.0, 0.96, 0.8, 0.09 * near))
	for i in 4:
		var ray = Vector2.from_angle(i * PI / 2.0) * size * 3.4 * near
		canvas.draw_line(spot, spot + ray, Color(1.0, 0.97, 0.85, 0.7), 2.0)
	canvas.draw_circle(spot, size, Color(1.0, 0.98, 0.9))

# Staying, with every line of it.
func _build_song():
	captions = [
		[1.0, 4.8, "It is not a line one can sing alone."],
		[8.6, 12.2, "With two, it is quite easy."],
		[14.0, 17.4, "A long way up, somebody looks down."],
		[18.2, 22.8, "\"That is the last line,\" says Ana. \"There are two of them singing.\""],
		[24.6, 28.8, "Tolle puts the stair back, one step at a time."],
		[30.0, 34.4, "Ana comes down first. Tolle is still sorry about the stair."],
		[36.4, 40.2, "They stand at the edge of the dark for a while."],
		[41.6, 45.0, "Then somebody says: move over."],
	]
	cuts = [ABOVE, BELOW]
	cues = [[5.0, "last_line"], [25.0, "bud_low"], [26.4, "bud_middle"], [27.8, "bud_high"]]
	tracks = [[0.0, ""], [8.4, "home"]]
	_canvas(_draw_stair, _place)
	for i in 2: _sowers.append(_sower(i, 0.78, Vector2.ZERO, _place))
	_canvas(func(canvas):
		_draw_notes(canvas, Vector2(HERO_X, GROUND - 96), 5.0, 60.0, 1)
		_draw_notes(canvas, Vector2(VOID_X, GROUND - 120), 5.0, 60.0, 2), _place)

	_elsewhere = Node2D.new()
	_stage.add_child(_elsewhere)
	_elsewhere.add_child(_sky(Color(0.03, 0.03, 0.14), Color(0.20, 0.16, 0.42)))
	_canvas(_draw_stars, _elsewhere)
	for cloud in [[576, 372, 760, 150], [180, 460, 460, 130], [1000, 470, 480, 130]]:
		var art = SkyArt.new().setup("cloud", Vector2(cloud[2], cloud[3]))
		art.position = Vector2(cloud[0], cloud[1])
		_elsewhere.add_child(art)
	for i in 5:
		var chair = SkyArt.new().setup("chair", Vector2(38, 68))
		chair.position = Vector2(330 + i * 62, 330)
		_elsewhere.add_child(chair)
	for i in 2: _sowers.append(_sower(i, 0.95, Vector2(690 + i * 105, 402), _elsewhere))
	_canvas(func(canvas): for i in 4: _draw_notes(canvas, Vector2(500 + i * 130, 540 - (i % 2) * 40), ABOVE - 3.0, BELOW, i), _elsewhere)

func _show_song(time: float, delta: float):
	var above = time >= ABOVE and time < BELOW
	_elsewhere.visible = above
	_place.visible = not above
	for i in _sowers.size(): _sway(_sowers[i], i % 2)
	if above:
		_watch(Vector2(700, 340), 1.35 + 0.1 * _share(ABOVE, BELOW))
		_sowers[2].scale.x = 0.95
		# Tolle turns round to look.
		_sowers[3].scale.x = 0.95 if time < 17.8 else -0.95
		return
	_dawn.modulate.a = _share(BELOW, 42.0)
	_watch(Vector2(590, 330), 1.6 if time < ABOVE else 1.0)
	_hero.sitting = true
	_walk_hero(HERO_X, HERO_X, 0.0, 1.0, delta)
	for i in 2:
		var start = 29.4 + i * 2.6
		var spot = 780.0 + i * 74.0
		if time < start + 4.6: _walk(_sowers[i], Vector2(1200, 10), Vector2(880, GROUND + 5), start, start + 4.6)
		elif time < 42.6: _walk(_sowers[i], Vector2(880, GROUND + 5), Vector2(spot, GROUND + 5), start + 4.6, start + 6.4 - i * 1.4)
		else: _walk(_sowers[i], Vector2(spot, GROUND + 5), Vector2(spot - 32.0, GROUND + 5), 42.6, 43.8)
		_sowers[i].scale.x = -0.78

func _draw_stair(canvas: Node2D):
	for i in 15:
		var there = _share(BELOW + 0.8 + i * 0.3, BELOW + 1.5 + i * 0.3)
		if there <= 0.0: continue
		# Laid from the top down.
		var spot = Vector2(1196 - i * 21.6, 24 + i * 25.8 - (1.0 - there) * 30.0)
		canvas.draw_rect(Rect2(spot.x - 25, spot.y, 50, 8), Color(GOLD.darkened(0.15), there))
		canvas.draw_rect(Rect2(spot.x - 25, spot.y, 50, 3), Color(GOLD, there))

# Staying, with every line and a seed to plant.
func _build_home():
	captions = [
		[1.0, 6.4, "The Heartseed goes into the ground, and the dark holds the light for you while you dig."],
		[7.6, 11.2, "It takes a while. Neither of you looks away."],
		[15.0, 18.4, "Then you sing, and this time it is heard."],
		[19.2, 23.6, "Ana comes down first, then Tolle, then Wren, counting."],
		[24.4, 29.8, "Dov, Ister, Kesh, Pell. Sanna last, to see how deep it was."],
		[32.4, 36.2, "They bring the ninth chair to the garden, to Oru."],
		[37.4, 41.2, "\"Nine,\" says Wren, and stops counting."],
		[43.0, 47.0, "The dark waits at the gate, where it always sat."],
		[48.2, 52.0, "\"Come in,\" says Oru. \"It is open.\""],
	]
	cuts = [GARDEN]
	cues = [[6.0, "rustle"], [10.6, "bloom"], [14.6, "last_line"], [52.4, "rustle"]]
	for i in 8: cues.append([21.0 + i * 1.1, ["bud_low", "bud_middle", "bud_high"][i % 3]])
	tracks = [[0.0, ""], [7.0, "garden"], [17.6, "home"]]
	_canvas(_draw_planting, _place)
	_flower = ThroneFlower.new()
	_flower.position = Vector2(588, GROUND + 2)
	_place.add_child(_flower)
	_flower.set_process(false)
	for i in 8: _sowers.append(_sower(i, 0.72 + 0.05 * (i % 3), Vector2.ZERO, _place))
	_build_garden()

# The hidden garden. Those who move are drawn in front of it.
func _build_garden():
	_elsewhere = Node2D.new()
	var garden = _elsewhere
	_place.add_child(garden)
	_place.move_child(garden, _void.get_index())
	garden.add_child(_sky(_look.sky[0], _look.sky[1]))
	for tree in [[120.0, 150.0, 330.0], [470.0, 90.0, 250.0], [1120.0, 110.0, 280.0]]:
		var art = GardenArt.new().setup("tree", Vector2(tree[1], tree[2]))
		art.position = Vector2(tree[0], GROUND - tree[2] + 6.0)
		art.modulate = Color(0.78, 0.74, 0.86)
		garden.add_child(art)
	var arch = SkyArt.new().setup("arch", Vector2(190, 250))
	arch.position = Vector2(968, GROUND - 246)
	garden.add_child(arch)
	var soil = ColorRect.new()
	soil.color = _look.ground
	soil.position.y = GROUND + 4.0
	soil.size = Vector2(1152, 260)
	garden.add_child(soil)
	var grass = GardenArt.new().setup("grass", Vector2(1180, 14))
	grass.position = Vector2(576, GROUND + 2)
	garden.add_child(grass)
	_oru = Oru.new()
	_oru.position = Vector2(300, GROUND + 5)
	_oru.scale = Vector2.ONE * 0.95
	garden.add_child(_oru)
	_oru.set_process(false)
	_chair = SkyArt.new().setup("chair", Vector2(50, 88))
	_chair.modulate = Color(1.5, 1.4, 1.15)
	garden.add_child(_chair)

func _show_home(time: float, delta: float):
	var inside = time >= GARDEN
	_elsewhere.visible = inside
	_flower.visible = not inside
	if inside: _show_garden(time, delta)
	else: _show_planting(time, delta)

func _show_planting(time: float, delta: float):
	_watch(Vector2(588, 330), 1.6 - 0.6 * _share(14.0, 20.0))
	_dawn.modulate.a = _share(12.0, 29.0)
	_flower._grown = _share(9.6, 13.4)
	_flower.scale = Vector2.ONE * 1.5
	_flower.queue_redraw()
	_hero.sitting = true
	_walk_hero(HERO_X, HERO_X, 0.0, 1.0, delta)
	for i in _sowers.size():
		var spot = Vector2(782.0 + i / 2 * 82.0 if i % 2 == 0 else 420.0 - i / 2 * 84.0, GROUND + 5.0)
		var down = 1.0 - pow(1.0 - clampf((time - 19.4 - i * 1.1) / 2.4, 0.0, 1.0), 3.0)
		_sowers[i].position = Vector2(spot.x, lerpf(-40.0, spot.y, down))
		_sowers[i].scale.x = absf(_sowers[i].scale.x) * (-1.0 if i % 2 == 0 else 1.0)
		_sway(_sowers[i], i)

func _draw_planting(canvas: Node2D):
	if _t >= GARDEN: return
	var lamp = Vector2(VOID_X - 42, GROUND - 58)
	var held = 1.0 - _share(12.0, 15.0)
	for i in 4: canvas.draw_circle(lamp, 16.0 + i * 22.0, Color(GOLD, 0.09 * held))
	canvas.draw_circle(lamp, 6.0, Color(1.0, 0.96, 0.8, held))
	var fall = pow(clampf((_t - 5.0) / 0.9, 0.0, 1.0), 2.0)
	var seed_spot = Vector2(566, GROUND - 48).lerp(Vector2(588, GROUND + 5), fall)
	var glow = 1.0 - _share(9.6, 11.0)
	for i in 3: canvas.draw_circle(seed_spot, 9.0 + i * 7.0, Color(0.6, 1.0, 0.6, 0.14 * glow))
	canvas.draw_circle(seed_spot, 5.0, Color(0.8, 1.0, 0.7, glow))
	# Flowers open outwards from where it went in. Drawn as one sketch, because there are many.
	var bed = Sketch.new()
	for i in 44:
		var x = 588.0 + (i - 21.5) * 26.0 + sin(i * 5.3) * 9.0
		var open = _share(12.0 + absf(x - 588.0) / 60.0, 13.0 + absf(x - 588.0) / 60.0)
		if open <= 0.0: continue
		var foot = Vector2(x, GROUND + 9.0 - sin(x / 1152.0 * PI) * 9.0 + 5.0)
		var head = foot - Vector2(0, (14.0 + 8.0 * absf(sin(i * 2.1))) * open)
		bed.draw_line(foot, head, GardenArt.LEAF, 2.0)
		for j in 5: bed.draw_circle(head + Vector2.from_angle(j * TAU / 5.0) * 3.6 * open, 3.0 * open, GardenArt.PETALS[i % 4])
		bed.draw_circle(head, 2.4 * open, Color(1.0, 0.8, 0.3))
	if _t > 12.0: bed.put_on(canvas)
	_draw_notes(canvas, Vector2(HERO_X, GROUND - 96), 14.6, GARDEN, 1)
	_draw_notes(canvas, Vector2(VOID_X, GROUND - 120), 14.6, GARDEN, 2)

func _show_garden(time: float, delta: float):
	var back = _share(41.6, 43.4) - _share(52.6, 56.6)
	_watch(Vector2(lerpf(340.0, 900.0, _share(41.6, 43.4)), 320), 1.45 - 0.45 * _share(52.6, 56.6) - 0.25 * back)
	_sway(_oru, 0)
	# Ana, Tolle, Wren and so on.
	for i in _sowers.size():
		_walk(_sowers[i], Vector2(SPOTS[i] + 330.0, GROUND + 5), Vector2(SPOTS[i], GROUND + 5), GARDEN - 1.0, 36.0)
		_sowers[i].scale.x = absf(_sowers[i].scale.x) * (1.0 if SPOTS[i] < 300.0 and time > 36.0 else -1.0)
		_sway(_sowers[i], i)
	# Wren carries it, and sets it down beside Oru.
	_chair.position = Vector2(232, GROUND - 84).lerp(_sowers[2].position + Vector2(-46, -118), 1.0 - _share(35.6, 36.6))
	_hero.sitting = time > 55.0
	_walk_hero(900.0, 588.0, GARDEN - 1.0, 36.0, delta)
	_hero.scale.x = -1.6 if time < 36.4 else 1.6
	var going = _share(52.6, 56.8)
	_void.position = Vector2(lerpf(1090.0, 690.0, going), GROUND + 4.0 - absf(sin(time * 5.0)) * 4.0 * sin(going * PI))

# For beating every difficulty: the Void gets a chair, and then a turn.
func _build_tenth():
	captions = [
		[1.0, 4.8, "Four times you came all this way."],
		[5.6, 9.8, "\"Somebody keeps coming back,\" says Wren. \"I have been counting.\""],
		[10.8, 14.8, "So Tolle makes one more chair. It is the tenth."],
		[17.0, 21.0, "It has never had a chair before. It sits down very carefully."],
		[22.4, 27.0, "Then it asks if it might borrow your boots, and see the way you came."],
		[30.0, 34.2, "You tell it there is no hurry. You will keep its seat warm."],
	]
	cues = [[1.2, "bud_low"], [2.0, "bud_middle"], [2.8, "bud_high"], [3.6, "bloom"], [16.0, "hop"], [19.4, "hum_low"], [27.6, "wisp"]]
	tracks = [[0.0, "home"]]
	for i in 8: _sowers.append(_sower(i, 0.72 + 0.05 * (i % 3), Vector2.ZERO, _place))
	_build_garden()
	_canvas(_draw_four, _elsewhere)
	_tenth_chair = SkyArt.new().setup("chair", Vector2(72, 112))
	_tenth_chair.modulate = Color(1.5, 1.4, 1.15)
	_tenth_chair.scale.x = -1.0
	_place.add_child(_tenth_chair)
	_place.move_child(_tenth_chair, _void.get_index())
	_guest = VoidBody.new()
	_guest.scale = Vector2.ONE * 1.6
	_place.add_child(_guest)

func _show_tenth(time: float, delta: float):
	_watch(Vector2(lerpf(520.0, 690.0, _share(8.0, 13.0)), 320), 1.35 - 0.35 * _share(27.0, 33.0))
	_sway(_oru, 0)
	for i in _sowers.size():
		_sowers[i].position = Vector2(SPOTS[i], GROUND + 5)
		_sowers[i].scale.x = absf(_sowers[i].scale.x) * (1.0 if SPOTS[i] < 690.0 else -1.0)
		_sway(_sowers[i], i)
	_chair.position = Vector2(232, GROUND - 84)
	# Tolle brings it in, sets it down and goes back.
	var tolle = _sowers[1]
	if time < 10.0: tolle.position.x = 1230.0
	elif time < 16.2: _walk(tolle, Vector2(1230, GROUND + 5), Vector2(772, GROUND + 5), 10.4, 15.6)
	else: _walk(tolle, Vector2(772, GROUND + 5), Vector2(SPOTS[1], GROUND + 5), 16.2, 19.2)
	tolle.scale.x = -absf(tolle.scale.x) if time < 19.2 else absf(tolle.scale.x)
	_tenth_chair.position = Vector2(706, GROUND - 107).lerp(tolle.position + Vector2(-40, -140), 1.0 - _share(15.4, 16.2))
	var up = _share(17.6, 19.4)
	_void.scale = Vector2.ONE * lerpf(1.35, 1.0, up)
	_void.position = Vector2(lerpf(652.0, 702.0, up), GROUND + 4.0 - 40.0 * up - 14.0 * sin(up * PI))
	_void.modulate.a = 1.0 - _share(27.4, 28.2)
	_guest.modulate.a = _share(27.4, 28.2)
	var going = time > 29.4 and time < 33.4
	_guest.position = Vector2(lerpf(760.0, 962.0, clampf((time - 29.4) / 4.0, 0.0, 1.0)), GROUND + 4)
	_guest.scale.x = 1.6 if time > 29.0 and time < 34.6 else -1.6
	_guest.animate(minf(delta, 0.5), Vector2(32.0 if going else 0.0, 0), true, false, false)
	_hero.sitting = time < 28.6 or time > 32.4
	_walk_hero(576.0, 700.0, 29.6, 32.2, delta)
	_hero.position.y = GROUND + 4.0 - 44.0 * _share(32.2, 32.8)
	_hero.scale.x = 1.6 if time < 32.2 else -1.6

# One light for each time the journey was made.
func _draw_four(canvas: Node2D):
	for i in 4:
		var lit = _share(1.2 + i * 0.8, 2.0 + i * 0.8)
		var spot = Vector2(690 + i * 52, 162 + absf(i - 1.5) * 14.0)
		for j in 3: canvas.draw_circle(spot, 8.0 + j * 8.0, Color(GOLD, 0.12 * lit))
		canvas.draw_circle(spot, 4.5 + 0.5 * sin(_t * 2.0 + i), Color(1.0, 0.97, 0.85, lit))

# For beating every difficulty on one life: the keepers come to see who that was.
func _build_watch():
	captions = [
		[1.0, 4.8, "Four times you came with one life to spend."],
		[5.6, 9.8, "Four times nobody at the gates could make you turn back."],
		[10.8, 14.6, "So the keepers left their doors, to see who it was."],
		[16.0, 20.0, "They stand very straight. They know no other way."],
		[21.4, 25.0, "Then the oldest of them remembers what its hands were for."],
		[26.2, 31.2, "They ask for one thing. Once more, all of them, for the joy of it."],
	]
	tracks = [[0.0, ""], [4.0, "zone5"], [21.0, "home"]]
	_void.hide()
	for i in 5:
		cues.append([10.4 + i * 0.9, "slam"])
		var keeper = Art.standing(Art.BOSS, 190.0 + (24.0 if i == 0 else 0.0))
		keeper.material = BossEffects.recolor(i + 1, "Boss")
		_place.add_child(keeper)
		_keepers.append([keeper, keeper.position])
	cues.append([22.0, "bloom"])
	_flower = ThroneFlower.new()
	_flower.set_process(false)
	_flower.position = Vector2(560, GROUND + 2)
	_flower.scale = Vector2.ONE * 1.5
	_place.add_child(_flower)
	_flower.set_process(false)

func _show_watch(time: float, delta: float):
	_watch(Vector2(lerpf(300.0, 576.0, _share(9.0, 13.0)), 300), 1.6 - 0.6 * _share(9.0, 14.0))
	_dawn.modulate.a = _share(18.0, 30.0)
	_walk_hero(120.0, 330.0, 0.6, 6.0, delta)
	for i in _keepers.size():
		# Down out of the dark, each with a thud.
		var down = pow(clampf((time - 9.8 - i * 0.9) / 0.6, 0.0, 1.0), 2.0)
		var spot = Vector2(650.0 + i * 101.0, GROUND + 8.0 - 520.0 * (1.0 - down))
		_keepers[i][0].position = _keepers[i][1] + spot + Vector2(0, sin(time * 1.6 + i) * 2.0 - 4.0)
	_flower._grown = _share(21.6, 24.0)
	_flower.queue_redraw()

func _process(delta: float):
	if _after < 0.0:
		super(delta)
		return
	_t += delta
	_after += delta
	_show_at(_t, delta)
	_show_closing()

func _show_closing():
	var open = smoothstep(0.0, 1.2, _after)
	_bars[0].position.y = -BAR * open
	_bars[1].position.y = 648.0 - BAR * (1.0 - open)
	for i in _lines.size(): _lines[i].modulate.a = clampf(_after - 1.0 - i * LINE_EVERY, 0.0, 1.0)

# The story is over, but its last picture stays until somebody leaves it.
func _finish():
	if _done: return
	var jump = maxf(length - _t, 0.0)
	_t = maxf(_t, length)
	_update(jump)
	_words.hide()
	_hint.hide()
	_after = 0.0
	super()

func _input(event):
	if _after < 0.0:
		super(event)
		return
	if event.is_echo() or not (HURRY + ["ui_cancel"]).any(func(action): return event.is_action_pressed(action)): return
	get_viewport().set_input_as_handled()
	# The first press only hurries the words.
	if _lines[-1].modulate.a < 1.0:
		_after = 60.0
		_show_closing()
		return
	set_process_input(false)
	get_tree().paused = false
	if _replay: closed.emit()
	else: get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")
