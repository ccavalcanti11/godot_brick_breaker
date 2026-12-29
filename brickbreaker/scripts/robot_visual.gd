extends Node2D
## Draws the robot from its equipped parts. Used in the game and on the robot screen.

const BOB_TIME := 0.33 # Seconds per idle step

var _time := 0.0

@onready var _layers := {"legs": $Legs, "core": $Core, "head": $Head}

func _ready() -> void:
	RobotParts.changed.connect(refresh)
	refresh()

func refresh() -> void:
	for slot in _layers:
		_layers[slot].frame = RobotParts.equipped[slot]
	# The arms sheet has a left and a right half for each part
	$Arms/Left.frame = RobotParts.equipped["arms"] * 2
	$Arms/Right.frame = RobotParts.equipped["arms"] * 2 + 1

## Each arm grows from its own shoulder, so it stays attached to the body.
func set_arm_scale(size: float) -> void:
	$Arms/Left.scale = Vector2.ONE * size
	$Arms/Right.scale = Vector2.ONE * size

func show_arms(shown: bool) -> void:
	$Arms.visible = shown

func _process(delta: float) -> void:
	_time += delta
	var down := int(_time / BOB_TIME) % 2
	$Head.position.y = down * 2
	$Arms.position.y = down
	$Core.position.y = down
