extends RefCounted
# Walks a planned level with the real controls. Enemies and hazards don't stop it.

const LIMIT = 60 * 150

var falls := 0
var stuck_at := ""

var _path: Array
var _player: Node
var _at := 0
var _held := false
var _exit_x := INF
var _last := Vector2.INF
# Jumping on the spot, to turn the sky the right way round.
var _hopping := false

func play(tree: SceneTree, world: Node) -> bool:
	_player = world.get_node("Player")
	_path = world.get_node("GameSetup").plan.path
	# A boss beaten just now is still sitting down.
	await tree.physics_frame
	var the_void = world.get_children().filter(func(n): return n.has_method("ending_of_staying"))
	_exit_x = the_void[0].position.x if the_void else world.get_node("LevelExit").position.x
	for frame in LIMIT:
		if tree.paused:
			_release()
			return true
		_player.invincible_timer = 9.0
		_steer()
		await tree.physics_frame
	_release()
	stuck_at = "%s %d of %d" % [_path[_at].kind, _at, _path.size()]
	return false

func _release():
	for action in ["move_left", "move_right", "jump", "attack"]: Input.action_release(action)

func _top(f: Dictionary) -> Vector2:
	if f.kind == "vine": return f.node.feet()
	return Vector2(f.x, f.y) if f.kind != "mover" else f.node.global_position - Vector2(0, 16)

func _locate(pos: Vector2):
	# A respawn can start with a jump, before it ever lands.
	if _last != Vector2.INF and pos.distance_to(_last) > 200.0:
		for i in _path.size():
			if _path[i].kind == "ground" and absf(pos.x - _path[i].x) < _path[i].w / 2.0 and i < _at:
				falls += 1
				_at = i
				break
	_last = pos
	for i in _path.size():
		var top = _top(_path[i])
		if _path[i].kind == "vine":
			if _player._vine == _path[i].node:
				if i < _at: falls += 1
				_at = i
				return
			continue
		if _path[i].kind == "draft":
			if absf(pos.x - top.x) < _path[i].w / 2.0 and pos.y > top.y - 50.0 and pos.y < _path[i].bottom and not _player.is_on_floor():
				if i < _at: falls += 1
				_at = i
				return
			continue
		if _path[i].kind == "star":
			if _path[i].node.rest > 1.5 and pos.distance_to(top) < 110.0:
				if i < _at: falls += 1
				_at = i
				return
			continue
		if abs(pos.x - top.x) > _path[i].w / 2.0 + 14.0: continue
		var landed = _player.is_on_floor() and abs(pos.y - 7.0 - top.y) < 9.0
		var launched = _path[i].kind == "bounce" and _player.velocity.y < -700.0
		if landed or launched:
			if i < _at: falls += 1
			_at = i
			return

func _steer():
	var pos = _player.global_position
	_locate(pos)
	_held = Input.is_action_pressed("jump")
	Input.action_release("jump")
	Input.action_release("attack")
	var last = _at == _path.size() - 1
	var here = _path[_at]
	var target = _path[mini(_at + 1, _path.size() - 1)]
	var top = _top(target)
	# Everything below is measured along the way to the target, which can be to the left.
	var way = -1.0 if top.x < _top(here).x else 1.0
	var x = pos.x * way
	var left = top.x * way - target.w / 2.0
	var right = top.x * way + target.w / 2.0

	if _ride(pos, here, target, way) or _swing(pos, here, target, way) or _forge(pos, here, target) or _hop(pos) or _reach(pos, here, target, way): return
	var dir = 1.0
	var edge = _top(here).x * way + here.w / 2.0
	if _player.is_on_floor():
		# A springboard can carry it over the portal.
		if last and pos.x > _exit_x + 20.0: dir = -1.0
		if not last:
			var can_drop = top.y - pos.y > 60.0 and left - x < 70.0 and target.kind not in ["mover", "turn"]
			if x > edge - 14.0 and not can_drop:
				if _is_good_moment(target, left - x, top.y - pos.y, way):
					_jump()
				else:
					dir = 0.0
	elif not last:
		if x > right - 25.0: dir = -1.0
		elif x > left + 25.0: dir = 0.0
		# Wait beside a higher foothold instead of hitting its underside.
		elif x > left - 24.0 and pos.y > top.y + 6.0: dir = 0.0
		var too_low = pos.y > top.y - 10.0
		var time_left = sqrt(maxf(top.y - pos.y, 0.0) * 2.0 / 980.0)
		var too_far = left - x > 240.0 * time_left
		var over_pad = target.kind == "bounce" and x > left and x < right
		# About to land where every second counts, or where a late jump would leave the boat behind.
		var holds = target.kind == "mover" or target.kind == "blossom" and target.node.is_open() or target.kind == "forged" and target.node.is_hot() or target.kind == "turn" and target.node.is_solid()
		var landing = holds and x > left and x < right and pos.y < top.y + 9.0
		var over_void = x > edge + 10.0 or here.kind in ["bounce", "draft", "vine", "star"] or (here.kind == "mover" and x > left - 60.0)
		if _player.velocity.y > 0.0 and _player.jumps_remaining > 0 and over_void and not over_pad and not landing and (too_low or too_far):
			_jump()
	_axis(dir * way)

# Into rising air, and up until the next foothold is in reach.
func _ride(pos: Vector2, here: Dictionary, target: Dictionary, way: float) -> bool:
	if here.kind == "draft" and pos.y > here.y - 50.0 and absf(pos.x - here.x) < here.w / 2.0:
		var high_enough = pos.y < here.y + 15.0 or target.kind != "draft" and pos.y < _top(target).y - 15.0
		if not high_enough:
			_axis(signf(here.x - pos.x) if absf(here.x - pos.x) > 8.0 else 0.0)
			return true
	if target.kind != "draft": return false
	_axis(signf(target.x - pos.x) if absf(target.x - pos.x) > 8.0 else 0.0)
	var edge = here.x * way + here.w / 2.0
	var gap = target.x * way - target.w / 2.0 - edge
	if _player.is_on_floor() and gap > 0.0 and pos.x * way > edge - 14.0: _jump()
	return true

# Off a vine at the far end of its swing, or through the air to the next one.
func _swing(pos: Vector2, here: Dictionary, target: Dictionary, way: float) -> bool:
	if _player._vine:
		_axis(way)
		if _player._vine != here.node: return true
		var out = (here.node.feet().x - here.x) * way
		if out > here.length * 0.4 and here.node.speed().x * way > 0.0 or out > here.length * 0.62: _jump()
		return true
	if target.kind != "vine": return false
	var away = target.node.feet() - pos
	var edge = _top(here).x * way + here.w / 2.0
	if here.kind != "vine" and not _player.is_on_floor() and pos.x * way < edge - 14.0:
		_axis(way)
		return true
	if _player.is_on_floor():
		var soon = (target.node.feet(0.4).x - pos.x) * way
		if pos.x * way <= edge - 14.0: _axis(way)
		else:
			_axis(0.0)
			if soon > 0.0 and soon < 125.0: _jump()
		return true
	_axis(signf(away.x) if absf(away.x) > 8.0 else 0.0)
	if _player.velocity.y > 0.0 and _player.jumps_remaining > 0 and pos.y > target.y: _jump()
	return true

# Back to the anvil if the next plate is cold or won't last.
func _forge(pos: Vector2, here: Dictionary, target: Dictionary) -> bool:
	if target.kind != "forged" or here.kind == "forged" or not _player.is_on_floor(): return false
	if target.node.is_hot(5.0): return false
	var away = target.node.anvil.global_position.x - pos.x
	_axis(signf(away) if absf(away) > 32.0 or _player._facing != signf(away) else 0.0)
	if absf(away) < 40.0 and _player._facing == signf(away): Input.action_press("attack")
	return true

# Up into a star, from the ground or from the one before.
func _reach(pos: Vector2, here: Dictionary, target: Dictionary, way: float) -> bool:
	if target.kind != "star": return false
	var away = target.x - pos.x
	var edge = here.x * way + here.w / 2.0
	if here.kind != "star" and not _player.is_on_floor() and pos.x * way < edge - 14.0:
		_axis(way)
		return true
	if _player.is_on_floor():
		_axis(way)
		if pos.x * way > edge - 14.0:
			# A star far enough below can be dropped into.
			if _is_below(target, pos) and here.kind != "turn": pass
			elif target.node.rest <= 0.0: _jump()
			else: _axis(0.0)
		return true
	_axis(signf(away) if absf(away) > 8.0 else 0.0)
	# Its head passes the star's lower rim.
	var drop = maxf(target.y + 62.0 - pos.y, 0.0)
	var speed = _player.velocity.y
	var time_left = (sqrt(speed * speed + 2.0 * 980.0 * drop) - speed) / 980.0
	if speed > 0.0 and _player.jumps_remaining > 0 and absf(away) - 30.0 > 240.0 * time_left: _jump()
	return true

func _is_below(star: Dictionary, pos: Vector2) -> bool:
	return star.y - pos.y > 40.0

# Jumps on the spot if the next slab of day or night would not be there on arrival.
func _hop(pos: Vector2) -> bool:
	if _hopping:
		_axis(0.0)
		if not _player.is_on_floor(): return true
		_hopping = false
	if not _player.is_on_floor() or _path[_at].kind in ["turn", "crumble"]: return false
	# Stars on the way there don't turn the sky, but the jump off the ground does.
	var next = _at + 1
	while next < _path.size() and _path[next].kind == "star": next += 1
	if next == _path.size() or _path[next].kind != "turn": return false
	var turns = not (_path[_at + 1].kind == "star" and _is_below(_path[_at + 1], pos))
	if _path[next].node.is_solid() != turns: return false
	_hopping = true
	_axis(0.0)
	_jump()
	return true

# A press only counts if the button was up on the frame before.
func _jump():
	if not _held: Input.action_press("jump")

func _is_good_moment(target: Dictionary, gap: float, drop: float, way: float) -> bool:
	if target.kind == "mover" and target.travel.x * way > 0.0:
		var heading_away = cos(target.node._t * PI) > 0.0
		if heading_away and gap > 100.0: return false
	if target.kind == "blossom" and not (target.node.is_open(0.75) and target.node.is_open(1.2)): return false
	return gap < 260.0 and drop > -200.0

func _axis(dir: float):
	if dir > 0.0: Input.action_press("move_right")
	else: Input.action_release("move_right")
	if dir < 0.0: Input.action_press("move_left")
	else: Input.action_release("move_left")
