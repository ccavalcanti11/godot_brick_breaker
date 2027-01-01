extends "res://scripts/machine.gd"
## Slides over the robot and slams a small jaw down a marked lane, the way the Crusher does. Until the jaw is back up,
## every hit does double damage, as with the Crusher.

const JawScene = preload("res://scenes/machines/StamperJaw.tscn")

@export var aim_time := 0.9 # Seconds it slides towards the robot before it attacks
@export var aim_speed := 3.0 # Multiplies its speed meanwhile

var _jaw: Area2D

func _fly(delta: float) -> void:
	if _wait_left < aim_time and level.running:
		position.x = move_toward(position.x, _clamp_x(_get_robot().global_position.x), speed * aim_speed * delta)
	else:
		super(delta)

## Over the robot. If the robot keeps running away it attacks anyway after a second.
func _is_ready() -> bool:
	return absf(position.x - _clamp_x(_get_robot().global_position.x)) < 20.0 or _wait_left < -1.0

## The jaw has its own warning and falls by itself (see boss_press.gd).
func _start_warning() -> void:
	state = ATTACKING
	_jaw = JawScene.instantiate()
	_jaw.boss = self
	_jaw.warning_time = warning_time
	_jaw.robot_y = _get_robot().global_position.y
	_jaw.finished.connect(_rest)
	add_child(_jaw)

func _get_damage(damage: int) -> int:
	return damage * 2 if is_instance_valid(_jaw) else damage

func _stop_attack() -> void:
	if is_instance_valid(_jaw):
		_jaw.queue_free()
