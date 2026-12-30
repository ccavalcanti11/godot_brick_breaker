extends StaticBody2D
## One script for every brick type. Each brick scene sets its own values.

signal destroyed(points: int, at: Vector2, color: Color, drop: String)

@export var health := 1
@export var points := 100
@export var breakable := true
## The only material this brick can give, in the same color as the brick
@export var drop := ""
@export var drop_chance := 1.0 # From 0 to 1. At 1 the brick always gives it.
@export var drop_count := 1 # How many it gives at once
@export var blast_damage := 0 # A bomb deals this to the bricks around it when it breaks
@export var break_sound := "brick_break"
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
		Sfx.play(break_sound)
		destroyed.emit(points, global_position, debris_color, drop if randf() < drop_chance else "")
		queue_free()
	else:
		Sfx.play("crack")
		_cracks.visible = true
		_cracks.frame = 1 if health == 1 else 0
		_flash()

func _flash() -> void:
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
