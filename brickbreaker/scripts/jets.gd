extends Node2D
## The jets below the robot's feet, which keep it in the air. Hard-edged flames that change shape a few times a
## second and lean back when it moves. The Pipe Snake's cold cloud ices them, and then they only sputter.

const FEET := [-10.0, 10.0]
const LAYERS := [[Color("0b7a9c"), 4.5, 1.0], [Color("4cc9f0"), 3.5, 0.8], [Color("dcfaff"), 2.5, 0.6], [Color("ffffff"), 1.5, 0.35]] # Colour, half the width, and share of the length
const LENGTHS := [15, 18, 16, 19]
const ICED_LENGTHS := [3, 6, 2, 5]
const SHAPES := 15.0 # A second
const DARK := Color("0c0810")
const STEEL := Color("6a7488")
const ICE := Color("dcfaff")
const ICE_SHADE := Color("3f8fd8")

var lean := 0.0 # Pixels the tips stay behind the robot
var iced := false

var _time := 0.0

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var shape := int(_time * SHAPES)
	for i in FEET.size():
		var x: float = FEET[i]
		draw_rect(Rect2(x - 5, -1, 10, 3), DARK)
		draw_rect(Rect2(x - 4, -1, 8, 2), STEEL)
		var length: int = (ICED_LENGTHS if iced else LENGTHS)[(shape + i * 2) % 4]
		for layer in LAYERS:
			_draw_flame(x, length * layer[2], layer[1], layer[0])
		if iced:
			draw_rect(Rect2(x - 6, -3, 12, 3), ICE)
			draw_rect(Rect2(x - 6, -1, 12, 1), ICE_SHADE)
			for n in 3: # Small icicles
				draw_rect(Rect2(x - 5 + n * 4, 0, 2, [2, 4, 3][n]), ICE)

func _draw_flame(x: float, length: float, half: float, color: Color) -> void:
	for y in int(length):
		var share := y / length
		var width := maxf(1.0, roundf(half * 2.0 * (1.0 - share * share)))
		draw_rect(Rect2(roundf(x - width / 2.0 - lean * share), 2 + y, width, 1), color)
