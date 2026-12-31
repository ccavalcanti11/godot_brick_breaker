extends Node2D
## The strength bars at both sides of the robot, while the player holds the button. The top part is gold:
## letting go while the bar is in it gives a power hit. There are two, so a wall never hides both. They are drawn over the bat.

const SIZE := Vector2(5, 34)
const INNER := 31.0 # From the middle of the robot to a bar, at normal size
const LOW_END := -15.0 # Above the arrows of the dash

const OUTLINE := Color("0c0810")
const EMPTY := Color("2b3350")
const GOAL := Color("78460c") # The gold part, before the bar gets there
const FILLING := Color("4cc9f0")
const GOLD := Color("ffcc5c")
const LINE := Color("ffffff")

var robot_scale := 1.0 # Rage makes the robot wider
var window := 0.3 # Share of the bar that is gold

var value := 0.0: # From 0 to 1
	set(new_value):
		if new_value != value:
			value = new_value
			queue_redraw()

func _draw() -> void:
	var ready := value >= 1.0 - window
	var goal := roundf(SIZE.y * window)
	var filled := roundf(SIZE.y * value)
	for side in [-1, 1]:
		var inner := roundf(INNER * robot_scale)
		var box := Rect2(inner if side > 0 else -inner - SIZE.x, LOW_END - SIZE.y, SIZE.x, SIZE.y)
		if ready: # Wider, so the colour is not the only sign
			draw_rect(box.grow(3), GOLD)
		draw_rect(box.grow(1), OUTLINE)
		draw_rect(box, EMPTY)
		draw_rect(Rect2(box.position, Vector2(SIZE.x, goal)), GOAL)
		draw_rect(Rect2(box.position.x, box.end.y - filled, SIZE.x, filled), GOLD if ready else FILLING)
		draw_rect(Rect2(box.position.x, box.position.y + goal, SIZE.x, 1), LINE)
