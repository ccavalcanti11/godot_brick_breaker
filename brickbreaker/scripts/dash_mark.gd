extends Node2D
## The arrows at both sides of the robot's feet. They go dark when it dashes, fill up outwards
## while the dash recharges, and light up when it is ready again. A moment later they vanish
## until the next dash, so they are only on screen when they say something new.

const INNER := 28.0 # From the middle of the robot to the first arrow, at normal size
const HEIGHT := -8.0 # The middle of the arrows, above the feet
const ROWS := [0, 1, 2, 3, 4, 3, 2, 1, 0] # How far each row of an arrow is pushed outwards
const THICKNESS := 3
const GAP := 6 # From one arrow to the next
const LENGTH := 13 # Both arrows together
const FLASH_TIME := 0.13 # Seconds of white when the dash is ready again
const READY_TIME := 1.0 # Seconds the arrows stay after that, the flash included

const OUTLINE := Color("0c0810")
const EMPTY := Color("2b3350")
const FILLING := Color("6a7488")
const READY := Color("4cc9f0")
const FLASH := Color("ffffff")

var robot_scale := 1.0 # Rage makes the robot wider

var value := 1.0: # From 0, just used, to 1, ready
	set(new_value):
		new_value = clampf(new_value, 0.0, 1.0)
		if new_value == value:
			return
		if new_value == 1.0:
			_ready_left = READY_TIME
			if is_visible_in_tree():
				Sfx.play("dash_ready", 0.0)
		value = new_value
		queue_redraw()

var _ready_left := 0.0

func is_ready() -> bool:
	return value == 1.0

func is_showing() -> bool:
	return not is_ready() or _ready_left > 0.0

func _process(delta: float) -> void:
	_ready_left = maxf(0.0, _ready_left - delta)
	queue_redraw()

func _draw() -> void:
	if not is_showing():
		return
	var flashing := is_ready() and _ready_left > READY_TIME - FLASH_TIME
	var start := roundf(INNER * robot_scale) + (2.0 if flashing else 0.0) # They jump outwards
	var color := FILLING
	if is_ready():
		color = FLASH if flashing else READY
	var filled := int(LENGTH * value)
	for side in [-1, 1]:
		for arrow in 2:
			_draw_arrow(side, start, arrow * GAP, 1, LENGTH, OUTLINE)
		for arrow in 2:
			_draw_arrow(side, start, arrow * GAP, 0, LENGTH, EMPTY)
			_draw_arrow(side, start, arrow * GAP, 0, filled, color)

## Draws the part of an arrow that is within `length` pixels of the inner end.
func _draw_arrow(side: int, start: float, offset: int, grow: int, length: int, color: Color) -> void:
	for row in ROWS.size():
		var from: int = offset + ROWS[row]
		var to := mini(from + THICKNESS, length)
		if to <= from:
			continue
		var left := start + from if side > 0 else -start - to
		draw_rect(Rect2(left, HEIGHT + row - ROWS.size() / 2, to - from, 1).grow(grow), color)
