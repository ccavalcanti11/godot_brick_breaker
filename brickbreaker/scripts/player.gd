extends CharacterBody2D
## The robot. It flies over an open drop, and moves only to the sides. Its speed, swing and parry come from the equipped parts (see robot_parts.gd).

signal weapon_hit(ball, parried: bool, powered: bool) # Emitted when the swing connects with a ball
signal launch_released(powered: bool, boost: float) # The button was let go while the ball waits on the robot
signal junk_hit(at: Vector2, parried: bool) # Emitted when the swing connects with boss junk
signal weapon_swapped
signal weapon_broke(weapon_name: String)
signal hearts_changed(hearts: int)
signal coat_cracked # The frost on the plating took a hit
signal broke_down # The last heart is gone

# Movement
@export var deceleration := 2100.0
@export var tilt_amount := 6.0 # Degrees the robot tilts when moving
@export var tilt_speed := 8.0
@export var hover_height := 1.5 # Pixels it floats up and down. Only the picture moves, never what gets hit.
@export var hover_time := 2.0 # Seconds for once up and down

# Dash, a skill
@export var dash_speed := 2.4 # Multiplies the top speed
@export var dash_time := 0.14 # Seconds
@export var dash_delay := 1.2 # Seconds before the next dash

# Swing
@export var weapon_size := Vector2(92, 46)
@export var hit_duration := 0.2 # Seconds the swing can hit the ball
@export var hit_recovery := 0.4 # Share of the delay between swings that is left after a swing hits something
@export var swing_angle := 28.0 # Degrees from vertical
@export var swing_angle_spread := 14.0 # How much the hit position changes the angle
@export var still_angle_spread := 35.0 # The same when standing still, where the middle goes straight up

# Holding the button winds the bat up and fills the strength bar. Letting go in the gold part gives a power hit,
# and after it a hit that is only a little faster than a tap.
@export var power_fill_time := 1.0 # Seconds for the bar to fill. Then it stays full.
@export var power_start := 0.56 # Where the gold part starts, as a share of the bar
@export var show_power_after := 0.1 # Seconds before the bar and the wound up bat show, so a tap shows neither
@export var launch_wait := 0.35 # Seconds before a new ball can be launched, so a late swing at a lost one does not do it

# Rage
@export var rage_scale := 1.35 # Size of the body
@export var rage_arm_scale := 2.0 # Size of the arms and bat, and the reach of the swing
@export var rage_speed := 1.15 # Movement speed multiplier
@export var rage_grow_time := 0.2
@export var rage_shrink_time := 0.5 # The arms shrink over the last moments of Rage

# Eyes
@export var effort_face_time := 0.25 # Seconds the effort shows after a swing or dash, since the arms cover the face during a swing
@export var hurt_face_time := 0.6 # Seconds the eyes stay crossed after a hit or a lost life

const RobotVisual := preload("res://scripts/robot_visual.gd")
const TRAIL_SHADER := preload("res://scripts/dash_trail.gdshader")
const TRAIL_LOOKS := [[Color("4cc9f0"), 3], [Color("0b7a9c"), 2], [Color("0b7a9c"), 1]] # Colour, and rows kept of every 4
const TRAIL_LOOK_TIME := 0.06 # Seconds each look shows
const TRAIL_GAP := 34.0 # Pixels between two copies
const BODY_RADIUS := 23.0
const BALL_RADIUS := 7.0
const BODY_HEIGHT := 52.0

var aim := 1.0 # -1 is up-left, 1 is up-right
var raging := false
var free_swings := false # Hitting the treasure chest does not wear the weapon
var hit_pitch := 1.0 # Hype makes each hit sound higher
var won := false # The stage is cleared, so the robot is happy
var _hover := 0.0 # Seconds
var _still := true # Not moving, so the swing aims by where the ball meets the bat
var locked := false # During the warning before a boss, when no button does anything
var can_swing := false # Off while the ball waits to be launched
var can_launch := false: # On while the ball waits on the robot
	set(value):
		can_launch = value
		stop_holding()
var max_speed: float = RobotParts.get_stat("max_speed")

var max_hearts: int = RobotParts.get_stat("hearts")
var hearts := max_hearts

var frost_coat := false: # On the cobalt plating. It takes the first hit of each life.
	set(value):
		frost_coat = value
		_visual.set_frost_coat(value)

var grip := 1.0 # Less in the cold, which ices the jets. Whatever does that sets it again in every frame.
var _acceleration: float = RobotParts.get_stat("acceleration")
var _hit_boost: float = RobotParts.get_stat("swing_boost")
var _hit_cooldown: float
var _reach: float
var _safe_time_left := 0.0
var _hurt_face_left := 0.0
var _effort_face_left := 0.0
var _parry_window: float = RobotParts.get_stat("parry_window")

var _can_dash: bool = RobotParts.get_stat("dash") > 0
var _dash_time_left := 0.0
var _dash_wait := 0.0
var _dash_direction := 1.0
var _last_copy_x := 0.0

var _holding := false # The button is down and the bat is wound up
var _held_time := 0.0 # Seconds the bar has been filling
var _press_age := INF # Seconds since the button went down
var _late_press := false # The button went down while a hit froze the robot
var _launch_wait_left := 0.0
var _powered := false # This swing is a power hit
var _swing_boost := 1.0 # Multiplies the speed of this swing's hit. More than 1 if the button was held past the gold.
var _something_near := false # A swing that starts now would hit something

var _hit_time_left := 0.0
var _cooldown_left := 0.0
var _size := 1.0
var _arm_scale := 1.0: # Changes gradually, and the reach always matches it
	set(value):
		_arm_scale = value
		_update_reach()
var _arm_tween: Tween
var _balls_hit: Array[Node2D] = [] # Balls and junk hit by this swing
var _wanted_weapon := -1 # The place of the weapon to swap to when the swing ends, or -1
var _swing_wore := false # This swing has already worn the weapon
var _last_places := {} # Where each ball and piece of junk was in the last frame, from the robot
var _time_in_reach := {} # Seconds each ball or piece of junk has been inside the swing area

@onready var _body: CollisionShape2D = $CollisionShape2D
@onready var _weapon_area: Area2D = $WeaponArea
@onready var _weapon_hitbox: CollisionShape2D = $WeaponArea/CollisionShape2D
@onready var _visual: Node2D = $RobotVisual
@onready var _jets: Node2D = $RobotVisual/Jets
@onready var _swing_effect: Node2D = $SwingEffect
@onready var _dash_mark: Node2D = $DashMark
@onready var _power_bar: Node2D = $PowerBar

func _ready() -> void:
	_body.shape = CapsuleShape2D.new()
	_weapon_hitbox.shape = RectangleShape2D.new()
	_swing_effect.finished.connect(func(): _visual.show_arms(not _swing_effect.winding))
	_visual.facing = aim
	_equip_weapon()
	_set_size(1.0)
	_dash_mark.visible = _can_dash

func _equip_weapon() -> void:
	_hit_cooldown = RobotParts.get_stat("swing_cooldown") * RobotParts.get_stat("weapon_cooldown")
	_reach = RobotParts.get_stat("swing_reach") * RobotParts.get_stat("weapon_reach")

## Swaps to the weapon a number of steps away. It is quick on purpose, since the ball never waits.
func swap_weapon(step: int) -> void:
	pick_weapon(RobotParts.get_next_place(RobotParts.in_hand if _wanted_weapon < 0 else _wanted_weapon, step))

## Swaps to the weapon in a place. During a swing it waits, so a swing always hits with the
## weapon it started with. The wait after a miss stays, so a swap cannot cut it short.
func pick_weapon(place: int) -> void:
	if place in RobotParts.get_usable_places():
		_wanted_weapon = place

func _swap_when_ready() -> void:
	if _wanted_weapon < 0 or _hit_time_left > 0.0:
		return
	var place := _wanted_weapon
	_wanted_weapon = -1
	if place == RobotParts.in_hand:
		return
	RobotParts.hold_weapon(place)
	_equip_weapon()
	_update_reach()
	weapon_swapped.emit()

func get_width() -> float:
	return BODY_RADIUS * 2.0 * _size

## Where the ball rests before launch
func get_ball_rest_position() -> Vector2:
	return global_position + Vector2(0, -BODY_HEIGHT * _size - 14.0)

## The ball or a boss attack struck the body. Rage makes the robot too strong to be hurt.
## Returns true if it cost a heart.
func take_hit() -> bool:
	if raging or _safe_time_left > 0.0 or hearts == 0:
		return false
	if frost_coat:
		frost_coat = false
		_safe_time_left = RobotParts.get_stat("safe_time")
		Sfx.play("frost_crack")
		coat_cracked.emit()
		return false
	hearts -= 1
	show_hurt()
	_safe_time_left = RobotParts.get_stat("safe_time")
	Sfx.play("robot_hit")
	hearts_changed.emit(hearts)
	if hearts == 0:
		broke_down.emit()
	return true

## Crosses the eyes for a moment. Losing the ball hurts too.
func show_hurt() -> void:
	_hurt_face_left = hurt_face_time

## A repair item. Returns false if there is nothing to repair.
func repair(count: int, safe_seconds := 0.0) -> bool:
	if hearts == 0 or hearts >= max_hearts:
		return false
	hearts = mini(hearts + count, max_hearts)
	_safe_time_left = maxf(_safe_time_left, safe_seconds)
	hearts_changed.emit(hearts)
	return true

func refill_hearts() -> void:
	frost_coat = RobotParts.get_stat("frost_coat")
	hearts = max_hearts
	hearts_changed.emit(hearts)

## `duration` is how long Rage will last, so the arms can shrink as it runs out.
func set_raging(active: bool, duration := 0.0) -> void:
	if active == raging:
		return
	raging = active
	max_speed = RobotParts.get_stat("max_speed") * (rage_speed if active else 1.0)
	if _arm_tween:
		_arm_tween.kill()
	_arm_tween = create_tween()
	if active:
		_arm_tween.tween_property(self, "_arm_scale", rage_arm_scale, rage_grow_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_arm_tween.tween_interval(maxf(0.0, duration - rage_grow_time - rage_shrink_time))
		_arm_tween.tween_property(self, "_arm_scale", 1.0, rage_shrink_time)
	else:
		_arm_tween.tween_property(self, "_arm_scale", 1.0, 0.1)
	_set_size(rage_scale if active else 1.0)
	var tint := Color(1.6, 0.8, 0.6) if active else Color.WHITE
	_visual.set_tint(tint)
	_swing_effect.arm_tint = tint

func _set_size(size: float) -> void:
	_size = size
	_body.shape.radius = BODY_RADIUS * size
	_body.shape.height = BODY_HEIGHT * size
	_body.position.y = -BODY_HEIGHT * size / 2.0
	_swing_effect.position.y = -BODY_HEIGHT * 0.7 * size
	_dash_mark.robot_scale = size
	_power_bar.robot_scale = size
	create_tween().tween_property(_visual, "scale", Vector2.ONE * size, 0.15)
	_update_reach()

## The swing area grows up and to the sides. Its lower edge stays at the robot's head.
func _update_reach() -> void:
	var area := Vector2(weapon_size.x * _reach, weapon_size.y) * _arm_scale
	_weapon_hitbox.shape.size = area
	_weapon_area.position.y = -39.0 * _size - area.y / 2.0
	_visual.set_arm_scale(_arm_scale / _size)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready(): # Letting go in the pause menu must not swing
		stop_holding()

func _process(delta: float) -> void:
	if not is_physics_processing() and Input.is_action_just_pressed("player_hit"):
		_late_press = true
	_hurt_face_left = maxf(0.0, _hurt_face_left - delta)
	_effort_face_left = maxf(0.0, _effort_face_left - delta)
	if _swing_effect.is_playing() or _swing_effect.winding or (_dash_time_left > 0.0 and is_physics_processing()): # The end of a stage can stop a dash halfway
		_effort_face_left = effort_face_time
	_visual.mood = _get_mood()

## What the eyes show. The first one that fits wins, so short moments come before lasting ones.
func _get_mood() -> int:
	if raging:
		return RobotVisual.Mood.RAGE
	if _hurt_face_left > 0.0:
		return RobotVisual.Mood.HURT
	if _effort_face_left > 0.0:
		return RobotVisual.Mood.EFFORT
	if won:
		return RobotVisual.Mood.WIN
	return RobotVisual.Mood.WORN_OUT if hearts <= 1 or GameManager.current_lives == 0 else RobotVisual.Mood.CALM

func _physics_process(delta: float) -> void:
	var input := 0.0 if locked else Input.get_axis("move_left", "move_right")
	var rate := _acceleration if input != 0.0 else deceleration
	velocity = Vector2(move_toward(velocity.x, input * max_speed, rate * grip * delta), 0.0)
	_jets.iced = grip < 1.0
	grip = 1.0
	_dash(input, delta)
	move_and_slide()

	if input != 0.0:
		aim = signf(input)
	if not _swing_effect.is_playing(): # A swing keeps its side to the end, and so does the robot
		_visual.facing = aim
	_still = input == 0.0
	var target_tilt := clampf(velocity.x / max_speed, -1.5, 1.5) * tilt_amount
	_visual.rotation_degrees = lerpf(_visual.rotation_degrees, target_tilt, tilt_speed * delta)

	_jets.lean = clampf(velocity.x / max_speed, -1.5, 1.5) * 7.0
	_hover += delta
	# The swing is drawn apart from the body, so the body waits for it in the middle
	var swinging: bool = _swing_effect.is_playing() or _swing_effect.winding
	_visual.position.y = 0.0 if swinging else roundf(sin(_hover / hover_time * TAU) * hover_height)

	_safe_time_left = maxf(0.0, _safe_time_left - delta)
	_visual.visible = fmod(_safe_time_left, 0.16) < 0.08 # Blinks while nothing can hurt it

	_track_balls_in_reach(delta)
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_swap_when_ready()
	_read_hit_button(delta)
	if _hit_time_left > 0.0:
		_hit_balls_in_reach()
		_hit_time_left -= delta
	_watch_balls(delta)

# --- Holding the button ---

## A press swings at once when that would hit something, so a tap is as quick as it can be and a
## parry stays exact. That also counts for something that comes near a moment after the press. Otherwise the robot winds up, and swings when the button is let go.
func _read_hit_button(delta: float) -> void:
	_launch_wait_left = maxf(0.0, _launch_wait_left - delta)
	var pressed := Input.is_action_just_pressed("player_hit") or (_late_press and Input.is_action_pressed("player_hit"))
	_late_press = false
	if locked:
		stop_holding()
		return
	_press_age = 0.0 if pressed else _press_age + delta
	var hits_now := _something_near or not _time_in_reach.is_empty()
	if (pressed or (_holding and _press_age < show_power_after)) and can_swing and _cooldown_left == 0.0 and hits_now:
		stop_holding()
		_start_swing(false, 1.0)
	elif pressed and (can_swing or (can_launch and _launch_wait_left == 0.0)):
		_holding = true
		_held_time = 0.0
	if _holding and not Input.is_action_pressed("player_hit"):
		_let_go()
	elif _holding and _cooldown_left == 0.0: # The bar waits until the bat is ready
		var was_strong := is_power_ready()
		_held_time += delta
		if is_power_ready() and not was_strong:
			Sfx.play("power_ready", 0.0)
	_show_hold()

func _let_go() -> void:
	var powered := is_power_ready()
	var boost: float = RobotParts.get_stat("overheld_boost") if is_past_power() else 1.0
	stop_holding()
	if can_launch:
		_play_swing()
		_cooldown_left = _hit_cooldown * hit_recovery
		launch_released.emit(powered, boost)
	elif can_swing and _cooldown_left == 0.0:
		_start_swing(powered, boost)

## After a lost ball
func delay_launch() -> void:
	_launch_wait_left = launch_wait

func stop_holding() -> void:
	_holding = false
	_held_time = 0.0
	if is_node_ready():
		_show_hold()

## How full the strength bar is, from 0 to 1. A full bar stays full.
func get_power_share() -> float:
	return minf(_held_time / power_fill_time, 1.0)

func is_power_ready() -> bool:
	return get_power_share() >= power_start and not is_past_power()

## Held for too long: the best moment is over
func is_past_power() -> bool:
	return get_power_share() > _get_power_end()

func _get_power_end() -> float:
	return power_start + RobotParts.get_stat("power_window")

func is_winding_up() -> bool:
	return _holding and _held_time > show_power_after

func _show_hold() -> void:
	var winding: bool = is_winding_up() and not _swing_effect.is_playing()
	if winding:
		_swing_effect.wind_up(aim, _get_swing_size(), _size, _arm_scale, is_power_ready())
		_visual.show_arms(false)
	elif _swing_effect.winding:
		_swing_effect.winding = false
		_visual.show_arms(true)
	_power_bar.gold_start = power_start
	_power_bar.gold_end = _get_power_end()
	_power_bar.value = get_power_share()
	_power_bar.visible = is_winding_up()

## From 0, just used, to 1, ready again
func get_dash_share() -> float:
	return 1.0 - _dash_wait / dash_delay

## A short burst to the side the robot is moving to. It ends at normal speed, so it is easy to stop.
func _dash(input: float, delta: float) -> void:
	_dash_wait = maxf(0.0, _dash_wait - delta)
	if _can_dash and input != 0.0 and _dash_wait == 0.0 and Input.is_action_just_pressed("dash"):
		_dash_time_left = dash_time
		_dash_wait = dash_delay
		_dash_direction = signf(input)
		_last_copy_x = INF
		Sfx.play("swing")
	_dash_mark.value = get_dash_share()
	if _dash_time_left <= 0.0:
		return
	_dash_time_left -= delta
	velocity.x = _dash_direction * max_speed * (dash_speed if _dash_time_left > 0.0 else 1.0)
	if absf(global_position.x - _last_copy_x) >= TRAIL_GAP:
		_last_copy_x = global_position.x
		_leave_trail()

## A copy of the robot in flat cyan behind a dash. It gets darker and breaks up into streaks,
## since nothing in the game fades by turning see-through.
func _leave_trail() -> void:
	var copy: Node2D = _visual.duplicate(0) # Only the picture, without its script
	copy.visible = true # The robot itself may be blinking
	copy.modulate = Color.WHITE
	copy.z_index = -1
	copy.add_to_group("dash_trail")
	copy.material = ShaderMaterial.new()
	copy.material.shader = TRAIL_SHADER
	for part in copy.find_children("*", "CanvasItem", true, false):
		part.use_parent_material = true
	get_parent().add_child(copy)
	copy.global_transform = _visual.global_transform
	var tween := copy.create_tween()
	for look in TRAIL_LOOKS:
		tween.tween_callback(func():
			copy.material.set_shader_parameter("tint", look[0])
			copy.material.set_shader_parameter("kept_rows", look[1]))
		tween.tween_interval(TRAIL_LOOK_TIME)
	tween.tween_callback(copy.queue_free)

func _track_balls_in_reach(delta: float) -> void:
	var now := {}
	for ball in _weapon_area.get_overlapping_bodies():
		if ball.is_in_group("ball") and ball.launched:
			now[ball] = _time_in_reach.get(ball, -delta) + delta
	for area in _weapon_area.get_overlapping_areas():
		if area.is_in_group("junk") and not area.returned:
			now[area] = _time_in_reach.get(area, -delta) + delta
	_time_in_reach = now

## Tells the swing what it is about to hit, so the bat arrives together with the ball.
## The robot counts as standing still here, so its own movement is part of the ball's.
func _watch_balls(delta: float) -> void:
	var places := {}
	var area := Rect2(_weapon_area.position - _weapon_hitbox.shape.size / 2.0, _weapon_hitbox.shape.size)
	var hit_frames := floori(hit_duration / delta)
	var soonest := floori(_hit_time_left / delta) if _balls_hit.is_empty() else 0
	_something_near = false
	var meeting := Vector2.INF
	for ball in get_tree().get_nodes_in_group("ball") + get_tree().get_nodes_in_group("junk"):
		var place: Vector2 = ball.global_position - global_position
		places[ball] = place
		var step: Vector2 = place - _last_places.get(ball, place)
		if step == Vector2.ZERO or ball.get("returned"):
			continue
		for i in range(1, hit_frames):
			var next := place + step * i
			if next.distance_to(next.clamp(area.position, area.end)) < BALL_RADIUS:
				_something_near = true
				if i < soonest:
					soonest = i
					meeting = next
				break
	_last_places = places
	if meeting != Vector2.INF:
		_swing_effect.meet(global_position + meeting, soonest * delta)

func _start_swing(powered: bool, boost: float) -> void:
	_powered = powered
	_swing_boost = boost
	_hit_time_left = hit_duration
	_cooldown_left = _hit_cooldown
	_balls_hit.clear()
	_swing_wore = false
	_play_swing()

func _play_swing() -> void:
	_swing_effect.play(aim, _get_swing_size(), hit_duration, _size, _arm_scale)
	_visual.show_arms(false) # The swing draws the arms holding the bat
	Sfx.play("swing")

func _get_swing_size() -> Vector2:
	return Vector2(_weapon_hitbox.shape.size.x, weapon_size.y * 1.2 * _arm_scale)

func _hit_balls_in_reach() -> void:
	var hit_ball := false
	var hits_before := _balls_hit.size()
	for ball in _time_in_reach:
		if ball in _balls_hit:
			continue
		_balls_hit.append(ball) # Each swing hits a ball once
		if ball.is_in_group("junk"):
			_hit_junk(ball)
			continue
		hit_ball = true
		var offset := clampf((ball.global_position.x - global_position.x) / (_weapon_hitbox.shape.size.x / 2.0), -1.0, 1.0)
		var angle := _get_swing_angle(offset)
		var parried := _is_parry(ball)
		_give_weapon_power(ball)
		ball.swing_hit(Vector2.UP.rotated(deg_to_rad(angle)), _hit_boost * _swing_boost, parried, _powered)
		_swing_effect.hit(ball.global_position, ball.get_hit_freeze(parried or _powered) if not ball.is_rage_ball else 0.0, parried)
		if _powered:
			_play_hit("power_hit")
		if parried or not _powered:
			_play_hit("parry" if parried else "swing_hit")
		weapon_hit.emit(ball, parried, _powered)
	_hit_machines()
	if _balls_hit.size() > hits_before: # Only a miss costs the full delay, so a fast ball can be returned
		_cooldown_left = minf(_cooldown_left, _hit_cooldown * hit_recovery)
	if hit_ball and not _swing_wore:
		_swing_wore = true
		_wear_weapon()

## The bat also breaks every small machine it reaches, which a bigger robot does from where it stands (rule E14).
func _hit_machines() -> void:
	for machine in _weapon_area.get_overlapping_bodies():
		if not machine.is_in_group("machine") or machine in _balls_hit or not machine.can_be_batted():
			continue
		_balls_hit.append(machine)
		_swing_effect.hit(machine.global_position, 0.0, false)
		junk_hit.emit(machine.global_position, false)
		machine.smash()

## What the weapon gives the ball. It lasts until the ball touches the body.
func _give_weapon_power(ball: Node2D) -> void:
	ball.swing_damage = RobotParts.get_stat("weapon_damage")
	ball.boss_damage = RobotParts.get_boss_damage()
	ball.machine_damage = RobotParts.get_stat("machine_damage")
	ball.brick_power = RobotParts.get_stat("brick_power")
	ball.melts_frost = RobotParts.get_stat("melts_frost")
	ball.smashes_ice = RobotParts.get_stat("smashes_ice")

## The launch is a hit with the weapon too, so it also wears it.
func launch_ball(ball: Node2D) -> void:
	_give_weapon_power(ball)
	_wear_weapon()

## A streak rises in small steps, so the usual change in pitch would hide it.
func _play_hit(sound: String) -> void:
	Sfx.play(sound, 0.06 if hit_pitch == 1.0 else 0.005, hit_pitch)

## The bat protects the robot from the boss. This does not wear the weapon.
func _hit_junk(junk: Node2D) -> void:
	var parried := _is_parry(junk)
	if junk.get("machine"): # The claws are a part of it, so this swing has hit it already
		_balls_hit.append(junk.machine)
	if parried:
		junk.send_back(RobotParts.get_stat("junk_damage"))
	else:
		junk.smash()
	_swing_effect.hit(junk.global_position, 0.0, parried)
	junk_hit.emit(junk.global_position, parried)

## Where a sniper shot goes: exactly along the aiming line, wherever the bat meets the ball.
func get_sniper_direction() -> Vector2:
	return Vector2.UP.rotated(deg_to_rad(_get_swing_angle(0.0)))

## `offset` is where the ball meets the bat, from -1 (left end) to 1 (right end).
## Moving aims to that side. Standing still sends the ball straight up from the middle,
## and squaring the offset makes that straight part of the bat wide.
func _get_swing_angle(offset: float) -> float:
	if _still:
		return offset * absf(offset) * still_angle_spread
	return aim * swing_angle + offset * swing_angle_spread

## A swing that hits something wears the weapon, however many balls it hit.
func _wear_weapon() -> void:
	if free_swings:
		return
	var weapon_name: String = RobotParts.get_part("weapon")["name"]
	if RobotParts.wear_weapon():
		_equip_weapon()
		_update_reach()
		weapon_broke.emit(weapon_name)

## A parry is a swing that starts at the moment a falling ball or piece of junk comes into reach:
## it must have just arrived, and the swing must have just started.
func _is_parry(ball: Node2D) -> bool:
	var margin := 0.001 # Keeps rounding from cutting off the last frame
	var swing_age := hit_duration - _hit_time_left
	return ball.direction.y > 0.0 and swing_age <= _parry_window + margin \
			and _time_in_reach[ball] <= _parry_window + margin
