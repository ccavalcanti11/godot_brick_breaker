extends Node2D
## Draws the robot from its equipped parts. Used in the game and on the robot screen.

const BOB_TIME := 0.33 # Seconds per idle step

var _time := 0.0

@onready var _layers := {"legs": $Legs, "arms": $Arms, "core": $Core, "head": $Head}

func _ready() -> void:
	RobotParts.changed.connect(refresh)
	refresh()

func refresh() -> void:
	for slot in _layers:
		_layers[slot].frame = RobotParts.equipped[slot]

func show_arms(shown: bool) -> void:
	$Arms.visible = shown

func _process(delta: float) -> void:
	_time += delta
	var down := int(_time / BOB_TIME) % 2
	$Head.position.y = down * 2
	$Arms.position.y = down
	$Core.position.y = down
