extends Node2D
## Builds a stage from text, one letter per brick. Edit `layout` in the Inspector.
## A stage with a Boss node is cleared by beating the boss instead of breaking every brick.
##   B = basic   P = purple   A = armoured   S = solid   . = empty

## `drop` is the material the brick gave, or empty if it gave none
signal brick_destroyed(points: int, at: Vector2, color: Color, drop: String)
signal cleared

const BALL_CLEARANCE := 40.0 # A brick is never rebuilt on top of a ball

const BRICKS := {
	"B": preload("res://scenes/Brick.tscn"),
	"P": preload("res://scenes/PurpleBrick.tscn"),
	"A": preload("res://scenes/ArmouredBrick.tscn"),
	"S": preload("res://scenes/SolidBrick.tscn"),
}

@export var stage_name := ""
@export_multiline var layout := ""
@export var cell_size := Vector2(32, 16)
@export var top := 48.0
@export var center_x := 320.0

var bricks_left := 0
var boss: Node2D

var _broken: Array[Dictionary] = [] # Bricks the boss can rebuild

func _ready() -> void:
	boss = get_node_or_null("Boss")
	if boss:
		boss.defeated.connect(cleared.emit)
		boss.rebuild.connect(_rebuild_bricks)
	var rows := layout.strip_edges().split("\n")
	for row in rows.size():
		var line := rows[row].strip_edges()
		for column in line.length():
			if BRICKS.has(line[column]):
				var x := center_x + (column - (line.length() - 1) / 2.0) * cell_size.x
				_add_brick(BRICKS[line[column]], Vector2(x, top + row * cell_size.y))

func _add_brick(scene: PackedScene, at: Vector2) -> Node2D:
	var brick := scene.instantiate()
	brick.position = at
	$Bricks.add_child(brick)
	if brick.breakable:
		bricks_left += 1
		brick.destroyed.connect(_on_brick_destroyed)
		brick.destroyed.connect(func(_points, _at, _color, _drop): _broken.append({"scene": scene, "at": at}))
	return brick

func _on_brick_destroyed(points: int, at: Vector2, color: Color, drop: String) -> void:
	bricks_left -= 1
	brick_destroyed.emit(points, at, color, drop)
	if bricks_left == 0 and boss == null:
		cleared.emit()

## Clears the way to the treasure chest.
func remove_bricks() -> void:
	for brick in $Bricks.get_children():
		brick.collision_layer = 0
		var tween := brick.create_tween()
		tween.tween_property(brick, "modulate:a", 0.0, 0.3)
		tween.tween_callback(brick.queue_free)

## The boss puts some broken bricks back as cover.
func _rebuild_bricks(count: int) -> void:
	_broken.shuffle()
	var balls := get_tree().get_nodes_in_group("ball")
	for slot in _broken.duplicate():
		if count == 0:
			return
		if balls.any(func(ball): return ball.global_position.distance_to(slot["at"]) < BALL_CLEARANCE):
			continue
		_broken.erase(slot)
		count -= 1
		var brick := _add_brick(slot["scene"], slot["at"])
		brick.modulate = Color(3, 3, 3, 0)
		create_tween().tween_property(brick, "modulate", Color.WHITE, 0.3)
