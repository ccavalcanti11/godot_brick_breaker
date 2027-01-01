extends StaticBody2D
## The reward for clearing a stage. Chains lower it into the empty stage, and it opens when the ball breaks its lock.
## The ball waits on the robot until then, so it is always the player who sends it.
## Every world and every boss has a chest of its own (rules G23 and G24).

signal landed # It reached the end of its chains, and still swings
signal struck # The ball broke the lock. Everything stands still until it opens.
signal opened

enum { CLOSED, RATTLE, STRUCK, OPENING, OPEN, EMPTY } # Its drawings
const KINDS := {
	"scrapyard": {"texture": preload("res://assets/sprites/chest_scrapyard.png"), "bits": preload("res://assets/sprites/chest_bits_scrapyard.png"), "lock": 0},
	"cooling_plant": {"texture": preload("res://assets/sprites/chest_cooling_plant.png"), "bits": preload("res://assets/sprites/chest_bits_cooling_plant.png"), "lock": 1},
	"crusher": {"texture": preload("res://assets/sprites/chest_crusher.png"), "bits": preload("res://assets/sprites/chest_bits_crusher.png"), "lock": 2},
	"pipe_snake": {"texture": preload("res://assets/sprites/chest_pipe_snake.png"), "bits": preload("res://assets/sprites/chest_bits_pipe_snake.png"), "lock": 3},
}
const WORLD_KINDS := ["scrapyard", "cooling_plant"] # In the order of the worlds
const Locks = preload("res://assets/sprites/chest_locks.png")
const LOCK_PLACE := Vector2(0, -4)
const BALL_CLEARANCE := 55.0 # It never becomes solid on top of a ball
const DROP_HEIGHT := 200.0
const RATTLES_ABOVE := -1.5 # The lid jumps while the chest is thrown up this far

# The chains, drawn from the ceiling to the eyes at its sides
const CEILING := 24.0 # On the screen
const EYES := [Vector2(-33, 3), Vector2(32, 3)]
const LINK := 5.0
const INK := Color("0c0810")
const STEEL := Color("a8b2c6")
const SHADE := Color("6a7488")

@export var drop_time := 0.34
@export var jiggle_time := 1.0 # Seconds it bounces and swings on its chains after it lands
@export var jiggle_depth := 13.0 # Pixels the first bounce goes down
@export var jiggle_sway := 6.0 # Pixels it swings to the sides
@export var struck_time := 0.12 # Seconds everything stands still when the lock breaks
@export var opening_time := 0.07 # Seconds the lid is half open

var kind := "scrapyard"
var breakable := true # The ball treats it like a brick
var health := 1

var _landed := false
var _motion: Tween
var _rattled := false
var _shift := Vector2.ZERO: # How far it is from its place, in whole pixels
	set(value):
		_shift = value.round()
		if is_node_ready():
			_sprite.position = _rest + _shift
			queue_redraw()

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _rest := _sprite.position

func _ready() -> void:
	_sprite.texture = KINDS[kind]["texture"]
	_shift = Vector2(0, -DROP_HEIGHT)
	_motion = create_tween()
	_motion.tween_property(self, "_shift", Vector2.ZERO, drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_motion.tween_callback(_land)

func _land() -> void:
	_landed = true
	Sfx.play("clank", 0.0, 0.55) # Low, because it is heavy
	_jiggle(1.0)
	landed.emit()

## Its weight pulls the chains down, they throw it back up, and it swings until it is calm. The metal never bends.
func _jiggle(strength: float) -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween()
	_motion.tween_method(_swing.bind(strength), 0.0, 1.0, jiggle_time)
	_motion.tween_callback(set.bind("_shift", Vector2.ZERO))

func _swing(time: float, strength: float) -> void:
	var calm := exp(-3.2 * time) * (1.0 - time) * strength
	_shift = Vector2(sin(time * TAU * 2.0) * jiggle_sway, sin(time * TAU * 3.0) * jiggle_depth) * calm
	if health == 0:
		return
	var rattles := _shift.y < RATTLES_ABOVE
	_sprite.frame = RATTLE if rattles else CLOSED
	if _rattled and not rattles: # The lid falls shut again
		Sfx.play("clank", 0.0, 0.8)
	_rattled = rattles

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
	health = 0
	_motion.kill()
	_shift = Vector2(0, -3)
	_sprite.frame = STRUCK
	Sfx.play("crack")
	struck.emit()
	await get_tree().create_timer(struck_time, false, true).timeout
	_sprite.frame = OPENING
	_jiggle(0.6)
	_throw_lock()
	Sfx.play("chest_open", 0.0)
	opened.emit()
	await get_tree().create_timer(opening_time, false, true).timeout
	if _sprite.frame == OPENING:
		_sprite.frame = OPEN

func is_open() -> bool:
	return _sprite.frame >= OPENING

func show_empty() -> void:
	_sprite.frame = EMPTY

func get_bits() -> Texture2D:
	return KINDS[kind]["bits"]

## The broken lock flies off in an arc and turns in quarters, so its pixels stay whole.
func _throw_lock() -> void:
	var lock := Sprite2D.new()
	lock.texture = Locks
	lock.hframes = KINDS.size()
	lock.frame = KINDS[kind]["lock"]
	lock.position = LOCK_PLACE
	add_child(lock)
	var side: float = [-1.0, 1.0].pick_random()
	var tween := lock.create_tween()
	tween.tween_method(func(time: float):
		lock.position = (LOCK_PLACE + Vector2(side * 150.0 * time, -190.0 * time + 430.0 * time * time)).round()
		lock.rotation = side * PI / 2.0 * floorf(time * 10.0), 0.0, 1.1, 1.1)
	tween.tween_callback(lock.queue_free)

func _draw() -> void:
	for eye in EYES:
		_draw_chain(Vector2(eye.x, CEILING - position.y), eye + _shift)

## Links seen from the front and from the side, in turns
func _draw_chain(top: Vector2, end: Vector2) -> void:
	var count := floori((end.y - top.y) / LINK)
	for index in count:
		var low := end.y - index * LINK
		var at := Vector2(roundf(lerpf(end.x, top.x, (end.y - low) / (end.y - top.y))), low - LINK)
		if index % 2 == 0:
			draw_rect(Rect2(at + Vector2(-3, -1), Vector2(6, LINK + 2)), INK)
			draw_rect(Rect2(at + Vector2(-2, 0), Vector2(4, LINK)), STEEL)
			draw_rect(Rect2(at + Vector2(-1, 1), Vector2(2, LINK - 2)), INK)
		else:
			draw_rect(Rect2(at + Vector2(-2, 0), Vector2(4, LINK)), INK)
			draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, LINK)), SHADE)
