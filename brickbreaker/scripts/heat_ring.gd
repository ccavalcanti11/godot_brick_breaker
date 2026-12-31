extends Node2D
## The wave of heat of a Thermal ball. It grows in steps to the edge of its reach and cools from gold to dark orange.

const COLORS := [Color("fff0b0"), Color("ffcc5c"), Color("ff7828"), Color("c8431c")]
const STEP_TIME := 0.05 # Seconds each colour shows

var _radius := 0.0
var _color: Color = COLORS[0]

func start(radius: float) -> void:
	var tween := create_tween()
	for i in COLORS.size():
		tween.tween_callback(func():
			_radius = roundf(radius * (i + 1) / COLORS.size())
			_color = COLORS[i]
			queue_redraw())
		tween.tween_interval(STEP_TIME)
	tween.tween_callback(queue_free)

func _draw() -> void:
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, _color, 3.0)
