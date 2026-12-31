extends Node2D
## Draws the robot from its equipped parts. Used in the game and on the robot screen.

enum Mood { CALM, EFFORT, HURT, WORN_OUT, RAGE, WIN } # The frames of robot_eyes.png

const SHOULDER := Vector2(17, -26)
const HAND := Vector2(3, 13) # From the shoulder
const COBALT_PLATING := 3 # Its place in RobotParts.PARTS
## Where the eyes go on each head, from the robot's feet. A head's picture only has the dark screen,
## so a new head needs a screen of at least 11x4 pixels and a place here.
const EYE_SPOTS := [Vector2(-6, -42), Vector2(-6, -41), Vector2(-6, -41)]
const BOB_TIME := 0.33 # Seconds per idle step

## Shows the weapon in the hand. In a stage it hides with the arms during a swing, which draws both.
@export var holds_weapon := false

var mood := Mood.CALM:
	set(value):
		mood = value
		_eyes.frame = value

var _time := 0.0
var _coat_cracked := false # The cobalt plating without its frost has a picture of its own, the last one

@onready var _layers := {"back": $Back, "legs": $Legs, "core": $Core, "head": $Head, "armour": $Armour}
@onready var _eyes: Sprite2D = $Head/Eyes

func _ready() -> void:
	RobotParts.changed.connect(func(): refresh())
	refresh()

## The workshop passes the parts it is showing. Otherwise these are the equipped ones.
func refresh(parts: Dictionary = RobotParts.equipped) -> void:
	for slot in _layers:
		_layers[slot].frame = parts[slot]
	if _coat_cracked and parts["armour"] == COBALT_PLATING:
		$Armour.frame = COBALT_PLATING + 1
	_eyes.position = EYE_SPOTS[parts["head"]]
	$Arms/Weapon.visible = holds_weapon
	$Arms/Weapon.frame = parts["weapon"]
	# The arms sheet has a left and a right half for each part
	$Arms/Left.frame = parts["arms"] * 2
	$Arms/Right.frame = parts["arms"] * 2 + 1

func set_frost_coat(whole: bool) -> void:
	_coat_cracked = not whole
	refresh()

## Each arm grows from its own shoulder, so it stays attached to the body.
func set_arm_scale(size: float) -> void:
	$Arms/Left.scale = Vector2.ONE * size
	$Arms/Right.scale = Vector2.ONE * size
	$Arms/Weapon.scale = Vector2.ONE * size
	$Arms/Weapon.position = SHOULDER + HAND * size

## Colours the robot, but not its eyes. They are lights, and their colour shows the mood.
func set_tint(tint: Color) -> void:
	modulate = tint
	_eyes.modulate = Color(1.0 / tint.r, 1.0 / tint.g, 1.0 / tint.b)

func show_arms(shown: bool) -> void:
	$Arms.visible = shown

func _process(delta: float) -> void:
	_time += delta
	var down := int(_time / BOB_TIME) % 2
	$Head.position.y = down * 2
	$Arms.position.y = down
	$Core.position.y = down
	$Armour.position.y = down
