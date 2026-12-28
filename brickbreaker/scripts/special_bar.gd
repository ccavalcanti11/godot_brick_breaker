extends Node2D
## The small charge bar drawn under the robot.

const SIZE := Vector2(48, 5)

var value := 0.0: # From 0 to 1
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		$ReadyLabel.visible = value >= 1.0
		queue_redraw()

var _time := 0.0

func _process(delta: float) -> void:
	_time += delta
	if value >= 1.0:
		queue_redraw()

func _draw() -> void:
	var box := Rect2(-SIZE / 2.0, SIZE)
	draw_rect(box.grow(1), Color("0d1220"))
	draw_rect(box, Color("2b3350"))
	var color := Color("4cc9f0")
	if value >= 1.0:
		color = Color("ffd166").lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 12.0))
	draw_rect(Rect2(box.position, Vector2(SIZE.x * value, SIZE.y)), color)
