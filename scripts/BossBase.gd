extends "res://scripts/Foe.gd"

const BossDeath = preload("res://scripts/BossDeath.gd")
const BossEffects = preload("res://scripts/BossEffects.gd")

var display_name: String = ""
var defeat_message: String = ""
var phase: int = 1
var _bar_fg: ColorRect
var _bar_width: float = 60.0
var _home: Vector2
var _arena_left: float
var _awake: bool = false
var _effects: BossEffects
var _size: Vector2
var _shown_phase: int = 1

func _ready() -> void:
	super()
	set_physics_process(false)

func _build_effects(kind: String, tex: Texture2D, size: Vector2, burners: Array, back: Vector2) -> void:
	var zone = GameManager.get_zone()
	_size = size
	var paint = BossEffects.recolor(zone, kind)
	if _sprite is Walker: _sprite.paint(paint)
	else: _sprite.material = paint
	_effects = BossEffects.new()
	add_child(_effects)
	_effects.setup(BossEffects.of_zone(zone), tex.get_size(), size.y, burners, back)

func _is_charging() -> bool:
	return false

func _is_thrusting() -> bool:
	return false

func _shield_left() -> float:
	return 0.0

func _process(_delta: float) -> void:
	_effects.show_state(direction, phase, _awake and _is_charging(), _awake and _is_thrusting(), _shield_left())
	if phase > _shown_phase: _effects.flare(40, 300.0)
	_shown_phase = phase

func _shoot(speed: float, offset: Vector2, _color: Color, size: Vector2) -> Node2D:
	var shot = super(speed, offset, _effects.element.shot, size)
	_effects.trail(shot, size)
	return shot

func _build_bar(width: float, y: float, color: Color) -> void:
	_bar_width = width
	for c in [Color(0.12, 0.0, 0.08), color]:
		_bar_fg = ColorRect.new()
		_bar_fg.color = c
		_bar_fg.size = Vector2(width, 8)
		_bar_fg.position = Vector2(-width / 2.0, y)
		add_child(_bar_fg)

# The bosses the stones speak of.
func _take_own_name() -> void:
	var own = {
		25: ["Grown Watchman", "THE WATCHMAN RESTS"],
		30: ["The First Gardener", "THE GARDENER SLEEPS AMONG ITS FLOWERS"],
		35: ["The First Watchman", "THE FIRST WATCHMAN SITS DOWN AT LAST"],
		40: ["Keeper of the Fires", "THE FIRES BURN ON WITHOUT IT"],
		45: ["The Last Watchman", "THE LAST WATCHMAN TAKES THE EVENING OFF"],
		50: ["What You Were" if GameManager.plays_void() else "The Void", "IT SITS DOWN"],
	}.get(GameManager.current_level)
	if not own: return
	display_name = own[0]
	defeat_message = own[1]

func activate(hp: int, arena_left: float) -> void:
	max_health = hp
	health = hp
	_home = position
	_arena_left = arena_left
	add_to_group("bosses")
	set_physics_process(true)

# Sleeps until the player steps into the arena.
func _physics_process(delta: float) -> void:
	if not _awake:
		if not _player_in_arena():
			velocity.y += GRAVITY * delta
			move_and_slide()
			return
		_wake()
	super(delta)

func _player_in_arena() -> bool:
	return player.global_position.x >= _arena_left

func _wake() -> void:
	_awake = true
	_effects.flare(30, 240.0)
	_hud().show_boss_bar(display_name)
	Sound.music("boss")

func restart() -> void:
	phase = 1
	contact_damage = 1
	health = max_health
	position = _home
	velocity = Vector2.ZERO
	_show_health()
	if _player_in_arena(): return
	_awake = false
	_hud().hide_boss_bar()
	Sound.music("zone%d" % GameManager.get_zone())

func _show_health() -> void:
	_bar_fg.size.x = _bar_width * max(health, 0) / float(max_health)
	_hud().update_boss_health(health, max_health)

func _hud() -> Node:
	return get_node("/root/World/HUD")

func _update_alert(_delta: float) -> void:
	is_alerted = true

func _ignores_veil() -> bool:
	return true

# It knows the song too.
func lull(_seconds: float) -> void:
	pass

func knock_back(_push: float) -> void:
	pass

func take_damage(amount: int) -> void:
	# No sniping from across the gap.
	if not _player_in_arena():
		Sound.play("blocked")
		return
	super(amount)
	_show_health()

func die() -> void:
	if _dead: return
	remove_from_group("bosses")
	Sound.play("boss_die")
	get_node("/root/World/Camera2D").shake(14.0)
	if get_tree().get_nodes_in_group("bosses").is_empty():
		Sound.play("unlock")
		Sound.music("zone%d" % GameManager.get_zone())
	_hud().update_boss_health(0, max_health)
	_hud().show_message(defeat_message, Color(1.0, 0.75, 0.1))
	_fall_apart()
	super()

func _fall_apart() -> void:
	var blasts = BossDeath.new()
	blasts.position = global_position
	blasts.setup(_effects.element, _size)
	get_tree().current_scene.add_child.call_deferred(blasts)
