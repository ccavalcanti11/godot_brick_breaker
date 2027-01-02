extends AnimatableBody2D
## What every small machine shares: it flies in, moves from side to side below the bricks, warns, attacks and breaks.
## `riveter.gd`, `stamper.gd` and `grabber.gd` add the attacks. Each one belongs to World 1 (rules E1 to E13).
## The level sends them in (see `machine_waves` in level.gd). To the ball they are like a brick, and a stage ends only when they are broken too.

signal broken(machine: Node2D)

enum { ARRIVING, FLYING, WARNING, ATTACKING }

const BallWatch = preload("res://scripts/ball_watch.gd")
const Settings = preload("res://scripts/settings.gd")
const LAST_GLOW := Color(1.5, 1.5, 1.5) # Blinks like the last bricks once those are gone, but not while it warns
const WALL_GAP := 6.0 # Between a wall and its side

@export var title := "" # For the tip the first time the player meets it
@export var tip := ""
@export var max_health := 2
@export var points := 200
@export var drop := "scrap" # It carries this ore where the player can see it (rule E10)
@export var drop_count := 3
@export var fly_height := 196.0 # Where it flies, from the top of the screen
@export var speed := 46.0
@export var first_wait := 1.4 # Seconds in view before its first warning (rule E5)
@export var wait := 0.9 # Seconds between its attacks
@export var warning_time := 0.8
@export var ball_margin := 0.4 # An attack never lands this many seconds before or after the ball
@export var longest_hold := INF # Most seconds it holds an attack back for that, once its warning is over
@export var hit_safe_time := 0.12 # So one touch of the ball is one hit
@export var arrive_speed := 260.0
@export var blast_radius := 44.0 # Picks the drawing of its explosion, which hurts nothing

var level: Node2D
var side := 1.0 # It comes in on this side: -1 is left
var state := ARRIVING
var breakable := true # Pierce and the sniper ball go through it, like a brick
var _wait_left := 0.0
var _warned := 0.0 # Seconds
var _safe_left := 0.0
var _bob := randf() * TAU

@onready var health := max_health
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _half: float = $CollisionShape2D.shape.size.x / 2.0 + WALL_GAP

func _ready() -> void:
	sync_to_physics = false
	collision_layer = 0 # Nothing touches it on its way in
	_wait_left = first_wait
	position = Vector2(level.RIGHT - _half if side > 0.0 else level.LEFT + _half, -24.0)

# --- Each machine fills these in ---

## Seconds from the end of the warning until it reaches the robot
func _get_strike_time() -> float:
	return 0.0

## In the right place for an attack
func _is_ready() -> bool:
	return true

func _start_warning() -> void:
	pass

func _strike() -> void:
	_rest()

## Called in every frame of its attack
func _attack(_delta: float) -> void:
	pass

func _fly(delta: float) -> void:
	position.x -= side * speed * delta
	for other in get_tree().get_nodes_in_group("machine"): # It gets out of the way, so none hides another
		var gap: float = position.x - other.position.x
		if other != self and absf(gap) < _half + other._half:
			side = -signf(gap) if gap else side
			position.x -= side * speed * delta # Faster until it is clear
	position.x = _clamp_x(position.x)
	if position.x <= level.LEFT + _half:
		side = -1.0
	elif position.x >= level.RIGHT - _half:
		side = 1.0

func _stop_attack() -> void:
	pass

# --- Flying and attacking ---

func _physics_process(delta: float) -> void:
	_bob += delta * 4.0
	_safe_left = maxf(0.0, _safe_left - delta)
	_sprite.position.y = roundf(sin(_bob) * 1.5) if state == FLYING else 0.0
	_sprite.self_modulate = LAST_GLOW if level.bricks_left == 0 and state == FLYING and fmod(_bob, 2.4) < 1.2 else Color.WHITE
	match state:
		ARRIVING:
			position.y = minf(position.y + arrive_speed * delta, fly_height)
			if position.y == fly_height:
				state = FLYING
				collision_layer = 2
		FLYING:
			_sprite.frame = 0
			if level.frozen:
				return
			_fly(delta)
			if level.running:
				_wait_left -= delta
				if wants_to_attack() and level.may_attack(self): # One attack at a time (rule E6)
					state = WARNING
					_warned = 0.0
					_sprite.frame = 1
					_start_warning()
		WARNING:
			if level.frozen:
				return
			_warned += delta
			if _warned >= warning_time and (_warned >= warning_time + longest_hold or not is_ball_due(_get_strike_time())):
				state = ATTACKING
				_strike()
		ATTACKING:
			_attack(delta)

func wants_to_attack() -> bool:
	return state == FLYING and _wait_left <= 0.0 and _is_ready()

func is_attacking() -> bool:
	return state == WARNING or state == ATTACKING

func _rest() -> void:
	state = FLYING
	_wait_left = wait

func is_ball_due(lands_in: float) -> bool:
	return BallWatch.is_due(get_tree(), lands_in, ball_margin)

func _get_robot() -> Node2D:
	return get_tree().get_first_node_in_group("player")

## Where the robot can be reached, so nothing aims into a wall
func _clamp_x(x: float) -> float:
	return clampf(x, level.LEFT + _half, level.RIGHT - _half)

## After a lost ball it breaks off what it was doing.
func calm_down() -> void:
	if is_attacking():
		_stop_attack()
		_rest()

# --- Getting hit ---

func can_be_batted() -> bool:
	return state != ARRIVING

## The bat itself hit it. The weapon's own damage counts, so a strong one breaks it sooner.
func smash(extra := 0) -> void:
	hit(RobotParts.get_stat("weapon_damage") + RobotParts.get_stat("machine_damage") + extra, false)

func _get_damage(damage: int) -> int:
	return damage

## Returns false if nothing could hurt it right now.
func hit(damage := 1, from_ball := true) -> bool:
	if health <= 0 or state == ARRIVING or (from_ball and _safe_left > 0.0):
		return false
	_safe_left = hit_safe_time
	health -= _get_damage(damage)
	if health <= 0:
		_stop_attack()
		collision_layer = 0
		Sfx.play("machine_break")
		broken.emit(self)
		queue_free()
	else:
		Sfx.play("boss_hit")
		_sprite.modulate = Settings.flash(Color(2.5, 2.5, 2.5))
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
	return true
