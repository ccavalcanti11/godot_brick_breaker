extends Node2D
## The Heated bat gives off steam, and a stronger burst when it hits something. Its wire pulses, and its head glows after a hit.
## It works for any weapon that melts frost. It only reads where the weapon is, so the robot's drawings don't need it.

const PUFF := preload("res://assets/sprites/bat_steam.png")
const BURST := preload("res://assets/sprites/bat_steam_burst.png")
const PUFF_FRAMES := 5 # A puff grows and then breaks up, since nothing fades by turning see-through
const BURST_FRAMES := 6
const GLOW_SHADER := preload("res://scripts/heat_glow.gdshader")
const PULSE := [Color("ff7828"), Color("ffcc5c")] # The wire at rest
const HEAD := Vector2(8, -36) # The middle of the weapon's head, from the hand that holds it

@export var puffs := 10 # In the air at the same time
@export var puff_time := 0.8 # Seconds
@export var burst_puffs := 12
@export var parry_puffs := 18
@export var burst_time := 0.5
@export var glow_time := 0.35 # Seconds the head stays hot after a hit
@export var pulse_time := 0.5 # Seconds between two changes of the wire at rest

var hot := false: # The robot holds a weapon that melts frost
	set(value):
		if value == hot:
			return
		hot = value
		_steam.emitting = value
		for item in [_weapon, _swing]:
			item.material = _glow if value else null

var _steam: CPUParticles2D
var _glow := ShaderMaterial.new()
var _glow_left := 0.0
var _time := 0.0

@onready var _weapon: Node2D = $"../RobotVisual/Held/Weapon"
@onready var _swing: Node2D = $"../SwingEffect"

func _ready() -> void:
	z_index = -1 # Behind the robot and the ball
	_glow.shader = GLOW_SHADER
	_steam = _create(PUFF, PUFF_FRAMES, puffs, puff_time)
	_steam.emission_rect_extents = Vector2(5, 8)
	_steam.direction = Vector2.UP
	_steam.spread = 20.0
	_steam.initial_velocity_min = 22.0
	_steam.initial_velocity_max = 40.0
	get_parent().weapon_hit.connect(func(ball, parried, _powered): burst(ball.global_position, parried))
	get_parent().junk_hit.connect(burst)

func burst(at: Vector2, parried: bool) -> void:
	if not hot:
		return
	_glow_left = glow_time
	var cloud := _create(BURST, BURST_FRAMES, parry_puffs if parried else burst_puffs, burst_time)
	cloud.top_level = true # It stays where the hit was
	cloud.global_position = at
	cloud.one_shot = true
	cloud.explosiveness = 0.9
	cloud.emission_rect_extents = Vector2(10, 5)
	cloud.direction = Vector2.UP
	cloud.spread = 100.0
	cloud.initial_velocity_min = 50.0
	cloud.initial_velocity_max = 150.0 if parried else 120.0
	cloud.damping_min = 140.0
	cloud.damping_max = 180.0
	cloud.gravity = Vector2(0, -60)
	cloud.finished.connect(cloud.queue_free)
	cloud.emitting = true

func _process(delta: float) -> void:
	hot = RobotParts.get_stat("melts_frost")
	if not hot:
		return
	_steam.global_position = _swing.get_head_position() if _swing.is_playing() or _swing.winding else _weapon.to_global(HEAD)
	_time += delta
	_glow_left = maxf(0.0, _glow_left - delta)
	_glow.set_shader_parameter("struck", _glow_left > 0.0)
	_glow.set_shader_parameter("glow", PULSE[int(_time / pulse_time) % 2])

func _create(picture: Texture2D, frames: int, amount: int, seconds: float) -> CPUParticles2D:
	var steam := CPUParticles2D.new()
	steam.emitting = false
	steam.texture = picture
	steam.material = CanvasItemMaterial.new()
	steam.material.particles_animation = true
	steam.material.particles_anim_h_frames = frames
	steam.material.particles_anim_v_frames = 1
	steam.anim_speed_min = 1.0 # Plays the drawings once
	steam.anim_speed_max = 1.0
	steam.amount = amount
	steam.lifetime = seconds
	steam.gravity = Vector2.ZERO
	steam.local_coords = false # The steam stays behind when the bat moves
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	add_child(steam)
	return steam
