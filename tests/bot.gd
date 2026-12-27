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

func play(tree: SceneTree, world: Node) -> bool:
	_player = world.get_node("Player")
	_path = world.get_node("GameSetup").plan.path
	_exit_x = world.get_node("LevelExit").position.x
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
	for action in ["move_left", "move_right", "jump"]: Input.action_release(action)

func _top(f: Dictionary) -> Vector2:
	return Vector2(f.x, f.y) if f.kind != "mover" else f.node.global_position - Vector2(0, 16)

func _locate(pos: Vector2):
	for i in _path.size():
		var top = _top(_path[i])
		if _path[i].kind == "draft":
			if absf(pos.x - top.x) < _path[i].w / 2.0 and pos.y > top.y - 50.0 and pos.y < _path[i].bottom and not _player.is_on_floor():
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
	var last = _at == _path.size() - 1
	var here = _path[_at]
	var target = _path[mini(_at + 1, _path.size() - 1)]
	var top = _top(target)
	# Everything below is measured along the way to the target, which can be to the left.
	var way = -1.0 if top.x < _top(here).x else 1.0
	var x = pos.x * way
	var left = top.x * way - target.w / 2.0
	var right = top.x * way + target.w / 2.0

	if _ride(pos, here, target, way): return
	var dir = 1.0
	var edge = _top(here).x * way + here.w / 2.0
	if _player.is_on_floor():
		# A springboard can carry it over the portal.
		if last and pos.x > _exit_x + 20.0: dir = -1.0
		if not last:
			var can_drop = top.y - pos.y > 60.0 and left - x < 70.0 and target.kind != "mover"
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
		var over_void = x > edge + 10.0 or here.kind in ["bounce", "draft"] or (here.kind == "mover" and x > left - 60.0)
		if _player.velocity.y > 0.0 and _player.jumps_remaining > 0 and over_void and not over_pad and (too_low or too_far):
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

# A press only counts if the button was up on the frame before.
func _jump():
	if not _held: Input.action_press("jump")

func _is_good_moment(target: Dictionary, gap: float, drop: float, way: float) -> bool:
	if target.kind == "mover" and target.travel.x * way > 0.0:
		var heading_away = cos(target.node._t * PI) > 0.0
		if heading_away and gap > 100.0: return false
	return gap < 260.0 and drop > -200.0

func _axis(dir: float):
	if dir > 0.0: Input.action_press("move_right")
	else: Input.action_release("move_right")
	if dir < 0.0: Input.action_press("move_left")
	else: Input.action_release("move_left")
