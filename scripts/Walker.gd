extends Node2D
# An enemy's picture with the legs cut free, so they swing as it walks. The pictures face left.

const Art = preload("res://scripts/Art.gd")
const Cutout = preload("res://scripts/Cutout.gd")
const SWING = 0.42

# The body's outline, then for each leg its joint and outline, and how far one full cycle carries.
const CUTS = {
	Art.SOLDIER: {
		"body": [Vector2(0, 0), Vector2(142, 0), Vector2(142, 124), Vector2(111, 124), Vector2(107, 110), Vector2(98, 104), Vector2(40, 104), Vector2(0, 104)],
		"legs": [
			[Vector2(63, 96), [Vector2(50, 92), Vector2(76, 92), Vector2(77, 110), Vector2(74, 140), Vector2(43, 140), Vector2(43, 130), Vector2(54, 118), Vector2(49, 108)]],
			[Vector2(92, 96), [Vector2(79, 92), Vector2(102, 92), Vector2(108, 110), Vector2(110, 144), Vector2(84, 144), Vector2(85, 128), Vector2(80, 112)]],
		],
		"stride": 44.0,
	},
	Art.MINIBOSS: {
		"body": [Vector2(0, 0), Vector2(168, 0), Vector2(168, 118), Vector2(124, 118), Vector2(124, 106), Vector2(98, 112), Vector2(66, 106), Vector2(0, 108)],
		"legs": [
			[Vector2(78, 92), [Vector2(70, 84), Vector2(88, 92), Vector2(98, 108), Vector2(86, 128), Vector2(89, 176), Vector2(45, 176), Vector2(45, 162), Vector2(60, 154), Vector2(53, 118), Vector2(62, 100)]],
			[Vector2(114, 90), [Vector2(104, 88), Vector2(122, 84), Vector2(130, 96), Vector2(134, 116), Vector2(146, 134), Vector2(152, 180), Vector2(122, 180), Vector2(124, 156), Vector2(116, 136), Vector2(100, 108)]],
		],
		"stride": 70.0,
	},
}

var _legs: Array = []
var _body: Cutout
var _height: float
var _scale: float
var _stride: float
var _cycle: float = 0.0
var _effort: float = 0.0

func _init(tex: Texture2D, height: float):
	var cut = CUTS[tex]
	_height = tex.get_height()
	_scale = height / _height
	_stride = cut.stride
	var middle = Vector2(tex.get_width() / 2.0, _height)
	for leg in cut.legs:
		var piece = Cutout.new(tex, leg[1], leg[0])
		piece.position = leg[0] - middle
		add_child(piece)
		_legs.append(piece)
	_body = Cutout.new(tex, cut.body, middle)
	add_child(_body)
	scale = Vector2.ONE * _scale

func paint(look: Material):
	for piece in _legs + [_body]: piece.paint(look)

func animate(delta: float, speed: float, on_floor: bool, facing: float):
	scale.x = -_scale * facing
	_cycle = fmod(_cycle + absf(speed) * delta / _stride, 1.0)
	_effort = move_toward(_effort, clampf(absf(speed) / 30.0, 0.0, 1.0) if on_floor else 0.6, delta * 8.0)
	for i in _legs.size():
		var turn = (_cycle + 0.5 * i) * TAU
		_legs[i].rotation = sin(turn) * SWING * _effort
		# The leg coming forward is lifted off the floor.
		_legs[i].scale.y = 1.0 - 0.16 * maxf(-cos(turn), 0.0) * _effort
	_body.position.y = -absf(sin(_cycle * TAU)) * 0.02 * _height * _effort
