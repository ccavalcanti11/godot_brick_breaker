extends AnimatableBody2D
## The Crusher. It slides along the top, drops junk aimed at the robot and rebuilds bricks as cover.
## It gets faster below half health.

signal defeated
signal health_changed(share: float) # From 1 to 0
signal rebuild(count: int)

const JunkScene = preload("res://scenes/BossJunk.tscn")
const MOUTH := Vector2(0, 98)

@export var max_health := 95
@export var speed := 45.0
@export var travel := 128.0 # How far it goes to each side of the middle
@export var attack_interval := 3.6 # Seconds
@export var warning_time := 0.7 # Seconds its eyes glow before the junk falls
@export var rebuild_interval := 8.0
@export var rebuild_count := 2
@export var hit_safe_time := 0.35 # Stops a ball trapped above the bricks from ending the fight
@export var angry_factor := 1.5 # Moves and rebuilds this much faster below half health
@export var angry_attack_factor := 2.0 # Throws this much more often below half health

var health := max_health
var active := false # Only acts while the ball is in play

var _direction := 1.0
var _attack_in := 0.0
var _rebuild_in := 0.0
var _safe_time_left := 0.0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _middle := position.x

func _ready() -> void:
	health = max_health
	_attack_in = attack_interval
	_rebuild_in = rebuild_interval

func is_angry() -> bool:
	return health * 2 <= max_health

## Returns false if the boss was still safe from the last hit. Returned junk always hurts
## and leaves no safe time, so it never takes away a hit from the ball.
func hit(damage := 1, from_ball := true) -> bool:
	if (from_ball and _safe_time_left > 0.0) or health <= 0:
		Sfx.play("clank")
		return false
	if from_ball:
		_safe_time_left = hit_safe_time
	health = maxi(0, health - damage)
	health_changed.emit(float(health) / max_health)
	Sfx.play("boss_hit")
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(_sprite, "modulate", _color(), 0.2)
	if health == 0:
		active = false
		defeated.emit()
	return true

func _color() -> Color:
	return Color(1.3, 0.85, 0.8) if is_angry() else Color.WHITE

func _physics_process(delta: float) -> void:
	_safe_time_left = maxf(0.0, _safe_time_left - delta)
	if not active:
		return
	var attack_rate := 1.0
	if is_angry():
		attack_rate = angry_attack_factor / angry_factor
		delta *= angry_factor
	position.x += _direction * speed * delta
	if absf(position.x - _middle) >= travel:
		position.x = _middle + _direction * travel
		_direction = -_direction

	_attack_in -= delta * attack_rate
	var warning := warning_time * (angry_attack_factor if is_angry() else 1.0) # The warning stays as long
	_sprite.frame = 1 if _attack_in < warning else 0
	if _attack_in <= 0.0:
		_attack_in = attack_interval
		_drop_junk()
	_rebuild_in -= delta
	if _rebuild_in <= 0.0:
		_rebuild_in = rebuild_interval
		rebuild.emit(rebuild_count)

func _drop_junk() -> void:
	var robot: Node2D = get_tree().get_first_node_in_group("player")
	var from := global_position + MOUTH
	var aim := (robot.global_position - from).normalized()
	# When angry, a second piece lands to one side to cut off an escape
	var angles := [0.0, [-0.3, 0.3].pick_random()] if is_angry() else [0.0]
	for angle in angles:
		var junk := JunkScene.instantiate()
		junk.position = from
		junk.direction = aim.rotated(angle)
		get_parent().add_child(junk)

func clear_junk() -> void:
	for junk in get_tree().get_nodes_in_group("junk"):
		junk.queue_free()

## Shakes apart. The stage result waits for it.
func explode() -> void:
	clear_junk()
	Sfx.play("boss_die", 0.0)
	_sprite.frame = 1
	var start := _sprite.position
	var tween := create_tween()
	for i in 14:
		tween.tween_property(_sprite, "position", start + Vector2(randf_range(-4, 4), randf_range(-3, 3)), 0.06)
	tween.tween_property(self, "modulate", Color(4, 4, 4, 0), 0.35)
	await tween.finished
