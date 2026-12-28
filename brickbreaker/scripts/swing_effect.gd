extends Node2D
## Draws the bat and its trail during a swing. The arc matches the area that can hit the ball.

const TRAIL := Color("ba6156")
const PARRY_TRAIL := Color("ffe066")
const BAT := Color("e8b27a")
const OUTLINE := Color("0c0810")

var _side := 1.0
var _size := Vector2.ONE
var _progress := 1.0
var _color := TRAIL

## `area` is the size of the swing's hit area
func play(side: float, area: Vector2, duration: float) -> void:
	_side = side
	_size = Vector2(area.x / 2.0, area.y)
	_color = TRAIL
	_progress = 0.0
	create_tween().tween_property(self, "_progress", 1.0, duration)

func show_parry() -> void:
	_color = PARRY_TRAIL

func _process(_delta: float) -> void:
	visible = _progress < 1.0
	queue_redraw()

func _point(t: float, depth: float) -> Vector2:
	# t goes from 0 to 1 along the arc, starting on the side opposite to the aim
	var angle := lerpf(-2.0, 1.4, t) * _side
	return Vector2(sin(angle) * _size.x, -cos(angle) * _size.y) * depth

func _draw() -> void:
	var head := minf(_progress * 1.3, 1.0)
	var tail := maxf(0.0, _progress * 1.6 - 0.6)
	if head - tail > 0.02:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			var t := lerpf(tail, head, k)
			outer.append(_point(t, 1.0))
			inner.append(_point(t, lerpf(0.98, 0.6, k)))
		inner.reverse()
		draw_colored_polygon(outer + inner, _color)
	draw_line(_point(head, 0.35), _point(head, 1.02), OUTLINE, 7.0)
	draw_line(_point(head, 0.4), _point(head, 0.98), BAT, 4.0)
