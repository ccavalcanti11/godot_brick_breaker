extends "res://scripts/machine.gd"
## Shoots one rivet at the robot, the way the Crusher throws its junk. Step aside, smash it or send it back.
## It shoots as soon as it can, so it never seems to wait.

const RivetScene = preload("res://scenes/machines/Rivet.tscn")
const MUZZLE := Vector2(0, 14)
const ROBOT_MIDDLE := Vector2(0, -28) # From its feet

@export var rivet_speed := 190.0

func _get_strike_time() -> float:
	return (_get_robot().global_position.y - BallWatch.BAT_HEIGHT - global_position.y) / rivet_speed

func _start_warning() -> void:
	Sfx.play("rivet_warning", 0.0)

func _strike() -> void:
	var rivet := RivetScene.instantiate()
	rivet.sender = self
	rivet.speed = rivet_speed
	rivet.position = position + MUZZLE
	rivet.direction = rivet.position.direction_to(_get_robot().global_position + ROBOT_MIDDLE)
	get_parent().add_child(rivet)
	Sfx.play("rivet_shot")
	_rest()
