extends StaticBody2D
## One piece of the Pipe Snake. The snake decides what a hit does.

const HEAD_AREA := Vector2(68, 42)
const BODY_AREA := Vector2(34, 32)
const BRICK_LAYER := 2

var boss: Node2D
var kind := "pipe" # Or head, freezer or tail
var drawing := 0 # Which of the pipes it is
var frosted := false
var plated := false
var plate_damage := 0 # Hits its plate has taken
var ice := 0 # Layers below, in the last phase
var glowing := false # The freezer is about to blow
var flash := 0.0 # Seconds it still shows white
var start := 0.0 # Where its back is along both rows

var _shapes: Array[CollisionShape2D] = [] # At a wall it is on both rows, so it needs two

func _ready() -> void:
	add_to_group("boss")
	collision_layer = BRICK_LAYER
	collision_mask = 0
	for i in 2:
		var shape := CollisionShape2D.new()
		if kind == "head": # Rounded, so it pushes the ball aside and never pins it to a wall
			shape.shape = CapsuleShape2D.new()
			shape.shape.radius = HEAD_AREA.y / 2.0
			shape.shape.height = HEAD_AREA.x
			shape.rotation = PI / 2.0
		else:
			shape.shape = RectangleShape2D.new()
			shape.shape.size = BODY_AREA
		add_child(shape)
		_shapes.append(shape)

func place(new_start: float) -> void:
	start = new_start
	var width: float = boss.HEAD_SIZE.x if kind == "head" else boss.BODY_SIZE.x
	var places: Array = boss.get_places(start, width)
	if places.is_empty(): # Still inside the first pipe
		_shapes[0].position = Vector2(boss.LEFT, boss.ROWS[0])
	for i in 2:
		_shapes[i].disabled = i >= places.size()
		if i < places.size():
			_shapes[i].position = Vector2(places[i]["x"] + width / 2.0, boss.ROWS[places[i]["row"]])

func get_middle() -> Vector2:
	return _shapes[0].position

func strike(ball: Node2D, normal: Vector2, damage: int) -> bool:
	return boss.strike(self, ball, normal, damage)
