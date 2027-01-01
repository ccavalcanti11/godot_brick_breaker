extends Area2D
## Scrap thrown by the boss, or a rivet from a Riveter. It passes through bricks and hurts the robot.
## A swing smashes it, and a parry sends it back at the boss or the nearest small machine.

const BOSS_LAYER := 2

@export var speed := 150.0
@export var return_speed := 380.0

var direction := Vector2.DOWN
var returned := false
var return_damage := 1
var sender: Node2D # The small machine that shot it, or null for a boss

func _physics_process(delta: float) -> void:
	if returned:
		var target := _find_target()
		if target == null:
			queue_free()
			return
		direction = global_position.direction_to(target.global_position + Vector2(0, 50 if target.is_in_group("boss") else 0)) # Follows it
	position += direction * speed * delta
	rotation += (12.0 if returned else 4.0) * delta
	if position.y > 380.0:
		queue_free()

## The boss, the machine that shot it, or the nearest other one
func _find_target() -> Node2D:
	if is_instance_valid(sender) and sender.collision_layer:
		return sender
	var target: Node2D = get_tree().get_first_node_in_group("boss")
	for machine in get_tree().get_nodes_in_group("machine"):
		if machine.collision_layer and (target == null or global_position.distance_to(machine.global_position) < global_position.distance_to(target.global_position)):
			target = machine
	return target

func smash() -> void:
	Sfx.play("brick_break")
	queue_free()

func send_back(damage: int) -> void:
	return_damage = damage
	returned = true
	speed = return_speed
	collision_mask = BOSS_LAYER
	modulate = Color(2.5, 2.2, 1.2)
	Sfx.play("parry")

func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or returned != (body.is_in_group("boss") or body.is_in_group("machine")):
		return # Already smashed, or a brick on the way back
	if returned:
		body.hit(return_damage, false)
	else:
		body.take_hit()
	queue_free()
