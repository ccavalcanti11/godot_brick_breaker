extends Node2D
## Runs one stage: launching, scoring, lives, the special bar and Rage.

enum State { READY, PLAYING, ENDED }

const BallScene = preload("res://scenes/Ball.tscn")
const PauseMenuScene = preload("res://scenes/PauseMenu.tscn")
const StageResultScene = preload("res://scenes/StageResult.tscn")

# Special bar, from 0 to 1
@export var block_charge := 0.05
@export var swing_charge := 0.10

# Rage attack
@export var rage_duration := 3.0
@export var rage_balls := 5

# Impact feel
@export var hitstop_duration := 0.08
@export var shake_decay := 15.0

var state := State.READY
var main_ball: CharacterBody2D
var level: Node2D
var stage_time := 0.0
var swings := 0
var blocks := 0

var _charge := 0.0
var _shake := 0.0

@onready var player = $Player
@onready var ball_container = $BallContainer
@onready var level_container = $LevelContainer
@onready var ui = $UI
@onready var camera = $Camera2D
@onready var special_bar = $Player/SpecialBar

func _ready() -> void:
	GameManager.lives_updated.connect(ui.update_lives)
	GameManager.score_updated.connect(ui.update_score)
	ui.update_lives(GameManager.current_lives)
	ui.update_score(GameManager.current_score)
	player.weapon_hit.connect(_on_weapon_hit)
	_load_level(GameManager.current_level)
	_give_ball()

func _load_level(level_number: int) -> void:
	level = load("res://scenes/levels/Level%s.tscn" % level_number).instantiate()
	level_container.add_child(level)
	level.brick_destroyed.connect(_on_brick_destroyed)
	level.cleared.connect(_end_stage.bind(true))
	level.get_node("LevelBoundaries/DeathZone").ball_lost.connect(_on_ball_lost)
	ui.show_stage(level_number, level.stage_name)

func _give_ball() -> void:
	main_ball = BallScene.instantiate()
	main_ball.position = player.get_ball_rest_position()
	main_ball.blocked.connect(_on_ball_blocked)
	ball_container.add_child(main_ball)
	state = State.READY
	player.can_swing = false
	ui.show_prompt("Press SPACE to launch\nMove: A / D or arrows     Swing: F     Rage: R when the bar is full")

func _physics_process(delta: float) -> void:
	if state == State.READY:
		main_ball.global_position = player.get_ball_rest_position()
		if Input.is_action_just_pressed("launch_ball"):
			state = State.PLAYING
			player.can_swing = true
			main_ball.launch(Vector2(player.velocity.x / player.max_speed * 0.5, -1.0))
			ui.show_prompt("")
	elif state == State.PLAYING:
		stage_time += delta
		if Input.is_action_just_pressed("special_attack") and _charge >= 1.0:
			_start_rage()

func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - shake_decay * delta)
	camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and state != State.ENDED:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		add_child(PauseMenuScene.instantiate())

# --- Ball events ---

func _on_ball_blocked() -> void:
	blocks += 1
	_add_charge(block_charge)

func _on_weapon_hit(ball: Node2D) -> void:
	if ball != main_ball: # Rage balls give no charge, or Rage would refill itself
		return
	swings += 1
	_add_charge(swing_charge)
	_shake = 3.0
	_hitstop()

func _on_ball_lost(ball: Node2D) -> void:
	ball.queue_free()
	if ball != main_ball or state != State.PLAYING:
		return
	GameManager.lose_life()
	Sfx.play("ball_lost")
	if GameManager.current_lives > 0:
		_give_ball.call_deferred()
	else:
		_end_stage(false)

func _on_brick_destroyed(points: int, at: Vector2, color: Color) -> void:
	GameManager.add_score(points)
	_shake = maxf(_shake, 1.0)
	_spawn_debris(at, color)
	_spawn_score_popup(at, points)

# --- Special bar and Rage ---

func _add_charge(amount: float) -> void:
	if player.raging or _charge >= 1.0:
		return
	_charge = minf(_charge + amount, 1.0)
	if _charge > 0.999: # Ten additions of 0.1 do not add up to exactly 1
		_charge = 1.0
		Sfx.play("special_ready", 0.0)
	special_bar.value = _charge

func _start_rage() -> void:
	_charge = 0.0
	player.set_raging(true)
	Sfx.play("rage", 0.0)
	_shake = 5.0
	var throw_gap := rage_duration / rage_balls
	for i in rage_balls:
		if state == State.ENDED:
			break
		_throw_rage_ball()
		special_bar.value = 1.0 - float(i + 1) / rage_balls
		# The second argument makes the timer wait while the game is paused
		await get_tree().create_timer(throw_gap, false, true).timeout
	player.set_raging(false)
	special_bar.value = _charge

func _throw_rage_ball() -> void:
	var ball := BallScene.instantiate()
	ball.position = player.get_ball_rest_position()
	ball_container.add_child(ball)
	ball.make_rage_ball()
	ball.launch(Vector2.UP.rotated(deg_to_rad(randf_range(-40.0, 40.0))))

# --- End of the stage ---

func _end_stage(won: bool) -> void:
	if state == State.ENDED:
		return
	state = State.ENDED
	ui.show_prompt("")
	Sfx.play("stage_clear" if won else "game_over", 0.0)
	for ball in ball_container.get_children():
		ball.queue_free()
	player.set_physics_process(false)
	var result := StageResultScene.instantiate()
	add_child(result)
	result.show_result(won, stage_time, swings, blocks)

# --- Impact effects ---

## A brief freeze that makes a swing feel heavy. It stops only the ball and the robot,
## so it can never interfere with the pause menu.
func _hitstop() -> void:
	var ball := main_ball
	ball.set_physics_process(false)
	player.set_physics_process(false)
	await get_tree().create_timer(hitstop_duration, false, true).timeout
	if is_instance_valid(ball):
		ball.set_physics_process(true)
	if state != State.ENDED:
		player.set_physics_process(true)

func _spawn_debris(at: Vector2, color: Color) -> void:
	var debris := CPUParticles2D.new()
	debris.position = at
	debris.color = color
	debris.one_shot = true
	debris.explosiveness = 1.0
	debris.amount = 10
	debris.lifetime = 0.5
	debris.spread = 180.0
	debris.gravity = Vector2(0, 500)
	debris.initial_velocity_min = 60.0
	debris.initial_velocity_max = 180.0
	debris.scale_amount_min = 3.0
	debris.scale_amount_max = 5.0
	debris.finished.connect(debris.queue_free)
	add_child(debris)
	debris.emitting = true

func _spawn_score_popup(at: Vector2, points: int) -> void:
	var popup := Label.new()
	popup.text = str(points)
	popup.position = at - Vector2(14, 12)
	add_child(popup)
	var tween := popup.create_tween().set_parallel()
	tween.tween_property(popup, "position:y", at.y - 40.0, 0.5)
	tween.tween_property(popup, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(popup.queue_free)
