extends ColorRect
## The wave of hot air from the Heated bat and the Thermal ball. It rolls out to the edge of its reach, cools from
## gold to dark orange, and gets thinner until it is gone.

const WAVE := preload("res://scripts/heat_wave.gdshader")
const COLORS := [Color("fff0b0"), Color("ffcc5c"), Color("ff7828"), Color("c8431c")]
const BAND := 24.0

func start(at: Vector2, reach: float, seconds: float) -> void:
	size = Vector2.ONE * ceilf(reach + 1.0) * 2.0
	position = at.round() - size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = WAVE
	material.set_shader_parameter("size", size.x)
	_show(0.0, reach)
	var tween := create_tween()
	tween.tween_method(_show.bind(reach), 0.0, 1.0, seconds)
	tween.tween_method(func(band: float): material.set_shader_parameter("band", band), BAND, 0.0, 0.12)
	tween.tween_callback(queue_free)

func _show(progress: float, reach: float) -> void:
	var step := mini(int(progress * COLORS.size()), COLORS.size() - 1)
	material.set_shader_parameter("radius", reach * progress)
	material.set_shader_parameter("front", COLORS[step])
	material.set_shader_parameter("back", COLORS[mini(step + 1, COLORS.size() - 1)])
