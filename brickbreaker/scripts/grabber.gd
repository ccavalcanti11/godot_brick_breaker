extends "res://scripts/machine.gd"
## Dives at the robot with open claws, so the bat can smash it directly. A dashed line shows where it will go, and that
## place is fixed when the warning starts. Step aside and it hangs there for a moment, and a swing still reaches it.

enum { DOWN, LOW, UP }

const AIM := Vector2(0, -50) # From the robot's feet. The bat and the top of the body both reach it here.
const DANGER := Color("ff7a7a")
const DIM := Color("990030")
const DASH := 8.0

@export var dive_speed := 330.0
@export var low_time := 0.55 # Seconds it hangs there after a miss
@export var climb_speed := 190.0
@export var knocked_speed := 420.0 # After a swing or after it has hurt the robot

var _target := Vector2.ZERO
var _step := DOWN
var _low_left := 0.0
var _climb := climb_speed
var _claws: Area2D

func _get_strike_time() -> float:
	return global_position.distance_to(_target) / dive_speed

func _start_warning() -> void:
	_target = _get_robot().global_position + AIM
	_target.x = _clamp_x(_target.x)
	Sfx.play("grab_warning", 0.0)
	queue_redraw()

func _strike() -> void:
	_step = DOWN
	_sprite.frame = 2
	_claws = preload("res://scenes/machines/GrabberClaws.tscn").instantiate()
	_claws.machine = self
	add_child(_claws)
	queue_redraw()
	Sfx.play("swing", 0.0, 0.6)

func _attack(delta: float) -> void:
	match _step:
		DOWN:
			global_position = global_position.move_toward(_target, dive_speed * delta)
			if _claws.grab():
				_go_up(knocked_speed)
			elif global_position == _target:
				_step = LOW
				_low_left = low_time
				_sprite.frame = 0
		LOW:
			_low_left -= delta
			if _low_left <= 0.0:
				_go_up(climb_speed)
		UP:
			position.y = move_toward(position.y, fly_height, _climb * delta)
			if position.y == fly_height:
				_rest()

func _go_up(how_fast: float) -> void:
	_step = UP
	_climb = how_fast
	_sprite.frame = 0
	_drop_claws()

func _drop_claws() -> void:
	if is_instance_valid(_claws):
		_claws.queue_free()
	queue_redraw()

## While the claws are out, the bat hits those.
func can_be_batted() -> bool:
	return super() and not is_instance_valid(_claws)

## It is knocked back up, unless it was up there already.
func smash(extra := 0) -> void:
	if state == ATTACKING:
		_go_up(knocked_speed)
	super(extra)

func _stop_attack() -> void:
	_drop_claws()
	if state == ATTACKING:
		_step = UP

## After a lost ball it still has to fly back up.
func calm_down() -> void:
	if state == ATTACKING:
		_go_up(climb_speed)
	else:
		super()

func _process(_delta: float) -> void:
	if state == WARNING:
		queue_redraw()

## The line to the place it will dive to, with a mark at its end
func _draw() -> void:
	if state != WARNING:
		return
	var way := _target - global_position
	var along := way.normalized()
	var color := DANGER if fmod(_warned, 0.24) < 0.14 else DIM
	var far := 20.0 + fmod(_warned * 60.0, DASH * 2.0)
	while far < way.length() - 12.0:
		_draw_block(along * far, 4.0, color)
		far += DASH * 2.0
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: # Four corners around the place
		_draw_block(way + corner * Vector2(18, 14), 4.0, color)
		_draw_block(way + corner * Vector2(14, 14), 4.0, color)
		_draw_block(way + corner * Vector2(18, 10), 4.0, color)

func _draw_block(at: Vector2, size: float, color: Color) -> void:
	at = (at - Vector2.ONE * size / 2.0).round()
	draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * (size + 2.0)), Color("0c0810"))
	draw_rect(Rect2(at, Vector2.ONE * size), color)
