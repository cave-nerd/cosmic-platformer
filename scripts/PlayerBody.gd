extends CanvasGroup
# The player's picture, cut at the joints and posed from what the player is doing.
# Drawn as one group, so the veil fades all of it evenly. Sizes are in pixels of the picture.
# Limb angles count from straight down, forwards is positive.

const Art = preload("res://scripts/Art.gd")
const Cutout = preload("res://scripts/Cutout.gd")
const WeaponPickup = preload("res://scripts/WeaponPickup.gd")
const SHADER = preload("res://scripts/player_body.gdshader")
const GOLD = preload("res://scripts/gold_suit.gdshader")

const PIXEL = 1.0 / 3.0
const HIPS = Vector2(78, 106)
const FAR = Color(0.62, 0.68, 0.8)
# How far a full run cycle, two steps, carries the player.
const STRIDE = 90.0
const POSE_SPEED = 16.0

const THIGH = [Vector2(50, 100), Vector2(68, 101), Vector2(76, 112), Vector2(72, 124), Vector2(63, 141), Vector2(46, 137), Vector2(44, 124)]
const SHIN = [Vector2(46, 134), Vector2(60, 137), Vector2(63, 146), Vector2(54, 156), Vector2(40, 156), Vector2(20, 166), Vector2(16, 183), Vector2(0, 184), Vector2(0, 146), Vector2(20, 146), Vector2(34, 132)]
const FAR_THIGH = [Vector2(92, 101), Vector2(100, 104), Vector2(114, 121), Vector2(110, 134), Vector2(101, 137), Vector2(80, 122), Vector2(90, 110)]
const FAR_SHIN = [Vector2(112, 119), Vector2(123, 124), Vector2(122, 142), Vector2(124, 170), Vector2(143, 177), Vector2(143, 187), Vector2(108, 191), Vector2(104, 180), Vector2(98, 142), Vector2(101, 133)]
const UPPER_ARM = [Vector2(54, 50), Vector2(68, 50), Vector2(66, 66), Vector2(60, 70), Vector2(58, 83), Vector2(47, 80), Vector2(46, 66)]
const FOREARM = [Vector2(56, 66), Vector2(82, 65), Vector2(100, 67), Vector2(101, 82), Vector2(88, 84), Vector2(59, 84)]
const CAPE = [Vector2(52, 78), Vector2(38, 90), Vector2(8, 102), Vector2(7, 122), Vector2(14, 126), Vector2(22, 114), Vector2(32, 121), Vector2(46, 124), Vector2(56, 104)]
const SHOULDER_PAD = [Vector2(55, 38), Vector2(66, 32), Vector2(78, 36), Vector2(79, 52), Vector2(66, 56), Vector2(53, 52)]
const GUN = [Vector2(1, 24), Vector2(26, 17), Vector2(60, 17), Vector2(75, 20), Vector2(98, 20), Vector2(106, 30), Vector2(104, 44), Vector2(86, 54), Vector2(58, 57), Vector2(30, 58), Vector2(28, 71), Vector2(14, 75), Vector2(8, 68), Vector2(17, 50), Vector2(3, 42)]
const BLADE = [Vector2(0, 0), Vector2(113, 0), Vector2(113, 120), Vector2(0, 120)]

# Lean, then thigh and knee bend of the near and the far leg.
const STAND = [-0.08, -0.12, 0.08, 0.2, 0.1]
const RISE = [0.1, 0.95, 1.5, -0.2, 0.6]
const FALL = [0.0, 0.5, 0.9, -0.35, 0.35]
const SLIDE = [-0.12, 0.7, 1.25, 0.1, 0.45]
const DASH = [0.45, -0.7, 0.5, -1.0, 0.25]
const SIT = [-0.12, 2.55, 2.4, 2.3, 2.2]

var weapon: String = ""
var sitting: bool = false
var _pose: Array = STAND.duplicate()
var _run: float = 0.0
var _t: float = 0.0
var _kick: float = 0.0
var _swing: float = 0.0
var _swing_time: float = 0.0
var _hanging: bool = false
var _suit: Array = []

var _root := Node2D.new()
var _torso: Cutout
var _cape: Cutout
# Each limb is [upper, lower].
var _leg: Array
var _far_leg: Array
var _arm: Array
var _far_arm: Array
var _hand := Node2D.new()

func _init():
	fit_margin = 40.0
	clear_margin = 40.0
	material = ShaderMaterial.new()
	material.shader = SHADER
	add_child(_root)
	_torso = Cutout.new(Art.PLAYER_BODY, [Vector2(0, 0), Vector2(172, 0), Vector2(172, 192), Vector2(0, 192)], HIPS)
	_far_arm = _limb(_torso, Vector2(90, 52), UPPER_ARM, Vector2(63, 50), Vector2(55, 76), FOREARM, Vector2(60, 75), FAR)
	_cape = _part(_torso, CAPE, Vector2(52, 82), Vector2(54, 80))
	for piece in [_far_arm[0], _cape]: piece.show_behind_parent = true
	_far_leg = _limb(_root, Vector2(88, 107), FAR_THIGH, Vector2(92, 108), Vector2(111, 131), FAR_SHIN, Vector2(111, 131), FAR)
	_leg = _limb(_root, Vector2(70, 107), THIGH, Vector2(62, 107), Vector2(53, 143), SHIN, Vector2(52, 145), Color.WHITE)
	_root.add_child(_torso)
	_suit.append(_torso)
	_arm = _limb(_torso, Vector2(66, 50), UPPER_ARM, Vector2(63, 50), Vector2(55, 76), FOREARM, Vector2(60, 75), Color.WHITE)
	_part(_torso, SHOULDER_PAD, Vector2(66, 46), Vector2(66, 46))
	_hand.position = Vector2(94, 75) - Vector2(60, 75)
	_arm[1].add_child(_hand)
	_hand.show_behind_parent = true
	_place()

func _part(parent: Node2D, outline: Array, joint: Vector2, spot: Vector2, shade: Color = Color.WHITE) -> Cutout:
	var piece = Cutout.new(Art.PLAYER, outline, joint)
	piece.position = spot - (HIPS if parent == _torso else Vector2.ZERO)
	piece.tint(shade)
	parent.add_child(piece)
	_suit.append(piece)
	return piece

func _limb(parent: Node2D, spot: Vector2, upper: Array, top: Vector2, middle: Vector2, lower: Array, joint: Vector2, shade: Color) -> Array:
	var first = _part(parent, upper, top, spot, shade)
	var second = _part(first, lower, joint, middle - top, shade)
	return [first, second]

func turn_gold():
	var gold = ShaderMaterial.new()
	gold.shader = GOLD
	for piece in _suit: piece.paint(gold)

func is_gold() -> bool:
	return _torso._shape.material != null

func hold(id: String):
	if id == weapon: return
	weapon = id
	for old in _hand.get_children(): old.free()
	if id == "": return
	var piece: Cutout
	if id in ["dagger", "void_blade"]:
		piece = Cutout.new(Art.DAGGER, BLADE, Vector2(27, 90))
		piece.scale = Vector2.ONE * (0.6 if id == "dagger" else 0.95)
		# The picture points up and to the right.
		piece.rotation = PI / 4.0
		if id == "void_blade": piece.tint(WeaponPickup.BLADE_TINT)
	else:
		piece = Cutout.new(Art.GUN, GUN, Vector2(22, 38))
		piece.scale = {"nebula_scatter": Vector2(0.7, 0.85), "star_cannon": Vector2(0.95, 0.9)}.get(id, Vector2(0.75, 0.7))
		piece.tint(WeaponPickup.GUN_TINTS.get(id, Color.WHITE))
	_hand.add_child(piece)

# Where the flames leave the backpack.
func pack() -> Vector2:
	return _torso.global_transform * (Vector2(38, 78) - HIPS)

func holds_blade() -> bool:
	return weapon in ["dagger", "void_blade"]

func swing(seconds: float):
	_swing_time = seconds
	_swing = seconds

func kick():
	_kick = 1.0

func stop_swing():
	_swing = 0.0

func animate(delta: float, speed: Vector2, on_floor: bool, sliding: bool, dashing: bool, hanging: bool = false):
	_hanging = hanging
	_t += delta
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	_swing = maxf(_swing - delta, 0.0)
	var goal = STAND
	var hurry = POSE_SPEED
	if dashing: goal = DASH
	elif hanging: goal = FALL
	elif sliding: goal = SLIDE
	elif sitting: goal = SIT
	elif not on_floor: goal = RISE if speed.y < 0.0 else FALL
	elif absf(speed.x) > 20.0:
		_run = fmod(_run + absf(speed.x) * delta / STRIDE, 1.0)
		goal = [0.16] + _step(_run) + _step(_run + 0.5)
		hurry = 30.0
	else: _run = 0.0
	for i in _pose.size(): _pose[i] = lerpf(_pose[i], goal[i], 1.0 - exp(-hurry * delta))
	_place()
	var target = 0.25 * clampf(speed.y / 400.0, -1.0, 1.5) + 0.35 * minf(absf(speed.x) / 240.0, 1.5)
	_cape.rotation = lerpf(_cape.rotation, target - _pose[0] + sin(_t * 5.0) * 0.06, 1.0 - exp(-10.0 * delta))

# Thigh and knee bend at one point of the cycle. The knee folds while the leg comes forward.
func _step(phase: float) -> Array:
	var turn = phase * TAU
	return [0.12 + sin(turn) * 0.72, 0.2 + 1.35 * maxf(cos(turn - 0.35), 0.0)]

func _place():
	var breath = sin(_t * 2.4) * 0.8
	_torso.rotation = _pose[0]
	_turn(_leg, _pose[1], _pose[1] - _pose[2], -0.24, -1.31)
	_turn(_far_leg, _pose[3], _pose[3] - _pose[4], 0.72, 0.0)
	_root.scale = Vector2.ONE * PIXEL
	# The lower foot stays on the floor.
	_root.position = Vector2(-HIPS.x, -maxf(_lowest(_leg), _lowest(_far_leg))) * PIXEL
	_torso.position = HIPS + Vector2(0, breath)
	_pose_arms(breath * 0.02)

func _lowest(leg: Array) -> float:
	var place = leg[0].transform * leg[1].transform * leg[1]._shape.transform
	var low = -INF
	for point in leg[1]._shape.polygon: low = maxf(low, (place * point).y)
	return low

func _pose_arms(sway: float):
	var run = sin(_run * TAU) * 0.6 if _run > 0.0 else 0.0
	var lean = _pose[0]
	var upper = -0.25 - run + sway
	var fore = upper + 1.1
	var far_upper = 0.1 + run - sway
	var far_fore = far_upper + 0.9
	_hand.rotation = -0.7
	if weapon == "":
		if sitting: far_fore = far_upper + 1.3
	elif not holds_blade():
		upper = -0.2 - _kick * 0.35
		fore = 0.7 + _kick * 0.3
		far_upper = 0.25
		far_fore = 1.0
		_hand.rotation = fore - PI / 2.0
	elif _swing > 0.0:
		var done = 1.0 - _swing / _swing_time
		upper = lerpf(2.7, 0.5, done)
		fore = upper + 0.15
	if _hanging:
		far_upper = 2.85
		far_fore = 3.05
	_hand.visible = _swing <= 0.0 or not holds_blade()
	_turn(_arm, upper, fore, -0.3, PI / 2.0, lean)
	_turn(_far_arm, far_upper, far_fore, -0.3, PI / 2.0, lean)

# Points both halves of a limb. rest is how each half already points in the picture.
func _turn(limb: Array, upper: float, lower: float, rest_upper: float, rest_lower: float, lean: float = 0.0):
	limb[0].rotation = rest_upper - upper - lean
	limb[1].rotation = rest_lower - lower - rest_upper + upper
