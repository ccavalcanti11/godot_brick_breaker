extends Node2D
## Runs one stage: launching, scoring, lives, the special bar and special attacks.

enum State { READY, PLAYING, ENDED }

const Inventory = preload("res://scripts/inventory.gd")
const MaterialBar = preload("res://scripts/material_bar.gd")
const BallScene = preload("res://scenes/Ball.tscn")
const PauseMenuScene = preload("res://scenes/PauseMenu.tscn")
const StageResultScene = preload("res://scenes/StageResult.tscn")

# Special bar, from 0 to 1
@export var block_charge := 0.05
@export var swing_charge := 0.10
@export var parry_charge := 0.20

# Rage attack
@export var rage_duration := 3.0

# Pierce attack
@export var pierce_duration := 2.5

# Impact feel
@export var shake_decay := 15.0

var state := State.READY
var main_ball: CharacterBody2D
var level: Node2D
var stage_time := 0.0
var swings := 0
var parries := 0
var blocks := 0
var special_active := false
var found := {} # Materials picked up in this stage

var _charge := 0.0
var _life_lost := false
var _shake := 0.0
var _pierce_timer: Tween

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
	player.weapon_broke.connect(_on_weapon_broke)
	player.hearts_changed.connect(_on_hearts_changed)
	player.broke_down.connect(_lose_life)
	ui.update_hearts(player.hearts, player.max_hearts)
	ui.update_materials()
	ui.update_weapon()
	_load_level(GameManager.current_level)
	_give_ball()

func _exit_tree() -> void:
	Inventory.save_progress() # Materials are kept however the stage ends

func _load_level(level_number: int) -> void:
	level = load("res://scenes/levels/Level%s.tscn" % level_number).instantiate()
	level_container.add_child(level)
	level.brick_destroyed.connect(_on_brick_destroyed)
	level.cleared.connect(_end_stage.bind(true))
	level.get_node("LevelBoundaries/DeathZone").ball_lost.connect(_on_ball_lost)
	ui.show_stage(level.stage_name if level.boss else "Stage %d: %s" % [level_number, level.stage_name])
	ui.show_boss_health(1.0 if level.boss else -1.0)
	if level.boss:
		level.boss.health_changed.connect(_on_boss_hit)

func _give_ball() -> void:
	main_ball = BallScene.instantiate()
	main_ball.position = player.get_ball_rest_position()
	main_ball.blocked.connect(_on_ball_blocked)
	ball_container.add_child(main_ball)
	state = State.READY
	_life_lost = false
	player.can_swing = false
	player.refill_hearts()
	var special := String(RobotParts.get_stat("special")).capitalize()
	ui.show_prompt("Press SPACE to launch\nMove: A / D or arrows   Swing: F\n%s: R when the bar is full" % special)

func _physics_process(delta: float) -> void:
	if level.boss:
		level.boss.active = state == State.PLAYING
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
			_start_special()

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
	player.take_hit() # The body is not a paddle: only the bat is safe

func _on_weapon_hit(ball: Node2D, parried: bool) -> void:
	if ball != main_ball: # Rage balls give no charge, or Rage would refill itself
		return
	swings += 1
	if parried:
		parries += 1
		_spawn_popup(ball.global_position + Vector2(0, 16), "PARRY!", Color("ffe066"))
	ui.update_weapon.call_deferred() # After the hit has worn the weapon
	_add_charge(parry_charge if parried else swing_charge)
	_shake = 4.0 if parried else 2.0
	_hitstop(ball.get_hit_freeze(parried))

func _on_ball_lost(ball: Node2D) -> void:
	ball.queue_free()
	if ball == main_ball:
		_lose_life()

func _on_hearts_changed(hearts: int) -> void:
	ui.update_hearts(hearts, player.max_hearts)
	if hearts < player.max_hearts:
		_shake = 5.0

func _on_weapon_broke(weapon_name: String) -> void:
	_spawn_popup(player.global_position + Vector2(0, -70), "%s broke!" % weapon_name, Color("ff7a7a"), 1.2)

func _on_boss_hit(share: float) -> void:
	ui.show_boss_health(share)
	_shake = maxf(_shake, 3.0)

## The ball fell below the screen, or the robot ran out of hearts.
func _lose_life() -> void:
	if state != State.PLAYING or _life_lost:
		return
	_life_lost = true # Both can happen in the same frame
	_clear_balls()
	if level.boss:
		level.boss.clear_junk()
	_cancel_special()
	GameManager.lose_life()
	Sfx.play("ball_lost")
	if GameManager.current_lives > 0:
		_give_ball.call_deferred()
	else:
		_end_stage(false)

func _on_brick_destroyed(points: int, at: Vector2, color: Color, drops: Array) -> void:
	GameManager.add_score(points)
	_shake = maxf(_shake, 1.0)
	_spawn_debris(at, color)
	_spawn_popup(at, str(points), Color.WHITE)
	for i in drops.size():
		_pick_up(drops[i], at + Vector2((i - (drops.size() - 1) / 2.0) * 14.0, 0))

func _clear_balls() -> void:
	for ball in ball_container.get_children():
		ball.queue_free()

# --- Special bar and special attacks ---

func _add_charge(amount: float) -> void:
	if special_active or _charge >= 1.0:
		return
	_charge = minf(_charge + amount * RobotParts.get_stat("charge_rate"), 1.0)
	if _charge > 0.999: # Ten additions of 0.1 do not add up to exactly 1
		_charge = 1.0
		Sfx.play("special_ready", 0.0)
	special_bar.value = _charge

func _start_special() -> void:
	_charge = 0.0
	special_active = true
	if RobotParts.get_stat("special") == "pierce":
		await _pierce()
	else:
		await _rage()
	special_active = false
	special_bar.value = _charge

## Losing the main ball also ends the special attack.
func _cancel_special() -> void:
	if _pierce_timer:
		_pierce_timer.kill()
	special_active = false
	player.set_raging(false)
	special_bar.value = _charge

## The main ball smashes through bricks for a short time.
func _pierce() -> void:
	Sfx.play("rage", 0.0)
	_shake = 3.0
	var ball := main_ball
	ball.piercing = true
	_pierce_timer = create_tween()
	_pierce_timer.tween_property(special_bar, "value", 0.0, pierce_duration)
	await _pierce_timer.finished
	if is_instance_valid(ball):
		ball.piercing = false

## The robot grows and throws extra balls. Losing one costs no life.
func _rage() -> void:
	player.set_raging(true, rage_duration)
	Sfx.play("rage", 0.0)
	_shake = 4.0
	var rage_balls: int = RobotParts.get_stat("rage_balls")
	var ball_at_start := main_ball
	var throw_gap := rage_duration / rage_balls
	for i in rage_balls:
		if state != State.PLAYING or main_ball != ball_at_start:
			return # The main ball was lost or the stage ended
		_throw_rage_ball()
		special_bar.value = 1.0 - float(i + 1) / rage_balls
		# The second argument makes the timer wait while the game is paused
		await get_tree().create_timer(throw_gap, false, true).timeout
	player.set_raging(false)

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
	_clear_balls()
	_cancel_special()
	player.set_physics_process(false)
	player.get_node("RobotVisual").show() # It may have been blinking
	var chest: Dictionary = Inventory.open_chest(GameManager.current_level) if won else {}
	Inventory.save_progress()
	if won and level.boss:
		await level.boss.explode()
	var result := StageResultScene.instantiate()
	add_child(result)
	result.show_result(won, stage_time, swings, parries, found, chest)

# --- Impact effects ---

## A brief freeze that makes a swing feel heavy. It stops only the ball and the robot,
## so it can never interfere with the pause menu.
func _hitstop(seconds: float) -> void:
	var ball := main_ball
	ball.set_physics_process(false)
	player.set_physics_process(false)
	await get_tree().create_timer(seconds, false, true).timeout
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
	debris.gravity = Vector2(0, 300)
	debris.initial_velocity_min = 30.0
	debris.initial_velocity_max = 110.0
	debris.scale_amount_min = 2.0
	debris.scale_amount_max = 3.0
	debris.finished.connect(debris.queue_free)
	add_child(debris)
	debris.emitting = true

## The material counts at once. Its icon flies to the counter only for show.
func _pick_up(material: String, at: Vector2) -> void:
	Inventory.add(material, 1)
	found[material] = found.get(material, 0) + 1
	var icon := Sprite2D.new()
	icon.texture = MaterialBar.icon(material)
	icon.position = at
	icon.z_index = 5
	add_child(icon)
	var tween := icon.create_tween()
	tween.tween_property(icon, "position:y", at.y + 10.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon, "position", ui.get_material_position(material), 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		Sfx.play("pickup")
		ui.update_materials()
		icon.queue_free())

func _spawn_popup(at: Vector2, text: String, color: Color, seconds := 0.5) -> void:
	var popup := Label.new()
	popup.text = text
	popup.modulate = color
	popup.size.x = 160.0
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.position = at - Vector2(80, 6)
	add_child(popup)
	var tween := popup.create_tween().set_parallel()
	tween.tween_property(popup, "position:y", at.y - 26.0, seconds)
	tween.tween_property(popup, "modulate:a", 0.0, seconds)
	tween.chain().tween_callback(popup.queue_free)
