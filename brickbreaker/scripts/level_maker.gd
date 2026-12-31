extends RefCounted
## Shuffles a stage's bricks into one of its hand-drawn blueprints, so a stage changes each run (rules L1 to L12).
## Everything is static, so any script can use it after preloading this file.
##
## A blueprint is a layout (see level.gd) with four more marks:
##   # = wall   f = wall under frost   ? = spot for a bomb or a coin   = = place for the rare ore
## The recipe is how many bombs and coins go into those marks. `ores` says the same of the medium and the rare ore,
## which change each run (see roll_ores in inventory.gd). The common ore fills the rest.
## How to draw a blueprint: LEVEL_GENERATION.md.

const COLUMNS := 12
const TRIES := 50
const TARGETS := ["X", "C"] # Only these go to the spots
const FROSTY := ["U"] # Frost only holds on these
const HITS := {"B": 1, "P": 2, "A": 3, "X": 1, "C": 1, "I": 1, "U": 2, "K": 1, "Z": 2}
const LOWEST := 176.0 # Bricks stay above this, so the player sees the ball return
const MAX_SOLIDS := 4
const HITS_SPREAD := 0.2 # How far the hits may be from the normal of the stage
const LEAST_CHANGE := 0.25 # Share of the cells that differ from each of the last two layouts

static var varied := true # The automatic checks turn this off, to know where each brick is
static var only := -1 # The test bot can ask for one blueprint

## Returns {"blueprint": its number, "layout": the text}, or an empty dictionary if no try passed the checks.
## `recent` has what this returned for the last layouts of the stage, newest last.
static func make(level: Node2D, recent: Array, rng: RandomNumberGenerator, ores: Dictionary) -> Dictionary:
	var recipe: Dictionary = level.recipe.merged(ores)
	var numbers := range(level.blueprints.size())
	if only >= 0:
		numbers = [only]
	elif recent and numbers.size() > 1:
		numbers.erase(recent[-1]["blueprint"])
	for attempt in TRIES:
		var number: int = numbers[rng.randi() % numbers.size()]
		var layout := fill(level.blueprints[number], recipe, level.common, rng, level.rare)
		if layout == "" or find_problems(layout, level, recipe):
			continue
		if recent.all(func(old): return get_difference(layout, old["layout"]) >= LEAST_CHANGE):
			return {"blueprint": number, "layout": layout}
	return {}

## The bricks of a layout or the marks of a blueprint, by place. A place counts half bricks from the left,
## because a sliding row can sit between two columns.
static func read(text: String) -> Dictionary:
	var cells := {}
	var rows := text.strip_edges().split("\n")
	for row in rows.size():
		var line := rows[row].strip_edges().trim_prefix("~")
		for column in line.length():
			if line[column] != ".":
				cells[Vector2i(column * 2 + COLUMNS - line.length(), row)] = line[column]
	return cells

static func fill(blueprint: String, recipe: Dictionary, common: String, rng: RandomNumberGenerator, rare := "") -> String:
	var marks := read(blueprint)
	var mirrored := marks.keys().all(func(place): return marks.has(_mirror(place)))
	var twin := func(place: Vector2i) -> Vector2i: return _mirror(place) if mirrored else place
	var bricks := {}
	for place in marks:
		if not marks[place] in ["#", "f", "?", "="]:
			bricks[place] = marks[place]
	var left := recipe.duplicate()

	# Bombs and coins, in pairs where the blueprint is mirrored
	var spots := marks.keys().filter(func(place): return marks[place] == "?")
	for letter in TARGETS:
		while left.get(letter, 0) > 0:
			var free := spots.filter(func(place): return not bricks.has(place) and (letter != "X" or _around(place, marks).size() >= 3))
			var pairs := free.filter(func(place): return twin.call(place) != place and twin.call(place) in free)
			if free.is_empty():
				return ""
			var chosen: Vector2i = _pick(free, rng)
			if left[letter] >= 2 and pairs:
				chosen = _pick(pairs, rng)
				bricks[twin.call(chosen)] = letter
				left[letter] -= 1
			bricks[chosen] = letter
			left[letter] -= 1
		left.erase(letter)

	# A spot left over inside a wall is wall. One that stands alone stays empty
	var wall := marks.keys().filter(func(place): return marks[place] in ["#", "f", "="])
	var others := marks.keys().filter(func(place): return marks[place] != "?")
	for place in spots:
		if not bricks.has(place) and _beside(place, others).size() >= 2:
			wall.append(place)

	# Rare ore goes to the places drawn for it
	var places := wall.filter(func(place): return marks[place] == "=")
	while places and left.get(rare, 0) > 0:
		var chosen: Vector2i = _pick(places, rng)
		var both := _get_both(chosen, twin.call(chosen), bricks)
		if both.size() > left[rare]:
			return ""
		for place in both:
			bricks[place] = rare
			places.erase(place)
		left[rare] -= both.size()

	# Then frost, because it does not hold on every brick
	for place in wall:
		if marks[place] != "f" or bricks.has(place):
			continue
		var both := _get_both(place, twin.call(place), bricks)
		var bag := []
		for letter in left:
			if letter in FROSTY and left[letter] >= both.size():
				for i in left[letter]:
					bag.append(letter)
		if bag.is_empty():
			return ""
		var letter: String = _pick(bag, rng)
		for other in both:
			bricks[other] = letter
			left[letter] -= 1

	# The rest of the ore grows from one brick to its neighbors, as veins
	var smallest := 4 if mirrored else 2 # Two bricks in each half
	for letter in left:
		while left[letter] > 0:
			var free := wall.filter(func(place): return not bricks.has(place))
			var size: int = _pick([smallest, 4, 8 if mirrored else 4], rng)
			if left[letter] - size < smallest:
				size = left[letter]
			var grown := 0
			var edge := [_pick(free, rng)] if free else []
			while edge and grown < size:
				var place: Vector2i = edge.pop_at(rng.randi() % edge.size())
				var both := _get_both(place, twin.call(place), bricks)
				if bricks.has(place) or grown + both.size() > size:
					continue
				for other in both:
					bricks[other] = letter
				grown += both.size()
				edge.append_array(_beside(place, free))
			if grown == 0:
				return ""
			left[letter] -= grown
	for place in wall:
		if not bricks.has(place):
			bricks[place] = common
	for place in bricks:
		if marks[place] == "f":
			bricks[place] = bricks[place].to_lower()

	var flipped := not mirrored and rng.randf() < 0.5 # A lopsided blueprint may face either way
	var rows := blueprint.strip_edges().split("\n")
	var lines := PackedStringArray()
	for row in rows.size():
		var length := rows[row].strip_edges().trim_prefix("~").length()
		var line := "~" if rows[row].strip_edges().begins_with("~") else ""
		for column in length:
			var place := Vector2i(column * 2 + COLUMNS - length, row)
			line += bricks.get(_mirror(place) if flipped else place, ".")
		lines.append(line)
	return "\n".join(lines)

## What breaks a rule in a layout. An empty list means that it is fair.
static func find_problems(layout: String, level: Node2D, recipe: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var bricks := read(layout)
	var rows := layout.strip_edges().split("\n")
	for letter in [level.medium, level.rare] + recipe.keys():
		if letter != "" and _count(bricks, letter) != recipe.get(letter, 0):
			problems.append("%d of %s" % [_count(bricks, letter), letter])
	var hits := count_hits(layout)
	var normal := count_hits(level.layout)
	if absf(hits - normal) > normal * HITS_SPREAD:
		problems.append("%d hits instead of %d" % [hits, normal])
	if level.top + (rows.size() - 1) * level.cell_size.y > LOWEST:
		problems.append("too low")
	if _count(bricks, "S") > MAX_SOLIDS:
		problems.append("too many solids")

	var still := {} # Bricks that do not slide
	for place in bricks:
		if not rows[place.y].strip_edges().begins_with("~"):
			still[place] = bricks[place]
	if not _has_way_up(still, rows.size()):
		problems.append("no way up")
	if not _can_break_all(still, rows.size()):
		problems.append("a brick is closed in")

	for place in bricks:
		var letter: String = bricks[place]
		if letter == "X":
			if _around(place, bricks).filter(func(other): return not bricks[other] in ["S", "X"]).size() < 3:
				problems.append("a lonely bomb")
			if _get_chain(place, bricks).size() * 3 > bricks.size():
				problems.append("a blast that is too big")
		elif letter in recipe and not "f" in "".join(level.blueprints) and not letter in TARGETS: # Frost already splits the ore
			if _beside(place, bricks.keys()).all(func(other): return bricks[other] != letter):
				problems.append("a lonely ore")
	return problems

static func count_hits(layout: String) -> int:
	var hits := 0
	var bricks := read(layout)
	for place in bricks:
		var letter: String = bricks[place]
		hits += HITS.get(letter.to_upper(), 0) + int(letter != letter.to_upper())
	return hits

## The share of the places with a brick, in either layout, that are not the same in both
static func get_difference(one: String, other: String) -> float:
	var first := read(one)
	var second := read(other)
	var places := first.merged(second)
	return places.keys().filter(func(place): return first.get(place) != second.get(place)).size() / float(places.size())

## A gap 2 bricks wide leads from below the bricks to above them. The ball goes through coins.
static func _has_way_up(bricks: Dictionary, rows: int) -> bool:
	var seen := {}
	var next := []
	for column in COLUMNS - 1:
		next.append(Vector2i(column * 2, rows))
	while next:
		var place: Vector2i = next.pop_back()
		if seen.has(place) or place.y > rows or place.x < 0 or place.x > COLUMNS * 2 - 4:
			continue
		if bricks.get(place, "C") != "C" or bricks.get(place + Vector2i(2, 0), "C") != "C":
			continue
		if place.y < 0:
			return true
		seen[place] = true
		next.append_array([place + Vector2i(0, -1), place + Vector2i(0, 1), place + Vector2i(-2, 0), place + Vector2i(2, 0)])
	return false

## The ball can get to every brick, breaking others on the way. Solids stop it, and plates stop it from below.
static func _can_break_all(bricks: Dictionary, rows: int) -> bool:
	var seen := {}
	var next := []
	for column in COLUMNS:
		next.append(Vector2i(column * 2, rows))
	while next:
		var place: Vector2i = next.pop_back()
		if seen.has(place):
			continue
		seen[place] = true
		for step in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-2, 0), Vector2i(2, 0)]:
			var to: Vector2i = place + step
			if to.y < -1 or to.y > rows or to.x < 0 or to.x > COLUMNS * 2 - 2:
				continue
			var letter: String = bricks.get(to, ".").to_upper()
			if letter != "S" and not (letter == "K" and step.y < 0):
				next.append(to)
	return bricks.keys().all(func(place): return bricks[place] == "S" or seen.has(place))

## Every brick that goes up with this bomb, through other bombs too
static func _get_chain(bomb: Vector2i, bricks: Dictionary) -> Dictionary:
	var chain := {bomb: true}
	var next := [bomb]
	while next:
		for place in _around(next.pop_back(), bricks):
			if not chain.has(place):
				chain[place] = true
				if bricks[place] == "X":
					next.append(place)
	return chain

## A brick and its twin in the other half, unless a bomb or a coin took the twin's place
static func _get_both(place: Vector2i, twin: Vector2i, bricks: Dictionary) -> Array:
	return [place] if twin == place or bricks.has(twin) else [place, twin]

static func _mirror(place: Vector2i) -> Vector2i:
	return Vector2i(COLUMNS * 2 - 2 - place.x, place.y)

static func _around(place: Vector2i, bricks: Dictionary) -> Array:
	return bricks.keys().filter(func(other): return other != place and absi(other.x - place.x) <= 2 and absi(other.y - place.y) <= 1)

static func _beside(place: Vector2i, places: Array) -> Array:
	return places.filter(func(other): return absi(other.x - place.x) + absi(other.y - place.y) * 2 == 2 and (other.x == place.x or other.y == place.y))

static func _count(bricks: Dictionary, letter: String) -> int:
	return bricks.values().filter(func(brick): return brick.to_upper() == letter).size()

static func _pick(from: Array, rng: RandomNumberGenerator) -> Variant:
	return from[rng.randi() % from.size()]
