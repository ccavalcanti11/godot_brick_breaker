extends Area2D
## The Crusher's own jaw, slammed down into the drop until its rods stop it. Hazard stripes mark its lane first.
## Flying out of them is the safe answer. A swing at the falling jaw knocks it back up, and
## a parry also hurts the boss. It counts as junk, so the bat treats both the same way.
## The Stamper has a small copy of it, as in scenes/machines/StamperJaw.tscn.

signal landed(at: Vector2)
signal finished

enum { WARNING, DROPPING, RESTING, RISING }

const LaneMark = preload("res://scripts/lane_mark.gd")
const AMBER := Color("ffcc5c")
const DARK := Color("0c0810")
const STEEL := Color("6a7488")

@export var size := Vector2(104, 28) # Of the jaw, the marked area and what gets hurt
@export var rest_y := 86.0 # Middle of the jaw inside the boss
@export var rod_x := 32.0 # From the middle to each rod
@export var warning_time := 0.9 # Seconds the stripes show before the jaw falls
@export var zone_wait := INF # Most seconds it still holds back for the ball once the robot is under it. The Crusher sets it.
@export var drop_speed := 650.0
@export var rest_time := 0.1 # Seconds it stays down
@export var rise_speed := 1000.0
@export var knocked_speed := 1100.0 # Speed of going back up after a swing

var direction := Vector2.DOWN # A parry needs something that falls
var returned := false # True once the bat has hit it, and then it is harmless
var robot_y := 327.0 # The jaw stops here
var boss: Node2D
var state := WARNING

var _time := 0.0
var _zone_time := 0.0 # Seconds the robot has been under it since the warning ended
var _lane := LaneMark.new()
var _speed_up := rise_speed

func _ready() -> void:
	position = Vector2(0, rest_y)
	_lane.hazard = true
	_lane.width = size.x
	_lane.lit_color = AMBER
	_lane.dim_color = AMBER.darkened(0.45)
	add_child(_lane)
	_place_lane()
	Sfx.play("slam_warning", 0.0)

func get_drop_time() -> float:
	return (robot_y - size.y / 2.0 - global_position.y) / drop_speed

func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	_place_lane()
	match state:
		WARNING:
			$Sprite2D.position.x = roundf(sin(_time * 60.0)) # Shakes, ready to fall
			if _time >= warning_time and _is_robot_below():
				_zone_time += delta
			if _time >= warning_time and (_zone_time >= zone_wait or not boss.is_ball_due(get_drop_time())):
				$Sprite2D.position.x = 0.0
				state = DROPPING
		DROPPING:
			global_position.y = minf(global_position.y + drop_speed * delta, robot_y - size.y / 2.0)
			for body in get_overlapping_bodies():
				body.take_hit()
			if global_position.y >= robot_y - size.y / 2.0:
				state = RESTING
				_time = 0.0
				Sfx.play("slam")
				landed.emit(Vector2(global_position.x, robot_y))
		RESTING:
			if _time >= rest_time:
				state = RISING
		RISING:
			position.y = maxf(position.y - _speed_up * delta, rest_y)
			if position.y == rest_y:
				finished.emit()
				queue_free()

func _is_robot_below() -> bool:
	var robot := get_tree().get_first_node_in_group("player")
	return absf(robot.global_position.x - global_position.x) < (size.x + robot.get_width()) / 2.0

func _place_lane() -> void:
	_lane.visible = state == WARNING or state == DROPPING
	_lane.always_lit = state == DROPPING
	_lane.top = size.y / 2.0
	_lane.robot_y = robot_y - global_position.y

func smash() -> void:
	Sfx.play("clank")
	_knock_back()

func send_back(damage: int) -> void:
	Sfx.play("parry")
	$Sprite2D.modulate = Color(2.5, 2.2, 1.2)
	_knock_back()
	boss.hit(damage, false)

func _knock_back() -> void:
	returned = true
	state = RISING
	_speed_up = knocked_speed

func _draw() -> void:
	for x in [-rod_x, rod_x]: # The rods that push the jaw out of the boss
		var top := rest_y - position.y - size.y / 2.0 - 4.0
		draw_rect(Rect2(x - 5.0, top, 10.0, -top), DARK)
		draw_rect(Rect2(x - 3.0, top, 6.0, -top), STEEL)
