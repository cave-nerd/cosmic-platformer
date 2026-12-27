extends RefCounted

const PLAYER   = preload("res://textures/player_sprite_1775318279734.png")
# The player's picture without its rifle, arms, legs and cape.
const PLAYER_BODY = preload("res://textures/player_body.png")
const SOLDIER  = preload("res://textures/enemy_soldier_1775318290158.png")
const MINIBOSS = preload("res://textures/enemy_miniboss_1775318306698.png")
const BOSS     = preload("res://textures/enemy_boss_1775318320294.png")
const GROUND   = preload("res://textures/ground_bedrock_1775318342467.png")
const CRYSTAL  = preload("res://textures/platform_crystal_1775318355919.png")
const ISLE     = preload("res://textures/platform_isle_1775318370717.png")
const SANCTUM  = preload("res://textures/platform_sanctum_1775318383328.png")
const ORB      = preload("res://textures/orb_1775318411349.png")
const DAGGER   = preload("res://textures/weapon_dagger_1775318425690.png")
const GUN      = preload("res://textures/weapon_gun_1775318439153.png")
const PORTAL   = preload("res://textures/level_exit_1775318451680.png")

const ISLE_SURFACE = 212.0 / 360.0

# A sprite whose bottom centre sits on the parent's origin.
static func standing(tex: Texture2D, height: float) -> Sprite2D:
	var spr = centered(tex, height)
	spr.position.y = -height / 2.0
	return spr

static func centered(tex: Texture2D, height: float) -> Sprite2D:
	var spr = Sprite2D.new()
	spr.texture = tex
	spr.scale = Vector2.ONE * (height / tex.get_height())
	return spr

# A row of whole tiles, top edge at the origin's height, centred horizontally.
static func tiles(tex: Texture2D, width: float, tile_height: float, rows: int = 1) -> TextureRect:
	var s = tile_height / tex.get_height()
	var count = max(1, roundi(width / (tex.get_width() * s)))
	var rect = TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_TILE
	rect.size = Vector2(count * tex.get_width(), rows * tex.get_height())
	rect.scale = Vector2(width / rect.size.x, s)
	rect.position.x = -width / 2.0
	return rect

static func isle(width: float) -> Sprite2D:
	var h = width * 1.15
	var spr = centered(ISLE, h)
	spr.position.y = h * (0.5 - ISLE_SURFACE)
	return spr
