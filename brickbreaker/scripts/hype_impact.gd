extends Sprite2D
## What a hit of the ball looks like while there is hype: a small flash at the place it hit, and sparks that fly off.
## Each level has a bigger one, and on fire it is a small explosion. Nothing in it is see-through.

const Blast = preload("res://scripts/blast.gd")
const FLASHES := preload("res://assets/sprites/hype_impact.png") # One row for Warm and one for Hot
const FRAMES := [2, 3, 3, 4] # How long each drawing shows, in 60ths of a second
const FIRE_RADIUS := 30.0 # Picks the smallest explosion of blast.gd. The Explosive ball has the next one.

## For each level: how many sparks, and how fast they fly
const SPARKS := [[0, 0.0], [5, 110.0], [10, 170.0], [16, 230.0]]

func start(level: int, at: Vector2, normal: Vector2) -> void:
	position = at.round() # So its pixels stay on the screen's grid
	if level < 3:
		texture = FLASHES
		hframes = FRAMES.size()
		vframes = 2
	else:
		var blast := Blast.new()
		blast.sparks = 1 # It has the ones below
		add_child(blast)
		blast.start(FIRE_RADIUS)
	_throw_sparks(SPARKS[level][0], SPARKS[level][1], normal)
	var tween := create_tween()
	if level < 3:
		for i in FRAMES.size():
			tween.tween_callback(set_frame.bind((level - 1) * hframes + i))
			tween.tween_interval(FRAMES[i] / 60.0)
		tween.tween_callback(set_texture.bind(null))
	tween.tween_interval(0.6) # The sparks are gone by then
	tween.tween_callback(queue_free)

## Away from what the ball hit
func _throw_sparks(amount: int, speed: float, normal: Vector2) -> void:
	var particles := CPUParticles2D.new()
	particles.texture = Blast.SPARK
	particles.particle_flag_align_y = true
	particles.color_ramp = Gradient.new()
	particles.color_ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	particles.color_ramp.offsets = [0.0, 0.25, 0.5, 0.75]
	particles.color_ramp.colors = Blast.SPARK_COLORS
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = 0.4
	particles.lifetime_randomness = 0.4
	particles.direction = normal
	particles.spread = 80.0
	particles.gravity = Vector2(0, 260)
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	add_child(particles)
	particles.emitting = true
