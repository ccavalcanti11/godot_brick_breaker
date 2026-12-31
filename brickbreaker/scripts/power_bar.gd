extends Node2D
## The strength bars at both sides of the robot, while the player holds the button. Near the top is a gold part:
## letting go while the bar is in it gives a power hit. Above it the hit is only a little stronger than a tap, and the bar stays full. There are two, so a wall never hides both. They are drawn over the bat.

const SIZE := Vector2(5, 40)
const INNER := 31.0 # From the middle of the robot to a bar, at normal size
const LOW_END := -15.0 # Above the arrows of the dash

const OUTLINE := Color("0c0810")
const EMPTY := Color("2b3350")
const GOAL := Color("78460c") # The gold part, before the bar gets there
const FILLING := Color("4cc9f0")
const PASSED := Color("d68e22") # The gold part, once the bar is above it
const GOLD := Color("ffcc5c")
const LINE := Color("ffffff")

var robot_scale := 1.0 # Rage makes the robot wider
var gold_start := 0.56 # As a share of the bar
var gold_end := 0.8

var value := 0.0: # From 0 to 1
	set(new_value):
		if new_value != value:
			value = new_value
			queue_redraw()

func _draw() -> void:
	var past := value > gold_end
	var ready := value >= gold_start and not past
	for side in [-1, 1]:
		var inner := roundf(INNER * robot_scale)
		var box := Rect2(inner if side > 0 else -inner - SIZE.x, LOW_END - SIZE.y, SIZE.x, SIZE.y)
		if ready: # Wider, so the colour is not the only sign
			draw_rect(box.grow(3), GOLD)
		draw_rect(box.grow(1), OUTLINE)
		_draw_part(box, 0.0, 1.0, EMPTY)
		_draw_part(box, 0.0, value, GOLD if ready else FILLING)
		if not ready:
			_draw_part(box, gold_start, gold_end, PASSED if past else GOAL)
		for share in [gold_start, gold_end]:
			draw_rect(Rect2(box.position.x, box.end.y - roundf(SIZE.y * share), SIZE.x, 1), LINE)

func _draw_part(box: Rect2, from: float, to: float, color: Color) -> void:
	var top := roundf(SIZE.y * to)
	draw_rect(Rect2(box.position.x, box.end.y - top, SIZE.x, top - roundf(SIZE.y * from)), color)
