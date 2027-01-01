extends StaticBody2D
## One script for every brick type. Each brick scene sets its own values.

signal destroyed(points: int, at: Vector2, color: Color, drop: String, count: int)
signal frost_cracked(points: int, at: Vector2) # Broken off by a hit
signal frost_melted(points: int, at: Vector2, delay: float) # Taken off by heat
signal frost_held(at: Vector2) # A ball that was not swung at bounced off
signal plate_held(at: Vector2) # A ball bounced off the steel plate below
signal plate_cracked(at: Vector2) # A heavy weapon broke it, so its next hit goes through

const Settings = preload("res://scripts/settings.gd")
const FROST_POINTS := 50
const PLATE_BLAST := 2 # Damage a blast needs to break a brick through its whole plate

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

## The same drawings without the steel plate. A brick with this picture has a plate below, and only breaks from above or the side.
@export var bare_texture: Texture2D
@export var cracked_texture: Texture2D # With a broken plate
## A freezer puts frost back on the bricks around it, once in this many seconds. At 0 it is no freezer.
@export var freeze_interval := 0.0
@export var charged_texture: Texture2D # Shown just before it does

var frosted := false # A layer of frost takes the next hit, and only a swung ball or a blast cracks it

var plated := false
var plate_cracked_open := false
var _bare_texture: Texture2D
var _frost_points := FROST_POINTS

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _cracks: Sprite2D = $Cracks

func _ready() -> void:
	plated = bare_texture != null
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

## Does the plate stop a ball that comes from this side? A cracked one stops nothing. `normal` points from the brick to the ball.
func is_shielded(normal: Vector2) -> bool:
	return plated and not plate_cracked_open and normal.y > 0.7

## `normal` points from the brick to the ball. A whole plate stops even the heaviest weapon once.
func can_be_pierced(power: int, normal := Vector2.ZERO) -> bool:
	if is_shielded(normal):
		return false
	return breakable and not frosted and pierce_power >= 0 and power >= pierce_power

## Covers the brick with frost. The level does this for a small letter in its layout.
func freeze() -> void:
	frosted = true
	if not _bare_texture: # A heat wave may still be on its way to the last frost
		_bare_texture = _sprite.texture
	_sprite.texture = frost_texture

func can_refreeze() -> bool:
	return breakable and health > 0 and not frosted and frost_texture != null

## A freezer brings the frost back. That frost gives no points, or a player could farm it.
func refreeze() -> void:
	freeze()
	_frost_points = 0
	_flash()

## Lights the window of a freezer that is about to blow.
func show_charge(on: bool) -> void:
	if not _bare_texture:
		_bare_texture = _sprite.texture
	_sprite.texture = charged_texture if on else _bare_texture

## Heat takes the frost off. It counts at once, but shows only when the heat wave gets here.
func melt_frost(delay := 0.0) -> void:
	frosted = false
	frost_melted.emit(_frost_points, global_position, delay)
	var tween := create_tween()
	tween.tween_interval(maxf(delay, 0.001))
	tween.tween_callback(func(): _sprite.texture = frost_texture if frosted else _bare_texture)
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.3).from(Settings.flash(Color(2.4, 1.4, 0.7)))

## Nothing protects the brick any more.
func strip() -> void:
	melt()
	if plated:
		plated = false
		_sprite.texture = bare_texture

## Takes the frost off without a hit.
func melt() -> void:
	if frosted:
		frosted = false
		_sprite.texture = _bare_texture

## A ball that was not swung at does nothing to frost.
func resist() -> void:
	Sfx.play("frost_block")
	frost_held.emit(global_position)

## The plate takes a ball from below. Only a weapon with enough `brick_power` cracks it. Returns true if it did.
func deflect(power := 0) -> bool:
	_flash()
	if power < pierce_power:
		Sfx.play("clank")
		plate_held.emit(global_position)
		return false
	_crack_plate()
	return true

func _crack_plate() -> void:
	plate_cracked_open = true
	_sprite.texture = cracked_texture
	Sfx.play("crack")
	plate_cracked.emit(global_position + Vector2(0, 8))

## An explosion hurts from every side at once. A weak one only cracks a steel plate, and one from hype not even that.
func blast(damage: int, cracks_plates := true) -> void:
	if plated and not plate_cracked_open and not cracks_plates:
		_flash()
	elif plated and not plate_cracked_open and damage < PLATE_BLAST and health > 0:
		_flash()
		_crack_plate()
	else:
		hit(damage)

## Breaks the brick at once, with its frost.
func smash() -> void:
	if frosted:
		crack_frost()
	hit(health)

func crack_frost() -> void:
	melt()
	Sfx.play("frost_crack")
	frost_cracked.emit(_frost_points, global_position)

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
	_sprite.modulate = Settings.flash(Color(2.5, 2.5, 2.5))
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
