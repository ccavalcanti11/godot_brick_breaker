extends Node2D
## The radar helm's mark on the spot where the ball will land.

const HEIGHT := 60.0 # Above the robot's feet, where the bat meets the ball
const COLOR := Color("60dc96")

## Call this in every physics frame. `ball` may be null or already gone. It hides itself when there is nothing to show.
func follow(ball, robot: Node2D) -> void:
	visible = false
	if not is_instance_valid(ball) or not ball.launched:
		return
	var spot: Variant = ball.predict_landing(robot.global_position.y - HEIGHT)
	if spot != null:
		visible = true
		position = Vector2(spot.x, robot.global_position.y - 2.0)

func _draw() -> void:
	draw_line(Vector2(-14, 0), Vector2(14, 0), COLOR, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -12), Vector2(6, -12), Vector2(0, -4)]), COLOR)
