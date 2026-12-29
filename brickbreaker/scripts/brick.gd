extends StaticBody2D
## One script for every brick type. Each brick scene sets its own values.

signal destroyed(points: int, at: Vector2, color: Color, drops: Array)

@export var health := 1
@export var points := 100
@export var breakable := true
## Materials and their chance to drop, from 0 to 1. At 1 the brick always gives it.
@export var drops: Dictionary[String, float] = {}
@export var debris_color := Color("e6497d")

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _cracks: Sprite2D = $Cracks

func hit(damage := 1) -> void:
	if health <= 0:
		return
	if not breakable:
		Sfx.play("clank")
		_flash()
		return
	health -= damage
	if health <= 0:
		Sfx.play("brick_break")
		destroyed.emit(points, global_position, debris_color, _roll_drops())
		queue_free()
	else:
		Sfx.play("crack")
		_cracks.visible = true
		_cracks.frame = 1 if health == 1 else 0
		_flash()

func _roll_drops() -> Array:
	return drops.keys().filter(func(material): return randf() < drops[material])

func _flash() -> void:
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
