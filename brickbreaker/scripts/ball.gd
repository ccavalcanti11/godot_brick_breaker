extends CharacterBody2D
## The ball moves by its own direction and speed instead of rigid body physics.
## That keeps every bounce exact and stops it from sticking to the robot.

signal blocked # The ball bounced off the robot's body
signal special_struck(brick: Node2D) # A special ball hit a brick or the boss
signal struck(target: Node2D, at: Vector2, normal: Vector2) # A normal ball hurt a brick or the boss. `normal` points to the ball.

const PLAYER_LAYER := 3
const Items = preload("res://scripts/items.gd")
const SAW_TURNED_FRAME := 3 # In special_balls.png
const RageTexture = preload("res://assets/sprites/rage_ball.png")

@export var speed := 270.0
@export var brick_speed_gain := 9.0 # Speed gained for each brick hit. It shrinks to 0 near the maximum.
@export var speed_increment := 15.0 # How much speed is gained per interval
@export var speed_increase_interval := 5.0 # Seconds between speed increases
@export var max_speed := 440.0
@export var max_angle := 75.0 # Largest angle from vertical, avoids endless flat bounces
@export var boost_fade_time := 1.0 # Seconds for a swing's extra speed to fade away
@export var pierce_boss_bonus := 2 # Multiplies the damage to the boss during Pierce
@export var fire_boss_damage := 1 # Extra damage of the first hit on a boss after a swing, while the ball is on fire from hype
@export var sniper_speed := 2.2 # Multiplies the speed during a sniper shot
@export var bounces_before_nudge := 14 # Bounces without progress before the path is changed

# Deformation when the bat hits, as ball length along its path (1 = round)
@export var hit_squash := 0.4 # Flattened against the bat during the freeze
@export var hit_stretch := 1.9 # Stretched out as it shoots away
@export var hit_freeze_time := 0.15 # Seconds the ball stays crushed against the bat
@export var parry_freeze_time := 0.2 # The same for a parry or a power hit
@export var hit_stretch_time := 0.09 # Seconds to spring from flat to stretched
@export var hit_recover_time := 0.6 # Seconds of wobble before it is round again

# How much a block changes the bounce
@export var block_offset_influence := 0.35
@export var block_velocity_influence := 0.2

var direction := Vector2.UP
var launched := false
var swung := false # The bat hit it in the air, and the body has not touched it since. Frost only cracks from such a ball, so not from a launch.
var is_rage_ball := false
var bonus_damage := 0 # Extra damage for the next brick, earned by a parry or a power hit
var swing_damage := 1 # Set by the weapon, until the robot's body touches the ball
var boss_damage := 1 # Multiplier against the boss, also set by the weapon
var machine_damage := 0 # Extra damage to small machines, also set by the weapon
var boss_hits := 0 # Times it hurt the boss since the last swing. The Pipe Snake only takes the first few at full strength.
var brick_power := 0 # The ball goes through bricks this weak (see brick.gd), also set by the weapon
var melts_frost := false # Its heat takes frost off before the hit, also set by the weapon
var burning := false # On fire from hype, and it has not melted anything yet since the last swing (rule H7)
var blazing := false # On fire from hype, and it has not hurt a boss yet since the last swing (rule H6)
var smashes_ice := false # It hits a boss through its frost and breaks thick ice in one go, also set by the weapon
var piercing := false: # While on, the ball smashes through bricks without bouncing
	set(value):
		piercing = value
		_update_color()

var chill := 1.0: # Below 1 while the Freeze special slows it down
	set(value):
		chill = value
		_update_color()

var item := {} # The special ball this is now (see items.gd), or empty

var _item_hits := 0 # How many more hits it stays special
var _passes_left := 0 # How many more bricks a sniper shot goes through
var _normal_texture: Texture2D
var _saw_time := 0.0

var _time_since_increase := 0.0
var _boost := 1.0
var _boost_fade_rate := 0.0
var _idle_bounces := 0
var _deform_tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D

func launch(dir: Vector2, powered := false, boost := 1.0) -> void:
	launched = true
	_set_direction(dir)
	_boost = boost
	_boost_fade_rate = (boost - 1.0) / boost_fade_time
	if powered:
		_add_power(1.0, 0)
		_play_hit_deformation(0.05)

## A power hit is faster than a normal one, and does more damage to the next thing it hits.
func _add_power(boost: float, damage: int) -> void:
	bonus_damage = damage + int(RobotParts.get_stat("power_damage"))
	_update_color()
	_boost = boost * RobotParts.get_stat("power_boost")
	_boost_fade_rate = (_boost - 1.0) / boost_fade_time

## Turns this ball into one of the extra balls thrown by the Rage attack.
func make_rage_ball() -> void:
	is_rage_ball = true
	swung = true # The robot throws them with all its strength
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

## Turns the ball into one of the special balls. The next one takes the place of the last.
func make_special(new_item: Dictionary) -> void:
	if item.is_empty():
		_normal_texture = _sprite.texture
	item = new_item
	_item_hits = item["hits"]
	_passes_left = item.get("passes", 0)
	_sprite.texture = Items.ball_texture(item.get("ball_frame", item["frame"]))
	_update_color()
	if is_sniper():
		_boost = sniper_speed
		_boost_fade_rate = 0.0

func end_special() -> void:
	if item.is_empty():
		return
	if is_sniper():
		_boost = 1.0 # So it can be returned
	item = {}
	_sprite.texture = _normal_texture
	_update_color()

func is_sniper() -> bool:
	return item.get("id", "") == "sniper"

## Uses up one hit of a special ball. The stage deals the damage around it.
func _strike_special(body: Node2D) -> void:
	if item.is_empty():
		return
	special_struck.emit(body)
	_item_hits -= 1
	if _item_hits <= 0:
		end_special()

## Special balls, Pierce and Freeze have a look of their own, so hype leaves their hits alone.
func _strike(body: Node2D, at: Vector2, normal: Vector2) -> void:
	if item.is_empty() and not piercing and chill == 1.0:
		struck.emit(body, at, normal)
	else:
		_strike_special(body)

func current_speed() -> float:
	return speed * _boost * chill

func _physics_process(delta: float) -> void:
	if not launched:
		return
	_gain_speed(delta)
	if item.get("id", "") == "saw": # The blade turns
		_saw_time += delta
		_sprite.texture.region.position.x = Items.BALL_SIZE * (item["frame"] if fmod(_saw_time, 0.08) < 0.04 else SAW_TURNED_FRAME)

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

	if body.get("frosted") and (melts_frost or (burning and not piercing and not is_sniper())):
		body.melt_frost()
		if not melts_frost:
			burning = false
	if (piercing or is_sniper()) and body.has_method("hit") and body.breakable:
		add_collision_exception_with(body)
		_idle_bounces = 0
		_break_through(body)
		if not is_sniper():
			_strike_special(body)
		elif not piercing and body.get("pierce_power") != 0: # Coins stop no ball, so they do not count
			_passes_left -= 1
			if _passes_left <= 0: # It also ends at the first thing it cannot go through
				end_special()
		return
	if is_sniper():
		end_special()
	if body.is_in_group("machine"):
		_bounce_off_machine(body, collision.get_normal())
		return
	if body.has_method("can_be_pierced") and body.can_be_pierced(brick_power, collision.get_normal()):
		add_collision_exception_with(body)
		_idle_bounces = 0
		body.hit(body.health) # The extra damage of a parry waits for a brick that stops the ball
		_strike(body, collision.get_position(), collision.get_normal())
		return

	var new_direction := direction.bounce(collision.get_normal())
	_idle_bounces += 1
	if body.get("frosted") and not swung:
		body.resist() # It counts as a bounce without progress
	elif body.has_method("is_shielded") and body.is_shielded(collision.get_normal()):
		if body.deflect(brick_power):
			_idle_bounces = 0
		_strike_special(body) # A blast still reaches around the plate
	elif body.has_method("hit"):
		if body.breakable:
			_idle_bounces = 0
			speed += brick_speed_gain * maxf(0.0, 1.0 - speed / max_speed)
			body.hit(swing_damage + bonus_damage)
			bonus_damage = 0
			_update_color()
			_strike(body, collision.get_position(), collision.get_normal())
		else:
			body.hit()
	else:
		Sfx.play("wall")
	if _idle_bounces >= bounces_before_nudge:
		_idle_bounces = 0
		new_direction = new_direction.rotated(deg_to_rad([-20.0, 20.0].pick_random()))
	_set_direction(new_direction)

## The treasure chest also counts as something to break, but only bricks have frost.
func _break_through(body: Node2D) -> void:
	if body.has_method("smash"):
		body.smash()
	else:
		body.hit(body.health)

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
	var whole: Node2D = boss.boss if "boss" in boss else boss # The snake has many pieces
	var damage := (swing_damage + bonus_damage) * boss_damage * (pierce_boss_bonus if piercing else 1)
	damage += item.get("boss_damage", 0)
	var burst: bool = blazing and item.is_empty() and not piercing and chill == 1.0
	damage += fire_boss_damage if burst else 0
	if boss.strike(self, normal, damage) if boss.has_method("strike") else boss.hit(damage):
		bonus_damage = 0
		if burst:
			blazing = false
		_update_color()
		_strike(whole, global_position - normal * 8.0, normal)
	elif is_sniper():
		end_special()
	_set_direction(direction.bounce(normal))

## A small machine always stops the ball, whatever the weapon (rule E8).
func _bounce_off_machine(machine: Node2D, normal: Vector2) -> void:
	if direction.dot(normal) >= 0.0:
		return # It moved into a ball that was already leaving
	_idle_bounces = 0
	if machine.hit(swing_damage + bonus_damage + machine_damage):
		bonus_damage = 0
		_update_color()
		_strike(machine, global_position - normal * 8.0, normal)
	_set_direction(direction.bounce(normal))

## Blocking always sends the ball up. Where it lands and how the robot moves set the angle.
func _bounce_off_robot(robot: Node2D) -> void:
	var offset := clampf((global_position.x - robot.global_position.x) / robot.get_width(), -1.0, 1.0)
	var push := clampf(robot.velocity.x / robot.max_speed, -1.0, 1.0) # A dash is faster than that
	_idle_bounces = 0
	swung = false
	swing_damage = 1
	boss_damage = 1
	machine_damage = 0
	brick_power = 0
	melts_frost = false
	burning = false
	blazing = false
	smashes_ice = false
	_set_direction(Vector2(
		direction.x + offset * block_offset_influence + push * block_velocity_influence,
		-maxf(absf(direction.y), 0.3)))
	Sfx.play("block")
	blocked.emit()

## Called by the robot when its swing connects.
func swing_hit(dir: Vector2, boost: float, parried := false, powered := false) -> void:
	swung = true
	boss_hits = 0
	if parried:
		bonus_damage = RobotParts.get_stat("parry_damage")
		_update_color()
	_boost = boost
	_boost_fade_rate = (boost - 1.0) / boost_fade_time
	if powered:
		_add_power(boost, bonus_damage if parried else 0)
	_idle_bounces = 0
	_set_direction(dir)
	_play_hit_deformation(0.05 if is_rage_ball else get_hit_freeze(parried or powered))

## How long the hit freezes. The ball, bat and robot all stop for this time.
func get_hit_freeze(strong: bool) -> float:
	return parry_freeze_time if strong else hit_freeze_time

## White hot after a parry or a power hit, blue while piercing
func _update_color() -> void:
	if piercing:
		_sprite.modulate = Color(0.5, 1.5, 3.0)
	elif chill < 1.0:
		_sprite.modulate = Color(0.8, 1.6, 2.4)
	elif bonus_damage > 0:
		_sprite.modulate = Color(3.0, 3.0, 2.0) if item.is_empty() else Color(1.5, 1.5, 1.2) # A special ball stays recognizable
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

## The chest stops it for a moment.
func crush(hold: float) -> void:
	_play_hit_deformation(hold)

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
