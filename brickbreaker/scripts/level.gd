extends Node2D
## Builds a stage from text, one letter per brick. Edit `layout` in the Inspector.
## A stage with a Boss node is cleared by beating the boss instead of breaking every brick.
##   B = basic   P = purple   A = armoured   X = bomb   C = coin   S = solid   . = empty
## A row that starts with ~ slides from side to side.

## `drop` is the material the brick gave, or empty if it gave none
signal brick_destroyed(points: int, at: Vector2, color: Color, drop: String, count: int)
signal cleared
signal exploded(at: Vector2)
signal last_bricks_reached

const LEFT := 128.0 # Inner sides of the walls in LevelBoundaries.tscn
const RIGHT := 512.0
const WALL_GAP := 20.0 # A sliding row turns this far from a wall, so it never crushes the ball
const BALL_CLEARANCE := 40.0 # A brick is never rebuilt on top of a ball

const BRICKS := {
	"B": preload("res://scenes/Brick.tscn"),
	"P": preload("res://scenes/PurpleBrick.tscn"),
	"A": preload("res://scenes/ArmouredBrick.tscn"),
	"X": preload("res://scenes/BombBrick.tscn"),
	"C": preload("res://scenes/CoinBrick.tscn"),
	"S": preload("res://scenes/SolidBrick.tscn"),
}

@export var stage_name := ""
@export_multiline var layout := ""
@export var cell_size := Vector2(32, 16)
@export var top := 56.0
@export var max_ball_speed := 440.0 # Lower where the bricks are close to the robot
@export var center_x := 320.0
@export var slide_speed := 40.0 # Pixels per second of the sliding rows
@export var blast_delay := 0.09 # Seconds before a bomb hurts its neighbors, so a chain can be seen
@export var last_bricks := 3 # With this many left, they glow and the bat aims for them

var bricks_left := 0
var boss: Node2D

var _broken: Array[Dictionary] = [] # Bricks the boss can rebuild
var _sliding_rows: Array[Dictionary] = []

func _ready() -> void:
	boss = get_node_or_null("Boss")
	if boss:
		boss.defeated.connect(cleared.emit)
		boss.rebuild.connect(_rebuild_bricks)
	var rows := layout.strip_edges().split("\n")
	for row in rows.size():
		var line := rows[row].strip_edges()
		var slides := line.begins_with("~")
		line = line.trim_prefix("~")
		var sliding := []
		for column in line.length():
			var x := center_x + (column - (line.length() - 1) / 2.0) * cell_size.x
			var at := Vector2(x, top + row * cell_size.y)
			if BRICKS.has(line[column]):
				var brick := _add_brick(BRICKS[line[column]], at)
				if slides:
					sliding.append(brick)
		if slides:
			_sliding_rows.append({"bricks": sliding, "direction": 1.0 if _sliding_rows.size() % 2 == 0 else -1.0})

func _physics_process(delta: float) -> void:
	for row in _sliding_rows:
		_slide(row, delta)

func _slide(row: Dictionary, delta: float) -> void:
	var bricks: Array = row["bricks"].filter(func(brick): return is_instance_valid(brick))
	row["bricks"] = bricks
	for brick in bricks: # The first one to reach a wall turns the whole row around
		if row["direction"] < 0.0 and brick.position.x - cell_size.x / 2.0 < LEFT + WALL_GAP:
			row["direction"] = 1.0
		elif row["direction"] > 0.0 and brick.position.x + cell_size.x / 2.0 > RIGHT - WALL_GAP:
			row["direction"] = -1.0
	for brick in bricks:
		brick.position.x += row["direction"] * slide_speed * delta

func _add_brick(scene: PackedScene, at: Vector2) -> Node2D:
	var brick := scene.instantiate()
	brick.position = at
	$Bricks.add_child(brick)
	if brick.breakable:
		bricks_left += 1
		brick.destroyed.connect(_on_brick_destroyed)
		if brick.drop != "gold": # Rebuilt coin blocks would give endless gold
			brick.destroyed.connect(func(_points, _at, _color, _drop, _count): _broken.append({"scene": scene, "at": at}))
	if brick.blast_damage > 0:
		brick.destroyed.connect(func(_points, place, _color, _drop, _count): _explode(place, brick.blast_damage))
	return brick

## A bomb hurts every brick that touches it. Another bomb among them carries the chain on.
func _explode(at: Vector2, damage: int) -> void:
	exploded.emit(at)
	var tween := create_tween()
	tween.tween_interval(blast_delay)
	tween.tween_callback(func():
		for brick in $Bricks.get_children():
			var distance: Vector2 = (brick.global_position - at).abs()
			if brick.breakable and distance.x < cell_size.x * 1.6 and distance.y < cell_size.y * 1.6:
				brick.hit(damage))

## Near the end of a stage, the direction to the brick closest to where a hit is going.
## Gives back the same direction while many bricks are left, or if none can be reached.
func aim_at_last_bricks(from: Vector2, direction: Vector2) -> Vector2:
	if boss or bricks_left > last_bricks:
		return direction
	var best := direction
	var smallest := INF
	for brick in $Bricks.get_children():
		var way: Vector2 = brick.global_position - from
		if not brick.breakable or brick.health <= 0 or way.y >= 0.0:
			continue
		var ray := PhysicsRayQueryParameters2D.create(from, brick.global_position, 2)
		var seen := get_world_2d().direct_space_state.intersect_ray(ray)
		if seen.get("collider") == brick and absf(direction.angle_to(way)) < smallest:
			smallest = absf(direction.angle_to(way))
			best = way.normalized()
	return best

func _show_last_bricks() -> void:
	last_bricks_reached.emit()
	for brick in $Bricks.get_children():
		if brick.breakable and brick.health > 0:
			var glow := brick.create_tween().set_loops()
			glow.tween_property(brick, "modulate", Color(1.9, 1.9, 1.9), 0.3)
			glow.tween_property(brick, "modulate", Color.WHITE, 0.3)

func _on_brick_destroyed(points: int, at: Vector2, color: Color, drop: String, count: int) -> void:
	bricks_left -= 1
	brick_destroyed.emit(points, at, color, drop, count)
	if boss:
		return
	if bricks_left == 0:
		cleared.emit()
	elif bricks_left == last_bricks:
		_show_last_bricks()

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
