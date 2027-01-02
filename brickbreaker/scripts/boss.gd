extends "res://scripts/boss_base.gd"
## The Crusher. It slides along the top, and its fight has three phases:
## Until the launch it hides above the ceiling with only its jaw showing. Then it drops into the room.
##   1. It throws junk aimed at the robot.
##   2. It slides over the robot, stops and slams its jaw down beside it (see boss_press.gd). From the fall until
##      the jaw is back, the ball hurts it twice as much. After two slams it throws junk.
##   3. Two pieces of junk at once, and then two slams, with no rest in between. It moves fastest here.
## Attacks wait when they would land together with the ball, but a slam hardly waits once the robot is under the jaw,
## and in the last phase nothing waits, because it is desperate. Its eyes turn to the robot before each one.
## Its body breaks a little more in each phase, and in the last one it has lost an eye.

const Settings = preload("res://scripts/settings.gd")
signal slammed(at: Vector2)
signal open_hit # The ball struck it while the jaw was out

const JunkScene = preload("res://scenes/BossJunk.tscn")
const PressScene = preload("res://scenes/BossPress.tscn")
const BODIES := [preload("res://assets/sprites/boss_crusher.png"), preload("res://assets/sprites/boss_crusher_cracked.png"),
	preload("res://assets/sprites/boss_crusher_broken.png")] # In each phase
const JAWS := [preload("res://assets/sprites/boss_press.png"), preload("res://assets/sprites/boss_press_cracked.png"),
	preload("res://assets/sprites/boss_press_broken.png")]
const MOUTH := Vector2(0, 98)
const MIDDLE := Vector2(0, 48)
const PIECE := 25 # Size of the squares it breaks into
const ATTACKS := ["J", "SSJ", "JSS"] # The order in each phase: J is junk and S a slam
const ANGRY_PHASE := 2
const PHASE_TEXTS := ["", "LEAVE THE STRIPES, THEN HIT IT!", "IT IS ANGRY!"]
const HINT := "Swing at the junk to smash it. Perfect timing sends it back!"
const PARTICLE_COLORS := ["b03060", "ffcc5c", "a8b2c6"] # Its body, its stripes and its steel
const NO_JAW_FRAME := 2 # In the sprite, while the jaw is out
const EYES := [Rect2(38, 30, 13, 11), Rect2(76, 30, 13, 11)] # The lit part of each eye, in a frame of the sprite
const SOCKET := Color("2a1020")
const GAZE := Vector2(3, 2) # Most pixels its eyes move to a side, and down
const GAZE_SPEED := 40.0
const AIMED := 6.0 # Close enough to be over the robot, in pixels

@export var speed := 45.0
@export var travel := 128.0 # How far it goes to each side of the middle
@export var attack_interval := 3.6 # Seconds
@export var warning_time := 0.7 # Seconds its eyes glow before the junk falls
@export var phase_speeds: Array[float] = [1.0, 1.7, 2.2] # Multiply its speed in each phase
@export var rest_times: Array[float] = [0.0, 0.5, 0.0] # Seconds from the end of an attack to the next warning, from the second phase on
@export var junk_speeds: Array[float] = [150.0, 190.0, 220.0] # In each phase
@export var aim_times: Array[float] = [0.0, 0.6, 0.2] # Most seconds a slam waits for it to get over the robot, in each phase
@export var zone_wait := 0.15 # Seconds from the robot being under the jaw, once the stripes are done, until it falls
@export var open_damage := 2 # Multiplies the ball's damage while the jaw is out, which rewards a good dodge
@export var hidden_part := 74.0 # Pixels of it above the ceiling before the launch
@export var lurk_speed := 32.0 # How fast its jaw sinks into view during the warning
@export var drop_speedup := 1500.0 # How hard it falls into the room
@export var death_blasts := 5 # Small blasts before it bursts

var _direction := 1.0
var _attack_in := 0.0
var _slams_next := false
var _turn := 0 # Attacks since the phase started
var _above := 0.0 # Pixels of it that are still above the ceiling
var _drop_speed := 0.0
var _press: Area2D # The jaw while it slams
var _gaze := Vector2.ZERO # Pixels its eyes are away from their place
var _eyes := Node2D.new()

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _middle := position.x
@onready var _top := position.y

func _ready() -> void:
	_attack_in = attack_interval
	_eyes.draw.connect(_draw_eyes)
	_sprite.add_child(_eyes)
	_hide_above(_sprite.texture.get_height())

func has_arrived() -> bool:
	return _above == 0.0

## Moves it up through the ceiling, and cuts off the part of the drawing that is not in the room.
func _hide_above(pixels: float) -> void:
	_above = pixels
	position.y = _top - _above
	var hidden := roundf(_above)
	_sprite.region_enabled = hidden > 0.0
	_sprite.region_rect = Rect2(0, hidden, _sprite.texture.get_width(), _sprite.texture.get_height() - hidden)
	_sprite.offset.y = hidden

func _drop_in(delta: float) -> void:
	_drop_speed += drop_speedup * delta
	_hide_above(maxf(0.0, _above - _drop_speed * delta))
	if has_arrived():
		Sfx.play("slam", 0.0)
		arrived.emit(global_position + MIDDLE)

func is_angry() -> bool:
	return phase == ANGRY_PHASE

## In the last phase it attacks without waiting for a good moment.
func is_ball_due(lands_in: float) -> bool:
	return not is_angry() and super(lands_in)

## Is it busy with a slam, from the first stripes until the jaw is back?
func is_open() -> bool:
	return is_instance_valid(_press)

## The ball only hurts it more once the jaw has really left its mouth, not while the stripes still warn.
func is_exposed() -> bool:
	return is_open() and _press.state != _press.WARNING

func get_phase_text() -> String:
	return PHASE_TEXTS[phase]

func get_hint() -> String:
	return HINT

func get_particle_colors() -> Array:
	return PARTICLE_COLORS

func _get_damage(damage: int) -> int:
	if not is_exposed():
		return damage
	open_hit.emit()
	return damage * open_damage

func _show_hit() -> void:
	Sfx.play("boss_hit")
	_sprite.modulate = Settings.flash(Color(2.5, 2.5, 2.5))
	create_tween().tween_property(_sprite, "modulate", _color(), 0.2)

func _on_phase_started() -> void:
	_turn = 0
	_plan_attack(0.0)
	_sprite.texture = BODIES[phase]
	_throw_particles(MIDDLE, Vector2(40, 30), 16) # The bits that break off
	var start := _sprite.position
	var tween := create_tween()
	for i in 10:
		tween.tween_property(_sprite, "position", start + Vector2(randf_range(-3, 3), randf_range(-2, 2)), phase_pause / 11.0)
	tween.tween_property(_sprite, "position", start, phase_pause / 11.0)

## Its eyes follow the robot from just before a warning until the attack starts, and all the way to a slam. During a slam they look down.
func _look(delta: float) -> void:
	var wanted := Vector2.ZERO
	if is_open():
		wanted = Vector2(0, GAZE.y)
	elif active and has_arrived() and _pause_left <= 0.0 and (_slams_next or _attack_in < look_time + warning_time):
		wanted = Vector2(clampf((_get_robot().global_position.x - global_position.x) / 30.0, -1.0, 1.0) * GAZE.x, GAZE.y)
	_gaze = _gaze.move_toward(wanted, GAZE_SPEED * delta)
	_eyes.visible = has_arrived()
	_eyes.queue_redraw()

func _draw_eyes() -> void:
	var frame := Vector2(_sprite.frame * _sprite.texture.get_width() / float(_sprite.hframes), 0)
	var working := EYES.slice(0, 1) if is_angry() else EYES # The other one is broken in the last phase
	for eye: Rect2 in working:
		_eyes.draw_rect(Rect2(eye.position + _sprite.offset, eye.size), SOCKET)
	for eye: Rect2 in working:
		_eyes.draw_texture_rect_region(_sprite.texture, Rect2(eye.position + _sprite.offset + _gaze.round(), eye.size), Rect2(eye.position + frame, eye.size))

func _color() -> Color:
	return Color(1.3, 0.85, 0.8) if is_angry() else Color.WHITE

func _physics_process(delta: float) -> void:
	_safe_time_left = maxf(0.0, _safe_time_left - delta)
	_look(delta)
	if not active:
		if _above > hidden_part:
			_hide_above(maxf(hidden_part, _above - lurk_speed * delta))
		return
	_calm_left = maxf(0.0, _calm_left - delta)
	if not has_arrived():
		_drop_in(delta)
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	if is_open():
		return # It stands still while its jaw is out
	_move(speed * phase_speeds[phase] * delta)

	var warning := 0.0 if _slams_next else warning_time
	_attack_in = _put_off(_attack_in - warning) + warning - delta
	if _slams_next:
		_sprite.frame = 0
		if _attack_in <= 0.0 and _calm_left <= 0.0 and (_attack_in <= -aim_times[phase] or absf(_get_slam_place() - position.x) <= AIMED):
			_turn += 1
			_plan_attack(0.0) # It counts once the jaw is back
			_slam()
		return
	_sprite.frame = 1 if _attack_in < warning_time else 0
	if _attack_in <= 0.0 and not is_ball_due(_get_junk_time()):
		_turn += 1
		_plan_attack(_get_junk_time())
		_drop_junk()

## Chooses the next attack and when its warning starts. `lands_in` is the time the last one still needs.
func _plan_attack(lands_in: float) -> void:
	_slams_next = ATTACKS[phase][_turn % ATTACKS[phase].length()] == "S"
	_attack_in = lands_in + rest_times[phase] + (0.0 if _slams_next else warning_time)
	if phase == 0:
		_attack_in = attack_interval

## From side to side, but before a slam it goes to the robot and stays over it (rule X31).
func _move(step: float) -> void:
	if _slams_next:
		var way := _get_slam_place() - position.x
		if absf(way) > 1.0:
			_direction = signf(way)
		position.x = move_toward(position.x, _get_slam_place(), step)
		return
	position.x += _direction * step
	if absf(position.x - _middle) >= travel:
		position.x = _middle + _direction * travel
		_direction = -_direction

## Over the robot, or as close as it can get
func _get_slam_place() -> float:
	return clampf(_get_robot().global_position.x, _middle - travel, _middle + travel)

func _get_junk_time() -> float:
	return (_get_robot().global_position.y - BallWatch.BAT_HEIGHT - global_position.y - MOUTH.y) / junk_speeds[phase]

func _slam() -> void:
	_press = PressScene.instantiate()
	_press.boss = self
	_press.zone_wait = zone_wait
	_press.robot_y = _get_robot().global_position.y
	_press.get_node("Sprite2D").texture = JAWS[phase]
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
		junk.speed = junk_speeds[phase]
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
		_sprite.modulate = Settings.flash(Color(2.5, 2.2, 2.0))
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", _color(), 0.1)
		for step in 3:
			tween.tween_property(_sprite, "position", start + Vector2(randf_range(-5, 5), randf_range(-3, 3)), 0.06)
		await tween.finished
	_sprite.modulate = Settings.flash(Color(2.5, 2.5, 2.5))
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
