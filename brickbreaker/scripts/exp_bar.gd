extends ColorRect
## A bar that fills up on the way to the robot's next level.

const Skills = preload("res://scripts/skills.gd")

func _ready() -> void:
	color = Color("333d5c")

func _draw() -> void:
	draw_rect(Rect2(1, 1, roundf((size.x - 2.0) * Skills.progress()), size.y - 2.0), Color("5fd38d"))
