extends Node2D
## Marks the lane in which a boss attack comes down. There is no floor to paint a warning on, so the lane itself is
## marked: a line along both edges, and arrows that run down to the robot. It is drawn behind the robot and the bricks.

const DARK := Color("0c0810")
const ARROWS := 3
const ARROW_GAP := 26.0
const ARROW_SPEED := 40.0
const BLINK := 0.24 # Seconds
const LIT := 0.14
const BOTTOM := 360.0 # Of the screen

var width := 100.0
var top := 0.0 # From this node, like `robot_y`
var robot_y := 0.0
var lit_color := Color.WHITE
var dim_color := Color.GRAY
var hazard := false # Slanted stripes along the edges instead of dashes, and a light tint between them
var arrow := 16.0 # Half the width of an arrow
var arrows := ARROWS
var always_lit := false # While the attack comes down

var _time := 0.0

func _init() -> void:
	z_index = -1

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var color := lit_color if always_lit or fmod(_time, BLINK) < LIT else dim_color
	var bottom := BOTTOM - global_position.y
	if hazard:
		draw_rect(Rect2(-width / 2.0, top, width, bottom - top), Color(lit_color, 0.1))
	for side in [-1.0, 1.0]:
		if hazard:
			_draw_stripes(-width / 2.0 if side < 0.0 else width / 2.0 - 6.0, bottom, color)
		else:
			_draw_dashes(side * width / 2.0 - 1.0, bottom, color)
	for i in arrows:
		_draw_arrow(robot_y - arrows * ARROW_GAP - 18.0 + i * ARROW_GAP + fmod(_time * ARROW_SPEED, ARROW_GAP), color)

func _draw_stripes(left: float, bottom: float, color: Color) -> void:
	draw_rect(Rect2(left - 1.0, top, 8.0, bottom - top), DARK)
	var y := top
	while y < bottom:
		draw_colored_polygon(PackedVector2Array([Vector2(left, y + 6), Vector2(left + 6, y), Vector2(left + 6, y + 8), Vector2(left, y + 14)]), color)
		y += 16.0

func _draw_dashes(left: float, bottom: float, color: Color) -> void:
	var y := top + fmod(_time * 60.0, 16.0)
	while y < bottom:
		draw_rect(Rect2(roundf(left), roundf(y), 2, 8), color)
		y += 16.0

func _draw_arrow(at: float, color: Color) -> void:
	if at - arrow / 2.0 < top:
		return
	for grow in [1.0, 0.0]: # First its outline
		for step in int(arrow / 2.0): # Steps of 2 pixels, so its edges are as hard as the rest
			for side in [-1.0, 1.0]:
				var x := arrow - step * 2.0 - 2.0
				draw_rect(Rect2(x if side > 0.0 else -x - 2.0, roundf(at) + step, 2, 5).grow(grow), DARK if grow else color)
