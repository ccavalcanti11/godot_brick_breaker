extends Node2D
## The Pipe Snake's cold breath: a column below its mouth. Stripes on the floor show it first, and it can only be
## dodged. It leaves ice on the floor, where the robot slides.

enum { WARNING, BLOWING, ICE }

const WIDTH := 72.0
const ICE_WIDTH := 132.0
const LIGHT := Color("dcfaff")
const WHITE := Color("ffffff")
const BLUE := Color("3f8fd8")
const DARK := Color("0c0810")

@export var warning_time := 1.2 # Seconds
@export var blow_time := 0.6
@export var ice_time := 5.0
@export var grip := 0.22 # Share of the robot's grip that is left on the ice

var boss: Node2D
var floor_y := 345.0
var state := WARNING

var _time := 0.0

func _ready() -> void:
	add_to_group("breath")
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
			if _time >= warning_time and not boss.is_ball_due(blow_time / 2.0):
				_next(BLOWING)
				Sfx.play("frost_melt")
		BLOWING:
			if absf(robot.global_position.x - global_position.x) < WIDTH / 2.0 + robot.get_width() / 2.0 - 4.0:
				robot.take_hit()
			if _time >= blow_time:
				_next(ICE)
				boss.breath = null # It moves on, and the ice stays
		ICE:
			if absf(robot.global_position.x - global_position.x) < ICE_WIDTH / 2.0:
				robot.grip = grip
			if _time >= ice_time:
				queue_free()

func _next(new_state: int) -> void:
	state = new_state
	_time = 0.0

func _draw() -> void:
	var ground := floor_y - global_position.y
	match state:
		WARNING: _draw_warning(ground)
		BLOWING: _draw_breath(ground)
		ICE: _draw_ice(ground, 1.0)

func _draw_warning(ground: float) -> void:
	var lit := fmod(_time, 0.24) < 0.14
	var band := Rect2(-WIDTH / 2.0, ground, WIDTH, 8)
	draw_rect(band.grow(1.0), DARK)
	draw_rect(band, LIGHT if lit else BLUE)
	for i in 6: # Arrows that point down
		var x := -WIDTH / 2.0 + i * 12.0 + 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, ground + 1), Vector2(x + 8, ground + 1), Vector2(x + 4, ground + 7)]), DARK)
	for side in [-1.0, 1.0]: # Dashes along both edges of the column
		var y := fmod(_time * 60.0, 16.0)
		while y < ground - 6.0:
			draw_rect(Rect2(roundf(side * WIDTH / 2.0), roundf(y), 1, 6), BLUE)
			y += 16.0

## Hard pieces of cold air that rush down and spread
func _draw_breath(ground: float) -> void:
	for i in 42:
		var way := fmod(i * 0.381 + _time * 2.6, 1.0)
		var reach := lerpf(8.0, WIDTH / 2.0, minf(way * 2.2, 1.0))
		var at := Vector2(sin(i * 12.9) * reach, way * ground).round()
		var size := Vector2(4 + i % 3 * 3, 10 + i % 4 * 5)
		draw_rect(Rect2(at - size / 2.0, size), [WHITE, LIGHT, BLUE][i % 3])
	_draw_ice(ground, minf(_time / blow_time, 1.0))

## The ice grows from the middle, and melts back to it at the end.
func _draw_ice(ground: float, grown: float) -> void:
	var half := ICE_WIDTH / 2.0 * grown
	if state == ICE:
		half *= minf((ice_time - _time) / 0.6, 1.0)
	half = roundf(half)
	draw_rect(Rect2(-half - 1, ground, half * 2 + 2, 7), DARK)
	draw_rect(Rect2(-half, ground + 1, half * 2, 5), BLUE)
	draw_rect(Rect2(-half, ground + 1, half * 2, 2), WHITE)
	var x := -half + 4.0
	while x < half - 6.0:
		var height := 3.0 + float(int(absf(x) * 7.0) % 5)
		draw_colored_polygon(PackedVector2Array([Vector2(x, ground + 1), Vector2(x + 6, ground + 1), Vector2(x + 3, ground - height)]), LIGHT)
		x += 14.0
