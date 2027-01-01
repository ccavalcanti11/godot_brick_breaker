extends Area2D
## The claws of a diving Grabber. They count as junk, so the bat can hit them like anything else that flies at the robot.

var direction := Vector2.DOWN # A parry needs something that falls
var returned := false # True once the bat has hit it, and then it is harmless
var machine: Node2D

## Hurts the robot if it is in the way. Returns true if it touched it.
func grab() -> bool:
	for body in get_overlapping_bodies():
		if not returned:
			body.take_hit()
			return true
	return false

func smash() -> void:
	returned = true
	Sfx.play("clank")
	machine.smash()

func send_back(damage: int) -> void:
	returned = true
	Sfx.play("parry")
	machine.smash(damage)
