extends Area2D

const Art = preload("res://scripts/Art.gd")
const Layers = preload("res://scripts/Layers.gd")
const OrbShop = preload("res://scripts/OrbShop.gd")
const VictoryScreen = preload("res://scripts/VictoryScreen.gd")

var _t: float = 0.0
var _portal: Sprite2D
var _label: Label
var _triggered: bool = false

func _ready():
	_build_visual()
	collision_layer = 0
	collision_mask = Layers.PLAYER

func _build_visual():
	_portal = Art.standing(Art.PORTAL, 88.0)
	add_child(_portal)

	_label = Label.new()
	_label.add_theme_color_override("font_color", Color(0.85, 1.0, 1.0))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(240, 24)
	_label.position = Vector2(-120, -118)
	add_child(_label)

	var col   = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size  = Vector2(64, 80)
	col.shape   = shape
	col.position = Vector2(0, -40)
	add_child(col)

func _physics_process(delta):
	_t += delta
	var locked = not get_tree().get_nodes_in_group("bosses").is_empty()
	_label.text = "LOCKED" if locked else ">> NEXT LEVEL >>"
	var pulse = 0.85 + sin(_t * 3.0) * 0.15
	_portal.modulate = Color(0.35, 0.35, 0.4) if locked else Color(pulse, pulse, 1.0)

	if locked or _triggered: return
	for body in get_overlapping_bodies():
		if body.health <= 0: continue
		_triggered = true
		_finish_level(body)

func _finish_level(player):
	# Nothing may kill the player in the same moment.
	player.invincible_timer = maxf(player.invincible_timer, 1.0)
	PlayLog.add("clear", player.position.x, "health %s orbs %d" % [player.health, GameManager.orb_count])
	Sound.play("victory" if GameManager.current_level >= GameManager.LAST_LEVEL else "level_clear")
	GameManager.player_health = player.health
	GameManager.owned_weapons = player.owned_weapons.duplicate()
	GameManager.next_speed_mult = 1.0
	GameManager.next_damage_mult = 1
	if GameManager.current_level >= GameManager.LAST_LEVEL:
		GameManager.note_rogue_level(GameManager.LAST_LEVEL + 1)
		get_tree().current_scene.add_child(VictoryScreen.new())
	else:
		var shop = OrbShop.new()
		get_tree().current_scene.add_child(shop)
		shop.shop_closed.connect(_advance)

func _advance():
	GameManager.advance_level()
	get_tree().reload_current_scene.call_deferred()
