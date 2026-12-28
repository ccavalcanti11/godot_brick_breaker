extends Node2D
## Builds a stage from text, one letter per brick. Edit `layout` in the Inspector.
##   B = basic   P = purple   A = armoured   S = solid   . = empty

signal brick_destroyed(points: int, at: Vector2, color: Color)
signal cleared

const BRICKS := {
	"B": preload("res://scenes/Brick.tscn"),
	"P": preload("res://scenes/PurpleBrick.tscn"),
	"A": preload("res://scenes/ArmouredBrick.tscn"),
	"S": preload("res://scenes/SolidBrick.tscn"),
}

@export var stage_name := ""
@export_multiline var layout := ""
@export var cell_size := Vector2(36, 20)
@export var top := 90.0
@export var center_x := 400.0

var bricks_left := 0

func _ready() -> void:
	var rows := layout.strip_edges().split("\n")
	for row in rows.size():
		var line := rows[row].strip_edges()
		for column in line.length():
			if BRICKS.has(line[column]):
				var x := center_x + (column - (line.length() - 1) / 2.0) * cell_size.x
				_add_brick(BRICKS[line[column]], Vector2(x, top + row * cell_size.y))

func _add_brick(scene: PackedScene, at: Vector2) -> void:
	var brick := scene.instantiate()
	brick.position = at
	$Bricks.add_child(brick)
	if brick.breakable:
		bricks_left += 1
		brick.destroyed.connect(_on_brick_destroyed)

func _on_brick_destroyed(points: int, at: Vector2, color: Color) -> void:
	bricks_left -= 1
	brick_destroyed.emit(points, at, color)
	if bricks_left == 0:
		cleared.emit()
