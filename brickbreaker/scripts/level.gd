extends Node2D
## Builds a stage from text, one letter per brick. Edit `layout` in the Inspector.
## It is cleared once every brick and every small machine in it is broken.
## A stage with a Boss node is cleared by beating the boss instead of breaking every brick.
##   B = scrap   P = crystal   A = gears   X = bomb   C = coin   S = solid   I = ice
##   U = copper   K = cobalt, plated below   Z = freezer   . = empty
## A small letter is the same brick under frost, such as u for frosted copper.
## A row that starts with ~ slides from side to side.
## A stage with `blueprints` uses `layout` only the first time. After that level_maker.gd makes a new one for each run.

## `drop` is the material the brick gave, or empty if it gave none
signal brick_destroyed(points: int, at: Vector2, color: Color, drop: String, count: int)
signal frost_cracked(points: int, at: Vector2)
signal frost_melted(points: int, at: Vector2, delay: float)
signal frost_held(at: Vector2) # A ball that was not swung at bounced off frost
signal plate_held(at: Vector2) # A ball bounced off a steel plate
signal plate_cracked(at: Vector2)
signal refrozen(at: Vector2) # A freezer put the frost back on this brick
signal cleared
signal exploded(at: Vector2)
signal blast_over(at: Vector2) # Every brick in reach has been hit
signal last_bricks_reached
signal last_machines_left # The bricks are gone, but not the small machines
signal machine_arrived(machine: Node2D)
signal machine_broken(points: int, at: Vector2, drop: String, count: int, blast_radius: float)

const LEFT := 128.0 # Inner sides of the walls in LevelBoundaries.tscn
const RIGHT := 512.0
const WALL_GAP := 20.0 # A sliding row turns this far from a wall, so it never crushes the ball

const BRICKS := {
	"B": preload("res://scenes/Brick.tscn"),
	"P": preload("res://scenes/PurpleBrick.tscn"),
	"A": preload("res://scenes/ArmouredBrick.tscn"),
	"X": preload("res://scenes/BombBrick.tscn"),
	"C": preload("res://scenes/CoinBrick.tscn"),
	"S": preload("res://scenes/SolidBrick.tscn"),
	"I": preload("res://scenes/IceBrick.tscn"),
	"U": preload("res://scenes/CopperBrick.tscn"),
	"K": preload("res://scenes/CobaltBrick.tscn"),
	"Z": preload("res://scenes/FreezerBrick.tscn"),
}

## The small machines of World 1, one letter each: R = Riveter   T = Stamper   G = Grabber
const MACHINES := {
	"R": preload("res://scenes/machines/Riveter.tscn"),
	"T": preload("res://scenes/machines/Stamper.tscn"),
	"G": preload("res://scenes/machines/Grabber.tscn"),
}
const MOST_MACHINES := 3 # In the stage at once (rule E6)

@export var stage_name := ""
@export_multiline var layout := ""
@export_multiline var blueprints := PackedStringArray() # Shapes drawn by hand, with marks to fill. With `= []` the Godot editor and the Android app lose them
@export var recipe := {} # How many bombs and coins go into the marks, such as {"X": 3, "C": 4}
@export var common := "B" # The common ore of the world, which fills the rest
@export var medium := "" # The medium ore
@export var medium_count := Vector2i.ZERO # Fewest and most of it in a run. Use even numbers, for mirrored blueprints
@export var rare := "" # The rare ore, which is not in every run
@export var rare_count := Vector2i.ZERO # Fewest and most of it in a run that has it, in even numbers
@export_range(0.0, 1.0) var rare_chance := 0.0 # Chance of a run with it. It grows after each run without
@export var machine_waves := PackedStringArray() # Such as "10 RT": after 10 broken bricks, a Riveter and a Stamper come
@export var machine_gap := 0.3 # Seconds between the end of one machine's attack and the next warning
@export var cell_size := Vector2(32, 16)
@export var top := 56.0
@export var max_ball_speed := 440.0 # Lower where the bricks are close to the robot
@export var center_x := 320.0
@export var slide_speed := 40.0 # Pixels per second of the sliding rows
@export var blast_delay := 0.09 # Seconds before a bomb hurts its neighbors, so a chain can be seen
@export var last_bricks := 3 # With this many left, they glow and the bat aims for them

@export var freeze_warning := 1.0 # Seconds a freezer glows before it blows

var bricks_left := 0
var running := false # Freezers only count while the ball is in play
var frozen := false # During the Freeze special
var boss: Node2D
var blasting := false # While a blast is breaking bricks

var _sliding_rows: Array[Dictionary] = []
var _freezers := {} # Seconds until each one blows
var _broken := 0 # Bricks
var _is_cleared := false
var _waves_sent := 0
var _calm_left := 0.0 # Seconds without a new attack of a small machine

func _ready() -> void:
	boss = get_node_or_null("Boss")
	if boss:
		boss.defeated.connect(cleared.emit)
	var rows := layout.strip_edges().split("\n")
	var drawings := {} # Which drawing each brick got, by its place: a letter and a number
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(layout) # A stage always looks the same
	for row in rows.size():
		var line := rows[row].strip_edges()
		var slides := line.begins_with("~")
		line = line.trim_prefix("~")
		var sliding := []
		for column in line.length():
			var x := center_x + (column - (line.length() - 1) / 2.0) * cell_size.x
			var at := Vector2(x, top + row * cell_size.y)
			var letter := line[column].to_upper()
			if BRICKS.has(letter):
				var brick := _add_brick(BRICKS[letter], at)
				if letter != line[column]:
					brick.freeze()
				var options := range(brick.count_drawings()).filter(func(index): # Not the drawing of the brick to the left or above
					var drawing := [letter, index]
					return drawings.get(Vector2i(column - 1, row)) != drawing and drawings.get(Vector2i(column, row - 1)) != drawing)
				var chosen: int = options[rng.randi() % options.size()] if options else 0
				brick.set_drawing(chosen)
				drawings[Vector2i(column, row)] = [letter, chosen]
				if slides:
					sliding.append(brick)
		if slides:
			_sliding_rows.append({"bricks": sliding, "direction": 1.0 if _sliding_rows.size() % 2 == 0 else -1.0})

func _physics_process(delta: float) -> void:
	for row in _sliding_rows:
		_slide(row, delta)
	if running:
		_run_freezers(delta)
		_calm_left = maxf(_calm_left - delta, machine_gap if _is_attacked() else 0.0)
		_send_machines()
		_check_cleared() # A bomb can break the last one after the ball was lost

# --- Small machines ---

## Broken bricks bring them, never time (rule E4). A wave waits until there is room for all of it.
func _send_machines() -> void:
	if _waves_sent >= machine_waves.size() or bricks_left <= last_bricks:
		return
	var wave := machine_waves[_waves_sent].split(" ")
	if _broken < int(wave[0]) or get_tree().get_nodes_in_group("machine").size() + wave[1].length() > MOST_MACHINES:
		return
	_waves_sent += 1
	var robot: Node2D = get_tree().get_first_node_in_group("player")
	var side := 1.0 if robot.global_position.x < center_x else -1.0 # Away from the robot
	for letter in wave[1]:
		var machine: Node2D = MACHINES[letter].instantiate()
		machine.level = self
		machine.side = side
		side = -side
		machine.broken.connect(_on_machine_broken)
		add_child(machine)
		machine_arrived.emit(machine)

func _on_machine_broken(machine: Node2D) -> void:
	machine_broken.emit(machine.points, machine.global_position, machine.drop, machine.drop_count, machine.blast_radius)
	_check_cleared()

func _get_machines() -> Array:
	return get_tree().get_nodes_in_group("machine").filter(func(machine): return machine.health > 0)

## A stage is won when its bricks and every small machine in it are broken (rule E9).
func _check_cleared() -> void:
	if not boss and not _is_cleared and running and bricks_left == 0 and _get_machines().is_empty():
		_is_cleared = true
		cleared.emit()

## A shot that has passed the robot is over.
func _is_attacked() -> bool:
	var feet: float = get_tree().get_first_node_in_group("player").global_position.y
	return get_tree().get_nodes_in_group("machine").any(func(machine): return machine.is_attacking()) \
			or get_tree().get_nodes_in_group("junk").any(func(junk): return not junk.returned and junk.global_position.y < feet)

## One of them attacks at a time, and none right after a launch or a lost heart.
## The one that has waited longest goes first.
func may_attack(machine: Node2D) -> bool:
	return _calm_left <= 0.0 and not _is_attacked() and not get_tree().get_nodes_in_group("machine").any(
			func(other): return other._wait_left < machine._wait_left and other.wants_to_attack())

func keep_calm(seconds: float) -> void:
	_calm_left = maxf(_calm_left, seconds)

## After a lost ball nothing may still be on its way to the robot.
func stop_attacks() -> void:
	get_tree().call_group("machine", "calm_down")
	get_tree().call_group("junk", "queue_free")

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

## A freezer glows, and then puts the frost back on the bricks that touch it. It never brings back a brick.
func _run_freezers(delta: float) -> void:
	for freezer in _freezers.keys():
		if not is_instance_valid(freezer) or freezer.health <= 0:
			_freezers.erase(freezer)
			continue
		var before: float = _freezers[freezer]
		_freezers[freezer] -= delta
		if before > freeze_warning and _freezers[freezer] <= freeze_warning:
			freezer.show_charge(true)
		elif _freezers[freezer] <= 0.0:
			_freezers[freezer] = freezer.freeze_interval
			freezer.show_charge(false)
			_freeze_around(freezer)

func _freeze_around(freezer: Node2D) -> void:
	for brick in $Bricks.get_children():
		if _touches(brick.global_position - freezer.global_position) and brick.can_refreeze():
			brick.refreeze()
			refrozen.emit(brick.global_position)

func _touches(way: Vector2) -> bool:
	return absf(way.x) < cell_size.x * 1.6 and absf(way.y) < cell_size.y * 1.6

func _add_brick(scene: PackedScene, at: Vector2) -> Node2D:
	var brick := scene.instantiate()
	brick.position = at
	$Bricks.add_child(brick)
	if brick.breakable:
		bricks_left += 1
		brick.destroyed.connect(_on_brick_destroyed)
		brick.frost_cracked.connect(frost_cracked.emit)
		brick.frost_melted.connect(frost_melted.emit)
		brick.frost_held.connect(frost_held.emit)
		brick.plate_held.connect(plate_held.emit)
		brick.plate_cracked.connect(plate_cracked.emit)
	if brick.freeze_interval > 0.0:
		_freezers[brick] = brick.freeze_interval
	if brick.blast_damage > 0:
		brick.destroyed.connect(func(_points, place, _color, _drop, _count): _explode(place, brick.blast_damage))
	return brick

## A bomb hurts every brick that touches it. Another bomb among them carries the chain on.
func _explode(at: Vector2, damage: int) -> void:
	exploded.emit(at)
	var tween := create_tween()
	tween.tween_interval(blast_delay)
	tween.tween_callback(func():
		_blast_bricks(at, damage, _touches))

## An explosive ball hurts every brick whose middle is inside a circle.
func blast(at: Vector2, radius: float, damage: int) -> void:
	_blast_bricks(at, damage, func(distance): return distance.length() <= radius)

## The burst of a ball on fire hurts only the bricks around the one it hit, and no steel plate.
func burst(at: Vector2, radius: float, damage: int) -> void:
	_blast_bricks(at, damage, func(distance): return distance.length() > 1.0 and distance.length() <= radius, false)

func _blast_bricks(at: Vector2, damage: int, reaches: Callable, cracks_plates := true) -> void:
	blasting = true
	for brick in $Bricks.get_children():
		if brick.breakable and reaches.call((brick.global_position - at).abs()):
			brick.blast(damage, cracks_plates)
	for machine in get_tree().get_nodes_in_group("machine"):
		if reaches.call((machine.global_position - at).abs()):
			machine.hit(damage, false)
	blasting = false
	blast_over.emit(at)

## A thermal ball takes the frost off every brick whose middle is inside a circle. It breaks nothing.
## `seconds` is how long the heat wave takes to reach the edge of the circle.
func melt(at: Vector2, radius: float, seconds: float) -> void:
	blasting = true # So one number adds up all the frost
	for brick in $Bricks.get_children():
		var distance: float = brick.global_position.distance_to(at)
		if brick.frosted and distance <= radius:
			brick.melt_frost(distance / radius * seconds)
	blasting = false
	blast_over.emit(at)

## A saw ball cuts the bricks above, below and beside the one it hit, but not the diagonal ones.
## Returns where they are.
func saw(center: Node2D, damage: int) -> Array[Vector2]:
	var cut: Array[Vector2] = []
	for brick in $Bricks.get_children():
		var distance: Vector2 = (brick.global_position - center.global_position).abs() / cell_size
		if brick == center or not brick.breakable or brick.health <= 0 or maxf(distance.x, distance.y) > 1.1:
			continue
		if minf(distance.x, distance.y) < 0.6:
			cut.append(brick.global_position)
			brick.hit(damage)
	return cut

## Near the end of a stage, the direction to the brick or small machine closest to where a hit is going.
## Gives back the same direction while many bricks are left, or if none can be reached.
func aim_at_last_bricks(from: Vector2, direction: Vector2) -> Vector2:
	if boss or bricks_left > last_bricks:
		return direction
	var best := direction
	var smallest := INF
	for target in $Bricks.get_children() + _get_machines():
		var way: Vector2 = target.global_position - from
		if not target.breakable or target.health <= 0 or way.y >= 0.0:
			continue
		var ray := PhysicsRayQueryParameters2D.create(from, target.global_position, 2)
		var seen := get_world_2d().direct_space_state.intersect_ray(ray)
		if seen.get("collider") == target and absf(direction.angle_to(way)) < smallest:
			smallest = absf(direction.angle_to(way))
			best = way.normalized()
	return best

func _show_last_bricks() -> void:
	last_bricks_reached.emit()
	for freezer in _freezers:
		if is_instance_valid(freezer):
			freezer.show_charge(false)
	_freezers.clear()
	for brick in $Bricks.get_children():
		if brick.breakable and brick.health > 0:
			brick.strip() # Nothing protects the last bricks (rule S7)
			var glow := brick.create_tween().set_loops()
			glow.tween_property(brick, "modulate", Color(1.9, 1.9, 1.9), 0.3)
			glow.tween_property(brick, "modulate", Color.WHITE, 0.3)

func _on_brick_destroyed(points: int, at: Vector2, color: Color, drop: String, count: int) -> void:
	bricks_left -= 1
	_broken += 1
	brick_destroyed.emit(points, at, color, drop, count)
	if boss:
		return
	if bricks_left == 0:
		_check_cleared()
		if not _is_cleared and _get_machines():
			last_machines_left.emit()
	elif bricks_left == last_bricks:
		_show_last_bricks()

## Clears the way to the treasure chest.
func remove_bricks() -> void:
	for brick in $Bricks.get_children():
		brick.collision_layer = 0
		var tween := brick.create_tween()
		tween.tween_property(brick, "modulate:a", 0.0, 0.3)
		tween.tween_callback(brick.queue_free)
