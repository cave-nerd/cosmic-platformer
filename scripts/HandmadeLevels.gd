extends RefCounted
# Levels 2-10, each built around one idea. They fill in a LevelPlan by hand.
# ground, step, mover, plank and pad are the main route, listed from start to exit.
# Everything else is optional: side platforms, roofs, scenery, enemies and rewards.

const GROUND_Y = 468.0
# Not a level number: the garden is entered from level 7.
const GARDEN = 0
const NAMES = {
	GARDEN: "The Sowers' Garden",
	1: "First Crossing",
	2: "The Broken Bridge",
	3: "The Watchtower",
	4: "The Sunken Hall",
	5: "Sentinel's Gate",
	6: "The Laser Locks",
	7: "Springboard Gardens",
	8: "The Drift",
	9: "The Long Fall",
	10: "The Guardian's Throne",
}

var _plan

func lay_out(plan):
	_plan = plan
	call("_level_%d" % plan.level)

# --- Main route ---

func ground(left: float, right: float, y: float = GROUND_Y, depth: float = 256.0):
	_plan.path.append({"kind": "ground", "x": (left + right) / 2.0, "y": y, "w": right - left, "depth": depth})
	_plan.respawns.append(Vector2(left + 60.0, y - 10.0))
	_plan.width = right

func step(x: float, y: float, w: float, art: String = "crystal"):
	_plan.path.append({"kind": "platform", "x": x, "y": y, "w": w, "art": art})

func mover(x: float, y: float, travel: Vector2, speed: float, phase: float = 0.0):
	_plan.path.append({"kind": "mover", "x": x, "y": y, "w": 130.0, "travel": travel, "speed": speed, "phase": phase})

func plank(x: float, y: float, w: float = 120.0):
	_plan.path.append({"kind": "crumble", "x": x, "y": y, "w": w})

func pad(x: float, y: float = 460.0):
	_plan.path.append({"kind": "bounce", "x": x, "y": y, "w": 75.0})

# Turns the piece just added into an optional one.
func aside():
	_plan.ledges.append(_plan.path.pop_back())

# --- Optional pieces ---

func ledge(x: float, y: float, w: float, art: String = "crystal"):
	step(x, y, w, art)
	aside()

func block(left: float, right: float, y: float, h: float = 32.0):
	_plan.ledges.append({"kind": "block", "x": (left + right) / 2.0, "y": y, "w": right - left, "h": h})

func columns(xs: Array, top: float, bottom: float = GROUND_Y):
	for x in xs: _plan.columns.append(Rect2(x - 20.0, top, 40.0, bottom - top))

func foe(kind: String, x: float, y: float = GROUND_Y):
	_plan.foes.append({"kind": kind, "pos": Vector2(x, y - 4.0)})

func spikes(x: float, y: float, w: float):
	_plan.spikes.append({"pos": Vector2(x, y - 6.0), "w": w})

func laser(x: float, y: float, length: float, angle: float, phase: float):
	_plan.lasers.append({"pos": Vector2(x, y), "length": length, "angle": angle, "phase": phase})

func orbs(spots: Array):
	for spot in spots: _plan.orbs.append(Vector2(spot[0], spot[1]))

func item(kind: String, x: float, y: float):
	_plan.power_ups.append({"kind": kind, "pos": Vector2(x, y - 36.0)})

func weapon(x: float, y: float):
	_plan.weapon_spot = Vector2(x, y - 40.0)

# A stone hanging from a ceiling's underside at top, above a floor.
func crusher(x: float, top: float, floor_y: float = GROUND_Y):
	_plan.crushers.append({"pos": Vector2(x, top), "drop": floor_y - top})

# Fake stone in front of a hiding place.
func secret(left: float, right: float, top: float, bottom: float):
	_plan.secrets.append(Rect2(left, top, right - left, bottom - top))

func relic(x: float, y: float):
	_plan.relic = Vector2(x, y - 40.0)

# A carved stone standing at x, y with its text above it.
func stone(x: float, y: float, text: String):
	_plan.stones.append(Vector2(x, y))
	_plan.hints.append([text, Vector2(x, y - 95.0), true])

func scenery(kind: String, x: float, y: float, w: float, h: float):
	_plan.scenery.append({"kind": kind, "pos": Vector2(x, y), "size": Vector2(w, h)})

func hint(text: String, x: float, y: float):
	_plan.hints.append([text, Vector2(x, y)])

func exit(x: float):
	_plan.exit_spot = Vector2(x, GROUND_Y)

# --- The levels ---

# A crumbling bridge with a second road underneath. Falling through is not the end, and the low road pays better.
func _level_2():
	ground(0, 420)
	step(510, 390, 120)
	step(640, 310, 110)
	step(800, 300, 140)
	plank(937, 300)
	step(1080, 300, 150)
	plank(1222, 300)
	step(1350, 300, 120)
	columns([800, 1080, 1350], 318, 640)
	ledge(800, 480, 150)
	ledge(1010, 500, 120)
	ledge(1225, 480, 170)
	foe("soldier", 1080, 300)
	foe("soldier", 1225, 480)
	orbs([[650, 270], [937, 262], [1222, 262], [800, 440], [1010, 460], [1180, 440], [1270, 440]])

	ground(1500, 2060, 448)
	columns([1700, 1880], 338, 448)
	ledge(1790, 320, 240)
	ledge(1960, 210, 100)
	weapon(1790, 320)
	foe("soldier", 1800, 448)
	orbs([[1960, 172], [1740, 412], [1840, 412]])

	step(2160, 380, 110)
	plank(2290, 330)
	step(2425, 280, 120)
	plank(2558, 280)
	plank(2690, 280)
	step(2826, 280, 130)
	columns([2425, 2830], 298, 640)
	ledge(2350, 490, 140)
	ledge(2560, 510, 110)
	ledge(2760, 480, 160)
	foe("soldier", 2830, 280)
	foe("soldier", 2760, 480)
	orbs([[2425, 240], [2558, 242], [2690, 242], [2350, 450], [2560, 470], [2720, 440], [2800, 440]])

	ground(2980, 3860)
	columns([3230, 3330, 3470], 260)
	ledge(3230, 360, 110)
	ledge(3380, 250, 130)
	ledge(3240, 130, 110)
	item("speed_boost", 3240, 130)
	foe("soldier", 3350)
	foe("hopper", 3600)
	orbs([[3230, 322], [3360, 212], [3400, 212]])
	ledge(600, 540, 80)
	relic(600, 540)
	exit(3780)
	stone(1640, 448, "The SOWERS grew gardens between the stars\nWhere they sang, stone took root")

# Up one side of a tower, a look around from the top, then down the other side.
func _level_3():
	_plan.top = -760.0
	_plan.flag_reach = 250.0
	ground(0, 460)
	step(570, 400, 120)
	orbs([[570, 360]])
	hint("Strike a shot with your blade\nto send it back", 330, 300)

	ground(690, 1500)
	columns([1210, 1650], -420, 640)
	foe("soldier", 950)
	foe("ranged", 1230)
	step(1590, 370, 110)
	step(1430, 260, 120)
	step(1270, 140, 110)
	step(1430, 20, 150)
	step(1590, -100, 110)
	step(1430, -220, 120)
	step(1270, -330, 110)
	foe("ranged", 1430, 20)
	ledge(1100, 60, 110)
	ledge(960, -40, 100)
	weapon(1100, 60)
	ledge(1745, -190, 90)
	orbs([[1590, 330], [1270, 100], [960, -80], [1590, -140], [1745, -230], [1270, -370]])

	ground(1390, 1780, -430, 64)
	foe("ranged", 1660, -430)
	ledge(1580, -545, 120, "sanctum")
	item("mending_core", 1580, -545)
	orbs([[1700, -470]])

	step(1880, -330, 110)
	step(2030, -210, 120)
	plank(2180, -90)
	step(2340, 40, 150)
	step(2190, 170, 110)
	step(2350, 290, 120)
	columns([2030, 2270], -190, 640)
	foe("ranged", 2340, 40)
	ledge(2510, -40, 90)
	orbs([[1880, -370], [2030, -250], [2180, -128], [2190, 130], [2350, 250], [2490, -80], [2530, -80]])

	ground(2480, 3300)
	spikes(2790, GROUND_Y, 80)
	ledge(2790, 350, 130)
	foe("ranged", 3000)
	orbs([[2750, 312], [2790, 312], [2830, 312]])
	foe("wisp", 1340, -110)
	foe("wisp", 2130, 0)
	ledge(820, -150, 90)
	relic(820, -150)
	exit(3220)

# Two roofed halls full of guards. Go through them, or find the way over the top.
func _level_4():
	ground(0, 400)
	step(510, 420, 110)
	orbs([[510, 380]])
	hint("A guard's shield drops every few seconds\nWait for it, or sneak up from behind", 330, 300)

	ground(620, 1700)
	ledge(756, 360, 80)
	block(875, 1240, 250, 64)
	block(1340, 1640, 250, 64)
	columns([900, 1040, 1200, 1380, 1600], 314)
	foe("shielded", 980)
	foe("soldier", 1170)
	spikes(1290, GROUND_Y, 70)
	foe("shielded", 1480)
	foe("ranged", 1100, 250)
	weapon(1580, 250)
	orbs([[920, 212], [980, 212], [1290, 180], [1060, 430], [1420, 430], [1540, 430]])

	mover(1805, 430, Vector2(150, 0), 0.5)
	orbs([[1880, 360]])
	ground(2110, 2490, 428)
	ledge(2380, 310, 110)
	ledge(2250, 200, 110)
	foe("soldier", 2360, 428)
	orbs([[2380, 272], [2230, 162], [2270, 162]])

	ground(2590, 3800)
	ledge(2765, 380, 70)
	block(2810, 3520, 290)
	block(2870, 3520, 110)
	columns([2830, 3380], 142)
	columns([3105], 322)
	foe("shielded", 2980)
	foe("soldier", 3220)
	foe("shielded", 3120, 290)
	item("damage_boost", 3330, 290)
	orbs([[2920, 430], [3040, 430], [3160, 430], [2950, 250], [3040, 250]])
	foe("hopper", 3600)
	crusher(1085, 314)
	crusher(1540, 314)
	crusher(3060, 322)
	secret(3400, 3520, 142, 290)
	relic(3465, 290)
	exit(3720)
	stone(2245, 428, "When the Void came, the Sowers hid their last garden\nand set a Guardian at the door of the rest")

# A short approach to an arena with ledges and springboards for getting out of a charge's way.
func _level_5():
	ground(0, 420)
	ledge(260, 340, 120)
	weapon(260, 340)
	hint("The portal stays locked until\nthe Sentinel falls", 600, 220)
	step(530, 390, 120)
	step(693, 310, 130)
	plank(830, 310)
	step(970, 380, 110)
	foe("soldier", 690, 310)
	orbs([[530, 350], [830, 270], [935, 340]])
	stone(975, 380, "Before the throne\na lesser watchman walks its round\nIt knows no garden, only the gate")

	ground(1080, 2400)
	columns([1250, 1340, 2100, 2190], 200)
	block(1220, 1370, 180)
	block(2070, 2220, 180)
	ledge(1560, 340, 140, "sanctum")
	ledge(1860, 340, 140, "sanctum")
	ledge(1710, 230, 170, "sanctum")
	pad(1430, 460)
	aside()
	pad(2000, 460)
	aside()
	item("shield", 1710, 230)
	orbs([[1560, 302], [1860, 302], [1260, 142], [1330, 142], [2110, 142], [2180, 142]])
	_plan.boss_spot = Vector2(1900, GROUND_Y - 4.0)
	relic(2145, 0)
	exit(2310)

# Corridors sealed by beams. Every lock has a rhythm, and a dash goes straight through.
func _level_6():
	ground(0, 420)
	orbs([[300, 430]])
	ground(520, 1400)
	hint("Wait for a beam to go out\nor {dash} straight through", 620, 200)
	ledge(692, 360, 70)
	block(740, 1260, 246)
	columns([760, 1240], 278)
	for i in 3:
		laser(820 + 180 * i, 278, 186, 90, 0.33 * i)
	foe("soldier", 1100, 246)
	orbs([[910, 430], [1090, 430], [850, 208], [950, 208], [1050, 208], [1330, 430]])

	step(1510, 400, 110)
	step(1650, 320, 110)
	ledge(1740, 84, 80)
	laser(1740, 110, 230, 90, 0.5)
	step(1830, 300, 110)
	orbs([[1510, 360], [1650, 280], [1830, 260]])

	ground(1960, 2580, 428)
	laser(2150, 408, 200, 0, 0.0)
	foe("shielded", 2420, 428)
	ledge(2250, 310, 120)
	ledge(2430, 220, 120)
	weapon(2430, 220)
	orbs([[2230, 272], [2270, 272]])

	mover(2685, 440, Vector2(0, -260), 0.45)
	laser(2610, 320, 150, 0, 0.3)
	step(2846, 190, 120)
	foe("ranged", 2830, 190)
	step(2980, 260, 100)
	plank(3110, 340)
	orbs([[2685, 130], [2980, 220], [3110, 300]])

	ground(3220, 4060)
	ledge(3385, 350, 70)
	block(3440, 3760, 246)
	columns([3460, 3740], 278)
	laser(3520, 278, 186, 90, 0.0)
	laser(3600, 278, 186, 90, 0.5)
	laser(3680, 278, 186, 90, 0.0)
	item("mending_core", 3600, 246)
	foe("ranged", 3860)
	orbs([[3560, 430], [3640, 430], [3500, 208], [3700, 208]])
	foe("hopper", 1330)
	foe("wisp", 1660, 200)
	foe("wisp", 3050, 160)
	ledge(2550, 60, 80)
	relic(2550, 60)
	exit(3980)
	stone(2530, 428, "Three buds sleep where the islands float\nWake them with a blade: first the lowest,\nthen the next, and last the one nearest the stars")

# Floating islands far above the ground, reached by springboard.
func _level_7():
	_plan.top = -480.0
	ground(0, 400)
	pad(500)
	step(650, 190, 150, "isle")
	step(830, 100, 130, "isle")
	pad(975, 420)
	step(1130, 60, 150, "isle")
	foe("soldier", 830, 100)
	ledge(690, -30, 110, "isle")
	orbs([[500, 300], [500, 160], [690, -70], [975, 260], [975, 120], [1130, 20]])

	ground(1270, 1790)
	pad(1500)
	aside()
	ledge(1620, 150, 130, "isle")
	ledge(1470, 20, 110, "isle")
	weapon(1470, 20)
	foe("ranged", 1660)
	orbs([[1500, 300], [1600, 110], [1640, 110]])

	pad(1890)
	pad(2060, 380)
	step(2210, 60, 150, "isle")
	foe("ranged", 2210, 60)
	ledge(2370, -80, 120, "isle")
	ledge(2230, -210, 110, "isle")
	item("damage_boost", 2230, -210)
	plank(2370, 170, 110)
	orbs([[1890, 300], [2060, 230], [2350, -120], [2370, 130]])

	ground(2490, 2960, 428)
	foe("shielded", 2790, 428)
	spikes(2700, 428, 60)
	orbs([[2700, 340]])

	pad(3060)
	step(3210, 170, 150, "isle")
	pad(3365, 420)
	step(3515, 90, 140, "isle")
	foe("soldier", 3210, 170)
	ledge(3370, -60, 100, "isle")
	orbs([[3060, 300], [3365, 260], [3350, -100], [3390, -100], [3515, 50]])

	ground(3650, 4340)
	pad(3900)
	aside()
	ledge(4020, 140, 140, "isle")
	foe("hopper", 4010)
	foe("ranged", 4120)
	orbs([[3900, 280], [3990, 100], [4050, 100]])
	foe("wisp", 1240, -60)
	foe("wisp", 2110, -60)
	foe("wisp", 3510, -50)
	ledge(960, -130, 90, "isle")
	relic(960, -130)
	exit(4260)
	stone(330, GROUND_Y, "Still they sleep, waiting for someone\nwho reads old stones")
	_plan.buds = [Vector2(1735, GROUND_Y), Vector2(1665, 150), Vector2(2405, -80)] as Array[Vector2]
	ledge(2050, -330, 140, "isle")
	_plan.gate = Vector2(2050, -330)

# Hardly any ground at all. Ride what moves, and don't linger on what doesn't.
func _level_8():
	ground(0, 380)
	mover(485, 440, Vector2(180, 0), 0.45)
	step(822, 400, 120)
	mover(959, 430, Vector2(0, -190), 0.5, 0.5)
	step(1125, 240, 130)
	mover(1265, 250, Vector2(200, 0), 0.5)
	foe("soldier", 1125, 240)
	mover(640, 220, Vector2(170, 0), 0.4)
	aside()
	orbs([[575, 380], [665, 380], [975, 190], [680, 160], [820, 160], [1365, 190]])

	ground(1600, 1930, 400)
	columns([1640, 1890], 260, 400)
	ledge(1765, 270, 130)
	weapon(1765, 270)
	foe("soldier", 1830, 400)

	plank(2020, 350)
	plank(2160, 290)
	mover(2296, 290, Vector2(0, 140), 0.5)
	mover(2470, 370, Vector2(230, 0), 0.5, 1.0)
	# A place to rest halfway, with a flag.
	ground(2795, 2925, 300)
	ledge(2700, 180, 90)
	ledge(2850, 80, 100)
	item("mending_core", 2850, 80)
	mover(2995, 420, Vector2(0, -200), 0.45)
	orbs([[2020, 310], [2160, 250], [2300, 230], [2560, 310], [2700, 140], [2995, 160]])

	ground(3130, 3460, 290)
	foe("shielded", 3350, 290)
	spikes(3285, 290, 50)
	plank(3550, 330)
	mover(3690, 420, Vector2(200, 0), 0.55)
	mover(4070, 400, Vector2(0, -160), 0.5)
	plank(4207, 320)
	mover(3780, 210, Vector2(130, 0), 0.4, 0.7)
	aside()
	orbs([[3550, 290], [3740, 360], [3820, 150], [3960, 150], [4070, 180], [4215, 280]])

	ground(4330, 4960)
	columns([4560, 4680], 330)
	ledge(4620, 320, 200)
	foe("ranged", 4620, 320)
	foe("soldier", 4650)
	orbs([[4580, 282], [4660, 282]])
	foe("wisp", 1420, 120)
	foe("wisp", 2600, 200)
	ledge(4010, 30, 80)
	relic(4010, 30)
	exit(4880)

# Starts at the top of the world and drops all the way to the bottom.
func _level_9():
	_plan.top = -1000.0
	_plan.flag_reach = 250.0
	ground(0, 420, -700)
	ledge(300, -820, 120)
	orbs([[280, -860]])
	stone(130, -700, "Down at the root\nof the ruins, the keeper\nof the door still waits")
	step(540, -600, 120)
	step(700, -480, 120)
	step(550, -350, 120)
	step(715, -230, 110)
	block(800, 864, -740, 300)
	columns([480, 780], -640, 640)
	foe("soldier", 700, -480)
	orbs([[620, -470], [620, -350], [620, -230], [540, -640], [550, -390]])

	ground(840, 1410, -140)
	spikes(1090, -140, 80)
	foe("shielded", 1230, -140)
	ledge(1090, -270, 120)
	ledge(1260, -370, 120)
	weapon(1260, -370)
	orbs([[1070, -310]])

	step(1510, -40, 120)
	plank(1660, 80)
	laser(1440, 140, 330, 0, 0.0)
	step(1510, 200, 120)
	step(1670, 300, 110)
	columns([1450, 1735], -120, 640)
	ledge(1690, -90, 90)
	orbs([[1690, -130], [1585, 30], [1585, 230], [1670, 260]])

	ground(1790, 2420, 370)
	foe("soldier", 2030, 370)
	block(1980, 2200, 210)
	columns([2000, 2180], 242, 370)
	foe("ranged", 2090, 210)
	ledge(2290, 120, 100)
	item("shield", 2290, 120)
	foe("hopper", 2290, 370)
	orbs([[2140, 332], [2040, 172], [2140, 172]])

	step(2520, 310, 110)
	plank(2650, 260)
	orbs([[2520, 270], [2650, 222]])
	ground(2790, 3540)
	laser(3040, 278, 186, 90, 0.0)
	laser(3240, 278, 186, 90, 0.5)
	block(2990, 3290, 246)
	columns([3010, 3270], 278)
	foe("shielded", 3140)
	orbs([[3060, 208], [3140, 208], [3220, 208], [3140, 430]])
	foe("wisp", 1600, 20)
	foe("wisp", 2600, 160)
	crusher(2090, 242, 370)
	ledge(950, -560, 90)
	relic(950, -560)
	exit(3460)

# A golden stair to the throne room. The Guardian's shots fly level, so height is the answer.
func _level_10():
	ground(0, 420)
	ledge(230, 340, 120, "sanctum")
	weapon(230, 340)
	step(520, 400, 120, "sanctum")
	step(665, 330, 120, "sanctum")
	step(810, 260, 120, "sanctum")
	step(1000, 200, 200, "sanctum")
	plank(1170, 200)
	step(1305, 270, 120, "sanctum")
	columns([520, 665, 810, 940, 1060, 1305], 290, 640)
	foe("soldier", 810, 260)
	foe("shielded", 1000, 200)
	ledge(1000, 60, 110, "sanctum")
	item("speed_boost", 1000, 60)
	orbs([[520, 360], [665, 290], [1170, 160], [1305, 230]])

	ground(1420, 2760)
	columns([1600, 1780, 1960, 2140, 2320, 2500], 60)
	ledge(1690, 350, 150, "sanctum")
	ledge(2050, 250, 210, "sanctum")
	ledge(2410, 350, 150, "sanctum")
	ledge(1840, 130, 110, "sanctum")
	ledge(2260, 130, 110, "sanctum")
	item("shield", 1840, 130)
	item("speed_boost", 2260, 130)
	orbs([[1690, 312], [2000, 212], [2050, 212], [2100, 212], [2410, 312]])
	_plan.boss_spot = Vector2(2200, GROUND_Y - 4.0)
	foe("wisp", 1200, 60)
	ledge(820, -60, 100, "sanctum")
	relic(820, -60)
	exit(2670)
	stone(370, GROUND_Y, "It was a gardener once")

# A planet's surface in daylight. Nothing here wants to hurt anyone.
func _level_0():
	_plan.top = -560.0
	_plan.flag_reach = 300.0
	scenery("tree", 1270, -250, 150, 718)
	scenery("tree", 3080, 40, 90, 428)
	scenery("water", 890, 530, 420, 170)
	scenery("water", 2250, 530, 560, 170)

	ground(0, 700)
	step(790, 480, 110, "leaf")
	step(935, 460, 110, "leaf")
	ground(1050, 1980)
	_plan.oru = Vector2(1620, GROUND_Y)
	_plan.gate = Vector2(1850, GROUND_Y)

	pad(1130)
	aside()
	ledge(1290, 150, 150, "moss")
	ledge(1110, 40, 120, "moss")
	ledge(1300, -90, 130, "moss")
	ledge(1140, -210, 110, "moss")
	ledge(1320, -310, 140, "moss")

	mover(2090, 440, Vector2(150, 0), 0.4)
	step(2410, 420, 110, "leaf")
	ground(2520, 3420)
	ledge(2700, 350, 110, "moss")
	ledge(2860, 250, 150, "moss")
	secret(2800, 2940, -560, 468)
	pad(3130)
	aside()
	ledge(3270, 150, 130, "moss")
	ledge(3090, 30, 120, "moss")
	mover(2790, 0, Vector2(150, 0), 0.4)
	aside()
	ledge(2620, -60, 130, "moss")
	_plan.lights = [Vector2(1320, -360), Vector2(2870, 205), Vector2(2610, -110)] as Array[Vector2]
	orbs([[790, 440], [935, 420], [1110, 0], [1300, -130], [2165, 380], [2410, 380], [3270, 110], [3090, -10], [2865, -50]])
