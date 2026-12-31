extends "res://scripts/boss_base.gd"
## The Crusher. It slides along the top, and its fight has three phases:
##   1. It throws junk aimed at the robot.
##   2. It stops and slams its jaw into the floor below it (see boss_press.gd). Until the jaw is
##      back, the ball hurts it twice as much.
##   3. It throws two pieces of junk at once, and moves and throws faster.
## Attacks wait when they would land together with the ball.

signal slammed(at: Vector2)
signal open_hit # The ball struck it while the jaw was out

const JunkScene = preload("res://scenes/BossJunk.tscn")
const JUNK_SPEED := 150.0 # As in BossJunk.tscn
const PressScene = preload("res://scenes/BossPress.tscn")
const MOUTH := Vector2(0, 98)
const MIDDLE := Vector2(0, 48)
const PIECE := 25 # Size of the squares it breaks into
const SLAM_PHASE := 1
const ANGRY_PHASE := 2
const PHASE_TEXTS := ["", "LEAVE THE STRIPES, THEN HIT IT!", "IT IS ANGRY!"]
const HINT := "Swing at the junk to smash it. Perfect timing sends it back!"
const PARTICLE_COLORS := ["b03060", "ffcc5c", "a8b2c6"] # Its body, its stripes and its steel
const NO_JAW_FRAME := 2 # In the sprite, while the jaw is out

@export var speed := 45.0
@export var travel := 128.0 # How far it goes to each side of the middle
@export var attack_interval := 3.6 # Seconds
@export var warning_time := 0.7 # Seconds its eyes glow before the junk falls
@export var angry_factor := 1.5 # Moves this much faster in the last phase
@export var angry_attack_factor := 2.0 # Throws this much more often in the last phase
@export var slam_interval := 1.5 # Seconds from the end of a slam to the next warning
@export var open_damage := 2 # Multiplies the ball's damage while the jaw is out, which rewards a good dodge
@export var death_blasts := 5 # Small blasts before it bursts

var _direction := 1.0
var _attack_in := 0.0
var _press: Area2D # The jaw while it slams

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _middle := position.x

func _ready() -> void:
	_attack_in = attack_interval

func is_angry() -> bool:
	return phase == ANGRY_PHASE

## Is its jaw out?
func is_open() -> bool:
	return is_instance_valid(_press)

func get_phase_text() -> String:
	return PHASE_TEXTS[phase]

func get_hint() -> String:
	return HINT

func get_particle_colors() -> Array:
	return PARTICLE_COLORS

func _get_damage(damage: int) -> int:
	if not is_open():
		return damage
	open_hit.emit()
	return damage * open_damage

func _show_hit() -> void:
	Sfx.play("boss_hit")
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(_sprite, "modulate", _color(), 0.2)

func _on_phase_started() -> void:
	_attack_in = slam_interval if phase == SLAM_PHASE else attack_interval / 2.0
	var start := _sprite.position
	var tween := create_tween()
	for i in 10:
		tween.tween_property(_sprite, "position", start + Vector2(randf_range(-3, 3), randf_range(-2, 2)), phase_pause / 11.0)
	tween.tween_property(_sprite, "position", start, phase_pause / 11.0)

func _color() -> Color:
	return Color(1.3, 0.85, 0.8) if is_angry() else Color.WHITE

func _physics_process(delta: float) -> void:
	_safe_time_left = maxf(0.0, _safe_time_left - delta)
	if not active:
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	if is_open():
		return # It stands still while its jaw is out
	var attack_rate := 1.0
	if is_angry():
		attack_rate = angry_attack_factor / angry_factor
		delta *= angry_factor
	position.x += _direction * speed * delta
	if absf(position.x - _middle) >= travel:
		position.x = _middle + _direction * travel
		_direction = -_direction

	_attack_in -= delta * attack_rate
	if phase == SLAM_PHASE:
		_sprite.frame = 0
		if _attack_in <= 0.0:
			_attack_in = slam_interval
			_slam()
		return
	var warning := warning_time * (angry_attack_factor if is_angry() else 1.0) # The warning stays as long
	_sprite.frame = 1 if _attack_in < warning else 0
	if _attack_in <= 0.0 and not is_ball_due(_get_junk_time()):
		_attack_in = attack_interval
		_drop_junk()

func _get_junk_time() -> float:
	return (_get_robot().global_position.y - BAT_HEIGHT - global_position.y - MOUTH.y) / JUNK_SPEED

func _slam() -> void:
	_press = PressScene.instantiate()
	_press.boss = self
	_press.floor_y = _get_robot().global_position.y
	_press.landed.connect(slammed.emit)
	_press.tree_exiting.connect(func(): _sprite.frame = 0)
	_sprite.frame = NO_JAW_FRAME
	add_child(_press)

func _drop_junk() -> void:
	var robot := _get_robot()
	var from := global_position + MOUTH
	var aim := (robot.global_position - from).normalized()
	# In the last phase, a second piece lands to one side to cut off an escape
	var angles := [0.0, [-0.3, 0.3].pick_random()] if is_angry() else [0.0]
	for angle in angles:
		var junk := JunkScene.instantiate()
		junk.position = from
		junk.direction = aim.rotated(angle)
		get_parent().add_child(junk)

## Small blasts run over it, and then it bursts into its own pieces. The chest waits for it.
func explode() -> void:
	clear_junk()
	Sfx.play("boss_die", 0.0)
	var start := _sprite.position
	for i in death_blasts:
		_sprite.frame = 1
		var spot := Vector2(randf_range(-48, 48), randf_range(10, 90))
		blasted.emit(global_position + spot, 26.0)
		_throw_particles(spot, Vector2(12, 12), 8)
		_sprite.modulate = Color(2.5, 2.2, 2.0)
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", _color(), 0.1)
		for step in 3:
			tween.tween_property(_sprite, "position", start + Vector2(randf_range(-5, 5), randf_range(-3, 3)), 0.06)
		await tween.finished
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	await get_tree().create_timer(death_freeze, false, true).timeout
	_sprite.hide()
	blasted.emit(global_position + MIDDLE, 100.0)
	_throw_particles(MIDDLE, Vector2(50, 40), 80)
	_throw_pieces()
	await get_tree().create_timer(0.8, false, true).timeout

## Its own drawing, cut into squares that fly apart and fall
func _throw_pieces() -> void:
	for y in range(0, 100, PIECE):
		for x in range(0, 128, PIECE):
			var piece := Sprite2D.new()
			piece.add_to_group("boss_piece")
			piece.texture = _sprite.texture
			piece.region_enabled = true
			piece.region_rect = Rect2(x, y, PIECE, PIECE)
			var from := Vector2(x - 64.0, y) + Vector2.ONE * PIECE / 2.0
			piece.position = position + from
			get_parent().add_child(piece)
			var to := piece.position + (from - MIDDLE) * randf_range(1.2, 2.6)
			var time := randf_range(0.9, 1.3)
			var tween := piece.create_tween().set_parallel()
			tween.tween_property(piece, "position:x", to.x, time)
			tween.tween_property(piece, "position:y", 400.0, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tween.tween_property(piece, "rotation", randf_range(-7.0, 7.0), time)
			tween.chain().tween_callback(piece.queue_free)
