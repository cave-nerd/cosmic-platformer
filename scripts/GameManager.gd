extends Node

const Relics = preload("res://scripts/Relics.gd")
const SafeConfig = preload("res://scripts/SafeConfig.gd")

const LAST_LEVEL = 50
const START_HEALTH = 3
const START_DASHES = 2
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
var mode: String = "adventure"
var save_files: Dictionary = {"adventure": "user://adventure.cfg", "rogue": "user://rogue.cfg", "practice": "user://practice.cfg"}
# A run on a level picked from the title. It follows the adventure rules but has its own save.
var practice: bool = false
# A key of DIFFICULTIES. Belongs to the run.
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

# The opening plays by itself only once.
var intro_seen: bool = false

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

const SAVED = ["difficulty", "current_level", "checkpoint", "orb_count", "deaths", "player_health", "player_max_health", "max_dash_charges", "plates", "owned_weapons", "heartseed", "seed_spent", "next_speed_mult", "next_damage_mult", "taken", "lit_lanterns"]

func _ready():
	var file = SafeConfig.new()
	file.read(relic_file)
	var found = file.value("relics", "levels", [])
	relics = range(1, RELIC_LEVELS + 1).filter(func(level): return level in found)
	garden_found = file.value("relics", "garden", false)
	intro_seen = file.value("relics", "intro", false)
	var seen = file.value("relics", "endings", [])
	endings = ENDINGS.filter(func(ending): return ending in seen)
	for key in DIFFICULTIES: best_rogue[key] = clampi(file.value("relics", _best_key(key), 0), 0, LAST_LEVEL + 1)
	var under_way = saved_difficulty("rogue")
	best_rogue[under_way] = maxi(best_rogue[under_way], saved_level("rogue"))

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

func find_garden():
	garden_found = true
	_save_finds()

# An adventure stays at its last flag, so the game can be ended another way.
func finish_run(ending: String):
	if ending not in endings: endings.append(ending)
	note_rogue_level(LAST_LEVEL + 1)
	_save_finds()

func note_death():
	deaths += 1
	_update_save({"deaths": deaths})

func note_rogue_level(level: int):
	if mode != "rogue" or level <= best_rogue_level: return
	best_rogue_level = level
	_save_finds()

func _save_finds():
	var file = ConfigFile.new()
	file.set_value("relics", "levels", relics)
	file.set_value("relics", "garden", garden_found)
	file.set_value("relics", "intro", intro_seen)
	file.set_value("relics", "endings", endings)
	for key in best_rogue: file.set_value("relics", _best_key(key), best_rogue[key])
	file.save(relic_file)

func _save_path() -> String:
	return save_files["practice" if practice else mode]

func save_run():
	var file = ConfigFile.new()
	for key in SAVED:
		file.set_value("run", key, get(key))
	file.save(_save_path())

func saved_level(of_mode: String) -> int:
	var file = SafeConfig.new()
	if file.read(save_files[of_mode]) != OK: return 0
	return clampi(file.value("run", "current_level", 1), 1, LAST_LEVEL)

func saved_difficulty(of_mode: String) -> String:
	var file = SafeConfig.new()
	file.read(save_files[of_mode])
	var saved = file.value("run", "difficulty", "normal")
	return saved if saved in DIFFICULTIES else "normal"

# Only for adventure runs. A rogue run keeps the difficulty it was started on.
func change_difficulty(to: String):
	difficulty = to
	_update_save({"difficulty": to})

func last_played_mode() -> String:
	var rogue_is_newer = FileAccess.get_modified_time(save_files["rogue"]) > FileAccess.get_modified_time(save_files["adventure"])
	return "rogue" if rogue_is_newer else "adventure"

func load_run() -> bool:
	_clear()
	var file = SafeConfig.new()
	if file.read(_save_path()) != OK: return false
	for key in SAVED:
		set(key, file.value("run", key, get(key)))
	difficulty = saved_difficulty("practice" if practice else mode)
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
	if "dagger" not in owned_weapons: owned_weapons.push_front("dagger")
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
	current_level += 1
	note_rogue_level(current_level)
	checkpoint = 0
	orb_count = 0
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
	reset()
	current_level = level
	for id in WEAPON_LEVELS:
		if WEAPON_LEVELS[id] < level: owned_weapons.append(id)
	player_max_health = START_HEALTH + level / 10
	player_health = player_max_health

func _clear():
	current_level = 1
	checkpoint = 0
	player_health = START_HEALTH
	player_max_health = START_HEALTH
	max_dash_charges = START_DASHES
	plates = 0
	owned_weapons = ["dagger"]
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
