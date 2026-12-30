extends AnimatableBody2D
## The Crusher. It slides along the top, and its fight has three phases:
##   1. It throws junk aimed at the robot.
##   2. It stops and slams its jaw into the floor below it (see boss_press.gd). Until the jaw is
##      back, the ball hurts it twice as much.
##   3. It throws two pieces of junk at once, and moves and throws faster.
## Attacks wait when they would land together with the ball.

signal defeated
signal health_changed(share: float) # From 1 to 0
signal phase_changed(phase: int)
signal slammed(at: Vector2)
signal blasted(at: Vector2, radius: float) # A part of it blows up as it dies
signal open_hit # The ball struck it while the jaw was out

const JunkScene = preload("res://scenes/BossJunk.tscn")
const JUNK_SPEED := 150.0 # As in BossJunk.tscn
const PressScene = preload("res://scenes/BossPress.tscn")
const MOUTH := Vector2(0, 98)
const MIDDLE := Vector2(0, 48)
const PIECE := 25 # Size of the squares it breaks into
const PHASE_ENDS := [0.6, 0.25, 0.0] # Share of the health where each phase ends
const SLAM_PHASE := 1
const ANGRY_PHASE := 2
const NO_JAW_FRAME := 2 # In the sprite, while the jaw is out
const BALL_TURNS_AT := 150.0 # About where a rising ball meets the bricks or the boss
const BAT_HEIGHT := 60.0 # Above the robot's feet, where it hits the ball

@export var max_health := 95
@export var speed := 45.0
@export var travel := 128.0 # How far it goes to each side of the middle
@export var attack_interval := 3.6 # Seconds
@export var warning_time := 0.7 # Seconds its eyes glow before the junk falls
@export var hit_safe_time := 0.35 # Stops a ball trapped above the bricks from ending the fight
@export var angry_factor := 1.5 # Moves this much faster in the last phase
@export var angry_attack_factor := 2.0 # Throws this much more often in the last phase
@export var slam_interval := 1.5 # Seconds from the end of a slam to the next warning
@export var open_damage := 2 # Multiplies the ball's damage while the jaw is out, which rewards a good dodge
@export var phase_pause := 1.0 # Seconds without attacks or damage between two phases
@export var death_blasts := 5 # Small blasts before it bursts
@export var death_freeze := 0.25 # Seconds it stands still and white before the last blast
@export var chest_texture: Texture2D # Each boss leaves a chest of its own
@export var ball_margin := 0.4 # An attack never lands this many seconds before or after the ball

var health := max_health
var active := false # Only acts while the ball is in play
var phase := 0

var _direction := 1.0
var _attack_in := 0.0
var _safe_time_left := 0.0
var _pause_left := 0.0
var _press: Area2D # The jaw while it slams

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _middle := position.x

func _ready() -> void:
	health = max_health
	_attack_in = attack_interval

func is_angry() -> bool:
	return phase == ANGRY_PHASE

## Is its jaw out?
func is_open() -> bool:
	return is_instance_valid(_press)

## Damage stops at the end of a phase, so no phase can be skipped.
## Returns false if the boss was still safe from the last hit. Returned junk always hurts
## and leaves no safe time, so it never takes away a hit from the ball.
func hit(damage := 1, from_ball := true) -> bool:
	if (from_ball and _safe_time_left > 0.0) or _pause_left > 0.0 or health <= 0:
		Sfx.play("clank")
		return false
	if from_ball:
		_safe_time_left = hit_safe_time
		if is_open():
			damage *= open_damage
			open_hit.emit()
	var phase_end := ceili(max_health * PHASE_ENDS[phase])
	health = maxi(phase_end, health - damage)
	health_changed.emit(float(health) / max_health)
	Sfx.play("boss_hit")
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(_sprite, "modulate", _color(), 0.2)
	if health == 0:
		active = false
		defeated.emit()
	elif health == phase_end:
		_start_next_phase()
	return true

## Everything stops for a moment, so the player can take a breath and see that the fight changes.
func _start_next_phase() -> void:
	phase += 1
	_pause_left = phase_pause
	_attack_in = slam_interval if phase == SLAM_PHASE else attack_interval / 2.0
	clear_junk()
	Sfx.play("rage", 0.0)
	var start := _sprite.position
	var tween := create_tween()
	for i in 10:
		tween.tween_property(_sprite, "position", start + Vector2(randf_range(-3, 3), randf_range(-2, 2)), phase_pause / 11.0)
	tween.tween_property(_sprite, "position", start, phase_pause / 11.0)
	phase_changed.emit(phase)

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

func _get_robot() -> Node2D:
	return get_tree().get_first_node_in_group("player")

## Will the ball come down to the bat at about the moment an attack lands, in seconds from now?
func is_ball_due(lands_in: float) -> bool:
	var bat_y := _get_robot().global_position.y - BAT_HEIGHT
	for ball in get_tree().get_nodes_in_group("ball"):
		if ball.is_rage_ball or not ball.launched:
			continue
		var way: float = bat_y - ball.global_position.y
		if ball.direction.y < 0.0: # It still has to go up and turn around
			way = maxf(ball.global_position.y - BALL_TURNS_AT, 0.0) + bat_y - minf(BALL_TURNS_AT, ball.global_position.y)
		var arrives_in: float = maxf(way, 0.0) / (absf(ball.direction.y) * ball.current_speed())
		return absf(arrives_in - lands_in) < ball_margin
	return false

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

func clear_junk() -> void:
	for junk in get_tree().get_nodes_in_group("junk"):
		junk.queue_free()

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

## `count` is for both layers together. The whole explosion stays below about 150 particles at once.
## Half of them fly behind the boss and its pieces, and half in front, where they are bigger.
func _throw_particles(at: Vector2, area: Vector2, count: int) -> void:
	for layer in [-1, 1]:
		var particles := _create_particles(at, area, count / 2)
		particles.z_index = layer
		particles.scale_amount_min = 3.0 if layer > 0 else 2.0
		particles.scale_amount_max = 6.0 if layer > 0 else 4.0
		get_parent().add_child(particles)
		particles.emitting = true

func _create_particles(at: Vector2, area: Vector2, count: int) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.add_to_group("boss_particles")
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = [0.0, 0.4, 0.75]
	colors.colors = [Color("b03060"), Color("ffcc5c"), Color("a8b2c6")] # Its body, its stripes and its steel
	particles.color_initial_ramp = colors
	particles.position = position + at
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = area
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = count
	particles.lifetime = 1.3
	particles.spread = 180.0
	particles.gravity = Vector2(0, 320)
	particles.initial_velocity_min = 60.0
	particles.initial_velocity_max = 300.0
	particles.finished.connect(particles.queue_free)
	return particles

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
