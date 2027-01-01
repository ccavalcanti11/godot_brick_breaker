extends Node2D
## The Pipe Snake's cold breath: a column below its mouth. Arrows show it first, and it can only be dodged.
## It leaves a cold cloud that ices the robot's jets, so it slides.

enum { WARNING, BLOWING, ICE }

const WIDTH := 72.0
const CLOUD_WIDTH := 132.0
const LIGHT := Color("dcfaff")
const WHITE := Color("ffffff")
const BLUE := Color("3f8fd8")
const NAVY := Color("1e3a8a")
const LaneMark = preload("res://scripts/lane_mark.gd")

@export var warning_time := 1.2 # Seconds
@export var blow_time := 0.6
@export var ice_time := 5.0
@export var grip := 0.22 # Share of the robot's grip that is left in the cloud

var boss: Node2D
var robot_y := 327.0
var state := WARNING

var _time := 0.0
var _lane := LaneMark.new()

func _ready() -> void:
	add_to_group("breath")
	_lane.width = WIDTH
	_lane.lit_color = LIGHT
	_lane.dim_color = BLUE
	_lane.robot_y = robot_y - global_position.y
	add_child(_lane)
	Sfx.play("slam_warning", 0.0)

## Will it hurt a robot that stands here?
func threatens(x: float) -> bool:
	return state != ICE and absf(x - global_position.x) < WIDTH / 2.0 + 23.0

func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var robot := get_tree().get_first_node_in_group("player")
	match state:
		WARNING:
			if _time >= warning_time and boss.is_at_breath_place() and not boss.is_ball_due(blow_time / 2.0):
				_next(BLOWING)
				Sfx.play("frost_melt")
		BLOWING:
			if absf(robot.global_position.x - global_position.x) < WIDTH / 2.0 + robot.get_width() / 2.0 - 4.0:
				robot.take_hit()
			if _time >= blow_time:
				_next(ICE)
				boss.breath = null # It moves on, and the cloud stays
		ICE:
			if absf(robot.global_position.x - global_position.x) < CLOUD_WIDTH / 2.0:
				robot.grip = grip
			if _time >= ice_time:
				queue_free()

func _next(new_state: int) -> void:
	state = new_state
	_lane.hide()
	z_index = -1 if state == ICE else 0 # The cloud is behind the robot, so its iced feet show
	_time = 0.0

func _draw() -> void:
	match state:
		BLOWING: _draw_breath(robot_y - global_position.y)
		ICE: _draw_cloud(robot_y - global_position.y, 1.0)

## Hard pieces of cold air that rush down and spread
func _draw_breath(height: float) -> void:
	for i in 42:
		var way := fmod(i * 0.381 + _time * 2.6, 1.0)
		var reach := lerpf(8.0, WIDTH / 2.0, minf(way * 2.2, 1.0))
		var at := Vector2(sin(i * 12.9) * reach, way * height).round()
		var size := Vector2(4 + i % 3 * 3, 10 + i % 4 * 5)
		draw_rect(Rect2(at - size / 2.0, size), [WHITE, LIGHT, BLUE][i % 3])
	_draw_cloud(height, minf(_time / blow_time, 1.0))

## The cold stays in the air as a cloud, and ices the jets of a robot inside it. It grows from the middle, and
## shrinks back to it at the end.
func _draw_cloud(height: float, grown: float) -> void:
	var half := CLOUD_WIDTH / 2.0 * grown
	if state == ICE:
		half *= minf((ice_time - _time) / 0.6, 1.0)
	for layer in 3:
		for i in 9:
			var x := lerpf(-half, half, i / 8.0)
			var r := (11.0 + (i * 5 % 4) * 2.0) * (1.0 - absf(i - 4) / 9.0) * minf(1.0, grown + 0.2) - layer * 3.5
			var y := height + 15.0 + sin(i * 2.4 + _time * 2.0) * 3.0 - layer * 1.5
			if r > 1.0 and absf(global_position.x + x - 320.0) + r < 191.0:
				_puff(Vector2(roundf(x), roundf(y)), r, [NAVY, BLUE, LIGHT][layer])
	for i in 14: # Ice crystals that hang in it
		var at := Vector2(fmod(i * 47.0, half * 2.0 + 1.0) - half, height - 24.0 + fmod(i * i * 7.7 + _time * 8.0, 40.0)).round()
		if absf(global_position.x + at.x - 320.0) > 188.0: continue
		draw_rect(Rect2(at - Vector2(2, 0), Vector2(5, 1)), WHITE)
		draw_rect(Rect2(at - Vector2(0, 2), Vector2(1, 5)), WHITE)

func _puff(at: Vector2, r: float, color: Color) -> void:
	for y in range(-int(r * 0.6), int(r * 0.6) + 1):
		var w := roundf(sqrt(maxf(0.0, r * r - y * y / 0.36)))
		draw_rect(Rect2(at.x - w, at.y + y, w * 2.0, 1), color)
