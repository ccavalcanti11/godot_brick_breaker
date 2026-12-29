extends Area2D
## Scrap thrown by the boss. It passes through bricks and hurts the robot.
## A swing smashes it, and a parry sends it back at the boss.

const BOSS_LAYER := 2

@export var speed := 150.0
@export var return_speed := 380.0
@export var return_damage := 1 # Low, so the ball stays the main weapon

var direction := Vector2.DOWN
var returned := false

func _physics_process(delta: float) -> void:
	if returned:
		var boss: Node2D = get_tree().get_first_node_in_group("boss")
		if boss == null:
			queue_free()
			return
		direction = global_position.direction_to(boss.global_position + Vector2(0, 50)) # Follows the boss
	position += direction * speed * delta
	rotation += (12.0 if returned else 4.0) * delta
	if position.y > 380.0:
		queue_free()

func smash() -> void:
	Sfx.play("brick_break")
	queue_free()

func send_back() -> void:
	returned = true
	speed = return_speed
	collision_mask = BOSS_LAYER
	modulate = Color(2.5, 2.2, 1.2)
	Sfx.play("parry")

func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or returned != body.is_in_group("boss"):
		return # Already smashed, or a brick on the way back to the boss
	if returned:
		body.hit(return_damage, false)
	else:
		body.take_hit()
	queue_free()
