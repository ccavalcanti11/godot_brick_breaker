extends Area2D
## The Crusher's own jaw, slammed into the floor below it. Hazard stripes mark the place first.
## Stepping out of them is the safe answer. A swing at the falling jaw knocks it back up, and
## a parry also hurts the boss. It counts as junk, so the bat treats both the same way.

signal landed(at: Vector2)
signal finished

enum { WARNING, DROPPING, RESTING, RISING }

const SIZE := Vector2(104, 28) # Of the jaw, the marked area and what gets hurt
const REST_Y := 86.0 # Middle of the jaw inside the boss
const RODS := [-32.0, 32.0]
const AMBER := Color("ffcc5c")
const DARK := Color("0c0810")
const STEEL := Color("6a7488")
const STRIPE := 8.0

@export var warning_time := 1.1 # Seconds the stripes show before the jaw falls
@export var drop_speed := 650.0
@export var rest_time := 0.3 # Seconds it stays on the floor
@export var rise_speed := 600.0
@export var knocked_speed := 700.0 # Speed of going back up after a swing

var direction := Vector2.DOWN # A parry needs something that falls
var returned := false # True once the bat has hit it, and then it is harmless
var floor_y := 345.0
var boss: Node2D
var state := WARNING

var _time := 0.0
var _speed_up := rise_speed

func _ready() -> void:
	position = Vector2(0, REST_Y)
	Sfx.play("slam_warning", 0.0)

func get_drop_time() -> float:
	return (floor_y - SIZE.y / 2.0 - global_position.y) / drop_speed

func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	match state:
		WARNING:
			$Sprite2D.position.x = roundf(sin(_time * 60.0)) # Shakes, ready to fall
			if _time >= warning_time and not boss.is_ball_due(get_drop_time()):
				$Sprite2D.position.x = 0.0
				state = DROPPING
		DROPPING:
			global_position.y = minf(global_position.y + drop_speed * delta, floor_y - SIZE.y / 2.0)
			for body in get_overlapping_bodies():
				body.take_hit()
			if global_position.y >= floor_y - SIZE.y / 2.0:
				state = RESTING
				_time = 0.0
				Sfx.play("slam")
				landed.emit(Vector2(global_position.x, floor_y))
		RESTING:
			if _time >= rest_time:
				state = RISING
		RISING:
			position.y = maxf(position.y - _speed_up * delta, REST_Y)
			if position.y == REST_Y:
				finished.emit()
				queue_free()

func smash() -> void:
	Sfx.play("clank")
	_knock_back()

func send_back(damage: int) -> void:
	Sfx.play("parry")
	$Sprite2D.modulate = Color(2.5, 2.2, 1.2)
	_knock_back()
	boss.hit(damage, false)

func _knock_back() -> void:
	returned = true
	state = RISING
	_speed_up = knocked_speed

func _draw() -> void:
	for x in RODS: # The rods that push the jaw out of the boss
		var top := REST_Y - position.y - SIZE.y / 2.0 - 4.0
		draw_rect(Rect2(x - 5.0, top, 10.0, -top), DARK)
		draw_rect(Rect2(x - 3.0, top, 6.0, -top), STEEL)
	if state == WARNING or state == DROPPING:
		_draw_warning()

func _draw_warning() -> void:
	var ground := floor_y - global_position.y
	var left := -SIZE.x / 2.0
	draw_rect(Rect2(left, SIZE.y / 2.0, SIZE.x, ground - SIZE.y / 2.0), Color(AMBER, 0.1))
	var lit := state == DROPPING or fmod(_time, 0.24) < 0.14
	var band := Rect2(left, ground, SIZE.x, STRIPE)
	draw_rect(band.grow(1.0), DARK)
	draw_rect(band, AMBER if lit else AMBER.darkened(0.45))
	for i in int(SIZE.x / STRIPE / 2.0): # Slanted, like the stripes on the jaw
		var x := left + i * STRIPE * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + STRIPE, ground), Vector2(x + STRIPE * 2.0, ground),
			Vector2(x + STRIPE, ground + STRIPE), Vector2(x, ground + STRIPE)]), DARK)
