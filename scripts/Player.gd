extends CharacterBody2D

signal died
# The first jump since standing on something, even just past its edge.
signal jumped

const Burst = preload("res://scripts/Burst.gd")
const Relics = preload("res://scripts/Relics.gd")
const Footsteps = preload("res://scripts/Footsteps.gd")
const Layers = preload("res://scripts/Layers.gd")
const PlayerBody = preload("res://scripts/PlayerBody.gd")
const VoidBody = preload("res://scripts/VoidBody.gd")
const Projectile = preload("res://scripts/Projectile.gd")
const Rune = preload("res://scripts/Rune.gd")
const Song = preload("res://scripts/Song.gd")
const Slash = preload("res://scripts/Slash.gd")
const Trail = preload("res://scripts/Trail.gd")
const Halo = preload("res://scripts/Halo.gd")
const Jetpack = preload("res://scripts/Jetpack.gd")

const SPEED           = 240.0
const JUMP_VELOCITY   = -520.0
const JUMP2_VELOCITY  = -650.0
const GRAVITY         = 980.0
const DASH_SPEED      = 520.0
const DASH_DURATION   = 0.14
const DASH_REST       = 0.25
const WALL_SLIDE_MAX  = 80.0
const WALL_JUMP_VX    = 280.0
const WALL_JUMP_VY    = -490.0
const WALL_JUMP_LOCK  = 0.18
const JUMP_BUFFER     = 0.10
# The end of the barrel. Low enough to hit a hopper on the same floor.
const MUZZLE          = Vector2(26, -41)
# What only the Void can do.
const GLIDE_SPEED      = 95.0
const STEP_DAMAGE      = 2
const SONG_REST        = 7.0
const SPELL_REST       = 1.4
# Rising faster than any updraft carries: the player is jumping.
const JUMPING_OUT     = -310.0

var WEAPONS: Dictionary = {}

func _build_weapon_table():
	WEAPONS = {
		"dagger": {
			"name":          "Dagger",
			"type":          "melee",
			"damage":        1,
			"cooldown":      0.22,
			"hitbox_size":   Vector2(34, 46),
			"hitbox_offset": 29.0,
			"active_time":   0.12,
			"color_flash":   Color(0.85, 0.95, 1.0),
			"desc":          "Fast. Silent. Deadly up close.",
		},
		"void_blade": {
			"name":          "Void Blade",
			"type":          "melee",
			"damage":        2,
			"cooldown":      0.55,
			"hitbox_size":   Vector2(62, 70),
			"hitbox_offset": 42.0,
			"active_time":   0.22,
			"knockback":     300.0,
			"color_flash":   Color(0.65, 0.05, 0.95),
			"desc":          "Ancient. Sweeps wide. Knocks foes back.",
		},
		"pulse_gun": {
			"name":       "Alien Pulse Gun",
			"type":       "projectile",
			"damage":     1,
			"cooldown":   0.36,
			"proj_speed": 600.0,
			"proj_color": Color(0.1, 0.95, 0.70),
			"proj_size":  Vector2(18, 5),
			"desc":       "Rapid alien fire. Tag enemies from anywhere.",
		},
		"nebula_scatter": {
			"name":       "Nebula Scatter",
			"type":       "projectile",
			"damage":     1,
			"cooldown":   0.70,
			"proj_speed": 520.0,
			"proj_color": Color(1.0, 0.35, 0.85),
			"proj_size":  Vector2(10, 6),
			"proj_life":  0.32,
			"angles":     [-16.0, -8.0, 0.0, 8.0, 16.0],
			"desc":       "A burst of stardust. Get close.",
		},
		"star_cannon": {
			"name":       "Star Cannon",
			"type":       "projectile",
			"damage":     4,
			"cooldown":   1.20,
			"proj_speed": 420.0,
			"proj_color": Color(1.0, 0.85, 0.25),
			"proj_size":  Vector2(28, 16),
			"pierce":     true,
			"desc":       "Slow and heavy. Goes straight through.",
		},
	}

var health: float    = 3.0
var attack_cooldown  = 0.0
var invincible_timer = 0.0
var jumps_remaining  = 2
var _stood: bool     = false
var _facing          = 1.0
var level_width      = 3800.0

# Dash
var max_dash_charges: int = 2
var dash_charges: int = 2
var _dashing: bool    = false
var _dash_timer: float = 0.0
var _dash_dir: float   = 1.0
var _dash_rest: float  = 0.0

# Wall jump
var _wall_sliding: bool  = false
var _wall_jump_lock: float = 0.0
# Thrown by a vine: the swing carries the player until they steer, land or do something else.
var _flung: bool = false

# A jump pressed just too early waits this long for the floor or a wall.
var _jump_buffer: float = 0.0

# Misty veil
var misty_veil_active:  bool  = false
var _veil_break_timer: float  = 0.0

# Bought in the shop, lasts for the level
var level_speed_mult: float = 1.0
var level_damage_mult: int  = 1

# Power-up state
var _power_speed_timer:  float = 0.0
var _power_speed_mult:   float = 1.0
var _power_damage_timer: float = 0.0
var _power_damage_mult:  int   = 1

# Mending items make checkpoint flags heal more for a while
var mend_bonus: float = 0.0
var mend_timer: float = 0.0

var current_weapon: String = "dagger"
var owned_weapons:  Array  = ["dagger"]

var last_hit: String = ""
# The Heartseed can still save its owner on this level.
var seed_ready: bool = false
var _fall_speed: float = 0.0
var _swing_timer: float = 0.0
var _swing_weapon: Dictionary = {}
var _body: PlayerBody
var _trail: Line2D
var _footsteps: Node2D
var _halo: Node2D
var _jetpack := Jetpack.new()
# The colour of the sparks its weapons throw, once every keepsake is found.
var _sparks
var _vine: Node2D
var _is_void: bool = GameManager.plays_void()
var song_rest: float = 0.0
var spell_rest: float = 0.0
# Whom this dash has gone through.
var _stepped: Array = []

@onready var attack_area:      Area2D          = $AttackArea
@onready var attack_collision: CollisionShape2D = $AttackArea/AttackCollision
@onready var sprite:           ColorRect       = $Sprite

func _ready():
	_build_weapon_table()
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD
	attack_area.collision_layer = 0
	attack_area.collision_mask = Layers.ENEMY | Layers.SHOT
	attack_area.monitoring = false
	sprite.color = Color.TRANSPARENT
	_body = (VoidBody if _is_void else PlayerBody).new()
	_body.position.y = -7.0
	sprite.add_child(_body)
	add_child(_jetpack)
	move_child(_jetpack, 0)
	show_suit()
	attack_area.body_entered.connect(_on_attack_hit)
	attack_area.area_entered.connect(_on_attack_area_hit)

func _physics_process(delta):
	# --- Gravity ---
	if not _dashing and not _vine:
		if not is_on_floor():
			velocity.y += GRAVITY * delta
			if _is_gliding(): velocity.y = maxf(velocity.y - 3.0 * GRAVITY * delta, GLIDE_SPEED)
		else:
			jumps_remaining = 2
			_stood = true
			_flung = false
			# A short rest first, or dashing over and over would never leave the player open.
			if _dash_rest <= 0.0: dash_charges = max_dash_charges
			_wall_sliding   = false

	# --- Wall slide ---
	if is_on_wall() and not is_on_floor() and velocity.y > 0 and not _dashing and not _vine:
		velocity.y    = min(velocity.y, WALL_SLIDE_MAX)
		_wall_sliding = true
	elif is_on_floor() or not is_on_wall():
		_wall_sliding = false

	# --- Jump ---
	_jump_buffer = JUMP_BUFFER if Input.is_action_just_pressed("jump") else maxf(_jump_buffer - delta, 0.0)
	if _jump_buffer > 0.0 and _vine:
		_jump_buffer = 0.0
		_leap_off()
	elif _jump_buffer > 0.0 and (_wall_sliding or jumps_remaining > 0):
		_jump_buffer = 0.0
		# A jump cuts a dash short; otherwise the dash would swallow it.
		_dashing = false
		if _wall_sliding:
			velocity.y    = WALL_JUMP_VY
			_facing       = sign(get_wall_normal().x)
			velocity.x    = _facing * WALL_JUMP_VX
			_wall_jump_lock = WALL_JUMP_LOCK
			_flung = false
			_wall_sliding = false
			_stood = false
			jumps_remaining = 1
			Sound.play("wall_jump")
		else:
			Sound.play("jump" if jumps_remaining == 2 else "double_jump")
			if jumps_remaining == 1: _jetpack.fire()
			if _stood: jumped.emit()
			_stood = false
			velocity.y      = JUMP_VELOCITY if jumps_remaining == 2 else JUMP2_VELOCITY
			jumps_remaining -= 1

	# --- Dash ---
	if _dash_rest > 0.0: _dash_rest -= delta
	if _dashing:
		_dash_timer -= delta
		velocity.x   = _dash_dir * DASH_SPEED
		velocity.y   = 0.0
		if _is_void: _step_through()
		if _dash_timer <= 0.0:
			_dashing = false

	# --- Horizontal movement ---
	if _wall_jump_lock > 0.0:
		_wall_jump_lock -= delta
	elif not _dashing:
		var dir = Input.get_axis("move_left", "move_right")
		var spd = SPEED * max(_power_speed_mult, level_speed_mult)
		if dir != 0.0:
			_facing    = sign(dir)
			velocity.x = dir * spd
			_flung = false
		elif not _flung:
			velocity.x = move_toward(velocity.x, 0.0, spd)

	if _vine: _hang(delta)

	# --- Attack cooldown tick ---
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if attack_cooldown <= 0.0 and Input.is_action_pressed("attack"):
		_attack()
	if _swing_timer > 0.0:
		_swing_timer -= delta
		if _swing_timer <= 0.0:
			attack_area.monitoring = false
			_body.modulate = Color.WHITE

	# --- Timers ---
	song_rest = maxf(song_rest - delta, 0.0)
	spell_rest = maxf(spell_rest - delta, 0.0)
	if _is_void and spell_rest <= 0.0 and Input.is_action_pressed("spell"): _cast()
	if _veil_break_timer > 0.0:
		_veil_break_timer -= delta
	if _power_speed_timer > 0.0:
		_power_speed_timer -= delta
		if _power_speed_timer <= 0.0:
			_power_speed_mult = 1.0
	if _power_damage_timer > 0.0:
		_power_damage_timer -= delta
		if _power_damage_timer <= 0.0:
			_power_damage_mult = 1

	if mend_timer > 0.0:
		mend_timer -= delta
		if mend_timer <= 0.0:
			mend_bonus = 0.0

	# --- Misty veil state ---
	misty_veil_active = (_veil_break_timer <= 0.0 and current_weapon == "dagger")

	# --- Look ---
	if invincible_timer > 0.0:
		invincible_timer -= delta
		_body.self_modulate = Color(1, 1, 1, 0.5) if fmod(invincible_timer, 0.2) > 0.1 else Color(1, 1, 1, 1)
	elif _dashing:
		_body.self_modulate = Color(0.5, 0.85, 1.0, 0.72)
	elif misty_veil_active:
		_body.self_modulate = Color(0.75, 0.90, 1.0, 0.50)
	elif _damage_mult() > 1:
		_body.self_modulate = Color(1.0, 0.65, 0.2, 1.0)
	elif _power_speed_timer > 0.0:
		_body.self_modulate = Color(0.4, 1.0, 0.5, 1.0)
	else:
		_body.self_modulate = Color(1, 1, 1, 1)

	if not is_on_floor(): _fall_speed = velocity.y
	move_and_slide()
	if is_on_floor() and _fall_speed > 250.0:
		Burst.at(get_tree(), global_position + Vector2(0, -7), Color(0.6, 0.65, 0.85, 0.7), 7, 80.0)
	if is_on_floor(): _fall_speed = 0.0
	global_position.x = clampf(global_position.x, 14.0, level_width - 14.0)
	_body.scale.x = _facing
	_body.hold(current_weapon)
	_body.animate(delta, velocity, is_on_floor(), _wall_sliding, _dashing, _vine != null)
	if _dashing or _vine or is_on_floor(): _jetpack.stop()
	_jetpack.global_position = _body.pack()

func _unhandled_input(event):
	if event.is_action_pressed("dash"):
		if dash_charges > 0 and not _dashing:
			_start_dash()
	elif event.is_action_pressed("cycle_weapon"):
		if _is_void: _sing()
		else: _cycle_weapon()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _cycle_weapon()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP: _cycle_weapon(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		# Each weapon keeps its own number, whatever order they were found in.
		var first = KEY_KP_1 if event.physical_keycode >= KEY_KP_0 and event.physical_keycode <= KEY_KP_9 else KEY_1
		var number = event.physical_keycode - first
		if number >= 0 and number < WEAPONS.size(): _switch_weapon(WEAPONS.keys()[number])

# On its cloak, for as long as jump is held.
func _is_gliding() -> bool:
	return _is_void and velocity.y > GLIDE_SPEED and not _wall_sliding and Input.is_action_pressed("jump")

# Whoever it dashes through is cut, from behind by then, and gives the dash back. Bosses don't.
func _step_through():
	for foe in get_node("/root/World/Enemies").get_children():
		if foe in _stepped or not foe.has_method("lull"): continue
		var past = (global_position.x - foe.global_position.x) * _dash_dir
		if past < 0.0 or past > 40.0 or absf(foe.global_position.y - global_position.y) > 50.0: continue
		_stepped.append(foe)
		if foe.is_in_group("bosses"):
			foe.take_damage(STEP_DAMAGE / 2 * _damage_mult())
			continue
		foe.take_damage(STEP_DAMAGE * _damage_mult())
		# Apart again, before it can strike back.
		foe.knock_back(-_dash_dir * 260.0)
		invincible_timer = maxf(invincible_timer, 0.5)
		dash_charges = mini(dash_charges + 1, max_dash_charges)

func _sing():
	if song_rest > 0.0: return
	song_rest = SONG_REST
	var song = Song.new()
	song.position = global_position + Vector2(0, -30)
	get_tree().current_scene.add_child(song)

# Three old words, fanned out upwards, that find their own way.
func _cast():
	spell_rest = SPELL_REST
	Sound.play("spell")
	Burst.at(get_tree(), global_position + MUZZLE * Vector2(_facing, 1.0), Rune.GLOW, 8, 120.0)
	for i in 3:
		var rune = Rune.new()
		rune.word = i
		rune.direction = _facing
		rune.angle = deg_to_rad(i * -26.0)
		rune.damage = _damage_mult()
		rune.position = global_position + MUZZLE * Vector2(_facing, 1.0)
		get_tree().current_scene.add_child(rune)

func mend(amount: float):
	health = snappedf(minf(health + amount, GameManager.player_max_health), 0.01)
	get_node("/root/World/HUD").update_health(health)

func show_suit():
	if GameManager.has_set(0): _body.turn_gold()
	if GameManager.has_set(1) and not _trail:
		_trail = Trail.new()
		add_child(_trail)
	if GameManager.has_set(2) and not _footsteps:
		_footsteps = Footsteps.new()
		add_child(_footsteps)
	if GameManager.has_set(3): _sparks = Relics.SETS[3].color
	if GameManager.has_set(4) and not _halo:
		_halo = Halo.new()
		add_child(_halo)

func bounce(force: float):
	Sound.play("bounce")
	_throw_up(force)

func catch_star(force: float):
	Sound.play("star")
	# Never slower than the jump that reached it.
	_throw_up(maxf(force, -velocity.y))
	dash_charges = max_dash_charges

func _throw_up(force: float):
	_release_vine()
	_dashing = false
	_jump_buffer = 0.0
	velocity.y = -force
	jumps_remaining = 2
	_stood = false

func hold_vine(vine: Node2D) -> bool:
	if _vine or _dashing or is_on_floor() or health <= 0: return false
	_vine = vine
	_stood = false
	_wall_jump_lock = 0.0
	_jump_buffer = 0.0
	Sound.play("vine")
	return true

func _hang(delta: float):
	var away = _vine.feet() - global_position
	# Something is in the way of the swing. Further than any catch can be.
	if away.length() > 125.0:
		_release_vine()
		return
	velocity = (away / delta).limit_length(700.0)

func _leap_off():
	var push = _vine.speed()
	_release_vine()
	velocity = Vector2(push.x, JUMP_VELOCITY + minf(push.y, 0.0) * 0.5)
	_flung = true
	# Steering along with a fast swing must not slow it down at once.
	if Input.get_axis("move_left", "move_right") * push.x > 0.0 and absf(push.x) > SPEED: _wall_jump_lock = 0.25
	Sound.play("jump")

func _release_vine():
	_flung = false
	if not _vine: return
	_vine.let_go()
	_vine = null
	jumps_remaining = 1

# Rising air: slows a fall, then carries the player up.
func lift(speed: float, delta: float):
	if _dashing or _vine: return
	if velocity.y > JUMPING_OUT: jumps_remaining = 2
	_stood = false
	if velocity.y > -speed: velocity.y = move_toward(velocity.y, -speed, 3600.0 * delta)

func respawn(point: Vector2):
	_release_vine()
	_dashing = false
	_wall_jump_lock = 0.0
	_jump_buffer = 0.0
	_wall_sliding = false
	jumps_remaining = 2
	dash_charges = max_dash_charges
	_dash_rest = 0.0
	_swing_timer = 0.0
	attack_area.monitoring = false
	_body.stop_swing()
	_body.modulate = Color.WHITE
	_fall_speed = 0.0
	_jetpack.stop()
	velocity = Vector2.ZERO
	global_position = point
	invincible_timer = max(invincible_timer, 1.0)

func flag_heal() -> float:
	return maxf(minf(GameManager.rule("flag") + mend_bonus, GameManager.MAX_FLAG_HEAL), GameManager.rule("flag"))

func add_mending(bonus: float, seconds: float):
	mend_bonus = clampf(mend_bonus + bonus, 0.0, maxf(GameManager.MAX_FLAG_HEAL - GameManager.rule("flag"), 0.0))
	mend_timer = maxf(mend_timer, seconds)

func _damage_mult() -> int:
	return max(_power_damage_mult, level_damage_mult)

func _start_dash():
	_release_vine()
	if _wall_sliding:
		_facing = signf(get_wall_normal().x)
		_wall_sliding = false
	_dashing       = true
	_dash_dir      = _facing
	_dash_timer    = DASH_DURATION
	_dash_rest     = DASH_DURATION + DASH_REST
	dash_charges  -= 1
	_stepped.clear()
	Sound.play("dash")
	invincible_timer = max(invincible_timer, DASH_DURATION + 0.05)

func _cycle_weapon(step: int = 1):
	var idx = owned_weapons.find(current_weapon)
	_switch_weapon(owned_weapons[posmod(idx + step, owned_weapons.size())])

func _switch_weapon(id: String):
	if id == current_weapon or id not in owned_weapons: return
	current_weapon = id
	Sound.play("menu")
	_notify_hud_weapon(false)

func collect_weapon(weapon_id: String):
	if weapon_id not in owned_weapons:
		owned_weapons.append(weapon_id)
	current_weapon = weapon_id
	Sound.play("weapon")
	_notify_hud_weapon(true)

func _notify_hud_weapon(just_picked_up: bool):
	var hud = get_node_or_null("/root/World/HUD")
	if not hud: return
	var w = WEAPONS.get(current_weapon, {})
	hud.update_weapon(w.get("name", ""), w.get("desc", ""), just_picked_up)

func _attack():
	var weapon = WEAPONS.get(current_weapon, {})
	if weapon.is_empty(): return
	attack_cooldown = weapon["cooldown"]
	# Any attack shows the player, so swapping back to the dagger can't hide a shot.
	_veil_break_timer = 0.5
	misty_veil_active = false
	if _sparks: Burst.at(get_tree(), global_position + Vector2(_facing * 34.0, -30), _sparks, 9, 150.0)
	if weapon["type"] == "melee":
		_melee_attack(weapon)
	else:
		_projectile_attack(weapon)

func _melee_attack(weapon: Dictionary):
	Sound.play("swing" if current_weapon == "dagger" else "heavy_swing")
	var shape = RectangleShape2D.new()
	shape.size = weapon["hitbox_size"]
	attack_collision.shape = shape
	# From just above the floor up, however tall.
	attack_area.position   = Vector2(weapon["hitbox_offset"] * _facing, -9.0 - weapon["hitbox_size"].y / 2.0)
	_body.modulate = weapon["color_flash"]
	_body.swing(weapon["active_time"] * 1.6)
	attack_area.monitoring = true
	_swing_weapon = weapon
	_swing_timer  = weapon["active_time"]

	var slash = Slash.new()
	slash.position = Vector2(4.0 * _facing, -32)
	slash.setup(weapon["hitbox_offset"] + weapon["hitbox_size"].x / 2.0, weapon["active_time"], weapon["color_flash"], _facing)
	add_child(slash)

func _projectile_attack(weapon: Dictionary):
	_body.kick()
	Sound.play(current_weapon)
	for angle in weapon.get("angles", [0.0]):
		var proj = Projectile.new()
		proj.speed       = weapon["proj_speed"]
		proj.direction   = _facing
		proj.angle       = deg_to_rad(angle)
		proj.damage      = weapon["damage"] * _damage_mult()
		proj.proj_color  = weapon["proj_color"]
		proj.proj_size   = weapon["proj_size"]
		proj.life        = weapon.get("proj_life", proj.life)
		proj.pierce      = weapon.get("pierce", false)
		proj.from_player = true
		proj.position    = global_position + MUZZLE * Vector2(_facing, 1.0)
		get_tree().current_scene.add_child(proj)

func _on_attack_hit(body):
	body.take_damage(_swing_weapon["damage"] * _damage_mult())
	if _swing_weapon.has("knockback"):
		body.knock_back(_facing * _swing_weapon["knockback"])

func _on_attack_area_hit(area):
	if area.has_method("deflect"):
		area.deflect()

func take_damage(amount: int, source: String = ""):
	if invincible_timer > 0.0 or health <= 0: return
	if GameManager.plates > 0:
		_break_plate()
		return
	health = snappedf(health - amount * GameManager.rule("hurt"), 0.01)
	last_hit = source
	if health <= 0 and seed_ready:
		_use_seed()
	else:
		if health > 0: GameManager.note_damage(health)
		invincible_timer = 1.2
		Sound.play("hurt" if health > 0 else "die")
	var cam = get_node_or_null("/root/World/Camera2D")
	if cam: cam.shake(7.0)
	var hud = get_node_or_null("/root/World/HUD")
	if hud: hud.update_health(health)
	if health <= 0:
		died.emit()

func _break_plate():
	GameManager.break_plate()
	invincible_timer = 1.2
	Sound.play("blocked")
	Burst.at(get_tree(), global_position + Vector2(0, -32), Color(0.8, 0.7, 1.0), 24, 220.0)
	var cam = get_node_or_null("/root/World/Camera2D")
	if cam: cam.shake(4.0)

func _use_seed():
	seed_ready = false
	health = snappedf(GameManager.player_max_health * 0.5, 0.01)
	GameManager.spend_seed(health)
	invincible_timer = 2.0
	Sound.play("bloom")
	Burst.at(get_tree(), global_position + Vector2(0, -32), Color(0.5, 1.0, 0.6), 40, 260.0)
	PlayLog.add("heartseed", global_position.x, last_hit)
	var hud = get_node_or_null("/root/World/HUD")
	if hud: hud.show_message("THE HEARTSEED BURNS IN YOUR PLACE", Color(0.6, 1.0, 0.65))
