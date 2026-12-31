extends SceneTree
# Run with: tests/run.sh, or a few tests: godot --headless --path . --fixed-fps 60 -s tests/run.gd -- shop modes

const Bot = preload("res://tests/bot.gd")
const Checkpoint = preload("res://scripts/Checkpoint.gd")
const LevelPlan = preload("res://scripts/LevelPlan.gd")
const Relics = preload("res://scripts/Relics.gd")
const Vine = preload("res://scripts/Vine.gd")
const LoreStone = preload("res://scripts/LoreStone.gd")

const TESTS = ["melee", "shop", "rogue_death", "checkpoints", "healing", "resume", "boss_retry", "modes", "veil", "patrol", "shots", "hazards", "crumble", "movement", "bosses", "weapons", "saving", "pause", "options", "practice", "hints", "play_log", "sounds", "handmade", "falls", "relics", "seeds", "chimes", "keepsakes", "letters", "relic_stories", "belt", "anvil", "star", "turning_sky", "the_void", "endings", "intro", "scenes", "finales", "runs", "old_saves", "easing", "tenth", "as_void", "void_skills", "void_runs", "title_fits", "watch", "blossom", "vine", "wisp", "hopper", "crusher", "slam", "attack_input", "pads", "dash_jump", "pad_start", "orphans", "respawn_state", "boss_timers", "backtrack", "no_repeats", "garden_repeats", "draw_order", "still_scenery", "plates", "boss_names", "backstab", "dash_charges", "window", "garden_way_in", "garden_climbs", "garden_gift", "heartseed", "garden_quit", "garden_rogue", "garden_flags", "seed_quit", "dialogue", "mushroom", "deflect_once", "garden_log", "stones", "practice_victory", "shop_pace", "boss_phases", "level_1_calm", "level_1_layout", "level_1_routes", "veil_swap", "foes_and_spikes", "wall_dash", "crumble_return", "f11", "boss_sleep", "low_shots", "muzzle", "blade_reach", "jetpack", "dash_rest", "exit_death", "boss_resume", "jump_buffer", "dash_pips", "weapon_keys", "rogue_best", "extras", "wisp_dart", "crushed_foes", "crusher_lure", "wisp_aim", "wisp_bounce", "safe_saves", "log_reader", "embers", "throne_flower", "pad_menus", "shop_keys", "shop_walk", "shop_fits", "rogue_quit", "arenas", "updraft", "lanterns", "wisp_health", "legs", "in_hand", "boss_elements", "boss_shots", "prompts", "plans", "ferries", "difficulty", "difficulty_title", "carry", "carry_on", "shield_share", "levels_0", "levels_1", "levels_2", "levels_3", "levels_4", "levels_5", "victory"]

var gm: Node
var settings: Node
var play_log: Node
var world: Node
var player: Node
var checks := 0
var failures := 0

func check(ok: bool, what: String):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL  ", what)

func frames(n: int):
	for i in n: await physics_frame

func load_level(level: int):
	paused = false
	gm.current_level = level
	change_scene_to_file("res://scenes/World.tscn")
	await frames(4)
	world = current_scene
	player = world.get_node("Player")

# All but the boss.
func clear_foes():
	for e in world.get_node("Enemies").get_children():
		if not e.is_in_group("bosses"): e.queue_free()
	await frames(2)

func clear_enemies():
	for e in world.get_node("Enemies").get_children(): e.queue_free()
	await frames(2)

func put(node: Node2D, x: float, y: float):
	node.global_position = Vector2(x, y)
	node.velocity = Vector2.ZERO
	await frames(3)

func go_to_exit():
	await put(player, world.get_node("LevelExit").position.x, 460)
	await frames(35)

func press(code: Key):
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)

func _initialize():
	await process_frame
	gm = root.get_node("GameManager")
	gm.save_files = {"adventure": "user://test_adventure_%d.cfg" % OS.get_process_id(), "rogue": "user://test_rogue_%d.cfg" % OS.get_process_id(),
		"practice": "user://test_practice_%d.cfg" % OS.get_process_id()}
	gm.relic_file = "user://test_relics_%d.cfg" % OS.get_process_id()
	gm.relics = []
	gm.garden_found = false
	gm.intro_seen = true
	gm.best_rogue_level = 0
	settings = root.get_node("Settings")
	settings.file = "user://test_settings_%d.cfg" % OS.get_process_id()
	play_log = root.get_node("PlayLog")
	play_log.file = "user://test_log_%d.csv" % OS.get_process_id()
	var chosen = OS.get_cmdline_user_args()
	for test in (chosen if chosen else TESTS):
		erase_runs()
		await load_level(1)
		await call("test_" + test)
		print("done  ", test)
	erase_runs()
	for file in [settings.file, play_log.file, gm.relic_file, gm.save_files.practice]: DirAccess.remove_absolute(file)
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func erase_runs():
	gm.practice = false
	for key in ["story", "light", "hard", "normal"]:
		for mode in ["rogue", "adventure"]:
			gm.mode = mode
			gm.difficulty = key
			gm.reset()
	gm.beaten = {"adventure": [], "rogue": []}
	gm.tenth_seen = false
	gm.watch_seen = false
	gm.watch = false
	gm.watch_best = {}
	settings.values.difficulty = "normal"
	settings.values.as_void = false

func test_melee():
	await clear_enemies()
	await put(player, 200, 470)
	player.collect_weapon("void_blade")
	player._attack()
	await frames(20)
	check(player.health == 3, "void blade must not hurt its owner")

	await load_level(1)
	var foe = world.get_node("Enemies/Enemy3")
	await put(player, 1150, 470)
	await put(foe, 1195, 470)
	player.invincible_timer = 99.0
	player._facing = 1.0
	player.current_weapon = "void_blade"
	foe.health = 5
	var x = foe.global_position.x
	player._attack()
	await frames(8)
	check(foe.health == 3, "void blade does 2 damage once per swing, health is %d" % foe.health)
	check(foe.global_position.x > x + 10, "void blade knocks back")
	foe.health = 1
	var orbs = world.get_node("Collectibles").get_child_count()
	foe.take_damage(1)
	await frames(3)
	check(world.get_node("Collectibles").get_child_count() == orbs + 1, "enemy drops an orb")

func test_shop():
	gm.orb_count = 0
	await put(player, 3720, 470)
	await frames(35)
	check(paused, "shop pauses the game")
	gm.orb_count = 40
	for k in [KEY_1, KEY_2, KEY_2, KEY_3, KEY_4]: await press(k)
	check(gm.orb_count == 4, "charged 36, once per upgrade, %d orbs left" % gm.orb_count)
	await press(KEY_ENTER)
	await frames(5)
	check(not paused and gm.current_level == 2, "Enter leaves the shop for level 2")
	world = current_scene
	player = world.get_node("Player")
	check(player.health == 4, "bought health carries over, is %d" % player.health)
	check(player.max_dash_charges == 3 and player.level_speed_mult > 1.0 and player.level_damage_mult == 2, "upgrades reach the next level")
	check(is_equal_approx(shown_health(), 4.0), "HUD shows real health")
	await go_to_exit()
	await press(KEY_ENTER)
	await frames(5)
	player = current_scene.get_node("Player")
	check(player.level_speed_mult == 1.0 and player.max_dash_charges == 3, "boosts expire, dash charge stays")

func shown_health() -> float:
	var total = 0.0
	for pip in current_scene.get_node("HUD")._pips: total += pip.size.x / 22.0
	return snappedf(total, 0.01)

func kill_player():
	player.invincible_timer = 0.0
	player.take_damage(ceili(player.health))
	await frames(5)

func test_rogue_death():
	gm.mode = "rogue"
	await load_level(1)
	check(world.get_node("GameSetup").get_children().filter(func(n): return n is Checkpoint).is_empty(), "rogue has no checkpoints")
	gm.player_max_health = 5
	gm.current_level = 7
	player.health = 1
	player.invincible_timer = 0.0
	player.take_damage(1)
	await frames(5)
	check(gm.current_level == 1 and gm.player_max_health == 3, "death resets the run")
	check(current_scene.get_node("Player").health == 3, "new run starts at full health")

func test_checkpoints():
	await load_level(2)
	var spots = world.get_node("GameSetup").spots
	gm.player_max_health = 4
	player.health = 1
	player.collect_weapon("pulse_gun")
	await put(player, spots[1].x, spots[1].y - 200.0)
	check(gm.checkpoint == 1 and is_equal_approx(player.health, 1.4), "jumping over a flag counts and heals 10%%, health %s" % player.health)
	check(is_equal_approx(shown_health(), 1.4), "HUD shows part of a heart")
	await put(player, spots[2].x, spots[2].y)
	check(gm.checkpoint == 2 and is_equal_approx(player.health, 1.8), "second flag moves the checkpoint on")
	await put(player, spots[1].x, spots[1].y)
	check(gm.checkpoint == 2 and is_equal_approx(player.health, 1.8), "going back neither undoes a checkpoint nor heals")

	gm.orb_count = 6
	var foes = world.get_node("Enemies").get_child_count()
	world.get_node("Enemies").get_child(0).queue_free()
	var shot = load("res://scripts/Projectile.gd").new()
	shot.position = Vector2(100, 0)
	world.add_child(shot)
	await put(player, spots[2].x + 300.0, spots[2].y)
	await kill_player()
	check(current_scene == world and gm.current_level == 2, "death keeps the level")
	check(abs(player.global_position.x - spots[2].x) < 5.0, "death returns to the checkpoint")
	check(is_equal_approx(player.health, 2.0) and is_equal_approx(shown_health(), 2.0), "death gives back half health")
	check(player.invincible_timer > 1.0, "short safety after returning")
	check(gm.orb_count == 6 and "pulse_gun" in player.owned_weapons, "orbs and weapons are kept")
	check(world.get_node("Enemies").get_child_count() == foes - 1, "beaten enemies stay beaten")
	check(not is_instance_valid(shot), "shots are cleared")
	await kill_player()
	check(is_equal_approx(player.health, 2.0), "dying twice works")
	gm.player_health = 3.4
	await kill_player()
	check(is_equal_approx(player.health, 3.4), "death gives back the health held at the flag")

	await load_level(1)
	gm.checkpoint = 0
	await put(player, 700, 400)
	await kill_player()
	check(abs(player.global_position.x - 200.0) < 5.0, "death before any flag returns to the start")

func test_healing():
	gm.player_max_health = 6
	for case in [["adventure", 4, 2.3], ["adventure", 5, 6.0], ["adventure", 6, 2.3], ["adventure", 10, 6.0], ["rogue", 5, 2.3]]:
		gm.mode = case[0]
		gm.current_level = case[1]
		gm.player_health = 1.3
		gm.advance_level()
		check(is_equal_approx(gm.player_health, case[2]), "%s after level %d leaves %s health" % [case[0], case[1], gm.player_health])

	gm.mode = "adventure"
	await load_level(2)
	gm.player_max_health = 5
	player.health = 1.0
	var PowerUp = load("res://scripts/PowerUp.gd")
	for kind in ["mending_core", "mending_shard"]:
		var item = PowerUp.new()
		item.position = player.global_position + Vector2(0, -30)
		item.setup(kind)
		world.get_node("PowerUps").add_child(item)
		await frames(4)
		check(not is_instance_valid(item), "%s is picked up" % kind)
	check(is_equal_approx(player.flag_heal(), 0.5), "mending adds up to 50%%, is %s" % player.flag_heal())
	player.add_mending(0.3, 5.0)
	check(is_equal_approx(player.flag_heal(), 0.5) and player.mend_timer > 30.0, "mending is capped and never shortened")
	var spots = world.get_node("GameSetup").spots
	await put(player, spots[1].x, spots[1].y)
	check(is_equal_approx(player.health, 3.5), "a mended flag heals half, health %s" % player.health)
	player.mend_timer = 0.05
	await frames(6)
	check(is_equal_approx(player.flag_heal(), 0.1), "mending wears off")
	await put(player, spots[2].x, spots[2].y)
	check(is_equal_approx(player.health, 4.0), "flags go back to 10%%, health %s" % player.health)

	for mode in ["adventure", "rogue"]:
		gm.mode = mode
		gm.checkpoint = 0
		await load_level(3)
		var before = world.get_node("PowerUps").get_child_count()
		var foe = world.get_node("Enemies").get_children().filter(func(n): return n.get_script().resource_path.ends_with("RangedEnemy.gd"))[0]
		check(foe.mending_chance == 0.25, "ranged enemies can drop mending")
		foe.mending_chance = 1.0
		foe.die()
		await frames(3)
		var expected = before + (1 if mode == "adventure" else 0)
		check(world.get_node("PowerUps").get_child_count() == expected, "mending drops only in adventure")
		var cores = 0
		for level in range(2, 51):
			var plan = LevelPlan.new(level)
			cores += plan.power_ups.filter(func(i): return i.kind == "mending_core").size()
		check(cores >= 5, "levels offer mending cores, %d" % cores)
	for level in range(2, 51):
		if LevelPlan.new(level).power_ups.any(func(i): return i.kind == "mending_core"):
			await load_level(level)
			check(world.get_node("PowerUps").get_children().all(func(i): return i.power_type != "mending_core"), "no cores in rogue")
			break

func test_resume():
	gm.current_level = 3
	gm.next_speed_mult = 1.3
	await load_level(3)
	var spots = world.get_node("GameSetup").spots
	player.collect_weapon("void_blade")
	gm.orb_count = 7
	await put(player, spots[2].x, spots[2].y)
	gm.orb_count = 9
	await press(KEY_ESCAPE)
	await press(KEY_Q)
	await frames(4)
	await press(KEY_ENTER)
	await frames(5)
	world = current_scene
	player = world.get_node("Player")
	check(gm.current_level == 3 and gm.checkpoint == 2, "continue remembers the checkpoint")
	check(abs(player.global_position.x - spots[2].x) < 5.0, "continue starts at the checkpoint")
	check(gm.orb_count == 7 and world.get_node("HUD/OrbLabel").text == "Orbs: 7", "orbs return to the saved count")
	check("void_blade" in player.owned_weapons and player.level_speed_mult == 1.3, "weapons and boosts survive")
	for group in ["Enemies", "Collectibles", "PowerUps", "WeaponPickups"]:
		for item in world.get_node(group).get_children():
			check(item.global_position.x > spots[2].x - 130.0, "%s behind the checkpoint are gone" % group)
	var cam = world.get_node("Camera2D")
	check(abs(cam.get_screen_center_position().x - player.global_position.x) < 80.0, "camera starts on the player")

	gm.checkpoint = 9
	await load_level(2)
	check(gm.checkpoint == 2 and abs(player.global_position.x - world.get_node("GameSetup").spots[2].x) < 5.0, "a save from an older layout still loads")

func test_boss_retry():
	for level in [5, 10]:
		gm.checkpoint = 0
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		var home = boss.global_position.x
		var spots = world.get_node("GameSetup").spots
		await put(player, spots[-1].x, spots[-1].y)
		player.invincible_timer = 99.0
		await frames(120)
		boss.health = 2
		await kill_player()
		check(boss.health == boss.max_health and abs(boss.global_position.x - home) < 40.0, "level %d boss starts over" % level)
		check(world.get_node("HUD/BossBarFG").size.x == 300.0, "boss bar refills")

func test_modes():
	gm.current_level = 4
	gm.save_run()
	gm.mode = "rogue"
	gm.current_level = 9
	gm.save_run()
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_LEFT)
	check(gm.mode == "adventure", "Left picks adventure")
	await press(KEY_RIGHT)
	check(gm.mode == "rogue", "Right picks rogue")
	await press(KEY_LEFT)
	await press(KEY_N)
	check(gm.saved_level("adventure") == 4, "one press of N erases nothing")
	await press(KEY_RIGHT)
	await press(KEY_LEFT)
	await press(KEY_N)
	check(current_scene.name == "Title" and gm.saved_level("adventure") == 4, "changing mode cancels the erase")
	await press(KEY_N)
	await frames(4)
	check(current_scene.name == "World" and gm.current_level == 1, "second press starts over")
	check(gm.saved_level("adventure") == 0 and gm.saved_level("rogue") == 9, "the other mode's run is untouched")
	world = current_scene
	gm.mode = "rogue"
	check(gm.load_run() and gm.current_level == 9, "rogue run still loads")

func test_veil():
	var foe = world.get_node("Enemies/Enemy3")
	await put(foe, 1490, 470)
	await put(player, 1490, 470)
	await frames(80)
	check(player.health == 3, "veil allows walking through enemies")
	check(not foe.is_alerted, "veil hides the player")
	player.invincible_timer = 0.0
	player.owned_weapons = ["pulse_gun"]
	player.current_weapon = "pulse_gun"
	await put(player, foe.global_position.x, 470)
	await frames(10)
	check(foe.is_alerted, "enemy notices when the veil drops nearby")
	check(player.health == 2, "contact hurts without the veil")
	await frames(90)
	check(player.health == 1, "standing in an enemy keeps hurting")

func test_patrol():
	await put(player, 20, 470)
	var foes = world.get_node("Enemies").get_children()
	var names = foes.map(func(f): return f.name)
	var start = {}
	await frames(40)
	for f in foes: start[f.name] = f.global_position.y
	await frames(900)
	for i in foes.size():
		check(is_instance_valid(foes[i]), "%s survived its patrol" % names[i])
		if is_instance_valid(foes[i]):
			check(abs(foes[i].global_position.y - start[names[i]]) < 20.0, "%s stayed on its platform" % names[i])

func test_shots():
	await clear_enemies()
	await put(player, 1200, 470)
	player.current_weapon = "pulse_gun"
	var Projectile = load("res://scripts/Projectile.gd")
	var shot = Projectile.new()
	shot.direction = -1.0
	shot.speed = 260.0
	shot.position = player.global_position + Vector2(60, -30)
	world.add_child(shot)
	await frames(30)
	check(player.health == 2, "enemy shot hits the player")

	player.invincible_timer = 0.0
	player.current_weapon = "dagger"
	player._facing = 1.0
	shot = Projectile.new()
	shot.direction = -1.0
	shot.speed = 260.0
	shot.position = player.global_position + Vector2(60, -30)
	world.add_child(shot)
	player._attack()
	await frames(6)
	check(is_instance_valid(shot) and shot.from_player and shot.direction == 1.0, "dagger deflects shots")

func test_hazards():
	await load_level(6)
	var beams = world.get_node("Hazards").get_children().filter(func(n): return n.get_script().resource_path.ends_with("LaserBeam.gd"))
	check(absf(beams[0]._timer - beams[1]._timer) > 0.5, "lasers are out of step")
	await load_level(1)
	await clear_enemies()
	await put(player, 2300, 460)
	await frames(20)
	check(player.health == 2, "spikes hurt")
	await frames(75)
	check(player.health == 1, "spikes keep hurting")
	player.health = 3
	await put(player, 2953, 456)
	await frames(6)
	check(player.velocity.y < -700, "bounce pad launches")

func test_crumble():
	await clear_enemies()
	var plat = world.get_node("Hazards/CrumbPlat4")
	await put(player, 2600, 370)
	await frames(100)
	check(player.global_position.y > 380, "platform crumbles")
	await frames(300)
	check(plat.visible and not plat._collision.disabled, "crumbled platform comes back")

func test_movement():
	await clear_enemies()
	await put(player, 200, 470)
	await frames(10)
	var x = player.global_position.x
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	check(player.global_position.x > x + 80, "moves right")
	for code in [KEY_A, KEY_D, KEY_W, KEY_SPACE, KEY_LEFT, KEY_UP]:
		var e = InputEventKey.new()
		e.physical_keycode = code
		check(["move_left", "move_right", "jump"].any(func(a): return InputMap.event_is_action(e, a)), "key %d is bound" % code)
	await frames(20)
	await press(KEY_UP)
	check(player.velocity.y < -200, "Up jumps")
	player.max_dash_charges = 3
	await frames(120)
	check(player.dash_charges == 3, "landing refills all dash charges")

	await put(player, 1030, 484)
	player.global_position = Vector2(1034, 480)
	Input.action_press("move_right")
	player.velocity = Vector2(0, 50)
	await frames(6)
	check(player._wall_sliding, "slides on walls")
	x = player.global_position.x
	await press(KEY_SPACE)
	await frames(6)
	check(player.global_position.x < x - 20, "wall jump pushes away from the wall")
	Input.action_release("move_right")

func test_bosses():
	for level in [5, 10]:
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		player.invincible_timer = 99.0
		await go_to_exit()
		check(world.get_node("HUD/BossBarBG").visible, "boss bar shows on level %d" % level)
		check(not paused, "exit is locked on level %d" % level)
		await put(player, 200, 470)
		player.invincible_timer = 99.0
		await frames(900)
		check(is_instance_valid(boss) and boss.global_position.y < 480, "boss stays on its platform")
		await go_to_exit()
		boss.health = 1
		if level == 5: boss._shield_timer = 0.0
		boss.take_damage(1)
		await frames(5)
		check(get_nodes_in_group("bosses").is_empty() and not world.get_node("HUD/BossBarBG").visible, "boss dies")
		await go_to_exit()
		check(paused, "exit opens after the boss")

func test_weapons():
	await clear_enemies()
	var Soldier = load("res://scripts/Enemy.gd")
	var foes = []
	for x in [1190, 1290]:
		var foe = Soldier.new()
		foe.position = Vector2(x, 466)
		foe.health = 10
		world.get_node("Enemies").add_child(foe)
		foe.set_physics_process(false)
		foes.append(foe)
	await put(player, 1130, 470)
	player.invincible_timer = 99.0
	player._facing = 1.0
	player.current_weapon = "star_cannon"
	player._attack()
	await frames(40)
	check(foes[0].health == 6 and foes[1].health == 6, "star cannon goes through enemies: %d %d" % [foes[0].health, foes[1].health])
	player.current_weapon = "nebula_scatter"
	player._attack()
	await frames(40)
	check(foes[0].health <= 3, "scatter lands several hits up close, health %d" % foes[0].health)
	check(foes[1].health == 6, "scatter is short range")
	for pair in [[2, "pulse_gun"], [12, "nebula_scatter"], [22, "star_cannon"]]:
		gm.owned_weapons = ["dagger"]
		if pair[0] > 2: gm.owned_weapons.append_array(["pulse_gun", "void_blade"])
		if pair[0] > 12: gm.owned_weapons.append("nebula_scatter")
		await load_level(pair[0])
		var pickups = world.get_node("WeaponPickups").get_children()
		check(pickups.size() == 1 and pickups[0].weapon_id == pair[1], "level %d offers %s" % pair)

func test_saving():
	check(not gm.load_run(), "no saved run to begin with")
	gm.current_level = 6
	gm.player_max_health = 5
	gm.owned_weapons = ["dagger", "pulse_gun"]
	gm.next_speed_mult = 1.3
	gm.advance_level()
	await load_level(7)
	gm.current_level = 1
	gm.owned_weapons = ["dagger"]
	check(gm.load_run() and gm.current_level == 7 and gm.player_max_health == 5, "run is saved between levels")
	check(gm.owned_weapons == ["dagger", "pulse_gun"] and gm.next_speed_mult == 1.3, "weapons and boosts are saved")
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_ENTER)
	await frames(4)
	check(current_scene.name == "World" and gm.current_level == 7, "title continues the run")
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_N)
	await press(KEY_N)
	await frames(4)
	check(current_scene.name == "World" and gm.current_level == 1 and not gm.load_run(), "title starts a new game")

func test_pause():
	await press(KEY_ESCAPE)
	check(paused, "Esc pauses")
	await press(KEY_ESCAPE)
	check(not paused, "Esc resumes")
	await go_to_exit()
	await press(KEY_ESCAPE)
	check(paused, "Esc does not break out of the shop")
	await load_level(1)
	await press(KEY_ESCAPE)
	await press(KEY_Q)
	await frames(4)
	check(not paused and current_scene.name == "Title", "Q quits to the title")

func test_options():
	var start = settings.values.duplicate()
	await press(KEY_ESCAPE)
	await press(KEY_O)
	var menu = find_script("OptionsMenu.gd")
	check(menu != null, "O opens the options from the pause menu")
	settings.change("music", 0.5)
	await press(KEY_LEFT)
	check(settings.values.music < start.music + 0.01 and settings.values.music != 0.5, "arrows move the music slider, now %s" % settings.values.music)
	for i in 3: await press(KEY_DOWN)
	await press(KEY_SPACE)
	check(settings.values.shake != start.shake, "arrows and Space flip a switch")
	await press(KEY_ESCAPE)
	check(paused and find_script("OptionsMenu.gd") == null, "Esc closes the options but not the pause menu")
	await press(KEY_ESCAPE)
	check(not paused, "Esc then resumes")
	settings.change("effects", 0.25)
	settings.change("shake", false)
	settings.values.effects = 1.0
	settings.values.shake = true
	settings.load_values()
	check(settings.values.effects == 0.25 and settings.values.shake == false, "settings are remembered")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Effects")), 0.25), "volume is applied")
	player.take_damage(1)
	check(world.get_node("Camera2D")._shake == 0.0, "shake can be turned off")
	settings.change("shake", true)
	player.invincible_timer = 0.0
	player.take_damage(1)
	check(world.get_node("Camera2D")._shake > 0.0, "a hit shakes the camera")
	for key in start: settings.change(key, start[key])

func find_script(file: String) -> Node:
	for node in root.find_children("*", "", true, false):
		if node.get_script() and node.get_script().resource_path.ends_with("/" + file) and not node.is_queued_for_deletion(): return node
	return null

func test_practice():
	gm.current_level = 6
	gm.save_run()
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_P)
	var menu = find_script("LevelSelect.gd")
	check(menu != null, "P opens the level list")
	await press(KEY_ESCAPE)
	check(find_script("LevelSelect.gd") == null and current_scene.name == "Title", "Esc closes it")
	await press(KEY_P)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_RIGHT)
	await press(KEY_ENTER)
	await frames(6)
	check(current_scene.name == "World" and gm.current_level == 22, "arrows and Enter pick a level, got %d" % gm.current_level)
	check(gm.owned_weapons == ["dagger", "pulse_gun", "void_blade", "nebula_scatter", "star_cannon"] and gm.player_max_health == 5, "practice gives fitting gear")
	player = current_scene.get_node("Player")
	var spot = current_scene.get_node("GameSetup").spots[1]
	await put(player, spot.x, spot.y)
	check(gm.checkpoint == 1 and gm.saved_level("practice") == 22 and gm.saved_level("adventure") == 6, "practice keeps out of the saved run")
	await press(KEY_ESCAPE)
	await press(KEY_Q)
	await frames(4)
	await press(KEY_ENTER)
	await frames(6)
	check(gm.current_level == 6 and not gm.practice, "the saved run continues afterwards")

func test_hints():
	var hints = world.get_node("GameSetup").get_children().filter(func(n): return n is Label)
	check(hints.size() == 9, "level 1 teaches, %d hints" % hints.size())
	await frames(40)
	check(hints[0].modulate.a == 1.0 and "Space" in hints[0].text, "first hint shows with key names")
	check(hints[-1].modulate.a == 0.0, "far hints stay hidden")
	settings.using_pad = true
	await frames(3)
	check("Left stick" in hints[0].text, "hints follow the gamepad")
	settings.using_pad = false
	for hint in hints: check("{" not in hint.text, "hint has no leftover placeholder")

func test_play_log():
	DirAccess.remove_absolute(play_log.file)
	await load_level(2)
	await frames(60)
	player.take_damage(1, "spikes")
	await kill_player()
	await put(player, 200, 640)
	await frames(5)
	var lines = FileAccess.get_file_as_string(play_log.file).strip_edges().split("\n")
	check(lines[0] == play_log.HEADER, "log starts with a header")
	var events = Array(lines).slice(1).map(func(line): return line.split(",")[6])
	check(events == ["start", "death", "fall"], "log has %s" % [events])
	for line in lines: check(line.split(",").size() == 10, "every line has 10 fields")
	check(float(lines[2].split(",")[7]) >= 0.9, "log counts the seconds")

func test_sounds():
	var pattern = RegEx.create_from_string('Sound\\.play\\(([^)]*)\\)')
	var names = RegEx.create_from_string('"(\\w+)"')
	var used = {"pulse_gun": true, "nebula_scatter": true, "star_cannon": true}
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"): continue
		for call in pattern.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			for found in names.search_all(call.get_string(1)): used[found.get_string(1)] = true
	used.erase("dagger")
	for track in ["title", "zone1", "zone2", "zone3", "zone4", "zone5", "boss", "garden", "home"]: used["music_" + track] = true
	check(used.size() > 30, "found the sounds in use")
	for id in used: check(ResourceLoader.exists("res://sounds/%s.wav" % id), "sound %s exists" % id)
	var sound = root.get_node("Sound")
	await load_level(5)
	check(sound.track == "zone1", "the way to a boss keeps the zone's music")
	await go_to_exit()
	check(sound.track == "boss", "bosses have their own music")
	get_nodes_in_group("bosses")[0].die()
	check(sound.track == "zone1", "zone music returns after the boss")
	await load_garden()
	check(sound.track == "garden", "the garden has its own music")

func test_plans():
	var seen = {}
	for level in range(2, 51):
		var plan = LevelPlan.new(level)
		check(str(plan.path) == str(LevelPlan.new(level).path), "level %d is the same every time" % level)
		seen[str(plan.path)] = true
		for hazard in plan.spikes + plan.lasers:
			for point in plan.respawns:
				check(abs(hazard.pos.x - point.x) > 80.0, "level %d respawns clear of hazards" % level)
	check(seen.size() == 49, "every level is different")

# Top left and size of everything solid in a plan. Movers cover their whole path.
func solids(plan) -> Array:
	return (plan.path + plan.ledges).filter(func(f): return f.get("kind") not in ["bounce", "draft", "vine", "star"]).map(func(f):
		var h = {"block": f.get("h", 0.0), "ground": 32.0, "mover": 16.0, "crumble": 14.0}.get(f.get("kind"), 18.0)
		var rect = Rect2(f.x - f.w / 2.0, f.y, f.w, h)
		if f.get("kind") == "mover": rect = rect.merge(Rect2(rect.position + f.travel, rect.size))
		return rect)

func within_reach(from: Dictionary, spot: Vector2, half_width: float) -> bool:
	var starts = [Vector2(from.x, from.y)]
	if from.kind == "mover": starts.append(starts[0] + from.travel)
	if from.kind == "vine": starts = [-1.0, 1.0].map(func(side): return Vector2(from.x + side * Vine.swing(from.length), from.y))
	var rise = 540.0 if from.kind == "bounce" else 230.0
	return starts.any(func(start):
		return absf(spot.x - start.x) - half_width - from.w / 2.0 <= 200.0 and start.y - spot.y <= rise)

func test_handmade():
	for level in [0] + range(2, 51):
		var plan = LevelPlan.new(level)
		var pieces = plan.path + plan.ledges
		var boxes = solids(plan)
		for i in boxes.size():
			for j in i:
				check(not is_trap(boxes[i], boxes[j]), "level %d has a slot the player can get stuck in at %s" % [level, boxes[i]])
				check(not boxes[i].intersects(boxes[j]), "level %d pieces overlap at %s and %s" % [level, boxes[i], boxes[j]])
				var low = boxes[i] if boxes[i].position.y > boxes[j].position.y else boxes[j]
				var high = boxes[j] if low == boxes[i] else boxes[i]
				var shared = minf(low.end.x, high.end.x) - maxf(low.position.x, high.position.x)
				check(shared <= 0.0 or low.position.y - high.end.y >= 58.0, "level %d has no headroom at %s under %s" % [level, low, high])
		for item in plan.foes:
			if item.kind == "wisp": continue
			check(pieces.any(func(f): return absf(item.pos.x - f.x) < f.w / 2.0 and is_equal_approx(item.pos.y + 4.0, f.y)), "level %d enemy stands on something at %s" % [level, item.pos])

		var open = plan.path.duplicate()
		var rest = plan.ledges.duplicate()
		var grew = true
		while grew:
			grew = false
			for piece in rest.duplicate():
				if open.any(func(f): return within_reach(f, Vector2(piece.x, piece.y), piece.w / 2.0)):
					open.append(piece)
					rest.erase(piece)
					grew = true
		check(rest.is_empty(), "level %d has pieces out of reach: %s" % [level, rest])
		var slanted = plan.path.any(func(f): return f.kind == "mover" and f.travel.x * f.travel.y != 0.0)
		for spot in plan.orbs + plan.power_ups.map(func(i): return i.pos) + [plan.weapon_spot, plan.relic] + plan.lights + ([plan.gate] + plan.buds).filter(func(b): return b != Vector2.ZERO).map(func(b): return b - Vector2(0, 30)):
			if spot == Vector2.ZERO: continue
			check(open.any(func(f): return within_reach(f, spot, 0.0)), "level %d pickup out of reach at %s" % [level, spot])
			# A ferry that moves at a slant only fills part of its box.
			check(slanted or boxes.all(func(box): return not box.grow(8.0).has_point(spot)), "level %d pickup inside something at %s" % [level, spot])
			check(spot.y > plan.top and spot.x < plan.width, "level %d pickup inside the level" % level)
		for i in range(1, plan.respawns.size()):
			check(plan.respawns[i].x > plan.respawns[i - 1].x, "level %d checkpoints run left to right" % level)

func test_relics():
	var spot = world.get_node("GameSetup").LEVEL_1_RELIC
	await clear_enemies()
	await put(player, 300, 350)
	await put(player, spot.x, spot.y + 20.0)
	check(gm.relics == [1], "level 1 relic is picked up")
	await load_level(1)
	check(find_script("Relic.gd") == null, "a found relic does not come back")
	gm.relics = []
	gm._ready()
	check(gm.relics.map(func(n): return int(n)) == [1], "relics are remembered")
	gm.reset()
	check(gm.relics.size() == 1, "a new run keeps the relics")
	gm.relics = range(1, 10)
	await load_level(10)
	check(not player._body.is_gold(), "plain suit until the last relic")
	var relic = find_script("Relic.gd")
	await put(player, relic.position.x, relic.position.y + 20.0)
	check(gm.relics.size() == 10 and player._body.is_gold(), "all ten turn the suit gold")

	await load_level(4)
	var wall = find_script("SecretWall.gd")
	check(wall.modulate.a == 1.0, "the secret wall looks solid")
	await put(player, wall.position.x, 280)
	await frames(20)
	check(wall.modulate.a < 0.5, "the secret wall fades around the player")

# There with real jumps, and back to the main route where falling would be the only other way out.
func test_seeds():
	var routes = {
		11: [[2760, 540], [2950, 540], [3135, 540]],
		12: [[3325, 300], [3500, 560], [3310, 545]],
		13: [[2460, 300], [2290, 490]],
		14: [[2780, 340], [2650, 180], [2960, 58], [3140, -2], [3320, 68]],
		15: [[700, 220], [400, 90], [240, -70]],
		16: [[2000, 220], [1840, 370], [1990, 510]],
		17: [[3235, 10], [3070, -120], [3220, -260]],
		18: [[1270, -20], [1100, -150], [1260, -290]],
		19: [[2830, -210], [2680, -300], [2540, -350], [2390, -390]],
		20: [[1160, 150], [1140, 440]],
	}
	var ways_back = {
		11: [[3135, 540], [2950, 540]],
		12: [[3310, 545], [3500, 560], [3715, -190], [3880, 100]],
		13: [[2290, 490], [2460, 300]],
		16: [[1990, 510], [1840, 370], [2000, 220]],
		20: [[1140, 440], [1300, 270]],
	}
	gm.relics = range(1, 11)
	await collect(routes, ways_back, "_trail")
	check(gm.has_set(0) and gm.has_set(1), "both sets are counted apart")
	check(player._trail != null and player._trail.z_index < player.z_index, "the last seed brings the starlight, behind the player")
	await put(player, 200, 460)
	check(player._trail.get_point_count() <= 4, "a respawn cuts the trail short")
	await load_level(1)
	check(player._trail != null and player._body.is_gold(), "both rewards are worn on every level")
	gm.relics = range(11, 21)
	await load_level(1)
	check(player._trail != null and not player._body.is_gold(), "seeds alone don't turn the suit gold")
	gm.relics = []

func test_chimes():
	gm.relics = range(1, 21)
	await collect({
		21: [[715, 320], [560, 220], [255, 88]],
		22: [[2560, -170], [2400, -280], [2235, -330], [2080, -370], [1920, -390]],
		23: [[2050, 280], [2200, 170], [2330, 60], [2465, -50]],
		24: [[2680, 200], [2540, 80], [2390, 180], [2250, 290]],
		25: [[1505, 330], [1370, 430], [1230, 500]],
		26: [[3730, 310], [3600, 400], [3465, 480]],
		27: [[2925, 400], [2800, 400]],
		28: [[3215, 80], [3065, -30], [2915, -130], [2765, -210]],
		29: [[4450, -40], [4180, -140], [4030, -240], [3870, -320]],
		30: [[840, 240], [700, 120], [555, 20], [400, -70]],
	}, {
		24: [[2250, 290], [2390, 180], [2540, 80]],
		25: [[1230, 500], [1370, 430], [1505, 330]],
		26: [[3465, 480], [3600, 400], [3730, 310]],
	}, "_footsteps")
	check(gm.has_set(2) and player._footsteps != null, "the last chime brings the flowers")
	await put(player, 200, 460)
	Input.action_press("move_right")
	await frames(60)
	Input.action_release("move_right")
	check(player._footsteps._flowers.size() > 5, "flowers open where the player walks, %d" % player._footsteps._flowers.size())
	await frames(200)
	check(player._footsteps._flowers.size() <= 1, "and fade again, %d left" % player._footsteps._flowers.size())
	gm.relics = []

func test_keepsakes():
	gm.relics = range(1, 31)
	await collect({
		31: [[2370, 270], [2240, 150], [2090, 60], [1930, -30]],
		32: [[2260, 20], [2110, -90], [1960, -180], [1810, -260]],
		33: [[1890, 420], [2005, 540], [2200, 540], [2390, 540]],
		34: [[2500, -580], [2340, -670], [2180, -740]],
		35: [[1430, 290], [1280, 400], [1130, 485]],
		36: [[1250, 230], [1120, 120], [980, 30], [840, -55]],
		37: [[2110, 60], [2430, 120]],
		38: [[2930, 60], [2790, -50], [2640, -140], [2480, -210]],
		39: [[2950, -70], [2810, -180], [2660, -270], [2500, -340]],
		40: [[960, 270], [810, 160], [660, 60], [500, -20]],
	}, {
		33: [[2390, 540], [2200, 540], [2005, 540], [1890, 420]],
		35: [[1130, 485], [1280, 400], [1430, 290]],
		37: [[2430, 120], [2110, 60]],
	}, "_sparks")
	check(gm.has_set(3) and player._sparks != null, "the last keepsake brings the sparks")
	var before = world.get_children().filter(func(n): return n is CPUParticles2D).size()
	player.current_weapon = "dagger"
	player.attack_cooldown = 0.0
	player._attack()
	await frames(1)
	check(world.get_children().filter(func(n): return n is CPUParticles2D).size() > before, "a swing throws sparks")
	gm.relics = []

func test_belt():
	await load_level(31)
	await clear_enemies()
	var belt = world.get_node("GameSetup").plan.path[1]
	await put(player, belt.x - 80.0, belt.y)
	await frames(20)
	var x = player.global_position.x
	await frames(30)
	check(absf(player.global_position.x - x - belt.push * 0.5) < 4.0, "a belt carries a player who stands still, %d" % (player.global_position.x - x))
	for way in [1.0, -1.0]:
		await put(player, belt.x - way * 60.0, belt.y)
		await frames(10)
		Input.action_press("move_right" if way > 0.0 else "move_left")
		await frames(4)
		x = player.global_position.x
		await frames(12)
		Input.action_release("move_right" if way > 0.0 else "move_left")
		check(absf(player.global_position.x - x - (way * 240.0 + belt.push) * 0.2) < 6.0, "walking adds to it, %d" % (player.global_position.x - x))
		await frames(4)
	for level in range(31, 41):
		var plan = LevelPlan.new(level)
		check((plan.path + plan.ledges).any(func(f): return f.get("kind") in ["belt", "forged"]), "level %d is a forge" % level)

func test_anvil():
	for weapon in ["dagger", "void_blade", "pulse_gun", "nebula_scatter", "star_cannon"]:
		gm.checkpoint = 0
		await load_level(32)
		await clear_enemies()
		var plan = world.get_node("GameSetup").plan
		var anvil = plan.anvils[0].node
		var plate = plan.path[1]
		check(anvil.plates.size() == 3 and not plate.node.is_hot(), "the plates start cold")
		await put(player, anvil.position.x - 36.0, 468)
		player.owned_weapons = [weapon]
		player.current_weapon = weapon
		player._facing = 1.0
		player.attack_cooldown = 0.0
		player._attack()
		await frames(12)
		check(anvil.plates.all(func(p): return p.is_hot(7.0)), "the %s heats every plate of the anvil" % weapon)
		check(not plan.anvils[1].node.plates[0].is_hot(), "and no others")
		if weapon != "dagger": continue
		await put(player, plate.x, plate.y - 5.0)
		await frames(20)
		check(player.is_on_floor(), "a hot plate holds the player")
		while plate.node.is_hot(): await physics_frame
		await frames(12)
		check(not player.is_on_floor() and player.global_position.y > plate.y + 10.0, "a cold one drops them")
	for level in [35, 40]:
		for weapon in ["pulse_gun", "nebula_scatter", "star_cannon"]:
			gm.checkpoint = 0
			await load_level(level)
			var boss = get_nodes_in_group("bosses")[0]
			for foe in world.get_node("Enemies").get_children():
				if foe != boss: foe.queue_free()
			var anvil = world.get_node("GameSetup").plan.anvils.back().node
			boss.set_physics_process(false)
			boss.position = anvil.position + Vector2(70, -4)
			player.invincible_timer = 99.0
			await put(player, anvil.position.x - 70.0, 468)
			player.current_weapon = weapon
			player._facing = 1.0
			player.attack_cooldown = 0.0
			player._attack()
			await frames(40)
			check(anvil.plates.all(func(p): return p.is_hot()) and boss.health < boss.max_health, "level %d a %s shot rings the anvil and hits the boss behind it, %d of %d" % [level, weapon, boss.health, boss.max_health])
	for level in range(31, 41):
		var plan = LevelPlan.new(level)
		for piece in plan.path + plan.ledges:
			if piece.get("kind") == "forged": check(plan.anvils.any(func(a): return a.number == piece.anvil), "level %d plate at %d has an anvil" % [level, piece.x])
		for item in plan.anvils:
			check((plan.path + plan.ledges).any(func(f): return f.get("kind", "") != "forged" and absf(item.pos.x - f.x) < f.w / 2.0 - 20.0 and f.y == item.pos.y), "level %d anvil %d stands on something" % [level, item.number])
			check(plan.respawns.all(func(p): return absf(p.x - item.pos.x) > 60.0), "level %d anvil %d stands clear of flags" % [level, item.number])

# Climbs to the relic of every level given. The set's reward must not come before the last one.
func collect(routes: Dictionary, ways_back: Dictionary, reward: String):
	for level in routes:
		gm.checkpoint = 0
		await load_level(level)
		check(player.get(reward) == null, "level %d no reward before the last relic" % level)
		check(await climb_free(routes[level]), "level %d relic can be reached" % level)
		check(level in gm.relics, "level %d climb finds the relic" % level)
		if level in ways_back: check(await climb_free(ways_back[level]), "level %d relic can be left" % level)

func test_relic_stories():
	check(Relics.STORIES.size() == gm.RELIC_LEVELS and Relics.SETS.size() * Relics.SET == gm.RELIC_LEVELS, "every relic has a story")
	var names = {}
	for story in Relics.STORIES: names[story[0]] = true
	check(names.size() == Relics.STORIES.size(), "no two relics share a name")
	for level in range(2, gm.RELIC_LEVELS + 1): check(LevelPlan.new(level).relic != Vector2.ZERO, "level %d hides a relic" % level)
	gm.relics = [2, 21]
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_R)
	var menu = find_script("RelicMenu.gd")
	check(menu != null, "R opens the relics")
	var buttons = menu._page.get_children().filter(func(n): return n is Button)
	check(buttons.size() == 50 and buttons[1].text == "Tolle's Ember" and buttons[2].text == "Level 3", "found relics are named, the others are not")
	check("level 1" in menu._story.text, "the first is in focus")
	await press(KEY_DOWN)
	check("Tolle built the bridge" in menu._story.text, "moving down tells the next story, got %s" % menu._story.text)
	await press(KEY_RIGHT)
	check(menu._page.get_viewport().gui_get_focus_owner() == buttons[11], "right goes to the next set")
	await press(KEY_ESCAPE)
	check(find_script("RelicMenu.gd") == null, "Esc closes them")
	gm.relics = []

func test_blossom():
	await load_level(22)
	await clear_enemies()
	var flower = world.get_node("GameSetup").plan.path[1]
	var node = flower.node
	while not (node.is_open() and not node.is_open(-0.1)): await physics_frame
	await put(player, flower.x, flower.y - 5.0)
	await frames(20)
	check(player.is_on_floor(), "an open blossom holds the player")
	while not node.is_closing(): await physics_frame
	await frames(2)
	check(node._carries_player() and node._was_closing, "it warns whoever stands on it")
	while node.is_open(): await physics_frame
	await frames(12)
	check(not player.is_on_floor() and player.global_position.y > flower.y + 10.0, "a closed one drops them")
	while node.is_open(0.1): await physics_frame
	player.global_position = Vector2(flower.x, flower.y + 30.0)
	player.velocity = Vector2(0, -700)
	while not node.is_open():
		await put(player, flower.x, flower.y + 30.0)
	await frames(8)
	var x = player.global_position.x
	check(player.global_position.y > flower.y + 30.0 and absf(x - flower.x) < 2.0, "one that opens around the player lets them through")
	for level in range(21, 31):
		var plan = LevelPlan.new(level)
		check((plan.path + plan.ledges).any(func(f): return f.get("kind") in ["blossom", "vine"]), "level %d grows something" % level)

func test_vine():
	await load_level(23)
	await clear_enemies()
	var vine = world.get_node("GameSetup").plan.path[1].node
	await put(player, vine.feet().x, vine.feet().y)
	await frames(10)
	check(player._vine == vine and player._body._hanging, "a player in the air catches the vine")
	for i in 100:
		await physics_frame
		if i > 5: check(player.global_position.distance_to(vine.feet()) < 14.0, "and swings along, %s off" % player.global_position.distance_to(vine.feet()))
	while vine.speed().x < 300.0: await physics_frame
	Input.action_press("move_right")
	await tap_jump()
	await frames(3)
	check(player._vine == null and player.velocity.x > 250.0 and player.velocity.y < -350.0, "a jump lets go with the speed of the swing, %s" % player.velocity)
	check(player.jumps_remaining == 1, "one jump is left after letting go")
	Input.action_release("move_right")
	await frames(40)
	await put(player, vine.feet().x, vine.feet().y)
	await frames(6)
	while vine.speed().x < 300.0: await physics_frame
	var from = player.global_position.x
	await tap_jump()
	await frames(30)
	check(player.velocity.x > 240.0 and player.global_position.x - from > 120.0, "the swing carries a player who isn't steering, %s" % player.velocity)
	Input.action_press("move_left")
	await frames(2)
	check(player.velocity.x < 0.0, "steering back stops the throw")
	Input.action_release("move_left")
	await frames(2)
	check(player.velocity.x == 0.0, "and it doesn't come back")
	await put(player, vine.feet().x, vine.feet().y)
	await frames(6)
	while vine.speed().x < 300.0: await physics_frame
	await tap_jump()
	await put(player, 200, 460)
	await frames(20)
	check(player.is_on_floor() and absf(player.velocity.x) < 1.0, "a landing ends the throw, %s" % player.velocity)
	player.global_position = vine.feet() + Vector2(0, -150)
	player.jumps_remaining = 0
	await tap_jump()
	await put(player, vine.feet().x, vine.feet().y)
	await frames(10)
	check(player._vine == vine, "a jump pressed just before the catch doesn't let go again")
	player._release_vine()
	await frames(40)
	await put(player, vine.feet().x, vine.feet().y)
	await frames(6)
	check(player._vine == vine, "it can be caught again")
	for side in [Vector2(22, 28), Vector2(-22, 28), Vector2(22, -30), Vector2(-22, -30)]:
		player._release_vine()
		await put(player, 200, 460)
		await frames(40)
		player.global_position = vine.feet() + side + Vector2(0, -20)
		player.velocity = Vector2(0, 600)
		await frames(4)
		check(player._vine == vine, "a catch at arm's length holds, %s" % side)
	player.dash_charges = 2
	await press(KEY_SHIFT)
	check(player._vine == null, "a dash lets go")
	await frames(60)
	await put(player, vine.feet().x, vine.feet().y)
	await frames(6)
	player.respawn(Vector2(200, 460))
	await frames(6)
	check(player._vine == null and player.global_position.x < 260.0, "a respawn lets go")
	Input.action_press("move_right")
	await frames(5)
	Input.action_release("move_right")

# Like climb, but spots that match no foothold are places on the floor.
func climb_free(spots: Array) -> bool:
	var plan = world.get_node("GameSetup").plan
	await clear_enemies()
	var route = spots.map(func(spot):
		var footholds = (plan.path + plan.ledges).filter(func(f): return f.x == spot[0] and f.y == spot[1])
		return footholds[0] if footholds else {"kind": "ground", "x": spot[0], "y": spot[1], "w": 60.0})
	await put(player, route[0].x, route[0].y - 10.0)
	return await follow(route)

func lone_foe(file: String, x: float) -> Node:
	await clear_enemies()
	var foe = load("res://scripts/" + file).new()
	foe.position = Vector2(x, 464)
	foe.health = 2
	world.get_node("Enemies").add_child(foe)
	return foe

func test_wisp():
	var wisp = await lone_foe("Wisp.gd", 3330)
	wisp._home = Vector2(3330, 440)
	await put(player, 3510, 470)
	await frames(60)
	check(not wisp.is_alerted and wisp.position.distance_to(wisp._home) < 110.0, "wisp hovers while the player is hidden")
	player.owned_weapons = ["pulse_gun"]
	player.current_weapon = "pulse_gun"
	await frames(150)
	check(player.health < 3 and player.last_hit == "touched Wisp", "wisp attacks a player it can see")
	player.invincible_timer = 99.0
	await put(player, 300, 350)
	await frames(420)
	check(wisp.position.distance_to(wisp._home) < 150.0, "wisp goes home again")
	wisp.take_damage(2)
	await frames(2)
	check(not is_instance_valid(wisp), "wisp can be beaten")

func test_hopper():
	var hopper = await lone_foe("Hopper.gd", 1150)
	player.current_weapon = "pulse_gun"
	player.invincible_timer = 99.0
	await put(player, 1330, 470)
	var highest = 999.0
	for i in 200:
		await physics_frame
		highest = minf(highest, hopper.position.y)
	check(highest < 420.0, "hopper leaps")
	check(hopper.position.x > 1200.0, "hopper closes in")
	await put(player, 1750, 330)
	player.set_physics_process(false)
	await frames(400)
	check(is_instance_valid(hopper) and hopper.position.y < 480.0, "hopper does not leap into the void")

func test_crusher():
	await load_level(4)
	await clear_enemies()
	var crusher = find_script("Crusher.gd")
	await put(player, crusher.position.x - 200.0, 470)
	await frames(60)
	check(crusher.state == 0, "crusher waits")
	player.invincible_timer = 0.0
	await put(player, crusher.position.x, 470)
	await frames(15)
	check(player.health == 3, "crusher warns first")
	await frames(40)
	check(player.health == 2, "crusher hits once, health %s" % player.health)
	await put(player, crusher.position.x - 200.0, 470)
	await frames(200)
	check(crusher.state == 0, "crusher resets")
	player.invincible_timer = 99.0
	await put(player, crusher.position.x, 470)
	while crusher.state != crusher.State.RESTING: await physics_frame
	await put(player, crusher.position.x - 100.0, 470)
	player.health = 3
	player.invincible_timer = 0.0
	crusher._timer = 0.5
	await put(player, crusher.position.x, 470)
	await frames(3)
	check(player.health == 2, "a landed crusher can't be walked through unharmed")

func test_slam():
	await load_level(10)
	var boss = get_nodes_in_group("bosses")[0]
	player.invincible_timer = 999.0
	await put(player, 1500, 470)
	await frames(200)
	check(not boss._slamming and boss._slam_timer == boss.SLAM_EVERY, "no slam in the first phase")
	boss.health = int(boss.max_health * 0.5)
	var waves = 0
	var highest = 999.0
	for i in 420:
		await physics_frame
		highest = minf(highest, boss.position.y)
		waves = maxi(waves, world.get_children().filter(func(n): return n is Area2D and "proj_size" in n and n.proj_size.y == 26.0).size())
	check(highest < 420.0, "guardian leaps in the second phase")
	check(waves == 2, "a slam sends a wave each way, saw %d" % waves)

func test_attack_input():
	await clear_enemies()
	await put(player, 1200, 470)
	for code in [KEY_Z, KEY_X, KEY_J]:
		await frames(30)
		await press(code)
		check(player.attack_cooldown > 0.0 and find_script("Slash.gd") != null, "key %d swings a blade you can see" % code)
	await frames(40)
	check(find_script("Slash.gd") == null, "the swing disappears")
	for down in [true, false]:
		var click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = Vector2(500, 300)
		click.pressed = down
		Input.parse_input_event(click)
		await frames(2)
	check(player.attack_cooldown > 0.0, "a left click attacks")
	player.current_weapon = "pulse_gun"
	await frames(40)
	await press(KEY_Z)
	check(world.get_children().any(func(n): return "proj_size" in n), "the gun shoots")

# Every pad must launch from anywhere on it without hitting anything overhead.
func test_pads():
	for level in range(1, 11) + [25, 35, 45]:
		gm.checkpoint = 0
		await load_level(level)
		await clear_enemies()
		for node in world.get_node("Hazards").get_children():
			if not node.has_method("configure") or not "_bounce_force" in node: continue
			for side in [-1.0, 0.0, 1.0]:
				player.invincible_timer = 99.0
				await put(player, node.global_position.x + side * node._pad_width / 2.0, node.global_position.y - 30.0)
				var top = 9999.0
				for i in 70:
					await physics_frame
					top = minf(top, player.global_position.y)
				var rise = node.global_position.y - top
				check(rise > 330.0, "level %d pad at %s side %d rises freely, only %d" % [level, node.global_position, side, rise])

func press_pad(button: JoyButton):
	for down in [true, false]:
		var e = InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)

func test_dash_jump():
	await clear_enemies()
	await put(player, 1200, 300)
	player._start_dash()
	await frames(2)
	var y = player.global_position.y
	Input.action_press("jump")
	await frames(6)
	Input.action_release("jump")
	check(player.global_position.y < y - 25.0, "jumping out of a dash lifts the player, by %d" % (y - player.global_position.y))

func test_pad_start():
	await go_to_exit()
	check(paused, "shop is open")
	await press_pad(JOY_BUTTON_START)
	await frames(5)
	check(not paused and gm.current_level == 2, "Start leaves the shop without pausing the next level")
	await sit_down()
	await frames(400)
	await read_all()
	await frames(3)
	check(ending_shown() != null, "the ending is shown")
	await press_pad(JOY_BUTTON_B)
	check(ending_shown() != null and ending_shown()._after >= 0.0, "B skips to its last picture")
	await press_pad(JOY_BUTTON_START)
	await press_pad(JOY_BUTTON_START)
	await frames(6)
	check(not paused and current_scene.name == "Title", "Start leaves the ending for the title without pausing")

func test_orphans():
	await clear_enemies()
	var before = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for i in 5:
		var hopper = await lone_foe("Hopper.gd", 1200)
		await frames(3)
		hopper.die()
		await frames(3)
	var left = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - before
	check(left <= 0, "hoppers leave nothing behind, %d orphans" % left)

func test_respawn_state():
	await clear_enemies()
	await put(player, 1200, 300)
	player._attack()
	player.jumps_remaining = 0
	player.dash_charges = 0
	player._wall_jump_lock = 0.1
	player.respawn(Vector2(1200, 300))
	check(not player.attack_area.monitoring and player._swing_timer <= 0.0 and player._body.modulate == Color.WHITE, "respawning ends a swing")
	check(player.jumps_remaining == 2 and player.dash_charges == player.max_dash_charges and player._wall_jump_lock <= 0.0, "respawning restores jumps and dashes")

func test_boss_timers():
	await load_level(5)
	var boss = get_nodes_in_group("bosses")[0]
	boss._shield_timer = 0.8
	boss._dash_timer = 0.01
	boss.restart()
	check(boss._shield_timer == 0.0 and boss._dash_timer > 3.0, "a restarted sentinel has no shield or dash ready")
	await load_level(10)
	boss = get_nodes_in_group("bosses")[0]
	boss._shoot_timer = 0.01
	boss.restart()
	check(boss._shoot_timer > 1.5, "a restarted guardian does not shoot at once")

func test_backtrack():
	await load_level(3)
	var spots = world.get_node("GameSetup").spots
	await clear_enemies()
	await put(player, spots[2].x, spots[2].y)
	await put(player, 600.0, 635)
	await frames(8)
	check(player.global_position.distance_to(spots[2]) < 30.0, "falling on the way back for the relic returns to the summit")

func test_no_repeats():
	for level in range(1, 51):
		gm._clear()
		await load_level(level)
		var places = {}
		var things = world.get_node("GameSetup")._things
		for thing in things: places[thing[1]] = true
		check(places.size() == things.size(), "level %d has no two things in one place" % level)
	gm._clear()
	await load_level(16)
	await clear_enemies()
	player.invincible_timer = 99.0
	var spots = world.get_node("GameSetup").spots
	var ahead = [Vector2(3755, 430), Vector2(3845, 430)]
	for spot in ahead: await put(player, spot.x, spot.y + 30.0)
	var paid = gm.orb_count
	check(paid >= 2, "the orbs past the flag are picked up, %d" % paid)
	await put(player, spots[-1].x, spots[-1].y)
	await quit_and_continue()
	check(gm.checkpoint == spots.size() - 1 and gm.orb_count == paid, "the flag saves them")
	var left = world.get_node("Collectibles").get_children().map(func(n): return n.position)
	check(ahead.all(func(spot): return spot not in left) and Vector2(3935, 430) in left, "orbs taken before the flag stay taken, the rest stay")
	check(world.get_node("Enemies").get_child_count() == 0, "so do beaten enemies")
	gm.advance_level()
	check(gm.taken.is_empty() and gm.lit_lanterns.is_empty(), "the next level starts fresh")

func test_garden_repeats():
	gm.checkpoint = 2
	await load_level(7)
	await clear_enemies()
	player.invincible_timer = 99.0
	await put(player, 3060, 330)
	check(gm.orb_count > 0, "an orb past the flag is picked up")
	world.get_node("GameSetup")._enter_garden()
	await frames(6)
	var setup = await finish_garden()
	setup._leave_garden()
	await frames(6)
	world = current_scene
	check(world.get_node("Collectibles").get_children().all(func(n): return n.position != Vector2(3060, 300)), "the garden does not bring it back")

func test_draw_order():
	for level in [1, 7, 14, 18]:
		await load_level(level)
		var plan = world.get_node("GameSetup").plan
		var stones = world.get_node("Platforms").get_children().filter(func(n): return n is LoreStone)
		var behind = stones + all_of("Checkpoint.gd") + all_of("Lantern.gd")
		check(not stones.is_empty() and behind.all(func(n): return n.z_index < player.z_index), "level %d stones, flags and lanterns stand behind the player" % level)
		var decor = world.get_node("Platforms").get_children().filter(func(n): return n.z_index == -2)
		check(decor.size() == (plan.columns.size() + plan.scenery.size() if plan else 1), "level %d columns and scenery stand behind the starlight" % level)

func test_still_scenery():
	await load_level(24)
	var art = world.get_node("Platforms").find_children("*", "Node2D", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("GardenArt.gd"))
	check(art.size() > 20 and art.all(func(n): return n.is_processing() == (n.kind in ["water", "waterfall"])), "still scenery is not drawn again every frame")

func test_backstab():
	var guard = await lone_foe("ShieldedEnemy.gd", 1300)
	guard.health = 9
	guard.set_physics_process(false)
	guard.direction = 1.0
	await put(player, 1340, 470)
	guard.take_damage(1)
	check(guard.health == 9, "the shield stops a hit from the front")
	await put(player, 1260, 470)
	guard.take_damage(1)
	check(guard.health == 8, "a hit from behind gets past the shield")

func test_dash_charges():
	gm.max_dash_charges = 4
	await load_level(2)
	check(not player.is_on_floor() and player.dash_charges == 4, "bought dashes are ready before landing, has %d" % player.dash_charges)

func test_window():
	check(ProjectSettings.get_setting("display/window/stretch/aspect") == "keep", "other screen shapes get plain bars, aspect is %s" % ProjectSettings.get_setting("display/window/stretch/aspect"))
	check(root.title == "Cosmic Platformer", "window title is %s" % root.title)

func load_garden():
	gm.visit = "inside"
	await load_level(7)

func all_of(file: String) -> Array:
	return world.get_node("GameSetup").get_children().filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("/" + file))

# Wherever they stand in the level.
func pieces(file: String) -> Array:
	return world.find_children("*", "", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("/" + file))

func strike(bud: Node2D):
	await put(player, bud.global_position.x - 34.0, bud.global_position.y - 2.0)
	player._facing = 1.0
	await press(KEY_Z)
	await frames(40)

func read_all():
	for i in 40:
		if not find_script("Dialogue.gd"): return
		await press(KEY_ENTER)
		await frames(10)

func test_garden_way_in():
	await load_level(7)
	await clear_enemies()
	var buds = all_of("Bud.gd")
	var gate = all_of("GardenGate.gd")[0]
	check(buds.size() == 3, "level 7 has three buds")
	check(buds[0].position.y > buds[1].position.y and buds[1].position.y > buds[2].position.y, "the order runs from low to high, as the stone says")
	await put(player, gate.position.x, gate.position.y)
	await frames(90)
	check(gm.visit == "", "the closed gate does nothing")
	await strike(buds[0])
	check(buds[0].awake, "a real swing wakes a bud")
	await strike(buds[2])
	check(not buds.any(func(b): return b.awake) and not gate.is_open, "the wrong order puts them back to sleep")
	for bud in buds: await strike(bud)
	check(gate.is_open, "the right order opens the gate")
	player.health = 2
	await frames(70)
	await put(player, gate.position.x, gate.position.y)
	await frames(10)
	world = current_scene
	player = world.get_node("Player")
	check(world.get_node("GameSetup").plan.is_garden and gm.current_level == 7, "the gate leads to the garden")
	check(player.health == 2 and gm.garden_found, "health carries over and the garden is remembered")
	check(world.get_node("Enemies").get_child_count() == 0 and world.get_node_or_null("LevelExit") == null, "the garden is peaceful")

# The bot climbs with the real controls to everything that has to be reached.
func climb(spots: Array) -> bool:
	var plan = world.get_node("GameSetup").plan
	var route = spots.map(func(spot): return (plan.path + plan.ledges).filter(func(f): return f.x == spot[0] and f.y == spot[1])[0])
	await clear_enemies()
	await put(player, route[0].x, route[0].y - 10.0)
	return await follow(route)

func follow(route: Array) -> bool:
	var bot = Bot.new()
	bot._player = player
	bot._path = route
	for i in 60 * 25:
		player.invincible_timer = 9.0
		bot._steer()
		await physics_frame
		if bot._at == route.size() - 1 and player.is_on_floor():
			for step in 60:
				bot._axis(signf(route[-1].x - player.global_position.x) if absf(route[-1].x - player.global_position.x) > 8.0 else 0.0)
				await physics_frame
			bot._release()
			return true
	bot._release()
	print("stuck at ", bot._at, " of ", route.size() - 1, " at ", player.global_position)
	return false

func test_garden_climbs():
	await load_garden()
	var trees = world.get_node("Platforms").get_children().filter(func(n): return "kind" in n and n.kind == "tree")
	check(trees.size() == 2 and trees.all(func(n): return n.z_index < player.z_index), "the trees stand behind the player")
	all_of("Oru.gd")[0].queue_free()
	check(await climb([[1130, 460], [1290, 150], [1110, 40], [1300, -90], [1140, -210], [1320, -310]]), "the great tree can be climbed")
	check(await climb([[3130, 460], [3270, 150], [3090, 30], [2790, 0], [2620, -60]]), "the high branches can be reached")
	check(await climb([[2700, 350], [2860, 250]]), "the ledge behind the waterfall can be reached")
	check(all_of("LostLight.gd").all(func(l): return l.leader == player), "the climbs find all three lights")
	gm.visit = ""
	await load_level(7)
	check(await climb([[1500, 460], [1620, 150]]), "the second bud can be reached")
	check(await climb([[2060, 380], [2210, 60], [2370, -80], [2230, -210], [2050, -330]]), "the third bud and the gate can be reached")

func test_garden_gift():
	await load_garden()
	var oru = all_of("Oru.gd")[0]
	var gate = all_of("GardenGate.gd")[0]
	var lights = all_of("LostLight.gd")
	await put(player, 1100, 640)
	await frames(8)
	check(player.health == 3 and player.global_position.y < 500.0, "falling in the water is harmless")
	await put(player, oru.position.x - 60.0, 468)
	await frames(10)
	check(paused and find_script("Dialogue.gd") != null, "Oru speaks and the game waits")
	await read_all()
	check(not paused and not gm.heartseed, "nothing is given before the lights are home")
	await frames(30)
	check(not paused, "Oru does not repeat the greeting")
	for light in lights:
		await put(player, light.position.x, light.position.y + 40.0)
		await frames(4)
	check(lights.all(func(l): return l.leader == player), "the lights follow the player")
	await put(player, oru.position.x - 60.0, 468)
	await frames(10)
	await read_all()
	check(gm.heartseed and player.seed_ready and gate.is_open, "Oru gives the Heartseed and opens the gate")
	await frames(70)
	await put(player, gate.position.x, gate.position.y)
	await frames(10)
	world = current_scene
	player = world.get_node("Player")
	var setup = world.get_node("GameSetup")
	check(not setup.plan.is_garden and gm.visit == "" and gm.current_level == 7, "the gate leads back to level 7")
	check(player.global_position.distance_to(setup.spots[2]) < 60.0, "the way back ends further along")
	check(player.seed_ready and all_of("Bud.gd").all(func(b): return b.awake), "the seed came along and the buds stay awake")
	gm.heartseed = false
	gm.load_run()
	check(gm.heartseed and gm.current_level == 7, "the seed is saved with the run")
	gm.reset()
	check(not gm.heartseed and gm.garden_found, "a new run starts without it, but remembers the garden")

func test_heartseed():
	gm.heartseed = true
	await load_level(2)
	await clear_enemies()
	await put(player, 200, 460)
	for i in 3:
		player.invincible_timer = 0.0
		player.take_damage(1, "spikes")
	check(player.invincible_timer > 1.8, "the seed gives two safe seconds, %.1f" % player.invincible_timer)
	check(is_equal_approx(player.health, 1.5) and not player.seed_ready, "the seed stops the killing blow, health %s" % player.health)
	player.invincible_timer = 0.0
	player.take_damage(5, "spikes")
	await frames(3)
	check(play_log_events().back() == "death", "it works once per level")
	gm.advance_level()
	await load_level(gm.current_level)
	check(player.seed_ready, "the next level wakes it again")

func play_log_events() -> Array:
	return Array(FileAccess.get_file_as_string(play_log.file).strip_edges().split("\n")).map(func(line): return line.split(",")[6])

func test_garden_quit():
	gm.current_level = 7
	gm.checkpoint = 1
	gm.save_run()
	await load_garden()
	await press(KEY_ESCAPE)
	await press(KEY_Q)
	await frames(4)
	await press(KEY_ENTER)
	await frames(6)
	check(gm.visit == "" and gm.current_level == 7 and not current_scene.get_node("GameSetup").plan.is_garden, "quitting in the garden continues in level 7")
	await press(KEY_ESCAPE)
	await press(KEY_Q)
	await frames(4)
	await press(KEY_P)
	var menu = find_script("LevelSelect.gd")
	menu.chosen.emit(0)
	await frames(6)
	check(gm.practice and current_scene.get_node("GameSetup").plan.is_garden, "a found garden can be visited from practice")

func quit_and_continue():
	await press(KEY_ESCAPE)
	await press(KEY_Q)
	await frames(4)
	await press(KEY_ENTER)
	await frames(6)
	world = current_scene
	player = world.get_node("Player")

# Straight to Oru's gift and back through the gate.
func finish_garden():
	await frames(3)
	world = current_scene
	player = world.get_node("Player")
	var setup = world.get_node("GameSetup")
	setup._on_gift()
	await frames(2)
	return setup

func test_garden_rogue():
	gm.mode = "rogue"
	gm.current_level = 7
	gm.save_run()
	await load_garden()
	gm.orb_count = 9
	var setup = await finish_garden()
	setup._leave_garden()
	await frames(6)
	world = current_scene
	player = world.get_node("Player")
	check(gm.heartseed and player.global_position.distance_to(world.get_node("GameSetup").spots[2]) < 60.0, "rogue comes back past the gate with the seed")
	await quit_and_continue()
	check(gm.mode == "rogue" and gm.current_level == 7 and gm.checkpoint == 0 and gm.orb_count == 0, "a rogue level starts over, checkpoint %d, orbs %d" % [gm.checkpoint, gm.orb_count])
	check(not gm.heartseed, "what was gained on an unfinished rogue level is lost")

func test_garden_flags():
	gm.checkpoint = 3
	await load_level(7)
	world.get_node("GameSetup")._enter_garden()
	await frames(6)
	var setup = await finish_garden()
	var file = ConfigFile.new()
	file.load(gm._save_path())
	check(file.get_value("run", "checkpoint") == 3, "the gift saves the furthest flag, %s" % file.get_value("run", "checkpoint"))
	setup._leave_garden()
	await frames(6)
	check(gm.checkpoint == 3, "the garden does not undo a flag, checkpoint %d" % gm.checkpoint)

func test_seed_quit():
	gm.current_level = 2
	gm.heartseed = true
	gm.save_run()
	await load_level(2)
	await clear_enemies()
	player.invincible_timer = 0.0
	player.take_damage(9, "spikes")
	check(not player.seed_ready and gm.heartseed, "the seed is used")
	await quit_and_continue()
	check(gm.heartseed and not player.seed_ready, "quitting does not recharge the seed")
	gm.advance_level()
	gm.load_run()
	await load_level(3)
	check(player.seed_ready, "clearing the level does")

func test_dialogue():
	await load_garden()
	var oru = all_of("Oru.gd")[0]
	await put(player, oru.position.x - 60.0, 468)
	await frames(10)
	var box = find_script("Dialogue.gd")
	var panel = box.get_children().filter(func(n): return n is Panel)[0]
	check(is_equal_approx(panel.position.x * 2.0 + panel.size.x, 1152.0), "the speech box is centred")
	var full = settings.values.fullscreen
	await press(KEY_F11)
	check(settings.values.fullscreen != full, "F11 works while Oru speaks")
	await press(KEY_F11)
	var menu = find_script("PauseMenu.gd")
	var page = box._page
	await press(KEY_ESCAPE)
	check(menu.visible and paused, "Esc pauses while Oru speaks")
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	check(box._page == page, "the speech waits behind the pause menu")
	await press(KEY_ESCAPE)
	check(not menu.visible and paused and find_script("Dialogue.gd") == box, "resuming returns to the speech")
	while box._page < box._pages.size() - 1: await press(KEY_ENTER)
	await press(KEY_ENTER)
	if find_script("Dialogue.gd"):
		box._shown = 999.0
		var e = InputEventKey.new()
		e.physical_keycode = KEY_Z
		e.keycode = KEY_Z
		e.pressed = true
		Input.parse_input_event(e)
		var swung = false
		for i in 30:
			await physics_frame
			swung = swung or player.attack_cooldown > 0.0
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		for i in 20:
			await physics_frame
			swung = swung or player.attack_cooldown > 0.0
		check(not swung, "closing the speech with attack does not swing at Oru")
	check(not paused and find_script("Dialogue.gd") == null, "the speech closes")

	await load_garden()
	await put(player, all_of("Oru.gd")[0].position.x - 60.0, 468)
	await frames(10)
	await quit_and_continue()
	check(not paused and current_scene.name == "World", "quitting in the middle of a speech leaves nothing paused")

func test_mushroom():
	await load_garden()
	var pad = world.get_node("Hazards").get_children().filter(func(n): return "skin" in n and n.skin)[0]
	await put(player, pad.position.x, 440)
	var least = 1.0
	for i in 30:
		await process_frame
		least = minf(least, pad.skin.scale.y)
	check(least < 0.9, "mushrooms squash when jumped on")
	pad.configure(75.0, 880.0)
	await frames(3)
	check(is_instance_valid(pad.skin) and pad.skin.get_parent() == pad, "a changed pad keeps its mushroom")

func test_deflect_once():
	var source = FileAccess.get_file_as_string("res://scripts/Projectile.gd")
	check(source.find("if from_player: return", source.find("func deflect")) < source.find("Sound.play(\"deflect\")"), "only enemy shots ring when deflected")

func test_garden_log():
	DirAccess.remove_absolute(play_log.file)
	await load_garden()
	await put(player, 890, 640)
	await frames(8)
	var rows = Array(FileAccess.get_file_as_string(play_log.file).strip_edges().split("\n")).slice(1).map(func(line): return line.split(","))
	check(rows.any(func(r): return r[6] == "fall") and rows.all(func(r): return r[5] == "0"), "the garden is logged apart from level 7")

func test_stones():
	for level in [2, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, 17, 18, 19, 20] + range(21, 51):
		var plan = LevelPlan.new(level)
		check(plan.stones.size() == 1, "level %d has a stone" % level)
		for stone in plan.stones:
			for i in range(1, plan.respawns.size()):
				check(absf(stone.x - plan.respawns[i].x) >= 60.0, "level %d stone stands clear of flag %d" % [level, i])

func test_practice_victory():
	gm.start_practice(50)
	await sit_down()
	await frames(400)
	await read_all()
	await frames(3)
	await press(KEY_ESCAPE)
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	await frames(5)
	check(current_scene.name == "Title" and not gm.practice and not paused, "winning in practice returns to the title")

# Plays the shop with every orb in levels 1 to 10, always buying the cheapest lasting upgrade first.
func test_shop_pace():
	var shop = load("res://scripts/OrbShop.gd")
	var maxed_at = 0
	for level in range(1, 11):
		await load_level(level)
		var orbs = world.get_node("Collectibles").get_child_count()
		for foe in world.get_node("Enemies").get_children(): orbs += foe.orb_drops
		var start = orbs
		for option in ([1, 3] if shop.price(1) <= shop.price(3) else [3, 1]):
			if shop.is_maxed(option) or option == 1 and shop.has_all_health() or orbs < shop.price(option): continue
			orbs -= shop.price(option)
			if option == 1: gm.player_max_health += 1
			else: gm.max_dash_charges += 1
		if not maxed_at and shop.has_all_health() and shop.is_maxed(3): maxed_at = level
		print("level %d: %d orbs, %d left, %d HP, %d dashes" % [level, start, orbs, gm.player_max_health, gm.max_dash_charges])
		check(start >= shop.SPEED_COST + 5, "level %d has enough orbs to buy something" % level)
	check(maxed_at == 0 or maxed_at >= 6, "even a perfect player isn't maxed before level 6, was at %d" % maxed_at)

func test_boss_names():
	for item in [[5, "Nebula Sentinel"], [10, "Void Guardian"], [25, "Grown Watchman"], [30, "The First Gardener"], [35, "The First Watchman"], [40, "Keeper of the Fires"], [45, "The Last Watchman"], [50, "The Void"]]:
		await load_level(item[0])
		check(get_nodes_in_group("bosses")[0].display_name == item[1], "level %d is guarded by %s" % item)

func test_boss_phases():
	await load_level(5)
	var boss = get_nodes_in_group("bosses")[0]
	check(boss.max_health == 15, "the sentinel has 15 HP")
	await put(player, 1300, 468)
	player.invincible_timer = 99.0
	await frames(5)
	boss.take_damage(10)
	await frames(3)
	check(boss.phase == 2 and boss._shield_timer > 0.0, "the sentinel opens its second phase with a shield")
	await load_level(10)
	boss = get_nodes_in_group("bosses")[0]
	check(boss.max_health == 30, "the guardian has 30 HP")
	await put(player, 1500, 468)
	for damage in [13, 9]:
		player.invincible_timer = 99.0
		await frames(5)
		boss.take_damage(damage)
		var slammed = false
		for i in 60:
			await physics_frame
			slammed = slammed or boss._slamming
		check(slammed, "the guardian opens phase %d with a slam" % boss.phase)
		await frames(90)

func test_level_1_calm():
	for foe in world.get_node("Enemies").get_children():
		check(foe.get_script().resource_path.ends_with("/Enemy.gd"), "level 1 has only soldiers, not %s" % foe.name)
	check(world.get_node("Enemies").get_child_count() <= 7, "level 1 has no more enemies than level 2")
	for node in world.get_node("Hazards").get_children(): check(not node.name.begins_with("Laser"), "level 1 has no lasers")

func shape_box(body: Node2D) -> Rect2:
	var shape = body.get_children().filter(func(n): return n is CollisionShape2D)[0]
	return Rect2(shape.global_position - shape.shape.size / 2.0, shape.shape.size)

# Level 1 lives in the scene, so its layout is read from what was really built.
# A slot about as wide as the player, between two things at the same height, is a trap.
func is_trap(a: Rect2, b: Rect2) -> bool:
	var slot = maxf(a.position.x, b.position.x) - minf(a.end.x, b.end.x)
	return slot > 14.0 and slot < 34.0 and a.position.y < b.end.y and b.position.y < a.end.y

func test_level_1_layout():
	await clear_enemies()
	var boxes = {}
	for node in world.get_node("Platforms").get_children() + world.get_node("Hazards").get_children():
		if not node is StaticBody2D and not node is AnimatableBody2D: continue
		var box = shape_box(node)
		if node is AnimatableBody2D:
			box.position += node._start_pos - node.position
			box = box.merge(Rect2(box.position + node.travel, box.size))
		boxes[node.name] = box
	var names = boxes.keys()
	for i in names.size():
		for j in i:
			var a = boxes[names[i]]
			var b = boxes[names[j]]
			check(not is_trap(a, b), "level 1: the player fits badly between %s and %s" % [names[i], names[j]])
			check(not a.intersects(b), "level 1: %s runs into %s" % [names[i], names[j]])
			var low = a if a.position.y > b.position.y else b
			var high = b if low == a else a
			var shared = minf(low.end.x, high.end.x) - maxf(low.position.x, high.position.x)
			check(shared <= 0.0 or low.position.y - high.end.y >= 58.0, "level 1: no headroom between %s and %s, %d" % [names[i], names[j], low.position.y - high.end.y])
	for spike in world.get_node("Hazards").get_children().filter(func(n): return n.name.begins_with("Spike")):
		var box = shape_box(spike)
		check(boxes.values().any(func(b): return b.position.x <= box.position.x and b.end.x >= box.end.x and absf(b.position.y - box.end.y) <= 6.0), "level 1: %s stands on something" % spike.name)
	var items = []
	for group in ["Collectibles", "PowerUps", "WeaponPickups"]: items += world.get_node(group).get_children()
	for i in items.size():
		for j in i:
			check(items[i].position.distance_to(items[j].position) >= 30.0, "level 1: two pickups at %s" % items[i].position)
	await load_level(1)
	var foes = world.get_node("Enemies").get_children()
	for i in foes.size():
		for j in i:
			check(foes[i].position.distance_to(foes[j].position) >= 60.0, "level 1: %s starts on %s" % [foes[i].name, foes[j].name])

# A foothold for the bot, read from the level 1 scene.
func step_at(name: String) -> Dictionary:
	var node = world.get_node_or_null("Platforms/" + name)
	if not node: node = world.get_node("Hazards/" + name)
	var box = shape_box(node)
	var kind = "mover" if "_start_pos" in node else "bounce" if name.begins_with("Bounce") else "platform"
	return {"kind": kind, "x": box.get_center().x, "y": box.position.y, "w": box.size.x, "node": node, "travel": node.travel if kind == "mover" else Vector2.ZERO}

func test_level_1_routes():
	for names in [
		["Ground", "VoidBridge1", "CrumbPlat1", "Bounce1", "Platform4", "VoidBridge2", "GroundB", "Z3_Descent", "GroundC"],
		["GroundC", "RiftDrift1", "GroundD"],
		["Z3_Step1", "Z3_Step2", "SpireLift1", "Z3_Peak", "CrumbPlat2", "SpireLift2"],
		["GroundC", "Z4_Isle1", "CrumbPlat3", "Z4_Isle2", "Z4_Isle3", "CrumbPlat4", "Z5_Gate"],
		["GroundD", "Bounce3", "Z5_Throne", "SanctumFloat", "Z5_Final"]]:
		await load_level(1)
		await clear_enemies()
		var route = names.map(step_at)
		await put(player, route[0].x, route[0].y)
		check(await follow(route), "level 1 route %s to %s can be walked" % [names[0], names[-1]])

func test_veil_swap():
	await clear_enemies()
	await put(player, 200, 470)
	for weapon in ["star_cannon", "void_blade", "nebula_scatter", "pulse_gun"]:
		player.owned_weapons = [weapon, "dagger"]
		player.current_weapon = weapon
		player._attack()
		player._cycle_weapon()
		await frames(5)
		check(player.current_weapon == "dagger" and not player.misty_veil_active, "%s shows the player after a swap" % weapon)
		await frames(40)
		check(player.misty_veil_active, "the veil comes back")

func test_foes_and_spikes():
	for level in [2, 4, 7, 23, 34, 45]:
		await load_level(level)
		await put(player, 60, 400)
		var foes = world.get_node("Enemies").get_children().filter(func(f): return f._hurt_area and not f.is_in_group("bosses") and not f.get_script().resource_path.ends_with("Hopper.gd") and not f.get_script().resource_path.ends_with("Wisp.gd"))
		var spikes = world.get_node("GameSetup").plan.spikes
		var inside = 0
		for i in 400:
			await physics_frame
			for foe in foes:
				if spikes.any(func(s): return absf(foe.global_position.x - s.pos.x) < s.w / 2.0 and absf(foe.global_position.y - s.pos.y) < 20.0): inside += 1
		check(inside == 0, "level %d foes keep out of the spikes, %d frames inside" % [level, inside])

func test_wall_dash():
	await clear_enemies()
	await put(player, 1030, 484)
	player.global_position = Vector2(1034, 480)
	Input.action_press("move_right")
	player.velocity = Vector2(0, 50)
	await frames(6)
	check(player._wall_sliding, "slides first")
	var x = player.global_position.x
	await press(KEY_SHIFT)
	await frames(2)
	check(player.global_position.x < x - 25.0 and not player._wall_sliding, "a dash from a wall goes away from it, moved %d" % (player.global_position.x - x))
	Input.action_release("move_right")

func test_crumble_return():
	await clear_enemies()
	var plat = world.get_node("Hazards/CrumbPlat4")
	var home = plat.position
	plat._state = plat.State.GONE
	plat._collision.disabled = true
	plat.visible = false
	plat._timer = 0.3
	player.set_physics_process(false)
	await put(player, home.x, home.y + 20.0)
	await frames(40)
	check(plat._collision.disabled, "a plank waits while the player is in its place")
	await put(player, home.x, home.y - 150.0)
	await frames(5)
	check(not plat._collision.disabled and plat.visible and plat.position == home, "then it comes back")

func test_boss_sleep():
	for level in range(5, 51, 5):
		gm.checkpoint = 0
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		# Their shots would look like the boss's.
		for foe in world.get_node("Enemies").get_children():
			if foe != boss: foe.queue_free()
		var home = boss.position
		var arena = world.get_node("GameSetup").plan.respawns.back().x - 60.0
		player.set_physics_process(false)
		player.invincible_timer = 99.0
		await put(player, arena - 60.0, 300)
		await frames(120)
		boss.take_damage(5)
		var shots = world.get_children().filter(func(n): return n is Area2D and "proj_size" in n)
		check(boss.position.distance_to(home) < 10.0 and shots.is_empty() and not world.get_node("HUD/BossBarBG").visible, "level %d boss sleeps until the player arrives" % level)
		check(boss.health == boss.max_health, "level %d boss can't be hurt from outside the arena" % level)
		await put(player, arena + 60.0, 460)
		await frames(60)
		check(absf(boss.position.x - home.x) > 10.0 and world.get_node("HUD/BossBarBG").visible, "level %d boss wakes in the arena" % level)
		boss.take_damage(1)
		check(boss.health < boss.max_health, "level %d boss can be hurt in the arena" % level)
		await put(player, arena - 60.0, 300)
		boss.restart()
		await frames(60)
		check(absf(boss.position.x - home.x) < 10.0 and boss.phase == 1 and not world.get_node("HUD/BossBarBG").visible and root.get_node("Sound").track != "boss", "level %d boss sleeps again after starting over" % level)

func test_low_shots():
	for weapon in ["pulse_gun", "nebula_scatter", "star_cannon"]:
		var hopper = await lone_foe("Hopper.gd", 1260)
		hopper.health = 9
		await frames(20)
		hopper.set_physics_process(false)
		await put(player, 1180, 470)
		await frames(20)
		player.current_weapon = weapon
		player._facing = 1.0
		player._attack()
		await frames(30)
		check(hopper.health < 9, "%s hits a hopper on flat ground" % weapon)

func test_dash_rest():
	await clear_enemies()
	for charges in [2, 4]:
		player.max_dash_charges = charges
		player.respawn(Vector2(1150, 475))
		player.invincible_timer = 0.0
		await frames(5)
		var open = 0
		var dashes = 0
		for i in 240:
			player._facing = 1.0 if player.global_position.x < 1300 else -1.0
			if player.dash_charges > 0 and not player._dashing:
				player._start_dash()
				dashes += 1
			await physics_frame
			if player.invincible_timer <= 0.0: open += 1
		check(open > 30, "%d dashes on the ground leave the player open, %d frames of 240" % [charges, open])
		check(dashes > charges * 2, "dashes still come back, %d in 4 seconds" % dashes)

func test_boss_resume():
	for level in [5, 10]:
		gm.checkpoint = 0
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		var home = boss.position.x
		var spots = world.get_node("GameSetup").spots
		var sound = root.get_node("Sound")
		await put(player, spots[-1].x, spots[-1].y)
		await frames(90)
		check(sound.track == "boss", "the fight is on")
		var fade = sound._fade
		boss.health = 3
		player.invincible_timer = 0.0
		player.take_damage(ceili(player.health))
		var hidden = 0
		for i in 10:
			await physics_frame
			if not world.get_node("HUD/BossBarBG").visible: hidden += 1
		check(hidden == 0 and sound._fade == fade and sound.track == "boss", "level %d keeps its boss bar and music on a retry" % level)
		check(boss.health == boss.max_health and absf(boss.position.x - home) < 40.0, "level %d boss still starts over" % level)

func tap_jump():
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")

func test_jump_buffer():
	await clear_enemies()
	for item in [[18.0, true], [90.0, false]]:
		await put(player, 1400, 475)
		await frames(5)
		var floor_y = player.global_position.y
		# One frame in the air first, so the player no longer counts as standing.
		player.global_position.y = floor_y - 100.0
		await frames(2)
		player.global_position.y = floor_y - item[0]
		player.velocity = Vector2(0, 250)
		player.jumps_remaining = 0
		await tap_jump()
		var highest = 0.0
		for i in 40:
			await physics_frame
			highest = maxf(highest, floor_y - player.global_position.y) if player.velocity.y < 0.0 else highest
		check((highest > 60.0) == item[1], "a jump pressed %dpx above the floor %s" % [item[0], "counts" if item[1] else "is too early"])
	player.jumps_remaining = 0
	player._jump_buffer = 0.1
	player.bounce(880.0)
	await frames(3)
	check(player.velocity.y < -750.0, "an early jump does not cut a bounce short, speed %d" % player.velocity.y)

func test_dash_pips():
	gm.max_dash_charges = 3
	await load_level(1)
	var pips = world.get_node("HUD")._dash_pips
	var lit = func(): return pips.filter(func(p): return p.color.g > 0.9).size()
	await put(player, 200, 350)
	await frames(30)
	check(pips.size() == 3 and lit.call() == 3, "a pip for every dash")
	player._start_dash()
	await frames(4)
	check(lit.call() == 2, "a spent dash goes dark, %d lit" % lit.call())
	await frames(40)
	check(lit.call() == 3, "and lights up again")

func test_weapon_keys():
	player.owned_weapons = ["dagger", "pulse_gun", "void_blade"]
	for item in [[KEY_3, "pulse_gun"], [KEY_2, "void_blade"], [KEY_5, "void_blade"], [KEY_1, "dagger"], [KEY_KP_3, "pulse_gun"], [KEY_KP_0, "pulse_gun"], [KEY_KP_1, "dagger"]]:
		await press(item[0])
		check(player.current_weapon == item[1], "key %s leaves %s in hand" % [OS.get_keycode_string(item[0]), player.current_weapon])
	for item in [[MOUSE_BUTTON_WHEEL_DOWN, "pulse_gun"], [MOUSE_BUTTON_WHEEL_UP, "dagger"], [MOUSE_BUTTON_WHEEL_UP, "void_blade"]]:
		for down in [true, false]:
			var e = InputEventMouseButton.new()
			e.button_index = item[0]
			e.pressed = down
			Input.parse_input_event(e)
			await frames(2)
		check(player.current_weapon == item[1], "the wheel picks %s" % player.current_weapon)
	check(world.get_node("HUD").weapon_label.text == "[Void Blade]", "the HUD follows")

func test_rogue_best():
	gm.best_rogue_level = 0
	gm.current_level = 8
	gm.advance_level()
	check(gm.best_rogue_level == 0, "adventure doesn't count")
	gm.mode = "rogue"
	gm.current_level = 6
	gm.advance_level()
	gm.reset()
	gm.advance_level()
	gm.reset()
	gm.best_rogue_level = 0
	gm._ready()
	check(gm.best_rogue_level == 7, "the best rogue level outlives the run, is %d" % gm.best_rogue_level)
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	var texts = current_scene.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(texts.any(func(t): return "Best: level 7" in t), "the title shows it")
	gm.mode = "rogue"
	gm.current_level = 50
	await sit_down()
	await frames(400)
	await read_all()
	await frames(3)
	check(gm.best_rogue_level == 51, "beating rogue counts too")

func test_extras():
	var wisps = 0
	var crushers = 0
	for level in range(21, 51):
		var plan = LevelPlan.new(level)
		var boxes = solids(plan)
		for foe in plan.foes.filter(func(f): return f.kind == "wisp"):
			wisps += 1
			check(boxes.all(func(b): return not b.grow(20.0).has_point(foe.pos)), "level %d wisp starts inside something" % level)
			for point in plan.respawns: check(point.distance_to(foe.pos) > 300.0, "level %d wisp waits at a respawn" % level)
		for crusher in plan.crushers:
			crushers += 1
			for point in plan.respawns: check(absf(point.x - crusher.pos.x) > 150.0, "level %d crusher hangs over a respawn" % level)
			var floor_y = crusher.pos.y + crusher.drop
			check(plan.path.any(func(f): return is_equal_approx(f.y, floor_y) and absf(f.x - crusher.pos.x) < f.w / 2.0 - (80.0 if f.kind == "ground" else 0.0)), "level %d crusher lands on something" % level)
	check(wisps >= 15 and crushers >= 12, "later levels have %d wisps and %d crushers" % [wisps, crushers])

func test_wisp_dart():
	var wisp = await lone_foe("Wisp.gd", 3330)
	wisp._home = Vector2(3330, 440)
	player.current_weapon = "pulse_gun"
	player.owned_weapons = ["pulse_gun"]
	player.invincible_timer = 99.0
	await put(player, 3500, 470)
	while wisp.state != wisp.State.FLARING: await physics_frame
	var flare = 0
	while wisp.state == wisp.State.FLARING:
		flare += 1
		await physics_frame
	check(flare >= 18 and flare <= 24, "a wisp flares before it darts, %d frames" % flare)
	var heading = wisp.velocity
	check(heading.x > 250.0, "then darts at the player")
	await put(player, 3200, 470)
	check(wisp.state == wisp.State.DARTING and wisp.velocity.is_equal_approx(heading), "a dart does not turn after a player who dodged")
	await frames(50)
	check(wisp.state == wisp.State.DRIFTING and wisp.velocity.length() < 100.0, "it rests after a dart")

func test_crushed_foes():
	await load_level(4)
	await clear_enemies()
	var crusher = find_script("Crusher.gd")
	player.invincible_timer = 99.0
	var guard = load("res://scripts/ShieldedEnemy.gd").new()
	guard.position = Vector2(crusher.position.x + 10.0, 464)
	world.get_node("Enemies").add_child(guard)
	guard.health = 9
	guard._speed = 0.0
	await frames(60)
	check(crusher.state == crusher.State.WAITING, "an enemy alone does not set a crusher off")
	await put(player, crusher.position.x - 30.0, 470)
	while crusher.state != crusher.State.RESTING: await physics_frame
	await frames(4)
	check(not is_instance_valid(guard), "a crusher flattens a guard, shield and all")
	guard = load("res://scripts/ShieldedEnemy.gd").new()
	guard.position = Vector2(crusher.position.x, 464)
	world.get_node("Enemies").add_child(guard)
	crusher._timer = 0.4
	await frames(10)
	check(is_instance_valid(guard), "a stone at rest hurts no enemies")

func test_crusher_lure():
	for gap in [0.0, 40.0]:
		await load_level(4)
		await clear_enemies()
		var crusher = find_script("Crusher.gd")
		player.current_weapon = "pulse_gun"
		player.owned_weapons = ["pulse_gun"]
		await put(player, crusher.position.x - 90.0, 468)
		var guard = null
		if gap > 0.0:
			player.invincible_timer = 99.0
			guard = load("res://scripts/ShieldedEnemy.gd").new()
			guard.position = Vector2(crusher.position.x - 45.0 - gap, 464)
			world.get_node("Enemies").add_child(guard)
			await frames(2)
		Input.action_press("move_right")
		for i in 60:
			await physics_frame
			if player.global_position.x > crusher.position.x + 60.0: Input.action_release("move_right")
		Input.action_release("move_right")
		check(crusher.state != crusher.State.WAITING, "running underneath sets a crusher off")
		if guard == null: check(player.health == 3, "a player who keeps running gets through unharmed")
		check(not is_instance_valid(guard), "a guard chasing close behind is crushed")

func test_wisp_aim():
	for early in [true, false]:
		var wisp = await lone_foe("Wisp.gd", 3330)
		wisp._home = Vector2(3330, 440)
		player.current_weapon = "pulse_gun"
		player.owned_weapons = ["pulse_gun"]
		player.invincible_timer = 99.0
		await put(player, 3440, 468)
		while wisp.state != wisp.State.FLARING or wisp._wait > (0.3 if early else 0.1): await physics_frame
		var moved = Vector2(3390, 330)
		player.set_physics_process(false)
		player.global_position = moved
		var before = wisp.position.direction_to(Vector2(3440, 444))
		while wisp.state != wisp.State.DARTING: await physics_frame
		var after = wisp.position.direction_to(moved + Vector2(0, -24))
		var heading = wisp.velocity.normalized()
		check(heading.dot(after if early else before) > 0.98, "a wisp %s, heading %s" % ["follows a move early in the flare" if early else "does not follow a late dodge", heading])
		player.set_physics_process(true)
		wisp.queue_free()

func test_wisp_bounce():
	for level in range(11, 51):
		var plan = LevelPlan.new(level)
		for foe in plan.foes.filter(func(f): return f.kind == "wisp"):
			for i in plan.path.size() - 1:
				if plan.path[i].kind != "bounce": continue
				check(absf(foe.pos.x - plan.path[i].x) > 60.0 and absf(foe.pos.x - plan.path[i + 1].x) > 60.0, "level %d wisp hangs over a bounce at %s" % [level, foe.pos])
	for delay in [28, 36, 44, 52]:
		await load_level(7)
		var wisps = world.get_node("Enemies").get_children().filter(func(n): return n.get_script().resource_path.ends_with("/Wisp.gd"))
		var wisp = wisps.filter(func(w): return w.position.x > 3300.0)[0]
		wisp._t = delay
		for foe in world.get_node("Enemies").get_children():
			if foe != wisp: foe.queue_free()
		await frames(2)
		player.current_weapon = "pulse_gun"
		player.owned_weapons = ["pulse_gun"]
		player.invincible_timer = 0.0
		await put(player, 3365, 405)
		var warned = false
		for i in 110:
			await physics_frame
			if i == delay: Input.action_press("move_right")
			if player.global_position.x > 3515.0: Input.action_release("move_right")
			warned = warned or wisp.state == wisp.State.DARTING
			if not warned: check(player.health == 3, "the last wisp in level 7 warns before it touches a bouncing player")
			if player.health < 3: break
		Input.action_release("move_right")

func write_save(text: String):
	var out = FileAccess.open(gm._save_path(), FileAccess.WRITE)
	out.store_string("[run]\n" + text)
	out.close()

func test_safe_saves():
	write_save("current_level=900\ncheckpoint=-4\norb_count=-9\nplayer_health=99.0\nplayer_max_health=5000\nmax_dash_charges=100000\nplates=70\nowned_weapons=[]\nnext_speed_mult=50.0\nnext_damage_mult=99\n")
	check(gm.load_run(), "an odd save still loads")
	check([gm.current_level, gm.checkpoint, gm.orb_count, gm.player_max_health, gm.player_health, gm.max_dash_charges, gm.plates, gm.next_damage_mult] == [50, 0, 0, 8, 8.0, 4, 3, 2], "saved numbers are held to what the game allows")
	check(gm.owned_weapons == ["dagger"], "there is always a dagger")
	write_save("current_level=\"three\"\nplayer_max_health=[1]\nowned_weapons=[7, \"bomb\", \"pulse_gun\", \"pulse_gun\"]\nheartseed=5\n")
	check(gm.load_run() and gm.current_level == 1 and gm.player_max_health == 3 and not gm.heartseed, "values of the wrong kind are ignored")
	check(gm.owned_weapons == ["dagger", "pulse_gun"], "unknown weapons are dropped, got %s" % [gm.owned_weapons])
	check(gm.saved_level("adventure") == 1, "the title copes with a bad level")
	await load_level(2)
	check(player.current_weapon == "dagger", "a repaired save can be played")
	write_save("current_level=5\nplayer_max_health=8\nmax_dash_charges=4\nowned_weapons=[\"dagger\", \"void_blade\"]\n")
	check(gm.load_run() and gm.player_max_health == 8 and gm.max_dash_charges == 4 and gm.owned_weapons == ["dagger", "void_blade"], "a full set of upgrades is kept")
	for trick in ["Object(RefCounted)", "Resource(\"res://scripts/Orb.gd\")", "Object ; note\n(RefCounted)"]:
		write_save("current_level=5\norb_count=%s\n" % trick)
		check(not gm.load_run() and gm.saved_level("adventure") == 0, "a save with an object in it is refused")
	gm.reset()
	var out = FileAccess.open(gm.relic_file, FileAccess.WRITE)
	out.store_string("[relics]\nlevels=[3, 3, 99, \"x\", 1]\nbest_rogue=4000\n")
	out.close()
	gm._ready()
	check(gm.relics == [1, 3] and gm.best_rogue_level == 51, "relics are checked too, got %s" % [gm.relics])
	gm.relics = []
	gm.best_rogue_level = 0
	out = FileAccess.open(settings.file, FileAccess.WRITE)
	out.store_string("[settings]\nmusic=40.0\neffects=\"loud\"\n")
	out.close()
	settings.load_values()
	check(settings.values.music == 1.0 and settings.values.effects is float, "volumes stay in range")
	DirAccess.remove_absolute(settings.file)

func test_log_reader():
	var path = ProjectSettings.globalize_path("user://test_bad_log_%d.csv" % OS.get_process_id())
	var out = FileAccess.open(path, FileAccess.WRITE)
	var row = "t,v,1,Linux,rogue,3,clear,%s,0,"
	out.store_string("\n".join([play_log.HEADER, row % "12.5", row % "abc", "t,v,1,Li"]))
	out.close()
	var output = []
	var code = -1
	# Windows usually calls it python.
	for python in ["python3", "python"]:
		output.clear()
		code = OS.execute(python, [ProjectSettings.globalize_path("res://tools/read_logs.py"), path], output, true)
		if code == 0: break
	check(code == 0 and "Skipped 2 damaged lines" in output[0] and "12" in output[0], "the log reader skips damaged lines: %s" % [output])
	DirAccess.remove_absolute(path)

func test_embers():
	for found in [9, 10, 20, 30, 40, 50]:
		gm.relics = range(1, found + 1)
		await load_garden()
		await put(player, all_of("Oru.gd")[0].position.x - 60.0, 468)
		await frames(10)
		var pages = " ".join(find_script("Dialogue.gd")._pages)
		check(("embers" in pages) == (found >= 10) and ("seeds" in pages) == (found >= 20) and ("song" in pages) == (found >= 30) and ("hook" in pages) == (found >= 40) and ("letters" in pages) == (found == 50), "Oru speaks of each set only to a player with all of it, %d" % found)
		await read_all()
	gm.relics = []

func test_throne_flower():
	for seeded in [false, true]:
		gm.visit = ""
		gm.heartseed = seeded
		await load_level(10)
		var boss = get_nodes_in_group("bosses")[0]
		boss.position.y -= 60.0
		boss.die()
		await frames(5)
		var flower = find_script("ThroneFlower.gd")
		check((flower != null) == seeded, "a flower grows on the throne room floor only with the Heartseed")
		if flower: check(is_equal_approx(flower.position.y, 468.0), "the flower stands on the floor, %s" % flower.position.y)

func test_pad_menus():
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	for item in [[JOY_BUTTON_RIGHT_SHOULDER, "LevelSelect.gd"], [JOY_BUTTON_LEFT_SHOULDER, "OptionsMenu.gd"], [JOY_BUTTON_X, "RelicMenu.gd"]]:
		await press_pad(item[0])
		check(find_script(item[1]) != null, "the gamepad opens %s" % item[1])
		await press_pad(JOY_BUTTON_B)
		check(find_script(item[1]) == null and current_scene.name == "Title", "B closes %s" % item[1])
	await press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	await press_pad(JOY_BUTTON_A)
	await frames(6)
	check(current_scene.name == "World" and gm.current_level == 2, "A picks a level, got %d" % gm.current_level)
	await press_pad(JOY_BUTTON_START)
	await press_pad(JOY_BUTTON_LEFT_SHOULDER)
	await press_pad(JOY_BUTTON_B)
	check(paused and find_script("OptionsMenu.gd") == null, "B leaves the options for the pause menu")

func open_shop(orbs: int) -> Node:
	await load_level(1)
	gm.orb_count = orbs
	await put(player, 3720, 470)
	await frames(3)
	return find_script("OrbShop.gd")

func test_shop_keys():
	for keys in [[KEY_1, KEY_2, KEY_3, KEY_4], [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4]]:
		var shop = await open_shop(40)
		check(paused, "shop is open")
		await press(keys[0])
		await press(KEY_LEFT)
		await press_pad(JOY_BUTTON_DPAD_LEFT)
		check(gm.orb_count == 40 and shop._choice == shop.GATE, "a key pressed on the way in does nothing, %d orbs" % gm.orb_count)
		await frames(30)
		for i in 4:
			await press(keys[i])
			check(shop._sold.size() == i + 1 and shop._sold.back() == i + 1, "%s buys item %d" % [OS.get_keycode_string(keys[i]), i + 1])
		gm.reset()

func test_shop_walk():
	var shop = await open_shop(20)
	await frames(30)
	check(shop._choice == shop.GATE, "the player starts at the gate")
	await press(KEY_SPACE)
	await press_pad(JOY_BUTTON_A)
	check(find_script("OrbShop.gd") == shop, "jumping into the exit does not skip the shop")
	await press(KEY_LEFT)
	check(shop._choice == 2 and shop._name_label.text == "Winged boots", "left of the gate are the boots")
	await press(KEY_A)
	await press(KEY_A)
	check(shop._choice == 1, "it ends at the last stall")
	await frames(70)
	check(absf(shop._hero.position.x - shop.ITEMS[0].x) < 90.0 and shop._hero.scale.x < 0.0, "the player walks there and looks at it")
	await press(KEY_ENTER)
	check(gm.player_max_health == 4 and gm.orb_count == 12 and shop._stalls[1].empty, "Enter buys it")
	await press(KEY_ENTER)
	check(gm.orb_count == 12 and shop._lamp._speech.text.begins_with("That was the only one"), "and only once")
	await frames(80)
	check(shop._stage.get_children().filter(func(n): return n is Sprite2D).size() == 1, "the orbs that flew over are gone")
	for i in 3: await press_pad(JOY_BUTTON_DPAD_RIGHT)
	await press_pad(JOY_BUTTON_A)
	check(shop._choice == 3 and gm.max_dash_charges == 3 and gm.orb_count == 0, "a gamepad walks and buys too")
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	check(shop._action_label.text == "10 more orbs needed", "it says what is missing, %s" % shop._action_label.text)
	for tilt in [-0.7, -0.9, -1.0, 0.1, -1.0, 0.0]:
		var e = InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_LEFT_X
		e.axis_value = tilt
		Input.parse_input_event(e)
		await frames(1)
	check(shop._choice == shop.GATE, "the stick moves one stall for each push, at %d" % shop._choice)
	await press(KEY_SPACE)
	await frames(5)
	check(not paused and gm.current_level == 2, "and the gate leads on")

	shop = await open_shop(20)
	await frames(30)
	await point(Vector2(822, 330), false)
	check(shop._choice == 3 and gm.orb_count == 20, "pointing at a stall walks there")
	await point(Vector2(1022, 330), true)
	check(shop._choice == 4 and gm.orb_count == 20, "a click on another one only walks")
	await point(Vector2(1022, 330), true)
	check(gm.next_damage_mult == 2 and gm.orb_count == 10, "a click on the chosen one buys")
	await point(Vector2(576, 560), true)
	check(shop._choice == 4, "a click elsewhere does nothing")

func point(spot: Vector2, click: bool):
	var e = InputEventMouseButton.new() if click else InputEventMouseMotion.new()
	e.position = spot
	if click:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
	else: e.relative = Vector2(20, 0)
	root.push_input(e, true)
	await frames(2)

func test_shop_fits():
	var script = load("res://scripts/OrbShop.gd")
	gm.player_max_health = gm.MAX_HEALTH
	var said = {}
	await load_level(1)
	paused = true
	for level in range(1, 50):
		gm.current_level = level
		var shop = script.new()
		current_scene.add_child(shop)
		said[shop._lamp._speech.text] = true
		for option in shop.ORDER:
			shop._choose(option, true)
			for label in shop.find_children("*", "Label", true, false):
				var room = 680.0 if label.get_parent() is Panel else 1130.0
				if label.get_parent() != shop._lamp: check(label.get_minimum_size().x <= room, "level %d: '%s' fits" % [level, label.text])
		check(shop._lamp._speech.size.x < 700.0, "the lamp keeps it short")
		shop.free()
	check(said.size() == 15, "the lamp has something to say in every zone, %d lines" % said.size())
	paused = false

func test_plates():
	for mode in ["adventure", "rogue"]:
		gm.mode = mode
		gm.reset()
		gm.current_level = 1
		gm.player_max_health = 7
		gm.player_health = 7.0
		await load_level(1)
		gm.orb_count = 99
		await put(player, 3720, 470)
		await frames(35)
		for i in 2: await press(KEY_1)
		check(gm.player_max_health == 8 and gm.plates == 0 and gm.orb_count == 79, "the last health is sold before any plate, %d orbs" % gm.orb_count)
		gm.orb_count = 0
		await press(KEY_ENTER)
		await frames(5)
		for price in [12, 18, 24]:
			world = current_scene
			player = world.get_node("Player")
			await clear_enemies()
			gm.orb_count = 99
			for foe in get_nodes_in_group("bosses"): foe.queue_free()
			await go_to_exit()
			await press(KEY_1)
			check(find_script("OrbShop.gd")._item(1).kind == "plate", "the first stall sells plates")
			check(gm.orb_count == 99 - price, "a plate costs %d, %d orbs left" % [price, gm.orb_count])
			if price == 24:
				await press(KEY_1)
				check(find_script("OrbShop.gd").is_maxed(1) and gm.plates == 3, "three plates are the most")
			await press(KEY_ENTER)
			await frames(5)
		world = current_scene
		player = world.get_node("Player")
		await clear_enemies()
		check(gm.plates == 3 and shown_plates() == 3, "%s: plates last between levels" % mode)
		var health = player.health
		await hurt(2)
		check(player.health == health and gm.plates == 2 and shown_plates() == 2 and player.invincible_timer > 0.5, "%s: a plate blocks a whole hit" % mode)
		await quit_and_continue()
		check(gm.plates == 2 and player.health == health, "%s: quitting doesn't mend a plate" % mode)
		await clear_enemies()
		for i in 2: await hurt(1)
		await hurt(1)
		check(gm.plates == 0 and player.health == health - 1.0, "%s: without plates a hit hurts again" % mode)
		gm.plates = 2
		gm.reset()
		check(gm.plates == 0, "a new run starts without plates")

func shown_plates() -> int:
	return current_scene.get_node("HUD")._plate_pips.filter(func(pip): return pip.visible).size()

func test_rogue_quit():
	gm.mode = "rogue"
	gm.heartseed = true
	gm.current_level = 2
	gm.player_max_health = 4
	gm.player_health = 4.0
	gm.save_run()
	await load_level(2)
	await clear_enemies()
	await hurt(3)
	player.health = 3.0
	await hurt(1)
	await quit_and_continue()
	check(gm.mode == "rogue" and gm.current_level == 2 and player.health == 1.0, "quitting a rogue level gives no health back, %s" % player.health)
	check(player.seed_ready, "an unused seed is still there")
	await clear_enemies()
	await hurt(1)
	check(player.health == 2.0 and not player.seed_ready, "the seed saves the player")
	await quit_and_continue()
	check(player.health == 2.0 and not player.seed_ready, "a used seed stays used and what it gave is kept, %s" % player.health)
	gm.player_health = player.health
	gm.advance_level()
	await load_level(3)
	check(player.health == 3.0 and player.seed_ready, "clearing the level heals and wakes the seed")
	await clear_enemies()
	player.seed_ready = false
	await hurt(9)
	check(gm.saved_level("rogue") == 0 and gm.current_level == 1, "dying still ends the run")

func hurt(amount: int):
	player.invincible_timer = 0.0
	player.take_damage(amount, "spikes")
	await frames(3)

func test_arenas():
	var routes = {
		45: [[2170, 468], [2300, 330], [2145, 215], [2300, 90]],
		50: [[2300, 468], [2440, 345], [2260, 220], [2080, 95]],
	}
	for level in routes:
		gm.checkpoint = 0
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		boss.set_physics_process(false)
		boss.position.x += 300.0
		check(await climb_free(routes[level]), "level %d arena can be climbed" % level)
	await load_level(50)
	await clear_foes()
	var boss = get_nodes_in_group("bosses")[0]
	boss.set_physics_process(false)
	for spot in [[2080, 345, true], [2440, 345, true], [2800, 345, true], [2000, 468, false]]:
		await put(player, spot[0], spot[1])
		player.health = gm.player_health
		player.invincible_timer = 0.0
		boss.position.x = spot[0] - 250.0
		boss.direction = 1.0
		boss._shoot(270.0, Vector2(40, -14), Color.WHITE, Vector2(18, 26))
		await frames(110)
		check((player.health == gm.player_health) == spot[2], "a shockwave only hits a player on the floor, at %s" % [spot])

func test_updraft():
	await load_level(12)
	await clear_enemies()
	var plan = world.get_node("GameSetup").plan
	for draft in (plan.path + plan.ledges).filter(func(f): return f.kind == "draft"):
		await put(player, draft.x, draft.y + 150.0)
		player.velocity.y = 500.0
		player.jumps_remaining = 0
		await frames(240)
		var highest = INF
		var lowest = -INF
		for i in 60:
			await physics_frame
			highest = minf(highest, player.global_position.y)
			lowest = maxf(lowest, player.global_position.y)
		check(highest > draft.y - 20.0 and lowest < draft.y + 20.0, "the draft at %d holds the player still at its top, %d to %d against %d" % [draft.x, highest, lowest, draft.y])
		check(player.jumps_remaining == 2, "a draft gives both jumps back")
	var y = player.global_position.y
	await tap_jump()
	await frames(12)
	check(player.global_position.y < y - 50.0, "the player can jump out of a draft")
	var last = plan.path.filter(func(f): return f.kind == "draft")[0]
	await put(player, last.x, last.y + 30.0)
	player.jumps_remaining = 2
	await tap_jump()
	await frames(8)
	check(player.global_position.y < last.y - 10.0 and player.jumps_remaining == 1, "a jump out of a draft costs a jump, %d left" % player.jumps_remaining)

func test_lanterns():
	for level in [13, 18, 28, 38, 48]:
		gm.checkpoint = 0
		gm.mode = "adventure"
		await load_level(level)
		await clear_enemies()
		var orbs = world.get_node("Collectibles")
		var before = orbs.get_child_count()
		var lanterns = all_of("Lantern.gd")
		check(lanterns.size() >= 5 and lanterns.all(func(l): return not l.lit), "level %d starts with cold lanterns" % level)
		for lantern in lanterns:
			check(orbs.get_child_count() <= before, "level %d gives nothing before the last lantern" % level)
			player.invincible_timer = 99.0
			await put(player, lantern.position.x, lantern.position.y)
			check(lantern.lit, "level %d lantern at %s wakes" % [level, lantern.position])
			before = mini(before, orbs.get_child_count())
		check(orbs.get_child_count() >= before + 5, "level %d pays for the last lantern, %d orbs after %d" % [level, orbs.get_child_count(), before])
		gm._clear()
		await load_level(level)
		await clear_enemies()
		lanterns = all_of("Lantern.gd")
		await put(player, lanterns[1].position.x, lanterns[1].position.y)
		var spots = world.get_node("GameSetup").spots
		player.invincible_timer = 99.0
		await put(player, spots[-1].x, spots[-1].y)
		gm.current_level = level
		await quit_and_continue()
		lanterns = all_of("Lantern.gd")
		check(gm.checkpoint == spots.size() - 1 and lanterns[1].lit and not lanterns[0].lit, "level %d remembers which lanterns were woken" % level)
		before = world.get_node("Collectibles").get_child_count()
		await clear_enemies()
		player.invincible_timer = 99.0
		await put(player, lanterns[-1].position.x, lanterns[-1].position.y)
		check(lanterns[-1].lit and world.get_node("Collectibles").get_child_count() <= before, "level %d does not pay for lanterns that were skipped" % level)
		gm._clear()
	await load_level(12)
	check(all_of("Lantern.gd").is_empty() and world.get_node("GameSetup").get_children().all(func(n): return not n is CanvasModulate), "other levels stay bright")

func test_wisp_health():
	for level in range(2, 51):
		var plan = LevelPlan.new(level)
		if not plan.foes.any(func(f): return f.kind == "wisp"): continue
		gm.checkpoint = 0
		await load_level(level)
		for foe in world.get_node("Enemies").get_children():
			if foe.get_script().resource_path.ends_with("/Wisp.gd"): check(foe.health == mini(plan.zone + 1, 3), "level %d wisp has %d health" % [level, foe.health])

func test_legs():
	await clear_enemies()
	var body = player._body
	await put(player, 200, 460)
	await frames(40)
	var still = body._leg[0].rotation
	await frames(20)
	check(absf(body._leg[0].rotation - still) < 0.01, "the legs rest while the player stands")
	var near = [INF, -INF]
	var far = [INF, -INF]
	Input.action_press("move_right")
	for i in 40:
		await physics_frame
		near = [minf(near[0], body._leg[0].rotation), maxf(near[1], body._leg[0].rotation)]
		far = [minf(far[0], body._far_leg[0].rotation), maxf(far[1], body._far_leg[0].rotation)]
		var low = maxf(body._lowest(body._leg), body._lowest(body._far_leg)) * body.PIXEL + body._root.position.y
		check(absf(low) < 0.1, "a foot is always on the floor, off by %f" % low)
	Input.action_release("move_right")
	check(near[1] - near[0] > 0.8 and far[1] - far[0] > 0.8, "both legs swing while running, %s %s" % [near, far])
	check(player._body.scale.x == 1.0, "the body faces right")
	Input.action_press("move_left")
	await frames(3)
	Input.action_release("move_left")
	check(player._body.scale.x == -1.0, "the body turns round")
	await load_level(1)
	var foe = world.get_node("Enemies/Enemy3")
	var turns = [INF, -INF]
	for i in 90:
		await physics_frame
		turns = [minf(turns[0], foe._sprite._legs[0].rotation), maxf(turns[1], foe._sprite._legs[0].rotation)]
	check(turns[1] - turns[0] > 0.3, "a patrolling soldier moves its legs, %s" % [turns])

func test_muzzle():
	await clear_enemies()
	for id in ["pulse_gun", "nebula_scatter", "star_cannon"]:
		player.current_weapon = id
		for facing in [1.0, -1.0]:
			await put(player, 300, 470)
			player._facing = facing
			await frames(30)
			var gun = player._body._hand.get_child(0)._shape
			var barrel = gun.global_transform * Vector2(105, 37) - player.global_position
			var shot = player.MUZZLE * Vector2(facing, 1.0)
			check(absf(barrel.y - shot.y) < 3.0 and absf(barrel.x - shot.x) < 9.0, "%s fires from its barrel, %s and %s" % [id, barrel, shot])

func test_blade_reach():
	for item in [["dagger", 34.0], ["void_blade", 62.0]]:
		var wisp = await lone_foe("Wisp.gd", 1300)
		wisp.set_physics_process(false)
		wisp.health = 9
		await put(player, 1262, 470)
		await frames(20)
		wisp.global_position = player.global_position + Vector2(38, -item[1] - 16.0)
		await frames(2)
		player.current_weapon = item[0]
		player._facing = 1.0
		player._attack()
		await frames(10)
		check(wisp.health < 9, "the %s hits what its swing passes through overhead" % item[0])

func test_jetpack():
	await clear_enemies()
	await put(player, 200, 460)
	await frames(30)
	await tap_jump()
	check(not player._jetpack.is_burning(), "the first jump is made without the jetpack")
	await frames(12)
	await tap_jump()
	check(player._jetpack.is_burning() and player.velocity.y < -550.0, "the second jump fires the jetpack")
	await frames(40)
	check(not player._jetpack.is_burning(), "the jetpack burns out")
	player._jetpack.fire()
	player.respawn(Vector2(200, 460))
	check(not player._jetpack.is_burning(), "a respawn puts the flames out")

func test_in_hand():
	await clear_enemies()
	var body = player._body
	var looks = {}
	for id in player.WEAPONS:
		player.owned_weapons = ["dagger", id]
		player.current_weapon = id
		await frames(3)
		check(body.weapon == id and body._hand.get_child_count() == 1, "%s is in the hand" % id)
		var held = body._hand.get_child(0)
		check((held._shape.texture == body.Art.DAGGER) == (player.WEAPONS[id].type == "melee"), "%s looks like what it is" % id)
		looks[[held.scale, held._shape.self_modulate]] = true
	check(looks.size() == player.WEAPONS.size(), "every weapon looks different in the hand")
	player.current_weapon = "dagger"
	player._attack()
	await frames(3)
	check(not body._hand.visible, "the hand is empty while the swing shows the blade")
	await frames(30)
	check(body._hand.visible, "the blade is back after the swing")
	player.current_weapon = "void_blade"
	player._attack()
	await frames(3)
	player.current_weapon = "nebula_scatter"
	await frames(2)
	check(body._hand.visible, "a gun shows at once when swapped to in the middle of a swing")

func test_boss_elements():
	var looks = {}
	for level in range(5, 51, 5):
		gm.checkpoint = 0
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		var effects = boss._effects
		looks[[effects.element.name, boss._sprite.get_script()]] = true
		var burning = func(): return effects._burners.filter(func(b): return b[0].emitting).size()
		await frames(3)
		var calm = burning.call()
		check(calm > 0 and not effects._charge.emitting and not effects._thrust.emitting, "level %d boss smoulders while it sleeps" % level)
		player.set_physics_process(false)
		player.invincible_timer = 99.0
		await put(player, boss.global_position.x - 260.0, boss.global_position.y - 200.0)
		if level % 10 == 0:
			boss.health = int(boss.max_health * 0.5)
			await frames(5)
			check(effects._charge.emitting, "level %d slam is announced" % level)
			var leapt = false
			for i in 60:
				await physics_frame
				leapt = leapt or effects._thrust.emitting and not effects._charge.emitting
			check(leapt, "level %d leap burns" % level)
			boss.health = int(boss.max_health * 0.2)
			await frames(120)
		else:
			boss._dash_timer = 0.3
			await frames(5)
			check(effects._charge.emitting, "level %d dash is announced" % level)
			await frames(20)
			check(effects._thrust.emitting, "level %d dash burns" % level)
			boss.health = 3
			await frames(5)
			check(effects._shield > 0.0, "level %d shield shows" % level)
		check(burning.call() == effects._burners.size() and calm < effects._burners.size(), "level %d boss burns more in its last phase" % level)
		player.global_position.x = 60.0
		boss.restart()
		await frames(3)
		check(burning.call() == calm and not effects._charge.emitting, "level %d boss calms down after a restart" % level)
	check(looks.size() == 10, "all ten boss fights look different")
	var boss = get_nodes_in_group("bosses")[0]
	player.global_position = boss.global_position + Vector2(-200, -200)
	boss.take_damage(999)
	await frames(200)
	check(find_script("BossDeath.gd") == null and world.get_children().filter(func(n): return n is CPUParticles2D).is_empty(), "nothing is left of the blasts")

# What the player sees of a shot has to cover what hits.
func test_boss_shots():
	for level in range(10, 51, 10):
		gm.checkpoint = 0
		await load_level(level)
		var boss = get_nodes_in_group("bosses")[0]
		boss.set_physics_process(false)
		for size in [Vector2(24, 8), Vector2(18, 26)]:
			for way in [-1.0, 1.0]:
				boss.direction = way
				var shot = boss._shoot(300.0, Vector2(40, -120), Color.WHITE, size)
				var strip = shot._skin.texture.get_image()
				var picture = strip.get_region(Rect2i(shot._skin.frame * 16, 0, 16, 16)).get_used_rect().size
				var seen = (Vector2(picture) * shot._skin.scale).rotated(shot._skin.rotation).abs()
				check(seen.x >= size.x * 0.8 and seen.y >= size.y * 0.8 and seen.x < size.x * 2.0 and seen.y < size.y * 2.2, "level %d shot of %s looks %s" % [level, size, seen])
				shot.deflect()
				check(shot._skin.self_modulate.g > shot._skin.self_modulate.r, "a deflected shot turns green")
				shot.queue_free()

func test_exit_death():
	await clear_enemies()
	player.set_physics_process(false)
	player.health = 0
	await go_to_exit()
	check(not paused, "a dead player can't open the shop")
	player.health = 1
	await frames(3)
	check(paused, "a living one can")
	player.take_damage(1)
	check(player.health == 1, "nothing kills the player once the level is finished")
	await load_level(7)
	var gate = find_script("GardenGate.gd")
	gate.open()
	player.set_physics_process(false)
	player.health = 0
	await put(player, gate.position.x, gate.position.y)
	await frames(90)
	check(gm.visit == "", "a dead player can't enter the garden")

func test_f11():
	var full = settings.values.fullscreen
	await press(KEY_ESCAPE)
	await press(KEY_O)
	var switch = find_script("OptionsMenu.gd").find_children("*", "CheckButton", true, false)[0]
	await press(KEY_F11)
	check(settings.values.fullscreen != full and switch.button_pressed == settings.values.fullscreen, "the switch follows F11")
	await press(KEY_F11)
	check(settings.values.fullscreen == full, "F11 toggles back")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await go_to_exit()
	check(find_script("OrbShop.gd") != null, "the shop is open")
	await press(KEY_F11)
	check(settings.values.fullscreen != full, "F11 works in the shop")
	await press(KEY_F11)

func test_prompts():
	settings.using_pad = true
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)
	check(not settings.using_pad, "a click brings the keyboard prompts back")

func test_falls():
	await load_level(3)
	var spots = world.get_node("GameSetup").spots
	await clear_enemies()
	await put(player, spots[1].x, spots[1].y)
	await put(player, spots[2].x + 200.0, 635)
	await frames(8)
	check(player.global_position.distance_to(spots[1]) < 30.0, "a fall beside the tower does not skip the climb")
	await put(player, spots[2].x, spots[2].y)
	await put(player, spots[2].x + 500.0, 635)
	await frames(8)
	check(player.global_position.distance_to(spots[2]) < 30.0, "a fall after the top returns to the top")

# Proves the layout can be crossed, not that a player survives it.
func test_difficulty():
	var boss_health = {}
	var foe_health = {}
	var left = {}
	for key in gm.DIFFICULTIES:
		gm.difficulty = key
		await load_level(10)
		boss_health[key] = get_nodes_in_group("bosses")[0].max_health
		foe_health[key] = 0
		for foe in world.get_node("Enemies").get_children():
			if not foe.is_in_group("bosses"): foe_health[key] += foe.health
		player.invincible_timer = 0.0
		player.take_damage(1)
		left[key] = player.health
		check(player.flag_heal() == gm.DIFFICULTIES[key].flag, "a flag heals %s on %s" % [player.flag_heal(), key])
		player.add_mending(0.3, 5.0)
		check(player.flag_heal() >= gm.DIFFICULTIES[key].flag and player.flag_heal() <= 1.0, "mending on %s gives %s" % [key, player.flag_heal()])
	check(boss_health == {"story": 15, "light": 23, "normal": 30, "hard": 45}, "boss health is %s" % boss_health)
	check(left == {"story": 2.75, "light": 2.5, "normal": 2.0, "hard": 1.5}, "a hit leaves %s" % left)
	check(foe_health.story < foe_health.normal and foe_health.hard > foe_health.normal, "enemy health is %s" % foe_health)

	gm.difficulty = "hard"
	await load_level(2)
	gm.save_run()
	gm.difficulty = "story"
	check(not gm.load_run() and gm.saved_level("adventure", "hard") == 2, "a run belongs to its difficulty")
	gm.difficulty = "hard"
	gm.reset()
	check(gm.difficulty == "hard", "starting over keeps it")
	gm.difficulty = "normal"
	for line in ["", "difficulty=\"nonsense\"\n", "difficulty=7\n"]:
		var out = FileAccess.open(gm.save_files.adventure, FileAccess.WRITE)
		out.store_string("[run]\ncurrent_level=4\n" + line)
		out.close()
		gm._ready()
		check(gm.load_run() and gm.difficulty == "normal" and gm.current_level == 4, "a save with '%s' is normal, got %s" % [line.strip_edges(), gm.difficulty])

func title_texts() -> Array:
	return current_scene.find_children("*", "Label", true, false).map(func(l): return l.text)

func test_difficulty_title():
	gm.current_level = 6
	gm.save_run()
	gm.best_rogue = {}
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	check(gm.difficulty == "normal", "it starts on what was picked last")
	for i in 5: await press(KEY_DOWN)
	check(gm.difficulty == "hard", "Down goes up to hard and stops, at %s" % gm.difficulty)
	check("No saved run on Hard" in title_texts() and "Level 6" in title_texts(), "hard is its own run, and the normal one is still shown")
	await press(KEY_ENTER)
	await frames(6)
	check(gm.current_level == 1 and gm.difficulty == "hard" and gm.saved_level("adventure", "normal") == 6, "it starts beside the normal one")

	gm.mode = "rogue"
	gm.current_level = 3
	gm.advance_level()
	check(gm.best_rogue == {"hard": 4}, "the best is kept for its difficulty, %s" % gm.best_rogue)
	gm.best_rogue = {}
	gm._ready()
	check(gm.best_rogue.hard == 4 and gm.best_rogue.normal == 0, "and is remembered, %s" % gm.best_rogue)
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_RIGHT)
	await press(KEY_N)
	await press(KEY_UP)
	await press(KEY_N)
	check(current_scene.name == "Title" and gm.saved_level("rogue", "hard") == 4, "changing difficulty cancels the erase")
	await press(KEY_ENTER)
	await frames(6)
	check(gm.mode == "rogue" and gm.current_level == 1 and gm.difficulty == "normal", "a second rogue run starts on normal")
	check(gm.saved_level("rogue", "hard") == 4, "and leaves the hard one alone")
	gm.best_rogue = {}

func test_runs():
	var at = 2
	for mode in ["adventure", "rogue"]:
		for key in gm.DIFFICULTIES:
			gm.mode = mode
			gm.difficulty = key
			gm._clear()
			gm.current_level = at
			gm.orb_count = at
			gm.save_run()
			at += 1
	at = 2
	for mode in ["adventure", "rogue"]:
		for key in gm.DIFFICULTIES:
			gm.mode = mode
			gm.difficulty = key
			check(gm.load_run() and gm.current_level == at and gm.orb_count == at and gm.difficulty == key, "%s on %s is at level %d, got %d" % [mode, key, at, gm.current_level])
			at += 1
	gm.mode = "rogue"
	gm.difficulty = "light"
	gm.load_run()
	gm.note_damage(1.0)
	gm.reset()
	check(gm.saved_level("rogue", "light") == 0 and gm.saved_level("rogue", "normal") == 8 and gm.saved_level("adventure", "light") == 3, "losing one run loses no other")

func test_old_saves():
	for case in [["adventure", "hard", 12], ["rogue", "story", 9]]:
		var out = FileAccess.open(gm.save_files[case[0]], FileAccess.WRITE)
		out.store_string("[run]\ndifficulty=\"%s\"\ncurrent_level=%d\norb_count=7\n" % [case[1], case[2]])
		out.close()
		gm._ready()
		gm.mode = case[0]
		gm.difficulty = case[1]
		check(gm.load_run() and gm.current_level == case[2] and gm.orb_count == 7, "an old %s run goes on on %s" % [case[0], case[1]])
		check(gm.saved_level(case[0], "normal") == 0, "and is not there twice")
	var file = ConfigFile.new()
	file.set_value("relics", "best_rogue", 51)
	file.set_value("relics", "best_rogue_hard", 50)
	file.set_value("relics", "beaten_adventure", ["story", "nonsense", 3])
	file.save(gm.relic_file)
	gm._ready()
	check(gm.beaten == {"adventure": ["story"], "rogue": ["normal"]}, "an old finished rogue run counts, got %s" % [gm.beaten])
	DirAccess.remove_absolute(gm.relic_file)
	gm._ready()

func test_easing():
	gm.difficulty = "normal"
	gm.save_run()
	gm.difficulty = "hard"
	gm.current_level = 4
	gm.orb_count = 5
	gm.checkpoint = 1
	gm.save_run()
	await load_level(4)
	await press(KEY_ESCAPE)
	await press(KEY_L)
	check(paused and gm.difficulty == "hard", "one press only asks")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_L)
	check(paused and gm.difficulty == "hard", "leaving the menu forgets it")
	await press(KEY_L)
	await frames(6)
	check(not paused and current_scene.name == "World" and gm.difficulty == "normal" and gm.current_level == 4 and gm.checkpoint == 1, "the run goes on a step easier")
	check(gm.saved_level("adventure", "hard") == 0 and gm.saved_level("adventure", "normal") == 4 and settings.values.difficulty == "normal", "it moved")
	# A new run that has not reached a flag has nothing to take along.
	gm.difficulty = "hard"
	gm.reset()
	await load_level(1)
	await press(KEY_ESCAPE)
	check(not "Move this run" in find_script("PauseMenu.gd")._label.text, "a run without a save is not offered it")
	await press(KEY_L)
	await press(KEY_L)
	await frames(6)
	check(gm.difficulty == "hard" and gm.saved_level("adventure", "normal") == 4, "and the run below stays")
	paused = false
	for item in [["adventure", "story", false], ["rogue", "hard", false], ["adventure", "hard", true]]:
		gm.mode = item[0]
		gm.difficulty = item[1]
		gm.practice = item[2]
		check(gm.easier() == "", "no way down for %s" % [item])

func test_tenth():
	for key in gm.DIFFICULTIES:
		check(not gm.has_beaten_all("adventure"), "not all beaten before %s" % key)
		gm.difficulty = key
		gm.practice = true
		gm.finish_run("listener")
		check(key not in gm.beaten.adventure, "practice doesn't count")
		gm.practice = false
		settings.values.as_void = true
		check(not gm.plays_void(), "nobody plays the Void yet")
		gm.finish_run("listener")
		gm.finish_run("dark")
	settings.values.as_void = false
	gm.beaten.adventure = []
	gm._ready()
	check(gm.beaten == {"adventure": gm.DIFFICULTIES.keys(), "rogue": []}, "all four are remembered, for adventure only, got %s" % [gm.beaten])
	gm.difficulty = "normal"
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	var scene = ending_shown()
	check(scene != null and scene._ending == "tenth" and paused, "the title opens with the tenth chair")
	check(current_scene._panels.size() == 2, "and says nothing of the watch")
	await press(KEY_ESCAPE)
	check(gm.tenth_seen, "it has been seen")
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	await frames(8)
	check(current_scene.name == "Title" and ending_shown() == null and not paused, "it comes only once")
	check(not gm.plays_void(), "the player still goes")
	await press(KEY_C)
	check(gm.plays_void() and current_scene._hero.get_script().resource_path.ends_with("VoidBody.gd"), "C sends the Void")
	await press_pad(JOY_BUTTON_RIGHT_STICK)
	check(not gm.plays_void() and current_scene._hero.get_script().resource_path.ends_with("PlayerBody.gd"), "R3 changes back")
	gm.beaten.adventure = ["hard"]
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_C)
	check(not settings.values.as_void and "Beaten" in title_texts(), "C does nothing before that")
	gm.endings = []

func become_void():
	gm.beaten.adventure = gm.DIFFICULTIES.keys()
	gm.tenth_seen = true
	settings.values.as_void = true
	gm._clear()

func test_as_void():
	become_void()
	gm.relics = range(1, 11)
	await load_level(1)
	check(player._body.get_script().resource_path.ends_with("VoidBody.gd") and player._body.is_gold(), "the Void plays, in gold with all the embers")
	check(player.health == 2 and player.owned_weapons == ["void_blade"] and world.get_node("HUD").weapon_label.text == "[Void Blade]", "it starts frailer, with its blade alone")
	check(world.get_node("WeaponPickups").get_children().filter(func(n): return n.visible and n.get_child_count() > 0).size() == 0, "nothing else lies about")
	gm.relics = []
	gm.current_level = 12
	gm.save_run()
	check(gm.load_run() and gm.owned_weapons == ["void_blade"], "and never owns another")
	await load_level(50)
	check(get_nodes_in_group("bosses")[0].display_name == "What You Were", "somebody else waits at the end")
	var the_void = await sit_down()
	await frames(400)
	check(find_script("Dialogue.gd") != null, "and speaks")
	await read_all()
	await frames(3)
	check(ending_shown()._hero.get_script().resource_path.ends_with("VoidBody.gd"), "the Void is in the ending")
	paused = false
	gm.endings = []

func test_void_skills():
	become_void()
	await load_level(1)
	var foe = world.get_node("Enemies/Enemy3")
	for other in world.get_node("Enemies").get_children():
		if other != foe: other.free()
	await put(player, 1300, 470)
	await put(foe, 1360, 470)
	foe.health = 9
	player.dash_charges = 1
	player._facing = 1.0
	player._dash_rest = 5.0
	player._start_dash()
	await frames(12)
	check(foe.health == 7 and player.dash_charges == 1, "a dash through a foe cuts it once and comes back, health %d, dashes %d" % [foe.health, player.dash_charges])
	check(player.global_position.x > foe.global_position.x + 20.0, "and ends behind it")
	await frames(12)
	check(player.health == 2, "without being hit in return, health %s" % player.health)
	await put(player, foe.global_position.x + 120.0, 470)

	var shot = load("res://scripts/Projectile.gd").new()
	shot.speed = 0.0
	shot.position = player.global_position + Vector2(100, -200)
	current_scene.add_child(shot)
	player.invincible_timer = 0.0
	await press(KEY_E)
	await frames(40)
	check(foe.is_asleep() and not is_instance_valid(shot), "the song puts a foe to sleep and its shots out")
	player.invincible_timer = 0.0
	player.health = 1.0
	await put(player, foe.global_position.x, 470)
	await frames(20)
	check(player.health == 1.0, "the sleeping hurt nobody")
	check(player.song_rest > 4.0, "the song needs a rest")
	foe.take_damage(1)
	check(foe.health == 5 and not foe.is_asleep(), "a blow counts twice and wakes it, health %d" % foe.health)
	player.song_rest = 0.0
	player.invincible_timer = 99.0
	player._sing()
	await frames(20)
	foe.take_damage(3)
	check(player.health == 1.25, "the last blow to a sleeper mends, health %s" % player.health)

	await load_level(1)
	foe = world.get_node("Enemies/Enemy3")
	await put(player, foe.global_position.x + 60.0, 470)
	player._sing()
	await frames(150)
	player._sing()
	check(foe.is_asleep(), "it sleeps for a while")
	await frames(130)
	check(not foe.is_asleep(), "and wakes by itself")

	await load_level(1)
	foe = world.get_node("Enemies/Enemy3")
	for other in world.get_node("Enemies").get_children():
		if other != foe: other.free()
	await put(player, 1240, 470)
	await put(foe, 1440, 420)
	foe.health = 9
	foe.set_physics_process(false)
	player._facing = 1.0
	await press(KEY_F)
	check(pieces("Rune.gd").size() == 3 and player.spell_rest > 1.0, "the spell is three runes, and rests")
	await press(KEY_F)
	check(pieces("Rune.gd").size() == 3, "it can't be hurried")
	await frames(60)
	check(foe.health == 6, "all three find their way, health %d" % foe.health)
	player.spell_rest = 0.0
	foe.health = 9
	foe.lull(4.0)
	await put(foe, 1440, 130)
	player._cast()
	await frames(80)
	check(foe.health == 9 and foe.is_asleep(), "but let the sleeping lie, health %d" % foe.health)

	var fell = {}
	for held in [true, false]:
		await put(player, 1300, -150)
		player.velocity = Vector2.ZERO
		if held: Input.action_press("jump")
		player.jumps_remaining = 0
		await frames(30)
		fell[held] = player.velocity.y
		Input.action_release("jump")
	check(is_equal_approx(fell[true], player.GLIDE_SPEED) and fell[false] > 400.0, "holding jump glides, %s" % fell)

	await load_level(10)
	var boss = get_nodes_in_group("bosses")[0]
	boss.lull(4.0)
	check(not boss.is_asleep(), "bosses know the song")

	settings.values.as_void = false
	gm._clear()
	await load_level(1)
	await press(KEY_E)
	await press(KEY_F)
	check(find_script("Song.gd") == null and find_script("Rune.gd") == null and player.health == 3, "the player can do none of it")

func test_void_runs():
	gm.current_level = 7
	gm.save_run()
	become_void()
	check(gm.saved_level("adventure") == 0, "the Void has runs of its own")
	gm.current_level = 3
	gm.save_run()
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	check("Saved at level 3" in title_texts(), "the title shows its run")
	await press(KEY_C)
	check("Saved at level 7" in title_texts() and gm.saved_level("adventure") == 7, "and the player's after changing")
	settings.values.as_void = true
	gm.reset()
	settings.values.as_void = false
	check(gm.saved_level("adventure") == 7, "erasing one leaves the other")

func test_title_fits():
	become_void()
	gm.beaten.rogue = gm.DIFFICULTIES.keys()
	gm.watch_seen = true
	for key in gm.DIFFICULTIES:
		gm.best_rogue[key] = gm.LAST_LEVEL + 1
		gm.watch_best[key] = 3599.0
		gm.difficulty = key
		gm.current_level = 49
		for mode in ["adventure", "rogue"]:
			gm.mode = mode
			gm.save_run()
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	for saved in [true, false]:
		for key in gm.DIFFICULTIES:
			if not saved:
				for mode in ["adventure", "rogue"]: DirAccess.remove_absolute(gm._path(mode, key))
			current_scene._pick_difficulty(key)
			await frames(1)
			for mode in current_scene._statuses:
				var label = current_scene._statuses[mode]
				check(label.get_minimum_size().x <= current_scene.PANEL_SIZE.x, "%s fits its panel on %s: %s" % [mode, key, label.text])
	check(current_scene._controls.text.contains("Hum: E") and current_scene._controls.get_minimum_size().x < 1152.0, "the Void's controls are shown")
	await press(KEY_C)
	check(current_scene._controls.text.contains("Weapon: E"), "and the player's after changing")
	gm.tenth_seen = false
	var page = load("res://scripts/SceneMenu.gd").new()
	current_scene.add_child(page)
	var rows = page._page.get_children().filter(func(n): return n is Button)
	check(rows[-1].text == "THE LONG WATCH" and rows[-1].position.y - rows[-2].position.y < 80.0, "no gap tells of a missing scene")
	page.free()
	gm.best_rogue = {}

func test_watch():
	gm.mode = "rogue"
	for key in gm.DIFFICULTIES:
		gm.difficulty = key
		gm.finish_run("dark")
	gm.endings = []
	gm.difficulty = "normal"
	check(gm.has_beaten_all("rogue") and not gm.has_beaten_all("adventure"), "four rogue runs, no adventure")
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	check(ending_shown()._ending == "watch", "the title opens with the long watch")
	await press(KEY_ESCAPE)
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	await frames(8)
	check(gm.watch_seen and ending_shown() == null and not paused, "once")
	await press(KEY_C)
	check(not gm.plays_void(), "it does not wake the Void")
	for i in 3: await press(KEY_RIGHT)
	check(current_scene._choice == "watch" and "Not finished on Normal" in title_texts(), "it is past rogue")
	await press(KEY_ENTER)
	await frames(6)
	check(gm.watch and gm.current_level == 5 and gm.owned_weapons.size() == 5, "it starts at the first sentinel, fully armed")
	var seen = []
	for i in 9:
		world = current_scene
		player = world.get_node("Player")
		seen.append(gm.current_level)
		check(get_nodes_in_group("bosses").size() == 1, "a boss in level %d" % gm.current_level)
		player.invincible_timer = 99.0
		await frames(20)
		get_nodes_in_group("bosses")[0].die()
		await frames(5)
		await go_to_exit()
		await press(KEY_ENTER)
		await frames(6)
	check(seen == [5, 10, 15, 20, 25, 30, 35, 40, 45] and gm.current_level == 50, "from boss to boss, %s" % [seen])
	world = current_scene
	player = world.get_node("Player")
	get_nodes_in_group("bosses")[0].die()
	await frames(5)
	check(pieces("TheVoid.gd").is_empty() and gm.watch_best.has("normal") and gm.watch_time > 1.0, "the last one ends it, in %s" % gm.watch_time)
	await frames(370)
	check(current_scene.name == "Title" and not gm.watch, "and leads back to the title")
	check(gm.saved_level("rogue") == 0 and gm.endings.is_empty(), "it leaves no run and no ending")
	var best = gm.watch_best.normal
	gm.watch_best = {}
	gm._ready()
	check(is_equal_approx(gm.watch_best.normal, best), "the time is remembered")
	gm.watch_time = best + 5.0
	check(not gm.finish_watch() and gm.watch_best.normal == best, "a slower one changes nothing")
	gm.start_watch()
	gm.current_level = 20
	await load_level(20)
	await kill_player()
	await frames(6)
	check(gm.watch and gm.current_level == 5 and gm.watch_time == 0.0, "dying starts the watch again")
	gm.relics = []
	gm.best_rogue = {}

func test_carry():
	for key in ["normal", "story"]:
		gm.difficulty = key
		gm.checkpoint = 0
		await load_level(4)
		await clear_enemies()
		var spots = world.get_node("GameSetup").spots
		for i in 3:
			await put(player, spots[0].x + 400.0, 700)
			await frames(20)
			if i == 1: check(absf(player.global_position.x - spots[0].x) < 60.0, "two falls on %s lead back" % key)
		var wanted = spots[1] if key == "story" else spots[0]
		check(absf(player.global_position.x - wanted.x) < 60.0, "the third fall on %s ends at %s" % [key, player.global_position])
		await frames(30)
		check(gm.checkpoint == (1 if key == "story" else 0), "the flag there counts, at %d" % gm.checkpoint)
		for i in 3 * spots.size():
			await put(player, player.global_position.x, 700)
			await frames(20)
		if key == "story": check(absf(player.global_position.x - spots[-1].x) < 60.0, "and so on to the last stretch")

func test_carry_on():
	# Climbs with solid ground under them, where nobody falls into a pit.
	for climb in [[16, 1], [24, 1], [27, 2]]:
		gm.difficulty = "story"
		gm.checkpoint = climb[1]
		await load_level(climb[0])
		await clear_enemies()
		var spots = world.get_node("GameSetup").spots
		await press(KEY_ESCAPE)
		await press(KEY_N)
		await frames(30)
		check(not paused and player.global_position.distance_to(spots[climb[1] + 1]) < 60.0, "the stars carry the player up in level %d, to %s" % [climb[0], player.global_position])
		check(gm.checkpoint == climb[1] + 1, "level %d's flag there counts, at %d" % [climb[0], gm.checkpoint])
	var zone = world.get_node("DeathZone")
	zone._stretch_time = zone.STUCK_AFTER - 0.02
	await frames(3)
	check("STUCK?" in world.get_node("HUD").pickup_label.text, "a long time on one stretch brings a word about it")
	for case in [["normal", 0], ["story", 1]]:
		gm.difficulty = case[0]
		gm.checkpoint = case[1]
		await load_level(10)
		var x = player.global_position.x
		await press(KEY_ESCAPE)
		await press(KEY_N)
		check(paused and absf(player.global_position.x - x) < 20.0, "nothing carries the player on %s from stretch %d of a boss level" % case)
		await press(KEY_ESCAPE)

func test_shield_share():
	for key in gm.DIFFICULTIES:
		gm.difficulty = key
		gm.checkpoint = 1
		await load_level(5)
		var boss = get_nodes_in_group("bosses")[0]
		boss.health = 1
		var shielded = 0
		for i in 60 * 12:
			player.invincible_timer = 9.0
			await physics_frame
			if boss._shield_timer > 0.0: shielded += 1
		var share = shielded / 720.0
		check(share > 0.2 and share < 0.53, "on %s the shield is up %d%% of the second phase" % [key, share * 100.0])

func test_ferries():
	await load_level(17)
	var boats = world.get_node("GameSetup").plan.path.filter(func(f): return f.kind == "mover" and f.x > 3500.0).map(func(f): return f.node)
	var wait = 0
	var longest = 0
	for i in 60 * 40:
		await physics_frame
		wait = 0 if boats[1].global_position.x - boats[0].global_position.x - 130.0 < 100.0 else wait + 1
		longest = maxi(longest, wait)
	check(longest < 60 * 9, "the ferries in level 17 meet on every trip, longest wait %ds" % (longest / 60))

func test_levels_0(): await cross_levels(2)
func test_levels_1(): await cross_levels(3)
func test_levels_2(): await cross_levels(4)
func test_levels_3(): await cross_levels(5)
func test_levels_4(): await cross_levels(6)
func test_levels_5(): await cross_levels(7)

func cross_levels(first: int):
	for level in range(first, 51, 6):
		gm.checkpoint = 0
		await load_level(level)
		check(world.get_node("Enemies").get_child_count() > 0, "level %d has enemies" % level)
		for boss in get_nodes_in_group("bosses"): boss.die()
		var bot = Bot.new()
		var start = Engine.get_physics_frames()
		var done = await bot.play(self, world)
		check(done, "level %d can be finished, stuck at %s" % [level, bot.stuck_at])
		check(gm.checkpoint == world.get_node("GameSetup").spots.size() - 1, "level %d passes every checkpoint" % level)
		print("level %d: %s in %ds, %d falls, %dpx" % [level, "ok" if done else "STUCK", (Engine.get_physics_frames() - start) / 60, bot.falls, player.level_width])

# Beats the last boss and stands beside what is left of it.
func sit_down() -> Node:
	gm.checkpoint = 0
	await load_level(50)
	await clear_foes()
	await put(player, 2500, 468)
	get_nodes_in_group("bosses")[0].die()
	await frames(3)
	var the_void = pieces("TheVoid.gd")[0]
	await put(player, the_void.position.x - 60.0, 468)
	return the_void

func ending_shown() -> Node:
	return find_script("Ending.gd")

func test_victory():
	gm.endings = []
	gm.current_level = 50
	gm.save_run()
	await sit_down()
	check(world.get_node_or_null("LevelExit") == null, "the last level has no portal")
	await frames(400)
	check(paused and find_script("Dialogue.gd") != null, "staying makes it speak")
	await read_all()
	await frames(3)
	var ending = ending_shown()
	check(paused and ending != null and ending._after < 0.0, "the game ends with a scene")
	await press(KEY_ESCAPE)
	check(ending._after >= 0.0 and ending_shown() != null, "skipping it leads to the last picture")
	await press(KEY_ENTER)
	check(ending_shown() != null and ending._lines[-1].modulate.a == 1.0, "the first press only hurries the words")
	await press(KEY_ENTER)
	await frames(5)
	check(current_scene.name == "Title" and not paused, "then it goes back to the title")
	check(gm.endings == ["listener"], "the ending is remembered, got %s" % [gm.endings])
	check(gm.saved_level("adventure") == 50, "an adventure can go back and end another way")
	gm.endings = []
	gm._ready()
	check(gm.endings == ["listener"], "endings are saved")
	gm.endings = []
	gm._save_finds()
	gm.reset()

func test_endings():
	for item in [["listener", 29, true], ["song", 30, false], ["home", 30, true]]:
		gm.relics = range(21, 21 + 10) if item[1] == 30 else range(21, 30)
		gm.heartseed = item[2]
		var the_void = await sit_down()
		check(the_void.ending_of_staying() == item[0], "chimes and seed lead to %s" % item[0])
		await frames(400)
		await read_all()
		await frames(3)
		check(item[0] in gm.endings, "staying ends in %s, got %s" % [item[0], gm.endings])
		await press(KEY_ESCAPE)
		check(root.get_node("Sound").track == ("garden" if item[0] == "listener" else "home"), "%s has its music" % item[0])
		paused = false
	gm.relics = []
	gm.heartseed = false
	gm.mode = "rogue"
	gm.current_level = 50
	gm.save_run()
	await sit_down()
	await frames(400)
	await read_all()
	await frames(3)
	check(gm.saved_level("rogue") == 0, "a rogue run is over once it has ended")
	paused = false
	gm.mode = "adventure"
	gm.endings = []
	gm._save_finds()

# Whether a story leaves time to read, and has all its sounds.
func check_script_of(story: Node):
	var before = 0.0
	for caption in story.captions:
		check(caption[0] >= before and caption[1] - caption[0] > caption[2].length() * 0.05 + 0.5, "there is time to read \"%s\"" % caption[2])
		check(story.cuts.all(func(cut): return cut <= caption[0] or cut >= caption[1]), "no cut under \"%s\"" % caption[2])
		check(story._words.get_theme_font("font").get_string_size(caption[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x < 1100.0, "\"%s\" fits" % caption[2])
		before = caption[1]
	check(before < story.length, "the last words end in time")
	for cue in story.cues: check(cue[0] < story.length and ResourceLoader.exists("res://sounds/%s.wav" % cue[1]), "sound %s exists" % cue[1])
	for track in story.tracks: check(track[1] == "" or ResourceLoader.exists("res://sounds/music_%s.wav" % track[1]), "music %s exists" % track[1])

func test_finales():
	var last = {}
	# Every way to go on during the scene also works on the last picture.
	var ways = [press.bind(KEY_ENTER), press.bind(KEY_SPACE), press.bind(KEY_ESCAPE), press_pad.bind(JOY_BUTTON_A), press_pad.bind(JOY_BUTTON_B), press_pad.bind(JOY_BUTTON_START)]
	var strays = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for id in gm.ENDINGS + ["tenth", "watch"]:
		for patient in [true, false]:
			gm.endings = [id]
			change_scene_to_file("res://scenes/Title.tscn")
			await frames(4)
			current_scene._open(load("res://scripts/SceneMenu.gd"))
			current_scene._watch(id)
			var story = ending_shown()
			check_script_of(story)
			if patient:
				story._t = story.length - 2.0
				await frames(150)
			else:
				for caption in story.captions:
					check(story._after < 0.0 and story._t < caption[0] + 0.5, "%s: one press goes on by one caption" % id)
					await press(KEY_ENTER)
				await press(KEY_ENTER)
			check(story._after >= 0.0 and is_instance_valid(story), "%s stays on its last picture" % id)
			await frames(60)
			var spots = ([story._hero, story._void, story._chair, story._tenth_chair, story._guest] + story._sowers).filter(func(n): return n != null).map(func(n): return n.position.round())
			if patient: last[id] = spots
			else: check(spots == last[id], "%s ends the same, watched or hurried: %s and %s" % [id, last[id], spots])
			check(story._black.color.a == 0.0 and story._stage.scale == Vector2.ONE, "%s: the whole picture is seen" % id)
			var way = ways.pop_front()
			ways.append(way)
			await way.call()
			check(ending_shown() != null and story._lines[-1].modulate.a == 1.0, "%s: the first press hurries the words" % id)
			await way.call()
			await frames(6)
			check(current_scene.name == "Title" and not paused and ending_shown() == null and find_script("SceneMenu.gd") != null, "%s leads back to the scenes" % id)
			check(root.get_node("Sound").track == "title", "with the title's music")
			var left = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - strays
			check(left <= 0, "%s leaves nothing behind, got %d" % [id, left])
	gm.endings = []

func test_intro():
	gm.intro_seen = false
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_ENTER)
	var intro = find_script("Intro.gd")
	check(intro != null, "a first new game opens with the story")
	check_script_of(intro)
	for caption in intro.captions:
		check(intro._t < caption[0] + 0.5, "one press goes on by one caption, at %s" % intro._t)
		await press(KEY_ENTER)
	check(is_equal_approx(intro._hero.position.y, intro.RUINS_GROUND + 3.0), "the hero has landed")
	check(not gm.intro_seen and current_scene.name == "Title", "the last words are still shown")
	await press(KEY_ENTER)
	await frames(6)
	check(current_scene.name == "World" and gm.current_level == 1, "then level 1 begins")
	gm.intro_seen = false
	gm._ready()
	check(gm.intro_seen, "it is remembered")

	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_RIGHT)
	await press(KEY_ENTER)
	await frames(6)
	check(current_scene.name == "World", "the next new game starts at once")

	gm.intro_seen = false
	gm.mode = "adventure"
	gm.reset()
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_LEFT)
	await press(KEY_ENTER)
	Input.action_press("jump")
	var key = InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await frames(75)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.action_release("jump")
	await frames(4)
	check(current_scene.name == "World", "holding a key skips it")

	gm.current_level = 6
	gm.save_run()
	gm.intro_seen = false
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_LEFT)
	await press(KEY_ENTER)
	await frames(6)
	check(current_scene.name == "World" and gm.current_level == 6, "a run under way continues without it")
	gm.intro_seen = true

func test_scenes():
	gm.endings = ["song"]
	change_scene_to_file("res://scenes/Title.tscn")
	await frames(4)
	await press(KEY_S)
	var menu = find_script("SceneMenu.gd")
	check(menu != null, "S opens the scenes")
	var rows = menu._page.get_children().filter(func(n): return n is Button)
	check(rows.size() == 5 and rows.filter(func(b): return not b.disabled).size() == 2, "only what was seen can be watched")
	await press(KEY_ENTER)
	check(find_script("Intro.gd") != null, "the opening plays again")
	await press(KEY_ESCAPE)
	await frames(3)
	check(find_script("Intro.gd") == null and find_script("SceneMenu.gd") != null and current_scene.name == "Title", "and leads back to the list")
	check(root.get_node("Sound").track == "title", "with the title's music")
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	var ending = find_script("Ending.gd")
	check(ending != null and ending._look.title == "THE REST OF THE SONG", "an ending plays again")
	await press(KEY_ESCAPE)
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	await frames(6)
	check(current_scene.name == "Title" and not paused, "and leads back to the list")
	gm.endings = []

func test_the_void():
	gm.endings = []
	gm.checkpoint = 0
	await load_level(50)
	await clear_foes()
	Input.action_press("attack")
	get_nodes_in_group("bosses")[0].die()
	await frames(3)
	var the_void = pieces("TheVoid.gd")[0]
	await put(player, the_void.position.x - 45.0, 468)
	player._facing = 1.0
	await frames(240)
	check(the_void._strikes == 0 and ending_shown() == null, "a button still held from the fight decides nothing")
	Input.action_release("attack")
	await frames(200)
	check(the_void._stayed > 0.5 and not the_void._done, "putting the weapon away starts the wait")
	for i in 3:
		player._facing = 1.0
		await press(KEY_Z)
		await frames(20)
		check(the_void._strikes == i + 1, "strike %d counts once, got %d" % [i + 1, the_void._strikes])
		if i < 2: check(the_void._stayed == 0.0 and ending_shown() == null, "a strike ends the wait, not the game")
		await frames(40)
	check(ending_shown() != null and gm.endings == ["dark"], "the third strike ends it, got %s" % [gm.endings])
	paused = false
	the_void = await sit_down()
	await put(player, the_void.position.x - 400.0, 468)
	await frames(400)
	check(the_void._stayed == 0.0, "nothing happens from afar")
	gm.endings = []
	gm._save_finds()

func test_star():
	await load_level(41)
	await clear_enemies()
	var star = pieces("SkyStar.gd")[0]
	player.dash_charges = 0
	player.jumps_remaining = 0
	player.global_position = star.global_position + Vector2(0, -40)
	player.velocity = Vector2(0, 100)
	await frames(12)
	check(player.velocity.y < 0.0 and player.jumps_remaining == 2 and player.dash_charges == player.max_dash_charges, "a star throws the player up and gives everything back")
	check(star.rest > 0.0, "then it rests")
	await frames(110)
	check(star.rest <= 0.0, "and wakes again")

func test_turning_sky():
	await load_level(42)
	await clear_enemies()
	var plates = pieces("SkyPlate.gd")
	var day = plates.filter(func(p): return p.is_solid())
	check(day.size() > 2 and day.size() < plates.size() and day.all(func(p): return p._is_day), "a level starts by day")
	await put(player, 300, 460)
	await frames(20)
	await tap_jump()
	await frames(4)
	check(plates.all(func(p): return p.is_solid() == not p._is_day), "a jump brings the night")
	await tap_jump()
	await frames(4)
	check(plates.all(func(p): return p.is_solid() == not p._is_day), "a second jump in the air does not")
	await frames(120)
	player.bounce(600.0)
	await frames(100)
	check(plates.all(func(p): return p.is_solid() == not p._is_day), "nor does being thrown")
	player.global_position = Vector2(300, 300)
	player.velocity = Vector2.ZERO
	await frames(60)
	player.global_position = Vector2(868, 440)
	await frames(1)
	check(not player.is_on_floor(), "just past the edge")
	await tap_jump()
	await frames(4)
	check(plates.all(func(p): return p.is_solid() == p._is_day), "a jump just past the edge still turns the sky")
	for level in range(41, 51):
		var plan = LevelPlan.new(level)
		for i in range(1, plan.path.size()):
			var pair = [plan.path[i - 1], plan.path[i]]
			if pair.all(func(f): return f.kind == "turn"): check(pair[0].day != pair[1].day, "level %d neighbours trade places at %s" % [level, pair[1].x])

func test_letters():
	gm.relics = range(1, 41)
	await collect({
		41: [[2520, 130], [2670, 30], [2810, -60], [2950, -140]],
		42: [[2980, 0], [3130, -100], [3270, -190], [3410, -260]],
		43: [[2760, -470], [2910, -570], [3050, -660], [3190, -740]],
		44: [[2710, -130], [2860, -230], [3000, -320], [3140, -400]],
		45: [[1270, 260], [1420, 340], [1270, 415], [1120, 495]],
		46: [[3290, 160], [3440, 60], [3580, -30], [3720, -110]],
		47: [[2700, -110], [2850, -210], [2990, -300], [3130, -380]],
		48: [[2900, -10], [3050, -110], [3190, -200], [3330, -270]],
		49: [[2700, -20], [2850, -120], [2990, -210], [3130, -290]],
		50: [[990, 220], [1140, 120], [1280, 30], [1420, -50]],
	}, {45: [[1120, 495], [1270, 415], [1420, 340]]}, "_halo")
	check(gm.has_set(4) and player._halo != null, "the last letter brings the stars")
	check(gm.relics.size() == gm.RELIC_LEVELS, "that makes fifty")
	gm.relics = []

