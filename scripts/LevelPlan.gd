extends RefCounted
# Everything in a level but level 1, filled in by HandmadeLevels.
# `path` lists the footholds from start to exit in order; y is always the surface.

const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")

const GROUND_Y = 468.0

var level: int
var zone: int
var is_boss: bool
var is_miniboss: bool
var is_garden: bool

var path: Array[Dictionary] = []
var ledges: Array[Dictionary] = []
var spikes: Array[Dictionary] = []
var lasers: Array[Dictionary] = []
var foes: Array[Dictionary] = []
var orbs: Array[Vector2] = []
var power_ups: Array[Dictionary] = []
var respawns: Array[Vector2] = []
var weapon_spot: Vector2
var boss_spot: Vector2
var exit_spot: Vector2
var width: float
var columns: Array[Rect2] = []
var hints: Array = []
var crushers: Array[Dictionary] = []
var secrets: Array[Rect2] = []
var relic: Vector2
var scenery: Array[Dictionary] = []
var stones: Array[Vector2] = []
var buds: Array[Vector2] = []
var lights: Array[Vector2] = []
var gate: Vector2
# A dark level is lit by the player and by lanterns.
var dark: bool = false
var lanterns: Array[Vector2] = []
var anvils: Array[Dictionary] = []
var oru: Vector2
var top: float = -200.0
# How far above a flag the player can pass and still set it off.
var flag_reach: float = 900.0

func _init(number: int):
	level = number
	var step = (level - 1) % 10
	zone = (level - 1) / 10 + 1
	is_miniboss = step == 4
	is_boss = step == 9
	is_garden = level == HandmadeLevels.GARDEN
	HandmadeLevels.new().lay_out(self)
