extends StaticBody2D
## The reward for clearing a stage. It drops into the empty stage and opens when the player
## hits the ball into it. A ball that was not hit since the chest appeared only knocks on it.

signal opened

const BALL_CLEARANCE := 55.0 # It never becomes solid on top of a ball

@export var drop_time := 0.5

var breakable := true # The ball treats it like a brick
var health := 1
var unlocked := false # Set once the player has hit the ball

var texture: Texture2D # A boss leaves its own chest, with the same three frames

var _landed := false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _rest := _sprite.position

func _ready() -> void:
	if texture:
		_sprite.texture = texture
	_sprite.position.y = _rest.y - 220.0
	var tween := create_tween()
	tween.tween_property(_sprite, "position:y", _rest.y, drop_time) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _landed = true)

func _physics_process(_delta: float) -> void:
	if not _landed or not _shape.disabled:
		return
	for ball in get_tree().get_nodes_in_group("ball"):
		if ball.global_position.distance_to(global_position) < BALL_CLEARANCE:
			return
	_shape.disabled = false

func hit(_damage := 1) -> void:
	if health == 0:
		return
	if not unlocked:
		Sfx.play("clank")
		_squash(Vector2(1.08, 0.92))
		return
	health = 0
	_sprite.frame = 1
	_squash(Vector2(1.35, 0.6))
	Sfx.play("chest_open", 0.0)
	opened.emit()

func show_empty() -> void:
	_sprite.frame = 2

func _squash(size: Vector2) -> void:
	_sprite.scale = size
	create_tween().tween_property(_sprite, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
