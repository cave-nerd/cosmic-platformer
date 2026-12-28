extends Line2D
# Starlight that follows a player who has found every seed.

const LENGTH = 26
const JUMP_CUT = 90.0

func _ready():
	top_level = true
	# A top level node has no parent to be drawn behind.
	z_index = -1
	width = 22.0
	joint_mode = Line2D.LINE_JOINT_ROUND
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	width_curve = Curve.new()
	width_curve.add_point(Vector2(0.0, 0.0))
	width_curve.add_point(Vector2(1.0, 1.0))
	gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color(0.35, 0.55, 1.0, 0.0), Color(0.6, 0.95, 1.0, 0.6)])
	# Dark levels must not dim it.
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

func _physics_process(_delta: float) -> void:
	var spot = get_parent().global_position + Vector2(0, -26)
	# A respawn moves the player at once, and must not draw a line across the level.
	if get_point_count() > 0 and points[-1].distance_to(spot) > JUMP_CUT: clear_points()
	add_point(spot)
	if get_point_count() > LENGTH: remove_point(0)
