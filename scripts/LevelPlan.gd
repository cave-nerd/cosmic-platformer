extends RefCounted
# Lays out levels 21-50 from the level number alone, so a level is the same every time.
# Levels 2-20 come from HandmadeLevels.
# `path` lists the footholds from start to exit in order; y is always the surface.

const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")

const GROUND_Y = 468.0
const MOVER_WIDTH = 130.0
const PAD_WIDTH = 75.0
const ROOF_WIDTH = 160.0
const ROOF_HEIGHT = 146.0
const CROSSINGS = {
	3: ["bounce", "steps", "movers"],
	4: ["crumble", "movers", "bounce"],
	5: ["steps", "crumble", "bounce", "movers"],
}

var level: int
var zone: int
var is_boss: bool
var is_miniboss: bool
var is_garden: bool
var hardness: float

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
var oru: Vector2
var top: float = -200.0
# How far above a flag the player can pass and still set it off.
var flag_reach: float = 900.0

var _rng = RandomNumberGenerator.new()
var _x: float = 0.0
var _y: float = GROUND_Y

func _init(number: int):
	level = number
	var step = (level - 1) % 10
	zone = (level - 1) / 10 + 1
	is_miniboss = step == 4
	is_boss = step == 9
	hardness = (level - 1) / 49.0
	is_garden = level == HandmadeLevels.GARDEN
	if level in HandmadeLevels.NAMES:
		HandmadeLevels.new().lay_out(self)
		return
	_rng.seed = level * 7919

	_add_ground(460.0, GROUND_Y)
	var stretches = 3 if is_boss or is_miniboss else 3 + zone / 2 + step / 4
	var crossing = ""
	for i in stretches:
		crossing = _pick(CROSSINGS[zone].filter(func(c): return c != crossing))
		call("_cross_" + crossing)
		_x += _gap()
		if i == stretches - 1:
			_add_finish()
		else:
			_add_stretch(i == 0)
	width = _x
	if not is_boss and not is_miniboss: _add_extras()

func _pick(options: Array):
	return options[_rng.randi_range(0, options.size() - 1)]

func _gap() -> float:
	return _rng.randf_range(80.0, 110.0) + 70.0 * hardness

func _next_height() -> float:
	return clampf(_y + _rng.randf_range(-100.0, 100.0), 240.0, 440.0)

func _add_foothold(kind: String, w: float, y: float, extra: Dictionary = {}) -> Dictionary:
	var foothold = {"kind": kind, "x": _x + w / 2.0, "y": y, "w": w}
	foothold.merge(extra)
	path.append(foothold)
	_x += w
	_y = y
	return foothold

func _add_ground(w: float, y: float) -> float:
	var left = _x
	_add_foothold("ground", w, y)
	respawns.append(Vector2(left + 60.0, y - 10.0))
	return left

func _add_foe(kind: String, x: float, y: float):
	foes.append({"kind": kind, "pos": Vector2(x, y - 4.0)})

func _foe_kind() -> String:
	if is_boss: return "soldier"
	var roll = _rng.randf()
	if level >= 3 and roll < 0.25: return "ranged"
	if level >= 4 and roll < 0.45: return "shielded"
	if level > 10 and roll > 0.88: return "hopper"
	return "soldier"

# --- Crossings over the void ---

func _cross_steps():
	for i in _rng.randi_range(2, 3) + int(hardness > 0.5):
		_x += _gap()
		var w = _rng.randf_range(110.0, 180.0) * (1.0 - 0.25 * hardness)
		var step = _add_foothold("platform", w, _next_height())
		if w >= 125.0 and _rng.randf() < 0.3 + 0.3 * hardness and not is_boss:
			_add_foe("soldier", step.x, step.y)
		if _rng.randf() < 0.6:
			orbs.append(Vector2(step.x, step.y - 40.0))

func _cross_movers():
	for i in 1 + (_rng.randi_range(0, 1) if zone > 1 else 0):
		_x += _gap()
		var timing = {"speed": _rng.randf_range(0.4, 0.6) + 0.2 * hardness, "phase": _rng.randf_range(0.0, 2.0)}
		if _rng.randf() < 0.5:
			var slide = _rng.randf_range(120.0, 200.0)
			timing["travel"] = Vector2(slide, 0)
			_add_foothold("mover", MOVER_WIDTH, _next_height(), timing)
			_x += slide
		else:
			timing["travel"] = Vector2(0, -_rng.randf_range(80.0, 140.0))
			_add_foothold("mover", MOVER_WIDTH, 440.0, timing)
		orbs.append(Vector2(_x - MOVER_WIDTH / 2.0, _y - 60.0))

func _cross_crumble():
	for i in _rng.randi_range(2, 3) + int(hardness > 0.7):
		_x += _gap() * 0.9
		var plank = _add_foothold("crumble", 120.0 - (zone - 1) * 8.0, _next_height())
		if i == 1:
			orbs.append(Vector2(plank.x, plank.y - 40.0))

func _cross_bounce():
	_x += _gap()
	var pad = _add_foothold("bounce", PAD_WIDTH, 460.0)
	for i in 2:
		orbs.append(Vector2(pad.x, 290.0 - 60.0 * i))
	_x += _gap()
	_add_foothold("platform", 150.0, _rng.randf_range(220.0, 290.0))

# --- Solid ground between crossings ---

func _add_stretch(has_weapon: bool):
	var w = _rng.randf_range(480.0, 760.0)
	var y = GROUND_Y - 20.0 * _rng.randi_range(0, 2)
	var left = _add_ground(w, y)

	var features = ["tower"]
	if level >= 3: features.append("spikes")
	if level >= 6: features.append("lasers")
	# Towers and lasers stay clear of the weapon ledge at the right end.
	var clear_to = left + w - (170.0 if has_weapon else 0.0)
	match _pick(features):
		"tower":
			_add_tower(minf(left + w / 2.0, clear_to - 145.0), y)
		"spikes":
			for i in 1 + int(hardness > 0.4):
				spikes.append({"pos": Vector2(left + w * (0.45 + 0.35 * i), y - 6.0), "w": _rng.randf_range(60.0, 90.0)})
		"lasers":
			for i in 1 + int(hardness > 0.4):
				lasers.append({"pos": Vector2(minf(left + w * (0.4 + 0.35 * i), clear_to), y - 190.0), "phase": 0.5 * i})

	if has_weapon:
		var ledge_x = left + w - 90.0
		ledges.append({"x": ledge_x, "y": y - 120.0, "w": 110.0})
		weapon_spot = Vector2(ledge_x, y - 160.0)

	var count = int(w / 260.0) + int(hardness > 0.5)
	if is_boss: count = 1
	for i in count:
		_add_foe(_foe_kind(), _free_of_spikes(left + 200.0 + (w - 250.0) * (i + 0.5) / count, left, w), y)

# The nearest place on a stretch with no spikes and nobody else standing there.
func _free_of_spikes(x: float, left: float, w: float) -> float:
	for away in range(0, 400, 10):
		for spot in [x + away, x - away]:
			if spot < left + 120.0 or spot > left + w - 30.0: continue
			if spikes.any(func(s): return absf(s.pos.x - spot) < s.w / 2.0 + 24.0): continue
			if foes.any(func(f): return absf(f.pos.x - spot) < 50.0): continue
			return spot
	return x

func _add_tower(x: float, y: float):
	var floors = _rng.randi_range(2, 3)
	var side = _pick([-1.0, 1.0])
	for i in floors:
		var ledge = {"x": x + side * 70.0, "y": y - 110.0 * (i + 1), "w": 110.0}
		ledges.append(ledge)
		orbs.append(Vector2(ledge.x, ledge.y - 36.0))
		side = -side
	orbs.pop_back()
	var top = ledges.back()
	power_ups.append({"kind": _pick(["speed_boost", "shield", "damage_boost", "mending_core"]), "pos": Vector2(top.x, top.y - 36.0)})

# Wisps over the crossings and crushers under small roofs. They have their own dice,
# so the rest of the level stays as it would be without them.
func _add_extras():
	_rng.seed = level * 104729
	var spots = []
	for i in range(1, path.size()):
		# Nothing in the way of a bounce, where there is no time to see it coming.
		if path[i].kind in ["ground", "bounce"] or path[i - 1].kind == "bounce": continue
		var highest = path[i].y + minf(path[i].get("travel", Vector2.ZERO).y, 0.0)
		spots.append(Vector2(path[i].x, highest - 150.0))
	spots = spots.filter(func(s): return respawns.all(func(r): return r.distance_to(s) > 320.0) \
		and ledges.all(func(l): return not Rect2(l.x - l.w / 2.0, l.y, l.w, l.get("h", 18.0)).grow(30.0).has_point(s)))
	for i in _rng.randi_range(0, 1) + int(zone > 3):
		if spots.is_empty(): break
		var spot = _pick(spots)
		foes.append({"kind": "wisp", "pos": spot})
		spots = spots.filter(func(s): return s.distance_to(spot) > 500.0)

	var roofs = []
	for ground in path.slice(1).filter(func(f): return f.kind == "ground"):
		var left = ground.x - ground.w / 2.0
		for away in range(230, int(ground.w) - 180, 10):
			if _has_room(left + away, ground.y): roofs.append(Vector2(left + away, ground.y))
	if roofs.is_empty() or _rng.randf() < 0.45: return
	var roof = _pick(roofs)
	ledges.append({"kind": "block", "x": roof.x, "y": roof.y - ROOF_HEIGHT - 32.0, "w": ROOF_WIDTH, "h": 32.0})
	for side in [-1.0, 1.0]:
		columns.append(Rect2(roof.x + side * (ROOF_WIDTH / 2.0 - 20.0) - 20.0, roof.y - ROOF_HEIGHT, 40.0, ROOF_HEIGHT))
	crushers.append({"pos": Vector2(roof.x, roof.y - ROOF_HEIGHT), "drop": ROOF_HEIGHT})

func _has_room(x: float, y: float) -> bool:
	var reach = ROOF_WIDTH / 2.0
	return absf(exit_spot.x - x) > reach + 55.0 \
		and ledges.all(func(l): return absf(l.x - x) > l.w / 2.0 + reach + 45.0) \
		and lasers.all(func(l): return absf(l.pos.x - x) > reach + 55.0) \
		and spikes.all(func(s): return absf(s.pos.x - x) > s.w / 2.0 + 110.0) \
		and orbs.all(func(o): return absf(o.x - x) > reach + 20.0)

# Two side ledges and a middle one, either of which can be the higher. The gaps between them stay
# wide enough to bounce through.
func _add_arena(left: float):
	# The islands of zone 3 would hang in the boss's face.
	var art = "sanctum" if zone == 5 else "crystal"
	var low = _rng.randf_range(342.0, 358.0)
	var high = low - _rng.randf_range(100.0, 118.0)
	var middle_high = _rng.randf() < 0.5
	for x in [330.0, 870.0]:
		ledges.append({"kind": "platform", "x": left + x, "y": low if middle_high else high, "w": 150.0, "art": art})
	ledges.append({"kind": "platform", "x": left + 600.0, "y": high if middle_high else low, "w": 170.0, "art": art})
	if is_miniboss:
		for x in [460.0, 740.0]:
			ledges.append({"kind": "bounce", "x": left + x, "y": 460.0, "w": 60.0})

func _add_finish():
	var w = 1100.0 if is_boss or is_miniboss else 620.0
	var left = _add_ground(w, GROUND_Y)
	boss_spot = Vector2(left + 700.0, GROUND_Y - 4.0)
	exit_spot = Vector2(left + w - 80.0, GROUND_Y)
	if not is_boss:
		_add_foe(_foe_kind(), left + 330.0, GROUND_Y)
	if is_boss or is_miniboss: _add_arena(left)
	for i in 3:
		orbs.append(Vector2(left + 180.0 + 45.0 * i, GROUND_Y - 34.0))
