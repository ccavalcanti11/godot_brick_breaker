extends Node2D
## Draws the weapon, its trail and the arms holding it during a swing.
## The arc matches the area that can hit the ball.

signal finished

const TRAIL := Color("b86a3c")
const PARRY_TRAIL := Color("ffcc5c")
const WeaponSheet := preload("res://assets/sprites/weapon_swing.png") # One frame per weapon, upright, with the tip at the top
const FRAME := Vector2(40, 56)
const TIP := 1.04 # Where the tip of the weapon is, as a share of the swing's hit area
const GRIPS := [[47.0, 38.0], [47.0, 38.0], [52.0, 46.0], [47.0, 38.0], [47.0, 38.0], [47.0, 38.0]] # Where the far and the near hand hold each one, in pixels from the tip
const OUTLINE := Color("0c0810")
const JOINT := Color("434c60") # From the shoulder to the elbow
const FOREARM := Color("b03060")
const HANDS := [Color("6a7488"), Color("a8b2c6"), Color("ff7828")] # One per arms part
const LIT := Color(1.8, 1.5, 0.7) # The bat while a power hit is ready
const SHOULDER := Vector2(16, -24) # From the robot's feet
const START_ANGLE := -2.0
const END_ANGLE := 1.4
const MEETING_MEMORY := 0.05
const HEAD_SPEED := 1.3 # The bat arrives before the trail has faded

var arm_tint := Color.WHITE # Matches the color of the body
var winding := false # The bat is pulled back while the button is held

var _lit := false # Letting go now gives a power hit

var _side := 1.0
var _weapon := 0 # Kept for the whole swing, even if this hit breaks the weapon
var _size := Vector2.ONE
var _robot_scale := 1.0
var _arm_scale := 1.0
var _duration := 0.2
var _progress := 1.0
var _playing := false
var _color := TRAIL
var _hold_left := 0.0 # Seconds the bat stays on the ball while the hit freezes
var _meeting := 1.0 # Where the bat meets something that is on its way
var _meeting_time := 0.0 # Seconds until then
var _meeting_is_fresh := 0.0 # Seconds before the bat stops waiting, unless meet() is called again

## `area` is the size of the swing's hit area
func play(side: float, area: Vector2, duration: float, robot_scale: float, arm_scale: float) -> void:
	_side = side
	_weapon = RobotParts.equipped["weapon"]
	_size = Vector2(area.x / 2.0, area.y)
	_duration = duration
	_robot_scale = robot_scale
	_arm_scale = arm_scale
	_color = TRAIL
	_progress = 0.0
	_hold_left = 0.0
	_meeting_is_fresh = 0.0
	_playing = true
	winding = false

## Holds the bat behind the robot, ready to swing. Call it in every frame, since the robot may turn around.
func wind_up(side: float, area: Vector2, robot_scale: float, arm_scale: float, lit: bool) -> void:
	winding = true
	_side = side
	_weapon = RobotParts.equipped["weapon"]
	_size = Vector2(area.x / 2.0, area.y)
	_robot_scale = robot_scale
	_arm_scale = arm_scale
	_lit = lit

## Something will come into reach at this place after a time. The bat slows down to meet it there.
## Without this it would reach the end of its arc too early and have to jump back. Call it in every frame.
func meet(at: Vector2, time: float) -> void:
	_meeting = maxf(_get_progress_at(at), _progress)
	_meeting_time = time
	_meeting_is_fresh = MEETING_MEMORY

## Puts the bat on the ball and holds it there while the hit freezes, then follows through. It never goes back.
func hit(ball_position: Vector2, hold: float, parried: bool) -> void:
	_progress = maxf(_progress, _get_progress_at(ball_position))
	_meeting_is_fresh = 0.0
	_hold_left = hold
	if parried:
		_color = PARRY_TRAIL

func _get_progress_at(at: Vector2) -> float:
	var place := to_local(at) / _size
	var angle := atan2(place.x, -place.y) * _side
	return clampf(inverse_lerp(START_ANGLE, END_ANGLE, angle), 0.0, 1.0) / HEAD_SPEED

func is_playing() -> bool:
	return _progress < 1.0

## The middle of the weapon's head during a swing
func get_head_position() -> Vector2:
	var tip := _point(0.0 if winding else minf(_progress * HEAD_SPEED, 1.0), TIP)
	return to_global(tip - tip.normalized() * 14.0 * _arm_scale)

func _process(delta: float) -> void:
	if _playing:
		_move(delta)
	visible = is_playing() or winding
	queue_redraw()

func _move(delta: float) -> void:
	if _hold_left > 0.0:
		_hold_left -= delta
		return
	if _meeting_is_fresh > 0.0:
		_meeting_is_fresh -= delta
		_progress = move_toward(_progress, _meeting, (_meeting - _progress) * delta / maxf(_meeting_time, delta))
		_meeting_time -= delta
		return
	_progress = minf(_progress + delta / _duration, 1.0)
	if _progress == 1.0:
		_playing = false
		finished.emit()

func _point(t: float, depth: float) -> Vector2:
	# t goes from 0 to 1 along the arc, starting on the side opposite to the aim
	var angle := lerpf(START_ANGLE, END_ANGLE, t) * _side
	return Vector2(sin(angle) * _size.x, -cos(angle) * _size.y) * depth

func _draw() -> void:
	var head := 0.0 if winding else minf(_progress * HEAD_SPEED, 1.0)
	var tail := maxf(0.0, _progress * 1.6 - 0.6)
	if head - tail > 0.02:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			var t := lerpf(tail, head, k)
			outer.append(_point(t, 1.0))
			inner.append(_point(t, lerpf(0.98, 0.6, k)))
		inner.reverse()
		draw_colored_polygon(outer + inner, _color)
	# The tip follows the edge of the hit area, so a larger drawing does not promise more reach
	var tip := _point(head, TIP)
	var along := tip.normalized()
	# The arm on the far side of the weapon holds the end of the handle
	var far_hand: Vector2 = tip - along * GRIPS[_weapon][0] * _arm_scale
	var near_hand: Vector2 = tip - along * GRIPS[_weapon][1] * _arm_scale
	# Both arms are behind the weapon, and only the fists close over its handle
	_draw_arm(-_side, far_hand)
	_draw_arm(_side, near_hand)
	draw_set_transform(tip.round(), along.angle() + PI / 2.0, Vector2(_side, 1.0) * _arm_scale)
	draw_texture_rect_region(WeaponSheet, Rect2(Vector2(-FRAME.x / 2.0, 0.0), FRAME), Rect2(Vector2(FRAME.x * _weapon, 0.0), FRAME),
			LIT if winding and _lit else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	_draw_fist(far_hand)
	_draw_fist(near_hand)

func _draw_arm(side: float, hand: Vector2) -> void:
	var shoulder := Vector2(SHOULDER.x * side, SHOULDER.y) * _robot_scale - position
	var elbow := (shoulder + hand) / 2.0 + Vector2(side * 5.0, 3.0) * _arm_scale
	var arm := PackedVector2Array([shoulder, elbow, hand])
	draw_polyline(arm, OUTLINE, 5.0 * _arm_scale + 2.0)
	draw_line(shoulder, elbow, JOINT * arm_tint, 3.0 * _arm_scale)
	draw_line(elbow, hand, FOREARM * arm_tint, 5.0 * _arm_scale)

func _draw_fist(hand: Vector2) -> void:
	var size := Vector2.ONE * roundf(5.0 * _arm_scale)
	draw_rect(Rect2(hand - size / 2.0, size).grow(1.0), OUTLINE)
	draw_rect(Rect2(hand - size / 2.0, size), HANDS[RobotParts.equipped["arms"]] * arm_tint)
