extends Label
## A label that names buttons, such as "{accept}: select". See controls.gd for the names.

const Controls = preload("res://scripts/controls.gd")

@onready var _template := text

func _ready() -> void:
	add_to_group("hints")
	refresh_hints()

func refresh_hints() -> void:
	# Fingers need no words to find a button in a menu
	text = "" if Controls.kind == Controls.TOUCH and "{menu_" in _template else Controls.fill(_template)
