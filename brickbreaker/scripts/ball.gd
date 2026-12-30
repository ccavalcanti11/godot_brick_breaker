extends CharacterBody2D
## The ball moves by its own direction and speed instead of rigid body physics.
## That keeps every bounce exact and stops it from sticking to the robot.

signal blocked # The ball bounced off the robot's body

const PLAYER_LAYER := 3
const RageTexture = preload("res://assets/sprites/rage_ball.png")

@export var speed := 270.0
@export var brick_speed_gain := 9.0 # Speed gained for each brick hit. It shrinks to 0 near the maximum.
@export var speed_increment := 15.0 # How much speed is gained per interval
@export var speed_increase_interval := 5.0 # Seconds between speed increases
@export var max_speed := 440.0
@export var max_angle := 75.0 # Largest angle from vertical, avoids endless flat bounces
@export var boost_fade_time := 1.0 # Seconds for a swing's extra speed to fade away
@export var pierce_boss_bonus := 2 # Multiplies the damage to the boss during Pierce
@export var bounces_before_nudge := 14 # Bounces without progress before the path is changed

# Deformation when the bat hits, as ball length along its path (1 = round)
@export var hit_squash := 0.4 # Flattened against the bat during the freeze
@export var hit_stretch := 1.9 # Stretched out as it shoots away
@export var hit_freeze_time := 0.15 # Seconds the ball stays crushed against the bat
@export var parry_freeze_time := 0.2 # The same for a parry
@export var hit_stretch_time := 0.09 # Seconds to spring from flat to stretched
@export var hit_recover_time := 0.6 # Seconds of wobble before it is round again

# How much a block changes the bounce
@export var block_offset_influence := 0.35
@export var block_velocity_influence := 0.2

var direction := Vector2.UP
var launched := false
var is_rage_ball := false
var bonus_damage := 0 # Extra damage for the next brick, earned by a parry
var swing_damage := 1 # Set by the weapon, until the robot's body touches the ball
var boss_damage := 1 # Multiplier against the boss, also set by the weapon
var piercing := false: # While on, the ball smashes through bricks without bouncing
	set(value):
		piercing = value
		_update_color()

var _time_since_increase := 0.0
var _boost := 1.0
var _boost_fade_rate := 0.0
var _idle_bounces := 0
var _deform_tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D

func launch(dir: Vector2) -> void:
	launched = true
	_set_direction(dir)

## Turns this ball into one of the extra balls thrown by the Rage attack.
func make_rage_ball() -> void:
	is_rage_ball = true
	speed = 300.0
	speed_increment = 0.0
	brick_speed_gain = 0.0
	_sprite.texture = RageTexture
	var small := CircleShape2D.new()
	small.radius = _shape.shape.radius * 0.625
	_shape.shape = small

func aim_at(point: Vector2) -> void:
	_set_direction(point - global_position)

func turn_to(dir: Vector2) -> void:
	_set_direction(dir)

func current_speed() -> float:
	return speed * _boost

func _physics_process(delta: float) -> void:
	if not launched:
		return
	_gain_speed(delta)

	var motion := direction * current_speed() * delta
	for i in 4: # A fast ball can touch several things in one frame
		var collision := move_and_collide(motion)
		if collision == null:
			break
		_bounce(collision)
		motion = direction * collision.get_remainder().length()

func _gain_speed(delta: float) -> void:
	_boost = move_toward(_boost, 1.0, _boost_fade_rate * delta)
	_time_since_increase += delta
	if _time_since_increase >= speed_increase_interval:
		_time_since_increase = 0.0
		speed = minf(speed + speed_increment, maxf(speed, max_speed))

func _bounce(collision: KinematicCollision2D) -> void:
	var body := collision.get_collider()
	if body.is_in_group("player"):
		_bounce_off_robot(body)
		return

	if body.is_in_group("boss"):
		_bounce_off_boss(body, collision.get_normal())
		return

	if piercing and body.has_method("hit") and body.breakable:
		add_collision_exception_with(body)
		body.hit(body.health)
		return

	var new_direction := direction.bounce(collision.get_normal())
	_idle_bounces += 1
	if body.has_method("hit"):
		if body.breakable:
			_idle_bounces = 0
			speed += brick_speed_gain * maxf(0.0, 1.0 - speed / max_speed)
			body.hit(swing_damage + bonus_damage)
			bonus_damage = 0
			_update_color()
		else:
			body.hit()
	else:
		Sfx.play("wall")
	if _idle_bounces >= bounces_before_nudge:
		_idle_bounces = 0
		new_direction = new_direction.rotated(deg_to_rad([-20.0, 20.0].pick_random()))
	_set_direction(new_direction)

## Where the ball will be when it falls to a height, or null if something is in the way.
func predict_landing(height: float) -> Variant:
	var from := global_transform
	var way := direction
	for i in 6:
		if way.y <= 0.0 or from.origin.y >= height:
			return null
		var motion := way * ((height - from.origin.y) / way.y)
		var collision := KinematicCollision2D.new()
		if not test_move(from, motion, collision):
			return from.origin + motion
		if collision.get_collider().is_in_group("player"):
			return from.origin + collision.get_travel()
		if collision.get_collider().has_method("hit"):
			return null # A brick or the boss will change its path
		from.origin += collision.get_travel()
		way = way.bounce(collision.get_normal())
	return null

func _bounce_off_boss(boss: Node2D, normal: Vector2) -> void:
	if direction.dot(normal) >= 0.0:
		return # The boss moved into a ball that was already leaving
	_idle_bounces = 0
	if boss.hit((swing_damage + bonus_damage) * boss_damage * (pierce_boss_bonus if piercing else 1)):
		bonus_damage = 0
		_update_color()
	_set_direction(direction.bounce(normal))

## Blocking always sends the ball up. Where it lands and how the robot moves set the angle.
func _bounce_off_robot(robot: Node2D) -> void:
	var offset := clampf((global_position.x - robot.global_position.x) / robot.get_width(), -1.0, 1.0)
	var push := clampf(robot.velocity.x / robot.max_speed, -1.0, 1.0) # A dash is faster than that
	_idle_bounces = 0
	swing_damage = 1
	boss_damage = 1
	_set_direction(Vector2(
		direction.x + offset * block_offset_influence + push * block_velocity_influence,
		-maxf(absf(direction.y), 0.3)))
	Sfx.play("block")
	blocked.emit()

## Called by the robot when its swing connects.
func swing_hit(dir: Vector2, boost: float, parried := false) -> void:
	if parried:
		bonus_damage = RobotParts.get_stat("parry_damage")
		_update_color()
	_boost = boost
	_boost_fade_rate = (boost - 1.0) / boost_fade_time
	_idle_bounces = 0
	_set_direction(dir)
	_play_hit_deformation(0.05 if is_rage_ball else get_hit_freeze(parried))

## How long the hit freezes. The ball, bat and robot all stop for this time.
func get_hit_freeze(parried: bool) -> float:
	return parry_freeze_time if parried else hit_freeze_time

## White hot after a parry, blue while piercing
func _update_color() -> void:
	if piercing:
		_sprite.modulate = Color(0.5, 1.5, 3.0)
	elif bonus_damage > 0:
		_sprite.modulate = Color(3.0, 3.0, 2.0)
	else:
		_sprite.modulate = Color.WHITE

func _play_hit_deformation(hold: float) -> void:
	if _deform_tween:
		_deform_tween.kill()
	_deform(hit_squash)
	_deform_tween = create_tween()
	_deform_tween.tween_interval(hold)
	_deform_tween.tween_method(_deform, hit_squash, hit_stretch, hit_stretch_time)
	_deform_tween.tween_method(_deform, hit_stretch, 1.0, hit_recover_time) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Stretches or flattens the drawing along the ball's path. The width changes the
## opposite way, so the ball keeps its volume. The collision shape stays round.
func _deform(length: float) -> void:
	length = maxf(length, 0.2)
	var along := Transform2D(direction.angle(), Vector2.ZERO)
	var squash := Transform2D.IDENTITY.scaled(Vector2(length, 1.0 / sqrt(length)))
	_sprite.transform = along * squash * along.affine_inverse()

func _set_direction(dir: Vector2) -> void:
	direction = dir.normalized()
	var min_y := cos(deg_to_rad(max_angle))
	if absf(direction.y) < min_y:
		var side_x := 1.0 if direction.x >= 0.0 else -1.0
		var side_y := 1.0 if direction.y > 0.0 else -1.0
		direction = Vector2(side_x * sin(deg_to_rad(max_angle)), side_y * min_y)
	# The robot only touches a falling ball, so a rising one can never get stuck on it
	set_collision_mask_value(PLAYER_LAYER, direction.y > 0.0)
