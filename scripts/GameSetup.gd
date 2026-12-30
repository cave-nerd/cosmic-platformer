extends Node2D

const Art = preload("res://scripts/Art.gd")
const Bud = preload("res://scripts/Bud.gd")
const GardenGate = preload("res://scripts/GardenGate.gd")
const Heartseed = preload("res://scripts/Heartseed.gd")
const Lantern = preload("res://scripts/Lantern.gd")
const LoreStone = preload("res://scripts/LoreStone.gd")
const LostLight = preload("res://scripts/LostLight.gd")
const Oru = preload("res://scripts/Oru.gd")
const Backdrop = preload("res://scripts/Backdrop.gd")
const Relic = preload("res://scripts/Relic.gd")
const Checkpoint = preload("res://scripts/Checkpoint.gd")
const HandmadeLevels = preload("res://scripts/HandmadeLevels.gd")
const Hint = preload("res://scripts/Hint.gd")
const LevelBuilder = preload("res://scripts/LevelBuilder.gd")
const LevelPlan = preload("res://scripts/LevelPlan.gd")
const Orb = preload("res://scripts/Orb.gd")
const PauseMenu = preload("res://scripts/PauseMenu.gd")
const Projectile = preload("res://scripts/Projectile.gd")
const Ending = preload("res://scripts/Ending.gd")
const TheVoid = preload("res://scripts/TheVoid.gd")

var plan: LevelPlan
# For waking every lantern in a dark level.
const LANTERN_ORBS = 7
const LEVEL_1_RELIC = Vector2(300, 20)
const LEVEL_1_STONE = Vector2(3555, 468)

# The level start, then one spot on each later stretch of solid ground.
var spots: Array[Vector2] = [Vector2(200, 350), Vector2(1500, 458), Vector2(2000, 458), Vector2(2740, 458)]
var _player: Node2D
var _gate: Node2D
var _buds: Array = []
var _in_garden: bool = false
var _hud: Node
# Everything that can be taken or beaten, as [node, place].
var _things: Array = []

func _ready():
	var root = get_parent()
	_player = root.get_node("Player")
	_hud = root.get_node("HUD")
	_in_garden = GameManager.visit == "inside"
	var level = HandmadeLevels.GARDEN if _in_garden else GameManager.current_level
	var theme = GameManager.get_zone_theme()
	var width = 3800.0

	_setup_player(root)
	_setup_hud(root, level, theme)
	if level == 1:
		_setup_static_platforms(root)
		_setup_moving_platforms(root)
		_setup_enemies(root)
		_setup_orbs(root)
		if not GameManager.plays_void(): _setup_weapon_pickups(root)
		_setup_hazards(root)
		_setup_power_ups(root)
		root.get_node("LevelExit").position = Vector2(3720, 468)
	else:
		plan = LevelPlan.new(level)
		width = plan.width
		spots = plan.respawns
		LevelBuilder.new().build(root, plan, theme, "" if _in_garden else _next_weapon(level))
		root.get_node("LevelExit").position = plan.exit_spot
	# The last level has no way on but the one the player chooses.
	if level == GameManager.LAST_LEVEL:
		root.get_node("LevelExit").queue_free()
		root.get_node("Enemies/Boss").sat_down.connect(_on_void_sat_down)
	# A run saved before a level was redesigned can point past its last flag.
	GameManager.checkpoint = mini(GameManager.checkpoint, spots.size() - 1)
	_setup_bounds(root, theme, width)
	_player.died.connect(_on_player_died)
	if not _in_garden:
		_clear_passed(root)
		if GameManager.mode == "adventure": _setup_checkpoints()
	add_child(PauseMenu.new())
	var backdrop = Backdrop.new()
	if _in_garden: backdrop.setup_garden(spots[0].y)
	else: backdrop.setup(level, theme, spots[0].y)
	add_child(backdrop)
	_setup_relic(plan.relic if plan else LEVEL_1_RELIC)
	for spot in (plan.stones if plan else [LEVEL_1_STONE]):
		var stone = LoreStone.new()
		stone.position = spot
		stone.z_index = -1
		root.get_node("Platforms").add_child(stone)
	if plan: _setup_sowers(root)
	if GameManager.heartseed: _add_seed()
	_show_hints(_level_1_hints() if level == 1 else plan.hints)
	if plan and plan.dark: _setup_dark(root, backdrop)
	if GameManager.watch:
		_hud.show_message("THE LONG WATCH\n%d of %d" % [level / GameManager.WATCH_STEP, GameManager.LAST_LEVEL / GameManager.WATCH_STEP], Color(0.85, 0.9, 1.0))
	elif GameManager.checkpoint == 0 and level in HandmadeLevels.NAMES:
		_hud.show_message(HandmadeLevels.NAMES[level].to_upper(), Color(0.85, 0.9, 1.0))
	if _in_garden:
		Sound.music("garden")
		PlayLog.add("garden")
		return
	Sound.music("zone%d" % GameManager.get_zone())
	var came_back = GameManager.visit == "back"
	GameManager.visit = ""
	if came_back: return
	PlayLog.add("start", _player.position.x, "checkpoint %d" % GameManager.checkpoint)

func _setup_dark(root, backdrop):
	for canvas in [[self, Color(0.17, 0.18, 0.32)], [backdrop, Color(0.4, 0.4, 0.55)]]:
		var shade = CanvasModulate.new()
		shade.color = canvas[1]
		canvas[0].add_child(shade)
	var glow = Lantern.light(230.0, Color(0.75, 0.85, 1.0), 0.75)
	glow.position.y = -30.0
	_player.add_child(glow)
	for foe in root.get_node("Enemies").get_children():
		var eyes = Lantern.light(85.0, Color(1.0, 0.45, 0.4), 0.9)
		eyes.position.y = -22.0
		foe.add_child(eyes)
	var lanterns = []
	for i in plan.lanterns.size():
		var lantern = Lantern.new()
		lantern.position = plan.lanterns[i]
		lantern.z_index = -1
		add_child(lantern)
		lantern.setup(_player, i in GameManager.lit_lanterns)
		lantern.woken.connect(func(): GameManager.lit_lanterns.append(i))
		lantern.woken.connect(_on_lantern.bind(lantern, lanterns))
		lanterns.append(lantern)
	for node in get_children() + root.get_node("Hazards").get_children().filter(func(n): return not n is StaticBody2D): _keep_bright(node)
	for piece in plan.path + plan.ledges:
		if piece.get("kind") in ["blossom", "vine", "forged", "star", "turn"]: _keep_bright(piece.node)
	for item in plan.anvils: _keep_bright(item.node)
	# The portal builds itself after this.
	_keep_bright.call_deferred(root.get_node("LevelExit"))
	for group in ["Collectibles", "PowerUps", "WeaponPickups"]:
		for node in root.get_node(group).get_children(): _keep_bright(node)
		root.get_node(group).child_entered_tree.connect(_keep_bright, CONNECT_DEFERRED)
	# Shots and sparks.
	root.child_entered_tree.connect(_keep_bright, CONNECT_DEFERRED)

func _keep_bright(node: Node):
	if not is_instance_valid(node) or node is CanvasLayer: return
	if node is CanvasItem and not node is Light2D:
		node.material = CanvasItemMaterial.new()
		node.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for child in node.get_children(): _keep_bright(child)

func _on_lantern(lantern: Node2D, lanterns: Array):
	var left = lanterns.filter(func(l): return not l.lit).size()
	if left > 0: return
	for i in LANTERN_ORBS:
		var orb = Orb.new()
		orb.position = lantern.position + Vector2((i - (LANTERN_ORBS - 1) / 2.0) * 32.0, -105.0)
		get_node("/root/World/Collectibles").add_child(orb)
	Sound.play("bloom")
	PlayLog.add("lanterns", lantern.position.x)
	_hud.show_message("EVERY LANTERN BURNS\nThe dark gives something back", Color(1.0, 0.9, 0.6))

func _setup_sowers(root):
	for i in plan.buds.size():
		var bud = Bud.new()
		bud.setup(i)
		bud.position = plan.buds[i]
		add_child(bud)
		_buds.append(bud)
		if GameManager.heartseed: bud.set_awake(true)
		bud.struck.connect(_on_bud_struck.bind(bud))
	if plan.gate != Vector2.ZERO:
		_gate = GardenGate.new()
		_gate.position = plan.gate
		_gate.entered.connect(_leave_garden if _in_garden else _enter_garden)
		add_child(_gate)
	if not _in_garden: return
	root.get_node("LevelExit").queue_free()
	GameManager.find_garden()
	var lights = []
	for i in plan.lights.size():
		var light = LostLight.new()
		light.number = i
		light.position = plan.lights[i]
		add_child(light)
		lights.append(light)
		light.found.connect(func():
			var count = lights.filter(func(l): return l.leader != null).size()
			_hud.show_message("A LOST LIGHT FOLLOWS YOU\n%d of 3" % count, Color(1.0, 0.95, 0.6)))
	var oru = Oru.new()
	oru.position = plan.oru
	oru.setup(_player, lights)
	oru.gift_given.connect(_on_gift)
	add_child(oru)

func _on_bud_struck(bud):
	var expected = _buds.filter(func(b): return b.awake).size() - 1
	if bud.order != expected:
		for other in _buds: other.set_awake(false)
		Sound.play("deny")
		_hud.show_message("The buds fall asleep again", Color(0.7, 0.85, 0.75))
		return
	Sound.play(["bud_low", "bud_middle", "bud_high"][bud.order])
	if bud.order == _buds.size() - 1:
		_gate.open()
		PlayLog.add("gate", _player.position.x)
		_hud.show_message("SOMETHING BLOOMS HIGH ABOVE", Color(0.6, 1.0, 0.7))

func _enter_garden():
	_note_taken()
	_carry_player_over()
	GameManager.flag_before_garden = GameManager.checkpoint
	GameManager.checkpoint = 0
	GameManager.visit = "inside"
	get_tree().reload_current_scene.call_deferred()

func _leave_garden():
	_carry_player_over()
	_set_way_back()
	GameManager.visit = "back"
	get_tree().reload_current_scene.call_deferred()

# Back to level 7 on the first solid ground past the gate, or at a later flag if one was reached.
func _set_way_back():
	GameManager.checkpoint = maxi(GameManager.flag_before_garden, 2)

func _carry_player_over():
	GameManager.player_health = _player.health
	GameManager.owned_weapons = _player.owned_weapons.duplicate()

func _on_gift():
	GameManager.heartseed = true
	GameManager.seed_spent = false
	_carry_player_over()
	_set_way_back()
	# Rogue only saves between levels.
	if GameManager.mode == "adventure": GameManager.save_run()
	_add_seed()
	_gate.open()
	PlayLog.add("gift")
	_hud.show_message("HEARTSEED\nOnce per level, it saves you from a killing blow", Color(0.6, 1.0, 0.65))

func _add_seed():
	_player.seed_ready = not GameManager.seed_spent
	var seed_node = Heartseed.new()
	seed_node.setup(_player)
	add_child(seed_node)

func _setup_relic(spot: Vector2):
	if spot == Vector2.ZERO or GameManager.current_level in GameManager.relics: return
	var relic = Relic.new()
	relic.position = spot
	add_child(relic)

func _level_1_hints() -> Array:
	if GameManager.plays_void(): return [
		["{move} to move, {jump} to jump, twice for higher\nHold {jump} while falling to glide on your cloak", Vector2(290, 250)],
		["{dash} goes straight through them\nWhoever you pass is cut, and gives the dash back", Vector2(560, 85)],
		["{hum} hums. Whoever hears it falls asleep\nand their shots go out", Vector2(860, 150)],
		["Strike the sleeping: it hurts them twice as much\nand the last blow mends you a little", Vector2(1240, 200)],
		["{spell} speaks three old words\nThey find whoever is awake", Vector2(2025, 250)],
		["The stones still remember\nwho walked here\nbefore the dark", LEVEL_1_STONE + Vector2(0, -95), true],
	]
	var hints = [
		["{move} to move, {jump} to jump\nPress {jump} again in the air to jump higher\n{attack} to attack", Vector2(290, 250)],
		["Enemies can't see you while\nyou hold the dagger. Walk straight past!\nStriking shows you for a moment", Vector2(490, 85)],
		["{dash} dashes, even over a gap\nNothing can hurt you while you dash", Vector2(860, 150)],
		["Fell short? Hold towards a wall\nand press {jump} to kick off it", Vector2(1080, 370)],
		["{swap} swaps weapons", Vector2(1240, 200)],
		["Green pads launch you\nCracked planks fall soon after you land", Vector2(660, 325)],
		["The stones still remember\nwho walked here\nbefore the dark", LEVEL_1_STONE + Vector2(0, -95), true],
		["Collect orbs to spend in the shop\nafter the portal", Vector2(3400, 290)],
	]
	if GameManager.mode == "adventure":
		hints.append(["Flags save your place\nand heal you a little", spots[1] + Vector2(0, -150)])
	return hints

func _show_hints(hints: Array):
	for item in hints:
		var hint = Hint.new()
		hint.setup(item[0], item[1], _player, Hint.CARVED if item.size() > 2 else Hint.PLAIN)
		add_child(hint)

func _setup_checkpoints():
	var reached = GameManager.checkpoint
	for i in range(1, spots.size()):
		var flag = Checkpoint.new()
		flag.position = spots[i] + Vector2(0, 10)
		flag.lit = i <= reached
		if plan: flag.reach = plan.flag_reach
		flag.reached.connect(_on_checkpoint.bind(i))
		add_child(flag)

func _clear_passed(root):
	var reached = GameManager.checkpoint
	for group in ["Enemies", "Collectibles", "PowerUps", "WeaponPickups"]:
		for item in root.get_node(group).get_children():
			if item.is_queued_for_deletion(): continue
			var place = Vector2i(item.position)
			_things.append([item, place])
			if place in GameManager.taken or reached > 0 and item.position.x < spots[reached].x: item.queue_free()

func _note_taken():
	GameManager.taken = _things.filter(func(thing): return not is_instance_valid(thing[0]) or thing[0].is_queued_for_deletion()).map(func(thing): return thing[1])

func _on_checkpoint(index: int):
	if index <= GameManager.checkpoint: return
	GameManager.checkpoint = index
	_note_taken()
	var share = _player.flag_heal()
	_set_health(_player.health + share * GameManager.player_max_health)
	GameManager.player_health = _player.health
	GameManager.owned_weapons = _player.owned_weapons.duplicate()
	GameManager.save_run()
	Sound.play("checkpoint")
	PlayLog.add("checkpoint", _player.position.x, "health %s" % _player.health)
	_hud.show_message("CHECKPOINT\n+%d%% health" % roundi(share * 100.0), Color(0.4, 1.0, 0.8))

func _set_health(amount: float):
	_player.health = snappedf(minf(amount, GameManager.player_max_health), 0.01)
	_hud.update_health(_player.health)

func _end_watch():
	GameManager.watch_time += PlayLog.seconds
	PlayLog.add("watch", _player.position.x, GameManager.clock(GameManager.watch_time))
	var best = GameManager.finish_watch()
	_player.invincible_timer = 99.0
	Sound.music("home")
	_hud.show_message("THE WATCH IS OVER\n%s%s" % [GameManager.clock(GameManager.watch_time), ", your best yet" if best else ""], Color(1.0, 0.9, 0.6), 4.5)
	get_tree().create_timer(6.0, false).timeout.connect(_leave_watch)

func _leave_watch():
	get_tree().change_scene_to_file.call_deferred("res://scenes/Title.tscn")

func _on_void_sat_down(spot: Vector2):
	if GameManager.watch:
		_end_watch()
		return
	Sound.hush()
	var the_void = TheVoid.new()
	the_void.position = spot
	the_void.setup(_player)
	the_void.ended.connect(_end_game)
	get_parent().add_child.call_deferred(the_void)

func _end_game(ending: String):
	PlayLog.add("ending", _player.position.x, ending)
	GameManager.finish_run(ending)
	var last_scene = Ending.new()
	last_scene.setup(ending)
	# Only an adventure can come back to its last flag.
	if GameManager.practice or GameManager.mode == "rogue": GameManager.reset()
	get_tree().current_scene.add_child.call_deferred(last_scene)

func _on_player_died():
	GameManager.note_death()
	PlayLog.add("death", _player.position.x, _player.last_hit)
	if GameManager.mode == "adventure":
		_return_to_checkpoint.call_deferred()
	else:
		if GameManager.watch: GameManager.start_watch()
		else: GameManager.reset()
		get_tree().reload_current_scene.call_deferred()

func _return_to_checkpoint():
	for node in get_parent().get_children():
		if node is Projectile: node.queue_free()
	_set_health(maxf(GameManager.player_health, GameManager.rule("back") * GameManager.player_max_health))
	_player.respawn(spots[GameManager.checkpoint])
	# After the player has moved, so a boss knows whether to go back to sleep.
	for boss in get_tree().get_nodes_in_group("bosses"): boss.restart()
	_player.invincible_timer = 2.0
	_hud.show_message("BACK TO THE LAST CHECKPOINT" if GameManager.checkpoint > 0 else "BACK TO THE START", Color(1.0, 0.6, 0.6))

func _next_weapon(level: int) -> String:
	if GameManager.plays_void(): return ""
	for id in GameManager.WEAPON_LEVELS:
		if level >= GameManager.WEAPON_LEVELS[id] and id not in GameManager.owned_weapons:
			return id
	return ""

func _setup_bounds(root, theme: Dictionary, width: float):
	root.get_node("Background").hide()
	var top = plan.top if plan else -200.0
	var reach = plan.flag_reach if plan else 900.0

	_player.level_width = width
	_player.position = spots[GameManager.checkpoint]
	root.get_node("DeathZone").configure.call_deferred(width, spots, reach)

	var cam = root.get_node("Camera2D")
	cam.limit_left = 0; cam.limit_right = int(width)
	cam.limit_top = int(top); cam.limit_bottom = 600
	cam.position = _player.position
	cam.reset_smoothing.call_deferred()

func _setup_player(root):
	var p = root.get_node_or_null("Player")
	if not p: return

	# Find CollisionShape2D by type to be safe
	var col: CollisionShape2D = null
	for child in p.get_children():
		if child is CollisionShape2D:
			col = child
			break
	if col:
		var sh = CapsuleShape2D.new()
		sh.radius = 14
		sh.height = 56
		col.shape = sh
		col.position = Vector2(0, -35)

	p.health = GameManager.player_health
	p.owned_weapons = GameManager.owned_weapons.duplicate()
	p.max_dash_charges = GameManager.max_dash_charges
	p.dash_charges = p.max_dash_charges
	p.level_speed_mult = GameManager.next_speed_mult
	p.level_damage_mult = GameManager.next_damage_mult
	p.current_weapon = p.owned_weapons[0]
	p._notify_hud_weapon.call_deferred(false)

# Find the first ColorRect and CollisionShape2D children of a node by type,
# then set up the platform visual and collision — safe regardless of child order.
func _plat(path: String, root, w: float, h: float, art: CanvasItem):
	var node = root.get_node_or_null(path)
	if not node: return

	var vis: ColorRect = null
	var col: CollisionShape2D = null
	for child in node.get_children():
		if child is ColorRect and vis == null:
			vis = child
		elif child is CollisionShape2D and col == null:
			col = child

	if vis:
		vis.hide()
	art.position.y += -h
	node.add_child(art)

	if col:
		var rect = RectangleShape2D.new()
		rect.size = Vector2(w, h)
		col.shape = rect
		col.position = Vector2(0, -h / 2.0)

func _setup_static_platforms(root):
	for g in [["Ground", 720.0], ["GroundB", 500.0], ["GroundC", 600.0], ["GroundD", 1100.0]]:
		_plat("Platforms/" + g[0], root, g[1], 32, Art.tiles(Art.GROUND, g[1], 64.0, 3))

	for c in [
		["Platform1", 180.0, 20.0], ["Platform2", 160.0, 20.0], ["Platform3", 140.0, 20.0],
		["Platform4", 160.0, 20.0], ["Z1_High", 100.0, 16.0], ["Z3_Step1", 130.0, 16.0],
		["Z3_Step2", 110.0, 16.0], ["Z3_Peak", 90.0, 16.0], ["Z3_Descent", 110.0, 16.0],
	]:
		_plat("Platforms/" + c[0], root, c[1], c[2], Art.tiles(Art.CRYSTAL, c[1], 32.0))

	for i in [["Z4_Isle1", 120.0], ["Z4_Isle2", 95.0], ["Z4_Isle3", 115.0]]:
		_plat("Platforms/" + i[0], root, i[1], 18, Art.isle(i[1]))

	for f in [["Z5_Gate", 150.0], ["Z5_Throne", 120.0], ["Z5_Final", 200.0]]:
		_plat("Platforms/" + f[0], root, f[1], 20, Art.tiles(Art.SANCTUM, f[1], 34.0))

func _mover(path_name: String, root, tx: float, ty: float, sp: float, ph: float):
	var node = root.get_node_or_null("Platforms/" + path_name)
	if node and node.has_method("configure"):
		node.configure(Vector2(tx, ty), sp, ph)

func _setup_moving_platforms(root):
	_mover("VoidBridge1",  root,   0, -70, 0.70, 0.0)
	_mover("VoidBridge2",  root,  45,   0, 1.00, 1.6)
	_mover("SpireLift1",   root,   0,-105, 0.50, 0.0)
	_mover("SpireLift2",   root, 100,   0, 0.90, 0.8)
	_mover("ChasmHop1",    root, 130,   0, 1.10, 0.0)
	_mover("RiftDrift1",   root,  80,   0, 0.90, 0.0)
	_mover("RiftDrift2",   root,   0,-100, 0.80, 2.2)
	_mover("SanctumFloat", root, 180, -80, 0.60, 0.0)

func _setup_enemies(root):
	for foe in root.get_node("Enemies").get_children():
		if foe.has_method("activate"): continue
		foe._speed = 55.0
		foe.health = GameManager.foe_health(foe.health)
	for name in ["Boss", "MiniBoss"]:
		root.get_node("Enemies/" + name).queue_free()

func _setup_orbs(root):
	var parent = root.get_node("Collectibles")
	for marker in parent.get_children():
		var orb = Orb.new()
		orb.position = marker.position
		marker.queue_free()
		parent.add_child(orb)

func _setup_weapon_pickups(root):
	var pg = root.get_node_or_null("WeaponPickups/PulseGunPickup")
	if pg and pg.has_method("setup"): pg.setup("pulse_gun")
	var vb = root.get_node_or_null("WeaponPickups/VoidBladePickup")
	if vb and vb.has_method("setup"): vb.setup("void_blade")

func _setup_hazards(root):
	# The first pad stands over the pit, so give it something to stand on.
	var post = Art.tiles(Art.GROUND, 64.0, 64.0, 3)
	post.position += Vector2(745, 477)
	post.modulate = Color(GameManager.get_zone_theme()["plat"] * 0.75, 1.0)
	post.z_index = LevelBuilder.BEHIND
	root.get_node("Platforms").add_child(post)
	var planks = {"CrumbPlat1": 100.0, "CrumbPlat2": 120.0, "CrumbPlat3": 80.0, "CrumbPlat4": 120.0}
	for name in planks:
		var cp = root.get_node_or_null("Hazards/" + name)
		if cp and cp.has_method("configure"):
			cp.configure(planks[name], 14.0, Color(0.45, 0.35, 0.55))

	var spike_cfgs = [
		["Spike3", 100.0, 12.0],
		["Spike4", 80.0,  12.0, "up"],
	]
	for cfg in spike_cfgs:
		var spike = root.get_node_or_null("Hazards/" + cfg[0])
		if spike and spike.has_method("configure"):
			spike.configure(cfg[1], cfg[2])

	for name in ["Bounce1", "Bounce2", "Bounce3"]:
		var bp = root.get_node_or_null("Hazards/" + name)
		if bp and bp.has_method("configure"):
			bp.configure(60.0 if name != "Bounce2" else 75.0, 880.0)

func _setup_power_ups(root):
	var configs = [
		["PowerUp1", "speed_boost"],
		["PowerUp2", "shield"],
		["PowerUp3", "damage_boost"],
		["PowerUp4", "speed_boost"],
	]
	for cfg in configs:
		var pu = root.get_node_or_null("PowerUps/" + cfg[0])
		if pu and pu.has_method("setup"):
			pu.setup(cfg[1])

func _setup_hud(root, level: int, theme: Dictionary):
	var hl = root.get_node_or_null("HUD/HealthLabel")
	if hl:
		root.get_node("HUD").update_health(root.get_node("Player").health)
		hl.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
		hl.position = Vector2(20, 20)
	var ol = root.get_node_or_null("HUD/OrbLabel")
	if ol:
		_hud.show_orbs()
		ol.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
		ol.position = Vector2(20, 50)
	var wl = root.get_node_or_null("HUD/WeaponLabel")
	if wl:
		wl.text = "[Dagger]"
		wl.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
		wl.position = Vector2(20, 80)
	var pl = root.get_node_or_null("HUD/PickupLabel")
	if pl:
		pl.text = ""; pl.modulate.a = 0.0
		pl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
		pl.size = Vector2(1152, 60); pl.position = Vector2(0, 200)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ll = root.get_node_or_null("HUD/LevelLabel")
	if ll:
		ll.text = HandmadeLevels.NAMES[level] if _in_garden else "Level %d  %s" % [level, HandmadeLevels.NAMES.get(level, theme["name"])]
		ll.add_theme_color_override("font_color", Color(0.7, 0.7, 1.0))
		ll.position = Vector2(20, 110)
	var bbn = root.get_node_or_null("HUD/BossBarBG")
	if bbn:
		bbn.color = Color(0.1, 0.0, 0.0); bbn.size = Vector2(304, 18)
		bbn.position = Vector2(424, 20); bbn.visible = false
	var bbf = root.get_node_or_null("HUD/BossBarFG")
	if bbf:
		bbf.color = Color(1.0, 0.1, 0.1); bbf.size = Vector2(300, 14)
		bbf.position = Vector2(426, 22); bbf.visible = false
	var bnl = root.get_node_or_null("HUD/BossNameLabel")
	if bnl:
		bnl.text = ""; bnl.visible = false
		bnl.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
		bnl.position = Vector2(424, 42)
