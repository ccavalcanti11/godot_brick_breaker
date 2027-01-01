extends RefCounted
## When will the ball be back at the bat? Attacks wait, so that they never land together with it (rule X3).

const TURNS_AT := 150.0 # About where a rising ball meets the bricks or the boss
const BAT_HEIGHT := 60.0 # Above the robot's feet, where it hits the ball

## Will the ball come down to the bat within `margin` seconds of `lands_in`?
static func is_due(tree: SceneTree, lands_in: float, margin: float) -> bool:
	var bat_y: float = tree.get_first_node_in_group("player").global_position.y - BAT_HEIGHT
	for ball in tree.get_nodes_in_group("ball"):
		if ball.is_rage_ball or not ball.launched:
			continue
		var way: float = bat_y - ball.global_position.y
		if ball.direction.y < 0.0: # It still has to go up and turn around
			way = maxf(ball.global_position.y - TURNS_AT, 0.0) + bat_y - minf(TURNS_AT, ball.global_position.y)
		var arrives_in: float = maxf(way, 0.0) / (absf(ball.direction.y) * ball.current_speed())
		return absf(arrives_in - lands_in) < margin
	return false
