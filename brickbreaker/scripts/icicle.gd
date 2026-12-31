extends Area2D
## An icicle the Pipe Snake shakes off the ceiling. It trembles over a mark on the floor, and then falls straight down.
## A swing smashes it, and a parry sends it back at the snake's head. It counts as junk, so the bat treats both the same.

const BOSS_LAYER := 2
const LIGHT := Color("dcfaff")
const BLUE := Color("3f8fd8")
const DARK := Color("0c0810")
const MARK := Vector2(24, 6)

@export var warning_time := 0.9 # Seconds it trembles
@export var fall_speedup := 420.0
@export var max_speed := 330.0
@export var return_speed := 380.0

var direction := Vector2.DOWN # A parry needs something that falls
var returned := false
var falling := false
var floor_y := 345.0
var boss: Node2D

var _time := 0.0
var _speed := 0.0
var _damage := 1

func get_fall_time() -> float:
	var way := floor_y - 60.0 - global_position.y
	var speeding := max_speed / fall_speedup
	var first := max_speed * speeding / 2.0
	return sqrt(2.0 * way / fall_speedup) if way < first else speeding + (way - first) / max_speed

func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if returned:
		if not is_instance_valid(boss) or boss.pieces.is_empty():
			queue_free()
			return
		direction = global_position.direction_to(boss.get_head_place())
		position += direction * return_speed * delta
		if global_position.distance_to(boss.get_head_place()) < 24.0:
			boss.pieces[0].flash = 0.12
			boss.hit(_damage, false)
			queue_free()
		return
	if not falling:
		$Sprite2D.position.x = roundf(sin(_time * 50.0))
		if _time >= warning_time and not boss.is_ball_due(get_fall_time()):
			$Sprite2D.position.x = 0.0
			falling = true
		return
	_speed = minf(_speed + fall_speedup * delta, max_speed)
	position.y += _speed * delta
	if position.y >= floor_y - 8.0:
		smash()

func smash() -> void:
	Sfx.play("frost_crack")
	boss.frost_cracked.emit(0, global_position)
	queue_free()

func send_back(damage: int) -> void:
	_damage = damage
	returned = true
	falling = false
	Sfx.play("parry")
	$Sprite2D.flip_v = true
	modulate = Color(2.5, 2.2, 1.2)

func _on_body_entered(body: Node2D) -> void:
	if falling and not is_queued_for_deletion():
		body.take_hit()
		smash()

## Icy stripes on the floor show where it will land.
func _draw() -> void:
	if returned:
		return
	var mark := Rect2(Vector2(-MARK.x / 2.0, floor_y - global_position.y), MARK)
	draw_rect(mark.grow(1.0), DARK)
	draw_rect(mark, LIGHT if falling or fmod(_time, 0.24) < 0.14 else BLUE)
	for i in 3:
		draw_rect(Rect2(mark.position + Vector2(i * 8.0 + 4.0, 0), Vector2(3, MARK.y)), DARK)
