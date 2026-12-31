extends Node2D
## The small charge bar drawn under the robot. The flames beside it show the level of the hype, which fills the bar faster.

const SIZE := Vector2(48, 5)
const FIELD_LEFT := 128.0 # The side panel starts here
const FLAME := ["..1..", ".11..", ".111.", "11211", "12221", "12221", ".111."]
const FLAME_LIT := [Color("ff7828"), Color("fff0b0")]
const FLAME_OUT := [Color("434c60"), Color("2b3350")]
const FLAME_GAP := 6.0
const FLAMES := 3

var value := 0.0: # From 0 to 1
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		$ReadyLabel.visible = value >= 1.0
		queue_redraw()

var hype := 0: # The level, from 0 to 3. The flames are hidden at 0.
	set(new_value):
		hype = new_value
		queue_redraw()

var _time := 0.0

func _process(delta: float) -> void:
	_time += delta
	if value >= 1.0 or hype > 0:
		queue_redraw()

func _draw() -> void:
	var box := Rect2(-SIZE / 2.0, SIZE)
	draw_rect(box.grow(1), Color("0d1220"))
	draw_rect(box, Color("2b3350"))
	var color := Color("4cc9f0")
	if value >= 1.0:
		color = Color("ffd166").lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 12.0))
	draw_rect(Rect2(box.position, Vector2(SIZE.x * value, SIZE.y)), color)
	if hype > 0:
		var start := get_flames_start()
		for i in FLAMES:
			_draw_flame(Vector2(start + i * FLAME_GAP, -4), FLAME_LIT if i < hype else FLAME_OUT)

## Left of the bar, or right of it when the side panel would cover them. There they make room for the button's name.
func get_flames_start() -> float:
	var left := -SIZE.x / 2.0 - 4.0 - FLAMES * FLAME_GAP
	if global_position.x + left > FIELD_LEFT + 1.0:
		return left
	return SIZE.x / 2.0 + 4.0 + ($ReadyLabel.size.x + 4.0 if $ReadyLabel.visible else 0.0)

func _draw_flame(at: Vector2, colors: Array) -> void:
	for y in FLAME.size():
		for x in FLAME[y].length():
			if FLAME[y][x] != ".":
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), colors[int(FLAME[y][x]) - 1])
