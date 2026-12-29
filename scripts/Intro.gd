extends "res://scripts/Cutscene.gd"
# How it began, as the Sowers told it. What they got wrong is for the later levels to say.

const Art = preload("res://scripts/Art.gd")
const Backdrop = preload("res://scripts/Backdrop.gd")
const GardenArt = preload("res://scripts/GardenArt.gd")
const Jetpack = preload("res://scripts/Jetpack.gd")
const Oru = preload("res://scripts/Oru.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const SkyArt = preload("res://scripts/SkyArt.gd")

const DARK = 11.0
const GATE = 20.4
const SLAM = 24.6
const RUINS = 31.0
const LANDING = 40.4
const GATE_GROUND = 520.0
const RUINS_GROUND = 500.0
const HERO_X = 470.0
const NIGHT = Color(0.02, 0.015, 0.06)

# Pictures that change all the time, drawn by whoever owns them.
class Canvas extends Node2D:
	var paint: Callable
	func _process(_delta): queue_redraw()
	func _draw(): paint.call(self)

var _gardens := Node2D.new()
var _gate := Node2D.new()
var _ruins := Node2D.new()
var _backdrop := Backdrop.new()
var _stars: Array = []
# [sower, foot]
var _singers: Array = []
var _new_isle := Node2D.new()
var _stones: Array = []
var _green: Array = []
var _land := Node2D.new()
var _night := TextureRect.new()
# [sower, where it comes from, when]
var _leaving: Array = []
var _guardian: Sprite2D
var _hero := PlayerBody.new()
var _jetpack := Jetpack.new()
var _dust := CPUParticles2D.new()

func _build():
	length = 45.0
	captions = [
		[1.0, 5.2, "The Sowers grew gardens between the stars."],
		[5.8, 10.2, "Where they sang, stone took root."],
		[11.4, 15.2, "Then, one winter, the lights at the edge went out."],
		[15.8, 19.8, "Something had come, and sat down in the dark."],
		[21.2, 25.2, "They hid what they could, and shut the gate."],
		[25.8, 30.4, "They set their strongest to keep the door. Then they were gone."],
		[32.0, 35.4, "Nine hundred winters went by."],
		[36.0, 39.4, "Nobody came to look for them."],
		[41.4, 44.6, "Until now."],
	]
	cuts = [GATE, RUINS]
	tracks = [[0.0, "garden"], [DARK + 1.5, ""], [RUINS, "zone1"]]
	cues = [[6.0, "rustle"], [7.4, "bloom"], [SLAM, "slam"], [26.0, "cool"], [27.2, "cool"], [28.4, "cool"], [LANDING - 1.0, "double_jump"], [LANDING, "jump"]]
	var rng = RandomNumberGenerator.new()
	rng.seed = 9
	for i in 190: _stars.append([Vector2(rng.randf() * 1300.0, rng.randf_range(60.0, 560.0)), rng.randf_range(0.7, 2.3), rng.randf() * TAU])
	_build_gardens(rng)
	_build_gate()
	_build_ruins()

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

func _build_gardens(rng: RandomNumberGenerator):
	_stage.add_child(_gardens)
	_gardens.add_child(_sky(Color(0.05, 0.05, 0.20), Color(0.36, 0.22, 0.46)))
	_canvas(_draw_stars, _gardens)
	_gardens.add_child(_land)
	_isle(_land, Vector2(270, 420), 330.0, rng)
	_isle(_land, Vector2(610, 320), 230.0, rng)
	_land.add_child(_new_isle)
	_new_isle.position = Vector2(905, 430)
	for i in 9:
		var stone = Polygon2D.new()
		var outline = PackedVector2Array()
		var radius = rng.randf_range(26.0, 42.0)
		for j in 7: outline.append(Vector2.from_angle(j * TAU / 7.0) * radius * rng.randf_range(0.8, 1.1))
		stone.polygon = outline
		stone.color = Color(0.40, 0.36, 0.42).lightened(rng.randf_range(0.0, 0.1))
		_new_isle.add_child(stone)
		var column = i % 5
		_stones.append([stone, Vector2(-104 + column * 52, 34) if i < 5 else Vector2(-78 + column * 52, 66), Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90.0, 200.0), rng.randf_range(-2.0, 2.0)])
	var grass = GardenArt.new().setup("grass", Vector2(270, 14))
	_new_isle.add_child(grass)
	var tree = GardenArt.new().setup("tree", Vector2(50, 150))
	var holder = Node2D.new()
	tree.position = Vector2(0, -148)
	holder.position = Vector2(30, 2)
	holder.add_child(tree)
	_new_isle.add_child(holder)
	_new_isle.move_child(holder, 0)
	_green = [grass, holder]
	for foot in [[Vector2(190, 422), 0.78], [Vector2(330, 422), 0.7], [Vector2(620, 322), 0.72]]: _singers.append(_sower(_singers.size(), foot[1], foot[0], _land))
	_canvas(_draw_song, _land)
	_night.texture = _fade(Color(NIGHT, 0.0), NIGHT, Vector2(1, 0))
	_night.texture.gradient.offsets = PackedFloat32Array([0.0, 0.45])
	_night.size = Vector2(1500, 648)
	_gardens.add_child(_night)
	_canvas(_draw_eyes, _gardens)

func _isle(parent: Node2D, top: Vector2, width: float, rng: RandomNumberGenerator):
	var isle = Node2D.new()
	isle.position = top
	parent.add_child(isle)
	var half = width / 2.0
	var tree = GardenArt.new().setup("tree", Vector2(width * 0.14, 130))
	tree.scale = Vector2.ONE * 0.72
	tree.position = Vector2(half * 0.1, -128 * 0.72)
	isle.add_child(tree)
	var rock = Polygon2D.new()
	var outline = PackedVector2Array([Vector2(-half, 0), Vector2(half, 0)])
	for i in 7:
		var share = (i + 0.5) / 7.0
		outline.append(Vector2(half - width * share, 24.0 + sin(share * PI) * width * 0.26 + rng.randf_range(-12.0, 12.0)))
	rock.polygon = outline
	rock.color = Color(0.30, 0.22, 0.24)
	isle.add_child(rock)
	isle.add_child(GardenArt.new().setup("grass", Vector2(width, 14)))

func _build_gate():
	_stage.add_child(_gate)
	_gate.add_child(_sky(Color(0.03, 0.03, 0.10), Color(0.12, 0.08, 0.24)))
	_canvas(_draw_door, _gate)
	var arch = SkyArt.new().setup("arch", Vector2(330, 380))
	arch.position = Vector2(576, GATE_GROUND - 380)
	_gate.add_child(arch)
	var floor_tiles = Art.tiles(Art.GROUND, 1280.0, 64.0, 3)
	floor_tiles.position += Vector2(576, GATE_GROUND)
	_gate.add_child(floor_tiles)
	for i in 6:
		var side = -1.0 if i % 2 == 0 else 1.0
		_leaving.append([_sower(i, 0.72 + 0.04 * (i % 3), Vector2.ZERO, _gate), 576.0 + side * (190.0 + i * 62.0), 0.35 * i])
	_guardian = Art.standing(Art.BOSS, 250.0)
	_guardian.position += Vector2(576, GATE_GROUND + 6)
	_gate.add_child(_guardian)

func _build_ruins():
	_backdrop.setup(1, GameManager.get_zone_theme(1), 0.0)
	_backdrop.layer = layer - 1
	add_child(_backdrop)
	_stage.add_child(_ruins)
	for pillar in [[150.0, 250.0], [330.0, 120.0], [800.0, 310.0], [980.0, 170.0]]:
		var stub = Art.tiles(Art.GROUND, 46.0, 46.0, ceili(pillar[1] / 46.0))
		stub.position += Vector2(pillar[0], RUINS_GROUND - pillar[1])
		stub.modulate = Color(0.42, 0.40, 0.55)
		_ruins.add_child(stub)
	var floor_tiles = Art.tiles(Art.GROUND, 1280.0, 64.0, 3)
	floor_tiles.position += Vector2(576, RUINS_GROUND)
	_ruins.add_child(floor_tiles)
	_jetpack.scale = Vector2.ONE * 1.6
	_ruins.add_child(_jetpack)
	_hero.scale = Vector2.ONE * 1.6
	_hero.hold("dagger")
	_ruins.add_child(_hero)
	_dust.position = Vector2(HERO_X, RUINS_GROUND)
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 1.0
	_dust.amount = 26
	_dust.lifetime = 0.7
	_dust.direction = Vector2.UP
	_dust.spread = 80.0
	_dust.gravity = Vector2(0, 200)
	_dust.initial_velocity_min = 50.0
	_dust.initial_velocity_max = 170.0
	_dust.scale_amount_min = 2.0
	_dust.scale_amount_max = 6.0
	_dust.color = Color(0.6, 0.62, 0.82, 0.7)
	_ruins.add_child(_dust)

func _show_at(time: float, delta: float):
	_gardens.visible = time < GATE
	_gate.visible = time >= GATE and time < RUINS
	_ruins.visible = time >= RUINS
	_backdrop.visible = _ruins.visible
	if _gardens.visible: _show_gardens(time)
	elif _gate.visible: _show_gate(time)
	else: _show_ruins(time, delta)

func _show_gardens(time: float):
	_land.position = Vector2(-time * 2.2, sin(time * 0.5) * 4.0)
	var dusk = _share(DARK, DARK + 6.0)
	_land.modulate = Color.WHITE.lerp(Color(0.42, 0.42, 0.62), dusk)
	_night.position.x = lerpf(1152.0, 470.0, dusk)
	var together = _share(5.2, 7.6)
	for stone in _stones:
		stone[0].position = stone[1] + stone[2] * (1.0 - together)
		stone[0].rotation = stone[3] * (1.0 - together)
		stone[0].modulate.a = 0.55 + 0.45 * together
	_green[0].scale.x = _share(7.2, 8.6)
	_green[1].scale = Vector2.ONE * 0.72 * _share(7.8, 10.0)
	for i in _singers.size():
		_singers[i]._t = time * 1.6 + i * 2.0
		_singers[i].queue_redraw()
		# They turn to look.
		_singers[i].scale.x = absf(_singers[i].scale.x) * (-1.0 if i == 1 and time < DARK + 2.5 else 1.0)

func _draw_stars(canvas: Node2D):
	for star in _stars:
		var spot = star[0] - Vector2(_t * 1.2, 0)
		var out = smoothstep(0.0, 0.7, _t - DARK - (1152.0 - spot.x) / 1152.0 * 7.0)
		canvas.draw_circle(spot, star[1], Color(0.9, 0.92, 1.0, (0.45 + 0.35 * sin(_t * 1.3 + star[2])) * (1.0 - out)))

func _draw_song(canvas: Node2D):
	for i in _singers.size():
		for j in 7:
			var age = fposmod(_t * 0.32 + j / 7.0 + i * 0.13, 1.0)
			# The last notes were sung just before the dark.
			var sung = _t - age / 0.32
			if sung < 0.0 or sung > DARK + 1.0: continue
			var spot = _singers[i].position + Vector2(sin(age * 7.0 + j * 2.0 + i) * 26.0, -92.0 - age * 150.0)
			var color = GardenArt.PETALS[(i + j) % 4]
			var strength = sin(age * PI)
			canvas.draw_circle(spot, 10.0, Color(color, 0.16 * strength))
			canvas.draw_circle(spot, 3.6, Color(color, 0.95 * strength))

# All they saw of it.
func _draw_eyes(canvas: Node2D):
	var seen = _share(15.6, 17.4)
	if seen <= 0.0: return
	var lid = 0.8 if fposmod(_t, 2.9) < 0.16 else 4.0
	for side in [-1.0, 1.0]:
		var eye = Vector2(985 + side * 9.0, 352)
		canvas.draw_circle(eye, 11.0, Color(0.8, 0.85, 1.0, 0.14 * seen))
		canvas.draw_circle(eye, lid, Color(0.95, 0.97, 1.0, seen))

func _show_gate(time: float):
	var jolt = maxf(1.0 - (time - SLAM) / 0.5, 0.0) if time >= SLAM else 0.0
	_gate.position = Vector2(sin(time * 90.0), cos(time * 77.0)) * 9.0 * jolt
	for i in _leaving.size():
		var who = _leaving[i]
		var come = clampf((time - GATE - 0.2 - who[2] * 0.6) / 2.5, 0.0, 1.0)
		who[0].position = Vector2(lerpf(who[1], 576.0, come), GATE_GROUND + 4.0 - absf(sin(time * 6.0 + i)) * 3.0 * (1.0 - come))
		who[0].modulate.a = 1.0 - smoothstep(0.86, 1.0, come)
		who[0]._t = time + i
		who[0].queue_redraw()
	var there = _share(26.0, 28.6)
	_guardian.modulate = Color(there, there, there, _share(25.4, 26.6))
	_guardian.scale = Vector2.ONE * 250.0 / _guardian.texture.get_height() * Vector2(1.0, 1.0 + sin(time * 1.6) * 0.008)

func _draw_door(canvas: Node2D):
	var half = 139.0
	var top = GATE_GROUND - 352.0
	var shut = pow(clampf((_t - SLAM + 1.1) / 1.1, 0.0, 1.0), 2.4)
	# The garden behind it, still in the light.
	var light = Color(1.0, 0.88, 0.58)
	for i in 5: canvas.draw_circle(Vector2(576, GATE_GROUND - 170.0), 190.0 + i * 46.0, Color(light, 0.05 * (1.0 - shut)))
	canvas.draw_rect(Rect2(576 - half, GATE_GROUND - 240.0, half * 2.0, 240.0), light)
	canvas.draw_circle(Vector2(576, GATE_GROUND - 215.0), half, light)
	canvas.draw_circle(Vector2(576, GATE_GROUND - 20.0), 120.0, Color(0.45, 0.68, 0.38))
	canvas.draw_rect(Rect2(576 - half, GATE_GROUND - 40.0, half * 2.0, 40.0), Color(0.36, 0.60, 0.32))
	for i in 6:
		var side = -1.0 if i % 2 == 0 else 1.0
		_draw_lantern(canvas, Vector2(576.0 + side * (230.0 + (i / 2) * 120.0), GATE_GROUND), _share(28.4 - (i / 2) * 1.2, 28.9 - (i / 2) * 1.2))
	if shut <= 0.0: return
	var wood = Color(0.13, 0.11, 0.22)
	for side in [-1.0, 1.0]:
		var inner = 576.0 + side * half * (1.0 - shut)
		var left = minf(inner, 576.0 + side * half)
		var width = half * shut
		var leaf = PackedVector2Array()
		# A little wider than the light, which must not shine past its rim.
		var reach = half + 6.0
		for i in 33:
			var x = left + width * i / 32.0
			leaf.append(Vector2(x, GATE_GROUND - 215.0 - sqrt(maxf(reach * reach - (x - 576.0) * (x - 576.0), 0.0))))
		leaf.append(Vector2(left + width, GATE_GROUND))
		leaf.append(Vector2(left, GATE_GROUND))
		canvas.draw_colored_polygon(leaf, wood)
		for i in 4: canvas.draw_rect(Rect2(left, top + 110.0 + i * 62.0, width, 5.0), Color(0.55, 0.44, 0.25))
		canvas.draw_line(Vector2(inner, GATE_GROUND - 335.0 * shut), Vector2(inner, GATE_GROUND), Color(0.05, 0.04, 0.1), 3.0)

func _draw_lantern(canvas: Node2D, foot: Vector2, out: float):
	var head = foot + Vector2(0, -96)
	canvas.draw_line(foot, head, Color(0.35, 0.33, 0.48), 5.0)
	for i in 3: canvas.draw_circle(head, 20.0 + i * 20.0, Color(1.0, 0.85, 0.5, 0.10 * (1.0 - out)))
	canvas.draw_circle(head, 10.0, Color(1.0, 0.92, 0.65).lerp(Color(0.18, 0.17, 0.28), out))

func _show_ruins(time: float, delta: float):
	_ruins.position.x = lerpf(26.0, 0.0, _share(RUINS, LANDING))
	var left = LANDING - time
	var falling = left > 0.0
	# Falls fast, and the jetpack brakes for the last second.
	var height = 0.0 if not falling else 190.0 * left * left if left < 1.0 else 190.0 + 560.0 * (left - 1.0)
	_hero.position = Vector2(HERO_X, RUINS_GROUND + 3.0 - height)
	_hero.animate(minf(delta, 0.5), Vector2(0, 300.0) if falling else Vector2.ZERO, not falling, false, false)
	if falling and left < 1.0: _jetpack.fire()
	elif not falling: _jetpack.stop()
	_jetpack.global_position = _hero.pack()
	if time >= LANDING and time - delta < LANDING: _dust.restart()
