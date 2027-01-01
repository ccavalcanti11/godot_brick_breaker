extends RefCounted
## What the player owns: materials, gold, crafted equipment and which stages are cleared.
## Everything is static, so any script can use it after preloading this file.

const SAVE_PATH := "user://progress.cfg"
const WORLD_2_STAGE := 5 # The first stage of World 2, which opens after the boss

## In the order of the frames in materials.png
const MATERIALS := ["scrap", "crystal", "brass", "gold", "boss_part", "ice", "copper", "cobalt", "valve"]
const NAMES := {"scrap": "Scrap", "crystal": "Crystal", "brass": "Brass", "gold": "Gold", "boss_part": "Crusher jaw", "ice": "Ice", "copper": "Copper", "cobalt": "Cobalt", "valve": "Snake valve"}
## A material stays a secret until the first stage that gives it is open.
const FIRST_STAGES := {"ice": WORLD_2_STAGE, "copper": WORLD_2_STAGE, "cobalt": 6, "valve": 8}
## The stage where the player can first get each material, to say where to look for it
const FOUND_IN := {"scrap": 1, "gold": 1, "crystal": 1, "brass": 3, "boss_part": 4, "ice": WORLD_2_STAGE, "copper": WORLD_2_STAGE, "cobalt": 6, "valve": 8}
const BOSS_PARTS := ["boss_part", "valve"]
## The common, medium and rare ore of each world. No other world has them.
const ORES := [["scrap", "crystal", "brass"], ["ice", "copper", "cobalt"]]

## What the treasure chest of each stage holds, every time the stage is cleared
const CHESTS := {
	1: {"gold": 30, "scrap": 5},
	2: {"gold": 40, "crystal": 5},
	3: {"gold": 50, "brass": 3},
	4: {"gold": 100, "boss_part": 1},
	5: {"gold": 50, "ice": 5},
	6: {"gold": 60, "cobalt": 3},
	7: {"gold": 70, "ice": 5, "cobalt": 3},
	8: {"gold": 120, "valve": 1, "cobalt": 5},
}

static var amounts := {}
static var crafted := {} # "slot/index" of each crafted item ("weapon/1/2" is a second spiked bat), and the uses it has left (-1 = never breaks)
static var unlocked := {} # Everything the workshop can make by now (keys such as "weapon/2" and "ball/saw"), and whether the player has looked at it
static var stages_cleared := 0
static var layouts := {} # The last two layouts of each stage, newest last, so the next one is different
static var next_ores := {} # What the next run of a stage holds, so leaving before the launch does not roll again
static var dry_runs := {} # Runs of each stage in a row without its rare ore
static var met := {} # Small machines the player has met, so each one is explained once
static var saving_enabled := true # The automatic checks turn this off to protect the player's progress

static func amount(material: String) -> int:
	return amounts.get(material, 0)

## The materials to list in the menus
static func known_materials() -> Array:
	return MATERIALS.filter(func(material): return amount(material) > 0 or is_unlocked(FIRST_STAGES.get(material, 1)))

## Gear made from a material the player has not heard of yet stays hidden.
static func knows(cost: Dictionary) -> bool:
	var known := known_materials()
	return cost.keys().all(func(material): return material in known)

## The first one of a material unlocks what is made from it. `amounts` keeps a material after the last one is spent.
static func has_found(material: String) -> bool:
	return amounts.has(material)

## The materials of a price that the player has never had
static func missing_finds(cost: Dictionary) -> Array:
	return cost.keys().filter(func(material): return not has_found(material))

static func add(material: String, count: int) -> void:
	amounts[material] = amount(material) + count

static func add_all(loot: Dictionary) -> void:
	for material in loot:
		add(material, loot[material])

static func can_afford(cost: Dictionary) -> bool:
	return cost.keys().all(func(material): return amount(material) >= cost[material])

static func pay(cost: Dictionary) -> void:
	for material in cost:
		add(material, -cost[material])

## Marks a stage as cleared and returns what its chest held.
static func open_chest(stage: int) -> Dictionary:
	stages_cleared = maxi(stages_cleared, stage)
	var loot: Dictionary = CHESTS.get(stage, {})
	add_all(loot)
	return loot

## A stage teaches its lesson with the same layout until the first launch in it.
static func has_played(stage: int) -> bool:
	return layouts.has(stage) or stage <= stages_cleared

static func remember_layout(stage: int, blueprint: int, layout: String) -> void:
	layouts[stage] = (layouts.get(stage, []) + [{"blueprint": blueprint, "layout": layout}]).slice(-2)

## The three ores of the world a stage is in
static func get_ores(stage: int) -> Array:
	return ORES[1 if stage >= WORLD_2_STAGE else 0]

## A rare ore stays out of the earlier stages of its world until the stage that teaches it is open.
static func can_appear(material: String) -> bool:
	return is_unlocked(FOUND_IN[material])

## How much of each ore the next run of a stage has: letters and numbers, without the common one that fills the rest.
static func roll_ores(stage: int, level: Node2D, rng: RandomNumberGenerator) -> Dictionary:
	if not next_ores.has(stage):
		var has_rare: bool = level.rare != "" and can_appear(get_ores(stage)[2]) and rng.randf() < level.rare_chance * (dry_runs.get(stage, 0) + 1)
		next_ores[stage] = pick_ores(level, has_rare, rng)
	return next_ores[stage]

static func pick_ores(level: Node2D, has_rare: bool, rng: RandomNumberGenerator) -> Dictionary:
	var ores := {}
	var most: int = level.medium_count.y
	if has_rare:
		ores[level.rare] = _pick_even(level.rare_count.x, level.rare_count.y, rng)
		most -= ores[level.rare] / 2 # Some of the rare ore takes the place of the medium one
	if level.medium != "":
		ores[level.medium] = _pick_even(level.medium_count.x, maxi(most, level.medium_count.x), rng)
	return ores

static func _pick_even(least: int, most: int, rng: RandomNumberGenerator) -> int:
	return least + rng.randi_range(0, (most - least) / 2) * 2

## Rare ore is used up by the launch. A run without any only counts once it is over, so quitting it does not help.
static func use_ores(stage: int, rare: String, over: bool) -> void:
	if not next_ores.has(stage):
		return
	var has_rare: bool = next_ores[stage].has(rare)
	if has_rare or over:
		next_ores.erase(stage)
		dry_runs[stage] = 0 if has_rare or not can_appear(get_ores(stage)[2]) else dry_runs.get(stage, 0) + 1

static func is_unlocked(stage: int) -> bool:
	return stage <= stages_cleared + 1

static func clear() -> void:
	amounts = {}
	crafted = {}
	unlocked = {}
	stages_cleared = 0
	layouts = {}
	next_ores = {}
	dry_runs = {}
	met = {}

static func save_progress() -> void:
	if not saving_enabled:
		return
	var file := ConfigFile.new()
	file.set_value("progress", "version", 4)
	file.set_value("progress", "amounts", amounts)
	file.set_value("progress", "crafted", crafted)
	file.set_value("progress", "unlocked", unlocked)
	file.set_value("progress", "stages_cleared", stages_cleared)
	file.set_value("progress", "layouts", layouts)
	file.set_value("progress", "next_ores", next_ores)
	file.set_value("progress", "dry_runs", dry_runs)
	file.set_value("progress", "met", met)
	file.save(SAVE_PATH)

static func load_progress() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		amounts = file.get_value("progress", "amounts", {})
		crafted = file.get_value("progress", "crafted", {})
		unlocked = file.get_value("progress", "unlocked", {})
		stages_cleared = file.get_value("progress", "stages_cleared", 0)
		layouts = file.get_value("progress", "layouts", {})
		next_ores = file.get_value("progress", "next_ores", {})
		dry_runs = file.get_value("progress", "dry_runs", {})
		met = file.get_value("progress", "met", {})
		_convert(file.get_value("progress", "version", 1))

## Brings what an older save holds up to date.
static func _convert(version: int) -> void:
	if version < 2 and crafted.has("weapon/1"): # The spiked bat took the hammer's place
		crafted["weapon/3"] = crafted["weapon/1"]
		crafted.erase("weapon/1")
	if version < 3 and amounts.has("brass"): # Gearboxes always give brass now, so brass prices went up by about 1.6
		amounts["brass"] = ceili(amounts["brass"] * 8 / 5.0)
