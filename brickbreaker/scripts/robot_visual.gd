extends Node2D
## Draws the robot from its equipped parts. Used in the game and on the robot screen.
## The armour is part of the body: the head, core and legs sheets have a column for each part and a row
## for each armour, in the order of RobotParts.PARTS. So a new armour is one more row in those three.

enum Mood { CALM, EFFORT, HURT, WORN_OUT, RAGE, WIN } # The frames of robot_eyes.png

const SHOULDER := Vector2(17, -26)
const HAND := Vector2(3, 13) # From the shoulder
const FIST := Rect2(32, 47, 32, 17) # The right hand in the arms sheet, drawn again over the weapon's handle
const COBALT_PLATING := 3 # Its place in RobotParts.PARTS
const BOB_TIME := 0.33 # Seconds per idle step

## Shows the weapon in the hand. In a stage it hides with the arms during a swing, which draws both.
@export var holds_weapon := false
## Lights the jets below the feet. Only in a stage, since there is no drop in the menus.
@export var flies := false

var mood := Mood.CALM:
	set(value):
		mood = value
		_eyes.frame = value

## -1 is left, as in the sheets, and 1 is right. The arms and the weapon never change sides (rule R15).
var facing := -1.0:
	set(value):
		facing = value
		for layer in _layers.values():
			layer.flip_h = value > 0.0

var _time := 0.0
var _coat_cracked := false # The cobalt plating without its frost has a row of its own, the last one

@onready var _layers := {"back": $Back, "legs": $Legs, "core": $Core, "head": $Head}
@onready var _eyes: Sprite2D = $Head/Eyes

func _ready() -> void:
	$Jets.visible = flies
	RobotParts.changed.connect(func(): refresh())
	refresh()

## The workshop passes the parts it is showing. Otherwise these are the equipped ones.
func refresh(parts: Dictionary = RobotParts.equipped) -> void:
	for slot in _layers:
		_layers[slot].frame_coords.x = parts[slot]
	var armour: int = parts["armour"]
	if _coat_cracked and armour == COBALT_PLATING:
		armour += 1
	for slot in ["legs", "core", "head"]:
		_layers[slot].frame_coords.y = armour
	# The weapon is in front of the arm and the armour, and only the fist closes over its handle
	$Held/Weapon.visible = holds_weapon
	$Held/Weapon.frame = parts["weapon"]
	$Held/Fist.visible = holds_weapon
	$Held/Fist.region_rect = Rect2(FIST.position + Vector2(64 * parts["arms"], 0), FIST.size)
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
	$Held/Fist.scale = Vector2.ONE * size
	$Held/Weapon.scale = Vector2.ONE * size
	$Held/Weapon.position = SHOULDER + HAND * size

## Colours the robot, but not its eyes. They are lights, and their colour shows the mood.
func set_tint(tint: Color) -> void:
	modulate = tint
	_eyes.modulate = Color(1.0 / tint.r, 1.0 / tint.g, 1.0 / tint.b)

func show_arms(shown: bool) -> void:
	$Arms.visible = shown
	$Held.visible = shown

func _process(delta: float) -> void:
	_time += delta
	var down := int(_time / BOB_TIME) % 2
	$Head.position.y = down * 2
	$Arms.position.y = down
	$Held.position.y = down
	$Core.position.y = down
