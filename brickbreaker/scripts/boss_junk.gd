extends Area2D
## Scrap thrown by the boss. It passes through bricks and hurts the robot.

@export var speed := 150.0

var direction := Vector2.DOWN

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	rotation += 4.0 * delta
	if position.y > 380.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	body.take_hit()
	queue_free()
