extends Sprite2D
## A drawn explosion: flash, burst, fireball and smoke. Nothing in it is see-through.
## Each sheet has one explosion in a row, and some have several rows, so that a chain of
## bombs does not repeat the same drawing.

const FRAMES := [2, 2, 3, 3, 4, 4, 5, 5, 4] # How long each drawing shows, in 60ths of a second
const SHEETS := [ # The largest radius each one is for, and its rows
	[30.0, 3, preload("res://assets/sprites/blast_small.png")],
	[60.0, 3, preload("res://assets/sprites/blast_large.png")],
	[INF, 1, preload("res://assets/sprites/blast_huge.png")],
]
const SPARK := preload("res://assets/sprites/spark.png")
const SPARK_COLORS := [Color("ffffff"), Color("ffcc5c"), Color("ff7828"), Color("c8431c")] # As it cools down

@export var sparks := 12

## The size of the damage does not depend on this. It only picks the drawing that fits.
func start(radius: float) -> void:
	var sheet: Array = SHEETS.filter(func(kind): return radius <= kind[0])[0]
	texture = sheet[2]
	hframes = FRAMES.size()
	vframes = sheet[1]
	position = position.round() # So its pixels stay on the screen's grid
	var row := randi() % vframes
	var tween := create_tween()
	for i in FRAMES.size():
		tween.tween_callback(set_frame.bind(row * hframes + i))
		tween.tween_interval(FRAMES[i] / 60.0)
	tween.tween_callback(queue_free)
	_throw_sparks(radius)

func _throw_sparks(radius: float) -> void:
	var particles := CPUParticles2D.new()
	particles.texture = SPARK
	particles.particle_flag_align_y = true
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = [0.0, 0.25, 0.5, 0.75]
	colors.colors = SPARK_COLORS
	particles.color_ramp = colors
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = sparks
	particles.lifetime = 0.45
	particles.lifetime_randomness = 0.4
	particles.spread = 180.0
	particles.gravity = Vector2(0, 200)
	particles.initial_velocity_min = radius * 2.5
	particles.initial_velocity_max = radius * 4.5
	add_child(particles)
	particles.emitting = true
