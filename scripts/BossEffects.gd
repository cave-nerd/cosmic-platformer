extends Node2D
# Flames, petals, sparks and starlight on the bosses. Every zone has its own element.
# None of it touches the fight: hits, speeds and timers live in the boss scripts.

const FLAME = preload("res://textures/effect_flame.png")
const PETAL = preload("res://textures/effect_petal.png")
const SPARK = preload("res://textures/effect_spark.png")
const STAR = preload("res://textures/effect_star.png")
const HUE = preload("res://scripts/hue.gdshader")
const FRAMES = 8

# colors run from birth to death. turn is how far the boss's own colours move round the wheel.
const ELEMENTS = {
	1: {"name": "fire", "sprite": FLAME, "colors": [Color(1.0, 0.95, 0.6), Color(1.0, 0.55, 0.12), Color(0.75, 0.12, 0.05)],
		"pull": -150.0, "speed": 26.0, "life": 0.6, "spin": 0.0, "glow": true, "shot": Color(1.0, 0.35, 0.05), "turn": {"Boss": 0.0, "MiniBoss": 0.0}},
	2: {"name": "void flame", "sprite": FLAME, "colors": [Color(0.85, 0.95, 1.0), Color(0.5, 0.35, 1.0), Color(0.2, 0.05, 0.55)],
		"pull": -80.0, "speed": 18.0, "life": 0.95, "spin": 0.0, "glow": true, "shot": Color(0.6, 0.45, 1.0), "turn": {"Boss": -0.28, "MiniBoss": -0.14}},
	3: {"name": "petals", "sprite": PETAL, "colors": [Color(1.0, 0.8, 0.95), Color(1.0, 0.4, 0.75), Color(0.35, 0.75, 0.35)],
		"pull": 22.0, "speed": 48.0, "life": 1.5, "spin": 160.0, "glow": false, "shot": Color(1.0, 0.45, 0.8), "turn": {"Boss": 0.33, "MiniBoss": -0.36}},
	4: {"name": "molten sparks", "sprite": SPARK, "colors": [Color(1.0, 1.0, 0.85), Color(1.0, 0.7, 0.15), Color(0.9, 0.2, 0.0)],
		"pull": 320.0, "speed": 120.0, "life": 0.7, "spin": 0.0, "glow": true, "shot": Color(1.0, 0.7, 0.15), "turn": {"Boss": 0.05, "MiniBoss": 0.3}},
	5: {"name": "starlight", "sprite": STAR, "colors": [Color(1.0, 1.0, 1.0), Color(1.0, 0.92, 0.55), Color(0.6, 0.75, 1.0)],
		"pull": -12.0, "speed": 30.0, "life": 1.1, "spin": 0.0, "glow": true, "shot": Color(1.0, 0.8, 0.25), "turn": {"Boss": 0.13, "MiniBoss": 0.4}},
}

var element: Dictionary
var _middle: Vector2
# Each entry burns from its phase on.
var _burners: Array = []
var _charge: CPUParticles2D
var _thrust: CPUParticles2D
var _shield: float = 0.0
var _radius: float
var _t: float = 0.0

static func of_zone(zone: int) -> Dictionary:
	return ELEMENTS[clampi(zone, 1, ELEMENTS.size())]

static func recolor(zone: int, kind: String) -> ShaderMaterial:
	var paint = ShaderMaterial.new()
	paint.shader = HUE
	paint.set_shader_parameter("turn", of_zone(zone).turn[kind])
	if zone == 5: paint.set_shader_parameter("strength", 0.7)
	# Violet on dark blue needs the help.
	if zone == 2: paint.set_shader_parameter("gain", 1.9)
	return paint

static func emitter(kind: Dictionary, amount: int, radius: float, size: float) -> CPUParticles2D:
	var dust = CPUParticles2D.new()
	dust.texture = kind.sprite
	dust.amount = amount
	dust.lifetime = kind.life
	dust.local_coords = false
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = radius
	dust.direction = Vector2.UP
	dust.spread = 60.0
	dust.gravity = Vector2(0, kind.pull)
	dust.initial_velocity_min = kind.speed * 0.4
	dust.initial_velocity_max = kind.speed
	dust.angular_velocity_min = -kind.spin
	dust.angular_velocity_max = kind.spin
	dust.scale_amount_min = size * 0.6
	dust.scale_amount_max = size
	dust.anim_speed_min = 1.0
	dust.anim_speed_max = 1.0
	dust.color_ramp = Gradient.new()
	dust.color_ramp.offsets = PackedFloat32Array([0.0, 0.4, 0.8, 1.0])
	dust.color_ramp.colors = PackedColorArray(kind.colors + [Color(kind.colors[2], 0.0)])
	dust.material = CanvasItemMaterial.new()
	dust.material.particles_animation = true
	dust.material.particles_anim_h_frames = FRAMES
	dust.material.particles_anim_v_frames = 1
	dust.material.particles_anim_loop = false
	if kind.glow: dust.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return dust

# A ring of the element flying outwards, which removes itself.
static func blast(tree: SceneTree, spot: Vector2, kind: Dictionary, amount: int, speed: float, size: float = 1.0):
	var dust = emitter(kind, amount, 16.0, size)
	dust.position = spot
	dust.one_shot = true
	# Added up, this many would turn white.
	dust.material.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	dust.explosiveness = 0.95
	dust.spread = 180.0
	dust.initial_velocity_min = speed * 0.35
	dust.initial_velocity_max = speed
	dust.damping_min = speed
	dust.damping_max = speed * 1.4
	dust.z_index = 4
	dust.finished.connect(dust.queue_free)
	tree.current_scene.add_child.call_deferred(dust)

# burners: [spot in the picture, radius, amount, size, phase it starts in]. The pictures face left.
func setup(kind: Dictionary, picture: Vector2, height: float, burners: Array, back: Vector2):
	element = kind
	var share = height / picture.y
	_middle = Vector2(0, -height * 0.5)
	_radius = height * 0.62
	for item in burners:
		var dust = emitter(kind, item[2], item[1], item[3])
		dust.position = (item[0] - Vector2(picture.x / 2.0, picture.y)) * share
		dust.emitting = item[4] <= 1
		add_child(dust)
		_burners.append([dust, item[4]])
	_thrust = emitter(kind, 34, 6.0, 1.1)
	_thrust.position = (back - Vector2(picture.x / 2.0, picture.y)) * share
	_thrust.lifetime = 0.4
	_thrust.emitting = false
	add_child(_thrust)
	# Gathers from all around and falls into the boss.
	_charge = emitter(kind, 40, 0.0, 0.8)
	_charge.position = _middle
	_charge.local_coords = true
	_charge.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_charge.emission_sphere_radius = height * 0.95
	_charge.lifetime = 0.35
	_charge.gravity = Vector2.ZERO
	_charge.initial_velocity_min = 0.0
	_charge.initial_velocity_max = 0.0
	_charge.radial_accel_min = -height * 13.0
	_charge.radial_accel_max = -height * 11.0
	_charge.emitting = false
	add_child(_charge)

func show_state(facing: float, phase: int, charging: bool, thrusting: bool, shield: float):
	scale.x = -facing
	for item in _burners: _set_on(item[0], phase >= item[1])
	_set_on(_charge, charging)
	_set_on(_thrust, thrusting)
	_shield = shield

func _set_on(dust: CPUParticles2D, on: bool):
	if dust.emitting != on: dust.emitting = on

func trail(shot: Node2D, size: Vector2):
	# A star is at its widest halfway, the others at the start.
	shot.wear(element.sprite, FRAMES, 3 if element.sprite == STAR else 0)
	var dust = emitter(element, 16, size.y * 0.4, 0.45 + size.y / 40.0)
	dust.lifetime = minf(element.life, 0.5)
	dust.show_behind_parent = true
	shot.add_child(dust)
	shot.trail = dust

func flare(amount: int, speed: float):
	blast(get_tree(), global_position + _middle, element, amount, speed)

func _process(delta: float):
	_t += delta
	queue_redraw()

func _draw():
	if _shield <= 0.0: return
	var color = Color(element.shot.lightened(0.3), minf(_shield * 4.0, 1.0))
	draw_circle(_middle, _radius, Color(color, color.a * 0.14))
	for i in 6:
		var from = _t * 3.0 + i * TAU / 6.0
		draw_arc(_middle, _radius + sin(_t * 14.0 + i) * 1.5, from, from + 0.75, 10, color, 2.5)
