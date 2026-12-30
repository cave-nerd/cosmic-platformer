extends Node
# One line per event for tuning the difficulty. It stays on the tester's computer unless they send it.

const HEADER = "time,version,run_id,system,mode,level,event,seconds,x,detail"

var file: String = "user://playtest_log.csv"
var version: String = ProjectSettings.get_setting("application/config/version")
var _run_id: int = randi() % 100000
var seconds: float = 0.0
var deaths: int = 0

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _process(delta):
	seconds += delta

func add(event: String, x: float = 0.0, detail: String = ""):
	if event == "start":
		seconds = 0.0
		deaths = 0
	elif event == "death":
		deaths += 1
	var is_new = not FileAccess.file_exists(file)
	var out = FileAccess.open(file, FileAccess.WRITE if is_new else FileAccess.READ_WRITE)
	if out == null: return
	out.seek_end()
	if is_new: out.store_line(HEADER)
	# The garden counts as level 0, apart from the level it is hidden in.
	var level = 0 if GameManager.visit == "inside" else GameManager.current_level
	var mode = "watch" if GameManager.watch else "practice" if GameManager.practice else GameManager.mode
	if GameManager.difficulty != "normal": mode += " " + GameManager.difficulty
	if GameManager.plays_void(): mode += " void"
	out.store_line(",".join([Time.get_datetime_string_from_system(), version, _run_id, OS.get_name(), mode,
		level, event, snappedf(seconds, 0.1), roundi(x), detail].map(func(v): return str(v))))
