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
const SHOULDER := Vector2(16, -24) # From the robot's feet
const START_ANGLE := -2.0
const END_ANGLE := 1.4
const HEAD_SPEED := 1.3 # The bat arrives before the trail has faded

var arm_tint := Color.WHITE # Matches the color of the body

var _side := 1.0
var _weapon := 0 # Kept for the whole swing, even if this hit breaks the weapon
var _size := Vector2.ONE
var _robot_scale := 1.0
var _arm_scale := 1.0
var _duration := 0.2
var _progress := 1.0
var _color := TRAIL
var _tween: Tween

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
	_run(0.0)

## Puts the bat on the ball and holds it there while the hit freezes, then follows through.
func hit(ball_position: Vector2, hold: float, parried: bool) -> void:
	var at := to_local(ball_position) / _size
	var angle := atan2(at.x, -at.y) * _side
	_progress = clampf(inverse_lerp(START_ANGLE, END_ANGLE, angle), 0.0, 1.0) / HEAD_SPEED
	if parried:
		_color = PARRY_TRAIL
	_run(hold)

func is_playing() -> bool:
	return _progress < 1.0

## The middle of the weapon's head during a swing
func get_head_position() -> Vector2:
	var tip := _point(minf(_progress * HEAD_SPEED, 1.0), TIP)
	return to_global(tip - tip.normalized() * 14.0 * _arm_scale)

func _run(wait: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(wait)
	_tween.tween_property(self, "_progress", 1.0, _duration * (1.0 - _progress))
	_tween.tween_callback(_finish)

func _finish() -> void:
	hide()
	finished.emit()

func _process(_delta: float) -> void:
	visible = is_playing()
	queue_redraw()

func _point(t: float, depth: float) -> Vector2:
	# t goes from 0 to 1 along the arc, starting on the side opposite to the aim
	var angle := lerpf(START_ANGLE, END_ANGLE, t) * _side
	return Vector2(sin(angle) * _size.x, -cos(angle) * _size.y) * depth

func _draw() -> void:
	var head := minf(_progress * HEAD_SPEED, 1.0)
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
	draw_set_transform(tip.round(), along.angle() + PI / 2.0, Vector2(_side, 1.0) * _arm_scale)
	draw_texture_rect_region(WeaponSheet, Rect2(Vector2(-FRAME.x / 2.0, 0.0), FRAME), Rect2(Vector2(FRAME.x * _weapon, 0.0), FRAME))
	draw_set_transform(Vector2.ZERO)
	# The arm on the far side of the weapon holds the end of the handle
	_draw_arm(-_side, tip - along * GRIPS[_weapon][0] * _arm_scale)
	_draw_arm(_side, tip - along * GRIPS[_weapon][1] * _arm_scale)

func _draw_arm(side: float, hand: Vector2) -> void:
	var shoulder := Vector2(SHOULDER.x * side, SHOULDER.y) * _robot_scale - position
	var elbow := (shoulder + hand) / 2.0 + Vector2(side * 5.0, 3.0) * _arm_scale
	var arm := PackedVector2Array([shoulder, elbow, hand])
	draw_polyline(arm, OUTLINE, 5.0 * _arm_scale + 2.0)
	draw_line(shoulder, elbow, JOINT * arm_tint, 3.0 * _arm_scale)
	draw_line(elbow, hand, FOREARM * arm_tint, 5.0 * _arm_scale)
	var size := Vector2.ONE * roundf(5.0 * _arm_scale)
	draw_rect(Rect2(hand - size / 2.0, size).grow(1.0), OUTLINE)
	draw_rect(Rect2(hand - size / 2.0, size), HANDS[RobotParts.equipped["arms"]] * arm_tint)
