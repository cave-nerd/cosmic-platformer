extends CanvasLayer

const PIP = Vector2(22, 14)
const DASH_PIP = Vector2(22, 5)

var _flash_tween: Tween
var _pips: Array[ColorRect] = []
var _dash_pips: Array[ColorRect] = []
var _plate_pips: Array[ColorRect] = []
var _mend_label: Label
var _seed_label: Label
var _song_label: Label

@onready var health_label:   Label    = $HealthLabel
@onready var orb_label:      Label    = $OrbLabel
@onready var weapon_label:   Label    = $WeaponLabel
@onready var pickup_label:   Label    = $PickupLabel
@onready var level_label:    Label    = $LevelLabel
@onready var boss_bar_bg:    ColorRect = $BossBarBG
@onready var boss_bar_fg:    ColorRect = $BossBarFG
@onready var boss_name_lbl:  Label    = $BossNameLabel

func _ready():
	_mend_label = Label.new()
	_mend_label.position = Vector2(20, 140)
	_mend_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.8))
	add_child(_mend_label)
	_seed_label = Label.new()
	_seed_label.position = Vector2(20, 170)
	add_child(_seed_label)
	_song_label = Label.new()
	_song_label.position = Vector2(20, 200)
	_song_label.visible = GameManager.plays_void()
	add_child(_song_label)
	for label in find_children("*", "Label", true, false):
		label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.1))
		label.add_theme_constant_override("outline_size", 5)

func _process(_delta):
	var player = get_node("/root/World/Player")
	while _dash_pips.size() < player.max_dash_charges:
		_dash_pips.append(_pip(Vector2(52 + _dash_pips.size() * (DASH_PIP.x + 4), 43), Color.WHITE, DASH_PIP))
	for i in _dash_pips.size():
		_dash_pips[i].color = Color(0.45, 1.0, 0.85) if i < player.dash_charges else Color(0.2, 0.22, 0.34)
	# Right after the health bar, as if it were longer.
	while _plate_pips.size() < GameManager.plates:
		_plate_pips.append(_pip(Vector2(56 + (GameManager.player_max_health + _plate_pips.size()) * (PIP.x + 4), 25), Color(0.8, 0.7, 1.0)))
	for i in _plate_pips.size(): _plate_pips[i].visible = i < GameManager.plates
	_seed_label.visible = GameManager.heartseed
	_seed_label.text = "Heartseed ready" if player.seed_ready else "Heartseed resting"
	_seed_label.modulate = Color(0.6, 1.0, 0.65) if player.seed_ready else Color(0.7, 0.7, 0.7)
	_song_label.text = "Song ready" if player.song_rest <= 0.0 else "Song in %d" % ceili(player.song_rest)
	_song_label.modulate = Color(0.78, 0.7, 1.0) if player.song_rest <= 0.0 else Color(0.6, 0.6, 0.7)
	_mend_label.visible = player.mend_timer > 0.0
	if _mend_label.visible:
		_mend_label.text = "Flags heal %d%%  (%ds)" % [roundi(player.flag_heal() * 100.0), ceili(player.mend_timer)]

func update_health(hp: float):
	health_label.text = "HP"
	while _pips.size() < GameManager.player_max_health:
		var spot = Vector2(52 + _pips.size() * (PIP.x + 4), 25)
		_pip(spot, Color(0.2, 0.22, 0.34))
		_pips.append(_pip(spot, Color(0.35, 0.9, 1.0)))
	for i in _pips.size():
		_pips[i].size.x = PIP.x * clampf(hp - i, 0.0, 1.0)

func _pip(spot: Vector2, color: Color, size: Vector2 = PIP) -> ColorRect:
	var rect = ColorRect.new()
	rect.position = spot
	rect.size = size
	rect.color = color
	add_child(rect)
	return rect

func add_orb():
	GameManager.orb_count += 1
	show_orbs()

func show_orbs():
	orb_label.text = "Orbs: " + str(GameManager.orb_count)

func update_weapon(weapon_name: String, desc: String = "", just_picked_up: bool = false):
	weapon_label.text = "[" + weapon_name + "]"
	if just_picked_up and desc != "":
		_flash_pickup(weapon_name + "\n" + desc)

func show_boss_bar(boss_name: String):
	boss_name_lbl.text = boss_name
	boss_bar_bg.visible = true
	boss_bar_fg.visible = true
	boss_name_lbl.visible = true

func update_boss_health(hp: int, max_hp: int):
	boss_bar_fg.size.x = 300.0 * float(max(hp, 0)) / float(max_hp)
	if hp <= 0: hide_boss_bar()

func hide_boss_bar():
	boss_bar_bg.visible = false
	boss_bar_fg.visible = false
	boss_name_lbl.visible = false

func show_message(msg: String, color: Color = Color.WHITE, seconds: float = 1.2):
	pickup_label.add_theme_color_override("font_color", color)
	_flash_pickup(msg, seconds)

func _flash_pickup(msg: String, seconds: float = 1.2):
	pickup_label.text = msg
	pickup_label.modulate.a = 1.0
	if _flash_tween: _flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_interval(seconds)
	_flash_tween.tween_property(pickup_label, "modulate:a", 0.0, 1.3)
