extends RefCounted
# Turns a LevelPlan into nodes, replacing the hand-made level 1 in World.tscn.

const Art = preload("res://scripts/Art.gd")
const LevelPlan = preload("res://scripts/LevelPlan.gd")
const Blossom = preload("res://scripts/Blossom.gd")
const Vine = preload("res://scripts/Vine.gd")
const Belt = preload("res://scripts/Belt.gd")
const Anvil = preload("res://scripts/Anvil.gd")
const ForgedPlate = preload("res://scripts/ForgedPlate.gd")
const ForgeArt = preload("res://scripts/ForgeArt.gd")
const SkyArt = preload("res://scripts/SkyArt.gd")
const SkyPlate = preload("res://scripts/SkyPlate.gd")
const SkyStar = preload("res://scripts/SkyStar.gd")
const Orb = preload("res://scripts/Orb.gd")
const MovingPlatform = preload("res://scripts/MovingPlatform.gd")
const CrumblingPlatform = preload("res://scripts/CrumblingPlatform.gd")
const BouncePad = preload("res://scripts/BouncePad.gd")
const SpikeTrap = preload("res://scripts/SpikeTrap.gd")
const LaserBeam = preload("res://scripts/LaserBeam.gd")
const Updraft = preload("res://scripts/Updraft.gd")
const PowerUp = preload("res://scripts/PowerUp.gd")
const GardenArt = preload("res://scripts/GardenArt.gd")
const Crusher = preload("res://scripts/Crusher.gd")
const SecretWall = preload("res://scripts/SecretWall.gd")
const WeaponPickup = preload("res://scripts/WeaponPickup.gd")
const FOES = {
	"soldier": preload("res://scripts/Enemy.gd"),
	"ranged": preload("res://scripts/RangedEnemy.gd"),
	"shielded": preload("res://scripts/ShieldedEnemy.gd"),
	"wisp": preload("res://scripts/Wisp.gd"),
	"hopper": preload("res://scripts/Hopper.gd"),
}
const BOSSES = ["Boss", "MiniBoss"]
# Behind the player and the starlight, whatever order the scene draws in.
const BEHIND = -2

var _root: Node
var _plan: LevelPlan
var _tint: Color

func build(root: Node, plan: LevelPlan, theme: Dictionary, weapon: String):
	_root = root
	_plan = plan
	_tint = Color.WHITE.lerp(Color(theme["peak"], 1.0), 0.0 if plan.zone == 1 else 0.45)
	for group in ["Platforms", "Enemies", "Collectibles", "Hazards", "PowerUps", "WeaponPickups"]:
		for child in root.get_node(group).get_children():
			if child.name not in BOSSES:
				child.free()

	for column in plan.columns:
		var art = Art.tiles(Art.GROUND, column.size.x, 40.0, ceili(column.size.y / 40.0))
		art.position += Vector2(column.get_center().x, column.position.y)
		art.modulate = Color(_tint * 0.42, 1.0)
		art.z_index = BEHIND
		root.get_node("Platforms").add_child(art)
	for thing in plan.scenery:
		var art = _art_for(thing.kind).new().setup(thing.kind, thing.size)
		art.position = thing.pos
		# So the fires don't outshine what matters.
		if plan.zone == 4 and thing.kind != "melt": art.modulate = Color(0.6, 0.56, 0.6)
		art.z_index = BEHIND
		root.get_node("Platforms").add_child(art)
	for foothold in plan.path + plan.ledges:
		foothold["node"] = _add_foothold(foothold)
	for item in plan.anvils: _add_anvil(item)
	_add_hazards()
	_add_foes()
	for pos in plan.orbs:
		_add("Collectibles", Orb.new(), pos)
	for item in plan.power_ups:
		# Mending only affects checkpoint flags, which Rogue doesn't have.
		var useless = item.kind == "mending_core" and GameManager.mode == "rogue"
		_add("PowerUps", PowerUp.new(), item.pos).setup("shield" if useless else item.kind)
	if weapon != "":
		_add("WeaponPickups", WeaponPickup.new(), plan.weapon_spot).setup(weapon)
	elif plan.weapon_spot != Vector2.ZERO:
		_add("Collectibles", Orb.new(), plan.weapon_spot)

func _add(group: String, node: Node2D, pos: Vector2) -> Node2D:
	node.position = pos
	_root.get_node(group).add_child(node)
	return node

func _add_foothold(f: Dictionary) -> Node2D:
	if _plan.is_garden: return _add_garden_piece(f)
	match f.get("kind"):
		"block":
			return _grow(_add_solid(f, f.h, Art.tiles(Art.GROUND, f.w, 32.0, roundi(f.h / 32.0)), _tint), f.w)
		"ground":
			return _grow(_add_solid(f, 32.0, Art.tiles(Art.GROUND, f.w, 64.0, roundi(f.get("depth", 256.0) / 64.0)), _tint), f.w)
		"mover":
			var mover = MovingPlatform.new()
			if _plan.zone == 3: mover.skin = GardenArt.new().setup("leaf", Vector2(f.w, 18.0))
			if _plan.zone == 5: mover.skin = SkyArt.new().setup("marble", Vector2(f.w, 14.0))
			if _plan.zone == 4: mover.skin = ForgeArt.new().setup("hoist", Vector2(f.w, 16.0))
			mover.configure(f.travel, f.speed, f.phase)
			return _add("Platforms", mover, Vector2(f.x, f.y + 16.0))
		"crumble":
			var plank = CrumblingPlatform.new()
			plank.configure(f.w, 14.0, {4: Color(0.5, 0.3, 0.2), 5: Color(0.6, 0.55, 0.45)}.get(_plan.zone, Color(0.45, 0.35, 0.55)))
			return _add("Hazards", plank, Vector2(f.x, f.y + 7.0))
		"bounce":
			var pad = BouncePad.new()
			pad.configure(f.w, 880.0 + (_plan.zone - 1) * 20.0)
			if _plan.zone == 3: pad.skin = GardenArt.new().setup("mushroom", Vector2(f.w, 24.0))
			return _add("Hazards", pad, Vector2(f.x, f.y + 7.0))
		"draft":
			var draft = Updraft.new()
			draft.setup(Vector2(f.w, f.bottom - f.y))
			return _add("Hazards", draft, Vector2(f.x, f.y))
		"blossom":
			var blossom = Blossom.new()
			blossom.setup(f.w, f.delay)
			return _add("Platforms", blossom, Vector2(f.x, f.y))
		"vine":
			var vine = Vine.new()
			vine.setup(f.length, f.phase)
			return _add("Platforms", vine, Vector2(f.x, f.anchor))
		"belt":
			var belt = Belt.new()
			belt.setup(f.w, f.push)
			return _add("Platforms", belt, Vector2(f.x, f.y))
		"forged":
			var plate = ForgedPlate.new()
			plate.setup(f.w)
			return _add("Platforms", plate, Vector2(f.x, f.y))
		"star":
			return _add("Platforms", SkyStar.new(), Vector2(f.x, f.y))
		"turn":
			var slab = SkyPlate.new()
			slab.setup(f.w, f.day, _root.get_node("Player"))
			return _add("Platforms", slab, Vector2(f.x, f.y))
	return _add_platform(f)

# The sanctum remembers the zones below, so it can borrow their scenery.
func _art_for(kind: String) -> Script:
	for script in [{4: ForgeArt, 5: SkyArt}.get(_plan.zone, GardenArt), GardenArt]:
		if script.get_script_method_list().any(func(m): return m.name == "_draw_" + kind): return script
	return ForgeArt

func _add_anvil(item: Dictionary):
	var anvil = Anvil.new()
	anvil.z_index = -1
	for foothold in _plan.path + _plan.ledges:
		if foothold.get("kind") != "forged" or foothold.anvil != item.number: continue
		anvil.plates.append(foothold.node)
		foothold.node.anvil = anvil
	item["node"] = _add("Platforms", anvil, item.pos)

# The gardens of zone 3 have grown over everything, the forge has iron edges and the sanctum marble ones.
func _grow(body: Node2D, w: float) -> Node2D:
	if _plan.zone == 3: body.add_child(GardenArt.new().setup("grass", Vector2(w, 20.0)))
	if _plan.zone == 4: body.add_child(ForgeArt.new().setup("plating", Vector2(w, 14.0)))
	if _plan.zone == 5: body.add_child(SkyArt.new().setup("marble", Vector2(w, 14.0)))
	return body

func _add_garden_piece(f: Dictionary) -> Node2D:
	match f.kind:
		"ground":
			return _add_solid(f, 32.0, GardenArt.new().setup("ground", Vector2(f.w, 240.0)), Color.WHITE)
		"mover":
			var mover = MovingPlatform.new()
			mover.skin = GardenArt.new().setup("leaf", Vector2(f.w, 18.0))
			mover.configure(f.travel, f.speed, f.phase)
			return _add("Platforms", mover, Vector2(f.x, f.y + 16.0))
		"bounce":
			var pad = BouncePad.new()
			pad.configure(f.w, 880.0)
			pad.skin = GardenArt.new().setup("mushroom", Vector2(f.w, 24.0))
			return _add("Hazards", pad, Vector2(f.x, f.y + 7.0))
	return _add_solid(f, 18.0, GardenArt.new().setup(f.art, Vector2(f.w, 18.0)), Color.WHITE)

func _add_platform(f: Dictionary) -> Node2D:
	match f.get("art", "crystal"):
		"moss", "leaf": return _add_solid(f, 18.0, GardenArt.new().setup(f.art, Vector2(f.w, 18.0)), Color.WHITE)
		"girder": return _add_solid(f, 18.0, ForgeArt.new().setup("girder", Vector2(f.w, 18.0)), Color.WHITE)
		"isle": return _add_solid(f, 18.0, Art.isle(f.w), _tint)
		"sanctum": return _add_solid(f, 20.0, Art.tiles(Art.SANCTUM, f.w, 34.0), Color.WHITE)
	return _add_solid(f, 18.0, Art.tiles(Art.CRYSTAL, f.w, 32.0), _tint)

func _add_solid(f: Dictionary, h: float, art: CanvasItem, tint: Color) -> Node2D:
	var body = StaticBody2D.new()
	art.modulate = tint
	body.add_child(art)
	var col = CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(f.w, h)
	col.position.y = h / 2.0
	body.add_child(col)
	return _add("Platforms", body, Vector2(f.x, f.y))

func _add_hazards():
	var on_time = 1.8 - (_plan.zone - 1) * 0.1
	var off_time = 1.6 - (_plan.zone - 1) * 0.1
	for item in _plan.spikes:
		var trap = SpikeTrap.new()
		trap.configure(item.w, 12.0)
		_add("Hazards", trap, item.pos)
	for item in _plan.lasers:
		var laser = LaserBeam.new()
		laser.configure(item.get("length", 186.0), item.get("angle", 90.0), on_time, off_time, item.phase)
		_add("Hazards", laser, item.pos)

	for item in _plan.crushers:
		_add("Hazards", Crusher.new(), item.pos).setup(item.drop)
	for area in _plan.secrets:
		_add("Hazards", SecretWall.new(), area.get_center()).setup(area.size, _tint, GardenArt.new().setup("waterfall", area.size) if _plan.is_garden else null)

func _add_foes():
	for item in _plan.foes:
		var foe = _add("Enemies", FOES[item.kind].new(), item.pos)
		foe.health = _plan.zone + (2 if item.kind == "shielded" else 1)
		# Slow to fight over a gap, so they never get tough.
		if item.kind == "wisp": foe.health = mini(foe.health, 3)
		foe.health = GameManager.foe_health(foe.health)
		if item.kind == "soldier":
			foe._speed = 55.0 + (_plan.zone - 1) * 12.0
	for name in BOSSES:
		var boss = _root.get_node("Enemies/" + name)
		if name == "Boss" and _plan.is_boss or name == "MiniBoss" and _plan.is_miniboss:
			boss.position = _plan.boss_spot
			var arena = _plan.path.filter(func(f): return f.kind == "ground").back()
			boss.activate(GameManager.foe_health(25 + _plan.zone * 5 if _plan.is_boss else 13 + _plan.zone * 2), arena.x - arena.w / 2.0)
		else:
			boss.queue_free()
