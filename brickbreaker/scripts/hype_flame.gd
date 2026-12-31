extends Node2D
## The flame behind the ball while there is hype. It follows the path the ball really took, so it bends at each bounce.
## Its length and its heat show the level. The ball itself is never changed.

const FLAME := preload("res://scripts/hype_flame.gdshader")
const MOST_POINTS := 24 # Also in the shader
const RISE := 5.0 # Pixels the tail drifts up, as fire does
const DRAWINGS := 15.0 # A second, like a hand-drawn animation
const NEAR_ROBOT := 230.0 # Below this height the flame is drawn behind the robot, and above it over the bricks

## For each level: seconds of the path that burn, the radius at the ball, and the hottest colour (0 is pale gold)
const LOOKS := [
	{"time": 0.0, "radius": 0.0, "hottest": 4},
	{"time": 0.08, "radius": 6.0, "hottest": 2},
	{"time": 0.13, "radius": 8.5, "hottest": 1},
	{"time": 0.20, "radius": 11.0, "hottest": 0},
]
const SPARK_COLORS := [Color("ffcc5c"), Color("ff7828"), Color("c8431c")]

var ball: Node2D # The main ball, or null
var level := 0

var _path: Array[Vector3] = [] # Where the ball was, and how many seconds ago. The newest is last.
var _time := 0.0
var _sparks: CPUParticles2D

func _ready() -> void:
	material = ShaderMaterial.new()
	material.shader = FLAME
	process_physics_priority = 10 # After the ball has moved
	_sparks = _create_sparks()
	add_child(_sparks)

func is_burning() -> bool:
	return visible and _path.size() > 1

func get_length() -> float:
	var length := 0.0
	for i in range(1, _path.size()):
		length += Vector2(_path[i].x, _path[i].y).distance_to(Vector2(_path[i - 1].x, _path[i - 1].y))
	return length

func _physics_process(delta: float) -> void:
	if not is_instance_valid(ball) or not ball.launched or level == 0:
		_path.clear()
		_sparks.emitting = false
		hide()
		return
	visible = not ball.piercing and ball.chill == 1.0 # Those turn the ball blue
	z_index = -1 if ball.global_position.y > NEAR_ROBOT else 0
	_time += delta
	var look: Dictionary = LOOKS[level]
	if ball.is_physics_processing(): # The flame waits too while a hit freezes the ball
		for i in _path.size():
			_path[i].z += delta
		_path.append(Vector3(ball.global_position.x, ball.global_position.y, 0.0))
		while _path.size() > MOST_POINTS or _path[0].z > look["time"]:
			_path.pop_front()
	_sparks.emitting = level == 3 and visible
	_sparks.position = Vector2(_path[0].x, _path[0].y) if _path else ball.global_position
	queue_redraw()

func _draw() -> void:
	if _path.size() < 2:
		return
	var look: Dictionary = LOOKS[level]
	var points := PackedVector3Array(_path)
	points.resize(MOST_POINTS)
	var area := Rect2(_path[0].x, _path[0].y, 0, 0)
	for point in _path:
		area = area.expand(Vector2(point.x, point.y))
	material.set_shader_parameter("path", points)
	material.set_shader_parameter("count", _path.size())
	material.set_shader_parameter("burn_time", look["time"])
	material.set_shader_parameter("radius", look["radius"])
	material.set_shader_parameter("hottest", look["hottest"])
	material.set_shader_parameter("rise", RISE)
	material.set_shader_parameter("back", -ball.direction)
	material.set_shader_parameter("drawing", fmod(floorf(_time * DRAWINGS), 512.0))
	area = area.grow(look["radius"] + 2.0)
	area.position.y -= RISE
	area.size.y += RISE
	draw_rect(Rect2(area.position.floor(), area.size.ceil()), Color.WHITE)

func _create_sparks() -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.emitting = false
	sparks.amount = 8
	sparks.lifetime = 0.45
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 5.0
	sparks.direction = Vector2.UP
	sparks.spread = 60.0
	sparks.gravity = Vector2(0, -40)
	sparks.initial_velocity_min = 10.0
	sparks.initial_velocity_max = 40.0
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	sparks.color_ramp = Gradient.new()
	sparks.color_ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	sparks.color_ramp.offsets = [0.0, 0.35, 0.7]
	sparks.color_ramp.colors = SPARK_COLORS
	return sparks
