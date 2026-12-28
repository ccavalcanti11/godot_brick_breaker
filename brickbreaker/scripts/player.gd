extends CharacterBody2D
## The robot. Its speed, swing and parry come from the equipped parts (see robot_parts.gd).

signal weapon_hit(ball, parried: bool) # Emitted when the swing connects with a ball

# Movement
@export var deceleration := 2100.0
@export var tilt_amount := 6.0 # Degrees the robot tilts when moving
@export var tilt_speed := 8.0

# Swing
@export var weapon_size := Vector2(92, 46)
@export var hit_duration := 0.2 # Seconds the swing can hit the ball
@export var swing_angle := 28.0 # Degrees from vertical
@export var swing_angle_spread := 14.0 # How much the hit position changes the angle

# Rage
@export var rage_scale := 1.35

const BODY_RADIUS := 23.0
const BODY_HEIGHT := 52.0

var aim := 1.0 # -1 is up-left, 1 is up-right
var raging := false
var can_swing := false # Off while the ball waits to be launched
var max_speed: float = RobotParts.get_stat("max_speed")

var _acceleration: float = RobotParts.get_stat("acceleration")
var _hit_boost: float = RobotParts.get_stat("swing_boost")
var _hit_cooldown: float = RobotParts.get_stat("swing_cooldown")
var _reach: float = RobotParts.get_stat("swing_reach")
var _parry_window: float = RobotParts.get_stat("parry_window")

var _hit_time_left := 0.0
var _cooldown_left := 0.0
var _size := 1.0
var _balls_hit: Array[Node2D] = []
var _time_in_reach := {} # Seconds each ball has been inside the swing area

@onready var _body: CollisionShape2D = $CollisionShape2D
@onready var _weapon_area: Area2D = $WeaponArea
@onready var _weapon_hitbox: CollisionShape2D = $WeaponArea/CollisionShape2D
@onready var _visual: Node2D = $RobotVisual
@onready var _swing_effect: Node2D = $SwingEffect

func _ready() -> void:
	_body.shape = CapsuleShape2D.new()
	_weapon_hitbox.shape = RectangleShape2D.new()
	_swing_effect.finished.connect(func(): _visual.show_arms(true))
	_set_size(1.0)

func get_width() -> float:
	return BODY_RADIUS * 2.0 * _size

## Where the ball rests before launch
func get_ball_rest_position() -> Vector2:
	return global_position + Vector2(0, -BODY_HEIGHT * _size - 14.0)

func set_raging(active: bool) -> void:
	raging = active
	_set_size(rage_scale if active else 1.0)
	_visual.modulate = Color(1.6, 0.8, 0.6) if active else Color.WHITE

func _set_size(size: float) -> void:
	_size = size
	_body.shape.radius = BODY_RADIUS * size
	_body.shape.height = BODY_HEIGHT * size
	_body.position.y = -BODY_HEIGHT * size / 2.0
	_weapon_hitbox.shape.size = Vector2(weapon_size.x * _reach, weapon_size.y) * size
	_weapon_area.position.y = -(BODY_HEIGHT + 10.0) * size
	_swing_effect.position.y = -BODY_HEIGHT * 0.7 * size
	create_tween().tween_property(_visual, "scale", Vector2.ONE * size, 0.15)

func _physics_process(delta: float) -> void:
	var input := Input.get_axis("move_left", "move_right")
	var rate := _acceleration if input != 0.0 else deceleration
	velocity = Vector2(move_toward(velocity.x, input * max_speed, rate * delta), 0.0)
	move_and_slide()

	if input != 0.0:
		aim = signf(input)
	var target_tilt := velocity.x / max_speed * tilt_amount
	_visual.rotation_degrees = lerpf(_visual.rotation_degrees, target_tilt, tilt_speed * delta)

	_track_balls_in_reach(delta)
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if Input.is_action_just_pressed("player_hit") and can_swing and _cooldown_left == 0.0:
		_start_swing()
	if _hit_time_left > 0.0:
		_hit_balls_in_reach()
		_hit_time_left -= delta

func _track_balls_in_reach(delta: float) -> void:
	var now := {}
	for ball in _weapon_area.get_overlapping_bodies():
		if ball.is_in_group("ball") and ball.launched:
			now[ball] = _time_in_reach.get(ball, -delta) + delta
	_time_in_reach = now

func _start_swing() -> void:
	_hit_time_left = hit_duration
	_cooldown_left = _hit_cooldown
	_balls_hit.clear()
	_swing_effect.play(aim, Vector2(_weapon_hitbox.shape.size.x, weapon_size.y * 1.2 * _size), hit_duration, _size)
	_visual.show_arms(false) # The swing draws the arms holding the bat
	Sfx.play("swing")

func _hit_balls_in_reach() -> void:
	for ball in _time_in_reach:
		if ball in _balls_hit:
			continue
		_balls_hit.append(ball) # Each swing hits a ball once
		var offset := clampf((ball.global_position.x - global_position.x) / (_weapon_hitbox.shape.size.x / 2.0), -1.0, 1.0)
		var angle := aim * swing_angle + offset * swing_angle_spread
		var parried := _is_parry(ball)
		ball.swing_hit(Vector2.UP.rotated(deg_to_rad(angle)), _hit_boost, parried)
		_swing_effect.hit(ball.global_position, ball.get_hit_freeze(parried) if not ball.is_rage_ball else 0.0, parried)
		Sfx.play("parry" if parried else "swing_hit")
		weapon_hit.emit(ball, parried)

## A parry is a swing that starts at the moment a falling ball comes into reach:
## the ball must have just arrived, and the swing must have just started.
func _is_parry(ball: Node2D) -> bool:
	var margin := 0.001 # Keeps rounding from cutting off the last frame
	var swing_age := hit_duration - _hit_time_left
	return ball.direction.y > 0.0 and swing_age <= _parry_window + margin \
			and _time_in_reach[ball] <= _parry_window + margin
