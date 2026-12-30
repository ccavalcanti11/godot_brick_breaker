extends StaticBody2D
## One script for every brick type. Each brick scene sets its own values.

signal destroyed(points: int, at: Vector2, color: Color, drop: String, count: int)

@export var health := 1
@export var points := 100
@export var breakable := true
## The `brick_power` a weapon needs to send the ball through this brick. At 0 every ball goes
## through, whatever hit it last. At -1 only the Pierce special and the sniper ball do.
@export var pierce_power := -1
## The only material this brick can give, always. The brick has to look like it (rule B9).
@export var drop := ""
@export var drop_count := 1 # How many it gives at once
@export var blast_damage := 0 # A bomb deals this to the bricks around it when it breaks
@export var break_sound := "brick_break"
@export var debris_color := Color("de5c82") # For bricks that give no material. The others break into pieces of it.

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _cracks: Sprite2D = $Cracks

func _ready() -> void:
	if _sprite.hframes > 1: # A shine crosses the coin now and then
		var shine := create_tween().set_loops()
		for frame in _sprite.hframes:
			shine.tween_callback(func(): _sprite.frame_coords.x = frame)
			shine.tween_interval(randf_range(0.8, 1.4) if frame == 0 else 0.08)

## Each type has a few drawings, one for each row of its picture.
func count_drawings() -> int:
	return _sprite.vframes

func set_drawing(index: int) -> void:
	_sprite.frame_coords.y = index

func can_be_pierced(power: int) -> bool:
	return breakable and pierce_power >= 0 and power >= pierce_power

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
		destroyed.emit(points, global_position, debris_color, drop, drop_count)
		queue_free()
	else:
		Sfx.play("crack")
		_cracks.visible = true
		_cracks.frame = 1 if health == 1 else 0
		_flash()

func _flash() -> void:
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
