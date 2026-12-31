extends StaticBody2D
## One script for every brick type. Each brick scene sets its own values.

signal destroyed(points: int, at: Vector2, color: Color, drop: String, count: int)
signal frost_cracked(points: int, at: Vector2) # Broken off by a hit
signal frost_melted(points: int, at: Vector2, delay: float) # Taken off by heat
signal frost_held(at: Vector2) # A ball that was not swung at bounced off

const FROST_POINTS := 50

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

## The same drawings with a layer of frost on top, one row each. Only a brick with this picture can be frosted.
@export var frost_texture: Texture2D

var frosted := false # A layer of frost takes the next hit, and only a swung ball or a blast cracks it

var _bare_texture: Texture2D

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
	return breakable and not frosted and pierce_power >= 0 and power >= pierce_power

## Covers the brick with frost. The level does this for a small letter in its layout.
func freeze() -> void:
	frosted = true
	_bare_texture = _sprite.texture
	_sprite.texture = frost_texture

## Heat takes the frost off. It counts at once, but shows only when the heat wave gets here.
func melt_frost(delay := 0.0) -> void:
	frosted = false
	frost_melted.emit(FROST_POINTS, global_position, delay)
	var tween := create_tween()
	tween.tween_interval(maxf(delay, 0.001))
	tween.tween_callback(func(): _sprite.texture = _bare_texture)
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.3).from(Color(2.4, 1.4, 0.7))

## Takes the frost off without a hit.
func melt() -> void:
	if frosted:
		frosted = false
		_sprite.texture = _bare_texture

## A ball that was not swung at does nothing to frost.
func resist() -> void:
	Sfx.play("frost_block")
	frost_held.emit(global_position)

## Breaks the brick at once, with its frost.
func smash() -> void:
	if frosted:
		crack_frost()
	hit(health)

func crack_frost() -> void:
	melt()
	Sfx.play("frost_crack")
	frost_cracked.emit(FROST_POINTS, global_position)

## Frost takes the whole hit, however strong it is.
func hit(damage := 1) -> void:
	if health <= 0:
		return
	if frosted:
		crack_frost()
		_flash()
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
