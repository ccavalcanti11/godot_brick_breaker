extends Node2D
## What every boss shares: health in three phases, the pause between them, and waiting for the ball.
## The rest belongs to each boss, so no two of them feel like the same fight (rule X12).
## `boss.gd` is the Crusher and `pipe_snake.gd` the boss of the Cooling Plant.

signal arrived(at: Vector2) # It has come all the way out of hiding
signal defeated
signal health_changed(share: float) # From 1 to 0
signal phase_changed(phase: int)
signal blasted(at: Vector2, radius: float) # A part of it blows up

const PHASE_ENDS := [0.7, 0.35, 0.0] # Share of the health where each phase ends. The tougher phases are the longer ones.
const BALL_TURNS_AT := 150.0 # About where a rising ball meets the bricks or the boss
const BAT_HEIGHT := 60.0 # Above the robot's feet, where it hits the ball

@export var max_health := 95
@export var hit_safe_time := 0.35 # Stops a ball trapped above the bricks from ending the fight
@export var phase_pause := 1.0 # Seconds without attacks or damage between two phases
@export var death_freeze := 0.25 # Seconds it stands still and white before the last blast
@export var chest_kind := "crusher" # Each boss leaves a chest of its own (see KINDS in chest.gd)
@export var ball_margin := 0.4 # An attack never lands this many seconds before or after the ball
@export var look_time := 0.4 # Seconds it looks at the robot before a warning starts (rule X32)
@export var hurt_calm := 1.0 # Seconds without a new warning after the robot loses a heart (rule X35)
@export var launch_calm := 2.0 # The same after each launch

@onready var health := max_health
var active := false # Only acts while the ball is in play
var phase := 0

var _safe_time_left := 0.0
var _pause_left := 0.0
var _calm_left := 0.0

# --- Each boss fills these in ---

## What the screen says when a phase starts
func get_phase_text() -> String:
	return ""

## Before the first launch only a part of it shows (rule X15). Then it comes out, and acts once this is true.
func has_arrived() -> bool:
	return true

## A line under the controls before the launch
func get_hint() -> String:
	return ""

func get_particle_colors() -> Array:
	return ["ffffff", "a8b2c6", "6a7488"]

func _get_damage(damage: int) -> int:
	return damage

func _show_hit() -> void:
	pass

func _on_phase_started() -> void:
	pass

# --- Health and phases ---

## Damage stops at the end of a phase, so no phase can be skipped.
## Returns false if the boss was still safe from the last hit. Returned junk always hurts
## and leaves no safe time, so it never takes away a hit from the ball.
func hit(damage := 1, from_ball := true) -> bool:
	if (from_ball and _safe_time_left > 0.0) or _pause_left > 0.0 or health <= 0:
		Sfx.play("clank")
		return false
	if from_ball:
		_safe_time_left = hit_safe_time
		damage = _get_damage(damage)
	var phase_end := ceili(max_health * PHASE_ENDS[phase])
	health = maxi(phase_end, health - damage)
	health_changed.emit(float(health) / max_health)
	_show_hit()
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
	clear_junk()
	Sfx.play("rage", 0.0)
	_on_phase_started()
	phase_changed.emit(phase)

# --- The ball and the robot ---

## It gives the robot a moment. An attack that already warns goes on.
func keep_calm(seconds: float) -> void:
	_calm_left = maxf(_calm_left, seconds)

## `starts_in` is the time until the next warning. It is put off while the boss keeps calm.
func _put_off(starts_in: float) -> float:
	return maxf(starts_in, _calm_left) if starts_in > 0.0 else starts_in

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

# --- Clearing up ---

func clear_junk() -> void:
	for junk in get_tree().get_nodes_in_group("junk"):
		junk.queue_free()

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
	colors.colors = get_particle_colors().map(func(color): return Color(color))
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
