extends CharacterBody2D

signal weapon_hit(ball) # Emitted when the swing connects with a ball

# Movement settings
@export var max_speed := 400.0
@export var acceleration := 2000.0
@export var deceleration := 2600.0

# Visual feel settings
@export var tilt_amount := 15.0 # Degrees the robot tilts when moving
@export var tilt_speed := 8.0

# Swing settings
@export var weapon_size := Vector2(110, 56)
@export var hit_duration := 0.2 # Seconds the swing can hit the ball
@export var hit_cooldown := 0.5 # Seconds between the start of two swings
@export var weapon_hit_boost := 1.5 # Ball speed multiplier
@export var swing_angle := 28.0 # Degrees from vertical
@export var swing_angle_spread := 14.0 # How much the hit position changes the angle

# Rage settings
@export var rage_scale := 1.35

const BODY_RADIUS := 26.0
const BODY_HEIGHT := 58.0
const SPRITE_SCALE := 2.0

var aim := 1.0 # -1 is up-left, 1 is up-right
var raging := false
var can_swing := false # Off while the ball waits to be launched

var _hit_time_left := 0.0
var _cooldown_left := 0.0
var _size := 1.0
var _balls_hit: Array[Node2D] = []

@onready var _body: CollisionShape2D = $CollisionShape2D
@onready var _weapon_area: Area2D = $WeaponArea
@onready var _weapon_hitbox: CollisionShape2D = $WeaponArea/CollisionShape2D
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_body.shape = CapsuleShape2D.new()
	_weapon_hitbox.shape = RectangleShape2D.new()
	_sprite.animation_finished.connect(func(): _sprite.play("idle"))
	_set_size(1.0)

func get_width() -> float:
	return BODY_RADIUS * 2.0 * _size

## Where the ball rests before launch
func get_ball_rest_position() -> Vector2:
	return global_position + Vector2(0, -BODY_HEIGHT * _size - 22.0)

func set_raging(active: bool) -> void:
	raging = active
	_set_size(rage_scale if active else 1.0)
	_sprite.modulate = Color(1.6, 0.8, 0.6) if active else Color.WHITE

func _set_size(size: float) -> void:
	_size = size
	_body.shape.radius = BODY_RADIUS * size
	_body.shape.height = BODY_HEIGHT * size
	_body.position.y = -BODY_HEIGHT * size / 2.0
	_weapon_hitbox.shape.size = weapon_size * size
	_weapon_area.position.y = -(BODY_HEIGHT + 14.0) * size
	create_tween().tween_property(_sprite, "scale", Vector2.ONE * SPRITE_SCALE * size, 0.15)

func _physics_process(delta: float) -> void:
	var input := Input.get_axis("move_left", "move_right")
	var rate := acceleration if input != 0.0 else deceleration
	velocity = Vector2(move_toward(velocity.x, input * max_speed, rate * delta), 0.0)
	move_and_slide()

	if input != 0.0:
		aim = signf(input)
	var target_tilt := velocity.x / max_speed * tilt_amount
	_sprite.rotation_degrees = lerpf(_sprite.rotation_degrees, target_tilt, tilt_speed * delta)

	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if Input.is_action_just_pressed("player_hit") and can_swing and _cooldown_left == 0.0:
		_start_swing()
	if _hit_time_left > 0.0:
		_hit_time_left -= delta
		_hit_balls_in_reach()

func _start_swing() -> void:
	_hit_time_left = hit_duration
	_cooldown_left = hit_cooldown
	_balls_hit.clear()
	_sprite.flip_h = aim > 0.0 # The drawing swings from right to left
	_sprite.play("attack")
	_sprite.frame = 0
	Sfx.play("swing")

func _hit_balls_in_reach() -> void:
	for ball in _weapon_area.get_overlapping_bodies():
		if not ball.is_in_group("ball") or not ball.launched or ball in _balls_hit:
			continue
		_balls_hit.append(ball) # Each swing hits a ball once
		var offset := clampf((ball.global_position.x - global_position.x) / (_weapon_hitbox.shape.size.x / 2.0), -1.0, 1.0)
		var angle := aim * swing_angle + offset * swing_angle_spread
		ball.swing_hit(Vector2.UP.rotated(deg_to_rad(angle)), weapon_hit_boost)
		Sfx.play("swing_hit")
		weapon_hit.emit(ball)
