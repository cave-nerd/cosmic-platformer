extends Node

const Relics = preload("res://scripts/Relics.gd")
const SafeConfig = preload("res://scripts/SafeConfig.gd")

const LAST_LEVEL = 50
const START_HEALTH = 3
const START_DASHES = 2
# The Void starts frailer, and with nothing but this in its hands.
const VOID_HEALTH = 2
const VOID_WEAPONS = ["void_blade"]
# The Long Watch goes from boss to boss.
const WATCH_STEP = 5
# As far as the level goes: the flag before its boss.
const LAST_FLAG = 99
const MAX_HEALTH = 8
const MAX_DASHES = 4
const MAX_PLATES = 3
# Every level hides one relic. They stay found whatever happens to a run.
const RELIC_LEVELS = 50
const ENDINGS = ["dark", "listener", "song", "home"]
# The level from which each weapon can turn up.
const WEAPON_LEVELS = {"pulse_gun": 1, "void_blade": 1, "nebula_scatter": 11, "star_cannon": 21}

# hurt: how much of each hit counts. foes: their health. pace: how fast their shots fly and how soon they
# strike again; the warnings before it stay as long. flag and back: what a flag heals and the least health
# to return with after dying, as shares of max health. carry: falls into one gap before the player is
# set down on its far side, 0 for never.
const DIFFICULTIES = {
	"story": {"hurt": 0.25, "foes": 0.5, "pace": 0.7, "flag": 1.0, "back": 1.0, "carry": 3,
		"about": "For the story. Hits barely hurt, flags heal you fully, and a gap that keeps beating you lets you across."},
	"light": {"hurt": 0.5, "foes": 0.75, "pace": 0.85, "flag": 0.25, "back": 0.75, "carry": 0,
		"about": "A gentler run. Weaker hits, weaker enemies and more healing."},
	"normal": {"hurt": 1.0, "foes": 1.0, "pace": 1.0, "flag": 0.10, "back": 0.5, "carry": 0,
		"about": "The game as it was made to be played."},
	"hard": {"hurt": 1.5, "foes": 1.5, "pace": 1.25, "flag": 0.05, "back": 0.5, "carry": 0,
		"about": "Harder hits, tougher and faster enemies, and very little healing."},
}
const MAX_FLAG_HEAL = 0.50
const FULL_HEAL_EVERY = 5

# "adventure" returns to the last checkpoint on death, "rogue" starts the whole run again.
# Each has a run for every difficulty. These are the files of the normal ones, see _path.
var mode: String = "adventure"
var save_files: Dictionary = {"adventure": "user://adventure.cfg", "rogue": "user://rogue.cfg", "practice": "user://practice.cfg"}
# A run on a level picked from the title. It follows the adventure rules but has its own save.
var practice: bool = false
# A key of DIFFICULTIES.
var difficulty: String = "normal"

var relic_file: String = "user://relics.cfg"
var relics: Array = []
var garden_found: bool = false
var endings: Array = []
# The furthest level any rogue run got to, one past the last once the game is beaten. Each difficulty has its own.
var best_rogue: Dictionary = {}
var best_rogue_level: int:
	get: return best_rogue.get(difficulty, 0)
	set(level): best_rogue[difficulty] = level

# The difficulties on which a run got to the end.
var beaten: Dictionary = {"adventure": [], "rogue": []}

# Every boss in a row on one life. Counts as practice, so it touches no saved run.
var watch: bool = false
var watch_time: float = 0.0
# Seconds, for each difficulty on which it was finished.
var watch_best: Dictionary = {}

# The opening plays by itself only once, and so do the scenes for beating every difficulty.
var intro_seen: bool = false
var tenth_seen: bool = false
var watch_seen: bool = false

# "inside" while in the garden hidden in level 7, "back" while returning from it.
var visit: String = ""
# Oru's gift. Belongs to the run, like weapons.
var heartseed: bool = false
var seed_spent: bool = false
# The flag reached in level 7 before entering the garden.
var flag_before_garden: int = 0

var current_level: int = 1
var checkpoint: int = 0
var player_health: float = START_HEALTH
var player_max_health: int = START_HEALTH
var max_dash_charges: int = START_DASHES
# Each blocks one hit and is gone. Nothing but the shop gives them back.
var plates: int = 0
var owned_weapons: Array = ["dagger"]
var orb_count: int = 0
var deaths: int = 0
# What was picked up or beaten on this level, by where it stood, and the lanterns woken.
# The level is rebuilt when a run is continued, and none of it may pay out twice.
var taken: Array = []
var lit_lanterns: Array = []

# Shop boosts, set for one level at a time
var next_speed_mult: float = 1.0
var next_damage_mult: int = 1

const SAVED = ["current_level", "checkpoint", "orb_count", "deaths", "player_health", "player_max_health", "max_dash_charges", "plates", "owned_weapons", "heartseed", "seed_spent", "next_speed_mult", "next_damage_mult", "taken", "lit_lanterns"]

func _ready():
	_sort_old_saves()
	var file = SafeConfig.new()
	file.read(relic_file)
	var found = file.value("relics", "levels", [])
	relics = range(1, RELIC_LEVELS + 1).filter(func(level): return level in found)
	garden_found = file.value("relics", "garden", false)
	intro_seen = file.value("relics", "intro", false)
	tenth_seen = file.value("relics", "tenth", false)
	watch_seen = file.value("relics", "watch", false)
	watch_best = {}
	for key in DIFFICULTIES:
		var seconds = file.value("relics", "watch_" + key, 0.0)
		if seconds > 0.0: watch_best[key] = seconds
	var seen = file.value("relics", "endings", [])
	endings = ENDINGS.filter(func(ending): return ending in seen)
	for key in DIFFICULTIES: best_rogue[key] = clampi(file.value("relics", _best_key(key), 0), 0, LAST_LEVEL + 1)
	for key in DIFFICULTIES: best_rogue[key] = maxi(best_rogue[key], saved_level("rogue", key))
	# A finished rogue run from before this was kept counts too.
	for of_mode in beaten:
		var done = file.value("relics", "beaten_" + of_mode, [])
		beaten[of_mode] = DIFFICULTIES.keys().filter(func(key): return key in done or of_mode == "rogue" and best_rogue[key] > LAST_LEVEL)

func rule(what: String):
	return DIFFICULTIES[difficulty][what]

func foe_health(usual: int) -> int:
	return maxi(roundi(usual * rule("foes")), 1)

# Files from before there were difficulties only know the normal one.
func _best_key(of_difficulty: String) -> String:
	return "best_rogue" if of_difficulty == "normal" else "best_rogue_" + of_difficulty

func found_in(set_number: int) -> int:
	return relics.filter(func(level): return Relics.set_of(level) == set_number).size()

func has_set(set_number: int) -> bool:
	return found_in(set_number) == Relics.SET

func find_relic(level: int):
	if level in relics: return
	relics.append(level)
	_save_finds()

func note_intro():
	intro_seen = true
	_save_finds()

func note_reward(scene: String):
	if scene == "tenth": tenth_seen = true
	else: watch_seen = true
	_save_finds()

func has_beaten_all(of_mode: String) -> bool:
	return beaten[of_mode].size() == DIFFICULTIES.size()

func plays_void() -> bool:
	return has_beaten_all("adventure") and Settings.values.as_void

func find_garden():
	garden_found = true
	_save_finds()

# An adventure stays at its last flag, so the game can be ended another way.
func finish_run(ending: String):
	if ending not in endings: endings.append(ending)
	if not practice and difficulty not in beaten[mode]: beaten[mode].append(difficulty)
	note_rogue_level(LAST_LEVEL + 1)
	_save_finds()

func note_death():
	deaths += 1
	_update_save({"deaths": deaths})

func note_rogue_level(level: int):
	if mode != "rogue" or practice or level <= best_rogue_level: return
	best_rogue_level = level
	_save_finds()

func _save_finds():
	var file = ConfigFile.new()
	file.set_value("relics", "levels", relics)
	file.set_value("relics", "garden", garden_found)
	file.set_value("relics", "intro", intro_seen)
	file.set_value("relics", "endings", endings)
	for of_mode in beaten: file.set_value("relics", "beaten_" + of_mode, beaten[of_mode])
	file.set_value("relics", "watch", watch_seen)
	for key in watch_best: file.set_value("relics", "watch_" + key, watch_best[key])
	file.set_value("relics", "tenth", tenth_seen)
	for key in best_rogue: file.set_value("relics", _best_key(key), best_rogue[key])
	file.save(relic_file)

func _path(of_mode: String, of_difficulty: String) -> String:
	var ending = ("" if of_difficulty == "normal" else "_" + of_difficulty) + ("_void" if plays_void() else "")
	return save_files[of_mode].replace(".cfg", ending + ".cfg")

func _save_path() -> String:
	return save_files.practice if practice else _path(mode, difficulty)

# There used to be one run for each mode, which knew its difficulty.
func _sort_old_saves():
	for of_mode in ["adventure", "rogue"]:
		var file = SafeConfig.new()
		if file.read(save_files[of_mode]) != OK: continue
		var of_difficulty = file.value("run", "difficulty", "normal")
		if of_difficulty not in DIFFICULTIES or of_difficulty == "normal": continue
		var home = save_files[of_mode].replace(".cfg", "_%s.cfg" % of_difficulty)
		if not FileAccess.file_exists(home): DirAccess.rename_absolute(save_files[of_mode], home)

func save_run():
	var file = ConfigFile.new()
	for key in SAVED:
		file.set_value("run", key, get(key))
	file.save(_save_path())

func saved_level(of_mode: String, of_difficulty: String = difficulty) -> int:
	var file = SafeConfig.new()
	if file.read(_path(of_mode, of_difficulty)) != OK: return 0
	return clampi(file.value("run", "current_level", 1), 1, LAST_LEVEL)

# The next difficulty down for an adventure run, or nothing. A rogue run keeps the one it was started on,
# and a run that has not been saved yet has nothing to take along.
func easier() -> String:
	var keys = DIFFICULTIES.keys()
	var at = keys.find(difficulty)
	return "" if practice or mode == "rogue" or at == 0 or saved_level(mode) == 0 else keys[at - 1]

# Takes the run along, from its last flag, in place of any run already there.
func ease_run():
	var from = _save_path()
	difficulty = easier()
	DirAccess.remove_absolute(_save_path())
	DirAccess.rename_absolute(from, _save_path())
	Settings.change("difficulty", difficulty)
	load_run()

func last_played_mode() -> String:
	var rogue_is_newer = FileAccess.get_modified_time(_path("rogue", difficulty)) > FileAccess.get_modified_time(_path("adventure", difficulty))
	return "rogue" if rogue_is_newer else "adventure"

func load_run() -> bool:
	_clear()
	var file = SafeConfig.new()
	if file.read(_save_path()) != OK: return false
	for key in SAVED:
		set(key, file.value("run", key, get(key)))
	current_level = clampi(current_level, 1, LAST_LEVEL)
	checkpoint = maxi(checkpoint, 0)
	orb_count = maxi(orb_count, 0)
	deaths = maxi(deaths, 0)
	player_max_health = clampi(player_max_health, 1, MAX_HEALTH)
	player_health = clampf(player_health, 0.1, player_max_health)
	max_dash_charges = clampi(max_dash_charges, 1, MAX_DASHES)
	plates = clampi(plates, 0, MAX_PLATES)
	next_speed_mult = clampf(next_speed_mult, 1.0, 2.0)
	next_damage_mult = clampi(next_damage_mult, 1, 2)
	var weapons = owned_weapons
	owned_weapons = []
	for id in weapons:
		if id is String and (id == "dagger" or id in WEAPON_LEVELS) and id not in owned_weapons: owned_weapons.append(id)
	if plays_void(): owned_weapons = VOID_WEAPONS.duplicate()
	elif "dagger" not in owned_weapons: owned_weapons.push_front("dagger")
	return true

# These are written to the save at once, so quitting and continuing can't undo them.
# A rogue level starts over when continued, but what was lost on it stays lost.
func spend_seed(health_left: float):
	seed_spent = true
	_update_save({"seed_spent": true, "player_health": health_left} if mode == "rogue" else {"seed_spent": true})

func break_plate():
	plates -= 1
	_update_save({"plates": plates})

func note_damage(health_left: float):
	if mode != "rogue": return
	var file = SafeConfig.new()
	if file.read(_save_path()) == OK and health_left < file.value("run", "player_health", player_health):
		_update_save({"player_health": health_left})

func _update_save(values: Dictionary):
	var file = SafeConfig.new()
	if file.read(_save_path()) != OK: return
	for key in values: file.set_value("run", key, values[key])
	file.save(_save_path())

func advance_level():
	var full_heal = mode == "adventure" and current_level % FULL_HEAL_EVERY == 0
	player_health = float(player_max_health) if full_heal else minf(player_health + 1.0, player_max_health)
	current_level += WATCH_STEP if watch else 1
	note_rogue_level(current_level)
	checkpoint = LAST_FLAG if watch else 0
	if not watch: orb_count = 0
	taken = []
	lit_lanterns = []
	seed_spent = false
	save_run()

func reset():
	DirAccess.remove_absolute(_save_path())
	_clear()

func start_practice(level: int):
	mode = "adventure"
	practice = true
	_prepare(level, WEAPON_LEVELS.keys().filter(func(id): return WEAPON_LEVELS[id] < level), level / 10)

func start_watch():
	mode = "rogue"
	practice = true
	watch = true
	watch_time = 0.0
	_prepare(WATCH_STEP, WEAPON_LEVELS.keys(), 2)
	max_dash_charges = 3
	checkpoint = LAST_FLAG

static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

# Whether it was the best yet on this difficulty.
func finish_watch() -> bool:
	if watch_best.get(difficulty, INF) <= watch_time: return false
	watch_best[difficulty] = watch_time
	_save_finds()
	return true

func _prepare(level: int, weapons: Array, more_health: int):
	reset()
	current_level = level
	if not plays_void(): owned_weapons += weapons
	player_max_health += more_health
	player_health = player_max_health

func _clear():
	current_level = 1
	checkpoint = 0
	player_max_health = VOID_HEALTH if plays_void() else START_HEALTH
	player_health = player_max_health
	max_dash_charges = START_DASHES
	plates = 0
	owned_weapons = VOID_WEAPONS.duplicate() if plays_void() else ["dagger"]
	heartseed = false
	seed_spent = false
	flag_before_garden = 0
	visit = ""
	orb_count = 0
	deaths = 0
	taken = []
	lit_lanterns = []
	next_speed_mult = 1.0
	next_damage_mult = 1

func is_boss_level() -> bool:
	return current_level % 10 == 0

func is_miniboss_level() -> bool:
	return current_level % 10 == 5

func get_zone() -> int:
	return (current_level - 1) / 10 + 1

func get_zone_theme(zone: int = get_zone()) -> Dictionary:
	match zone:
		1: return {
			"bg":     Color(0.04, 0.03, 0.12),
			"plat":   Color(0.32, 0.18, 0.55, 0.92),
			"accent": Color(0.12, 0.45, 0.55, 0.90),
			"peak":   Color(0.60, 0.30, 0.90),
			"gold":   Color(0.55, 0.40, 0.10, 0.95),
			"goldhi": Color(0.80, 0.65, 0.15, 1.00),
			"enemy":  Color(0.85, 0.25, 0.45),
			"name":   "Cosmic Ruins",
		}
		2: return {
			"bg":     Color(0.02, 0.03, 0.18),
			"plat":   Color(0.10, 0.15, 0.55, 0.92),
			"accent": Color(0.05, 0.30, 0.72, 0.90),
			"peak":   Color(0.20, 0.10, 0.80),
			"gold":   Color(0.10, 0.40, 0.60, 0.95),
			"goldhi": Color(0.15, 0.60, 0.80, 1.00),
			"enemy":  Color(0.35, 0.15, 0.85),
			"name":   "Void Depths",
		}
		3: return {
			"bg":     Color(0.06, 0.02, 0.10),
			"plat":   Color(0.45, 0.08, 0.35, 0.92),
			"accent": Color(0.12, 0.60, 0.25, 0.90),
			"peak":   Color(0.70, 0.10, 0.55),
			"gold":   Color(0.45, 0.15, 0.30, 0.95),
			"goldhi": Color(0.65, 0.25, 0.50, 1.00),
			"enemy":  Color(0.90, 0.45, 0.20),
			"name":   "Nebula Gardens",
		}
		4: return {
			"bg":     Color(0.10, 0.04, 0.01),
			"plat":   Color(0.50, 0.22, 0.04, 0.92),
			"accent": Color(0.78, 0.38, 0.04, 0.90),
			"peak":   Color(0.90, 0.55, 0.05),
			"gold":   Color(0.60, 0.30, 0.05, 0.95),
			"goldhi": Color(0.90, 0.55, 0.10, 1.00),
			"enemy":  Color(0.95, 0.20, 0.10),
			"name":   "Star Forge",
		}
		_: return {
			"bg":     Color(0.08, 0.08, 0.14),
			"plat":   Color(0.70, 0.65, 0.42, 0.92),
			"accent": Color(0.85, 0.80, 0.28, 0.90),
			"peak":   Color(0.95, 0.90, 0.55),
			"gold":   Color(0.75, 0.70, 0.30, 0.95),
			"goldhi": Color(0.98, 0.95, 0.60, 1.00),
			"enemy":  Color(0.90, 0.88, 0.95),
			"name":   "Eternal Sanctum",
		}
