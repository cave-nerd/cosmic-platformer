extends CPUParticles2D
# A short puff of particles that removes itself.

static func at(tree: SceneTree, pos: Vector2, color: Color, count: int = 10, speed: float = 140.0):
	var burst = new()
	burst.position = pos
	burst.color = color
	burst.amount = count
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	tree.current_scene.add_child.call_deferred(burst)

func _init():
	one_shot = true
	explosiveness = 1.0
	lifetime = 0.45
	spread = 180.0
	gravity = Vector2(0, 260)
	scale_amount_min = 2.0
	scale_amount_max = 5.0
	z_index = 4

func _ready():
	finished.connect(queue_free)
	emitting = true
