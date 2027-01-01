extends RefCounted
## Consumables: special balls and repairs. The player picks one of each before a stage,
## and only what they carry limits the use, so there is little reason to save them.
## A used item is gone, also when the stage is lost. The workshop makes new ones.
## Everything is static, so any script can use it after preloading this file.
## To add an item, add it to ITEMS. Its `frame` is its place in items.png,
## and for a ball also in special_balls.png, unless it has a `ball_frame`.

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const SHEET_PATH := "res://assets/sprites/items.png" # Loaded when needed: this file is read before new pictures are imported
const BALLS_PATH := "res://assets/sprites/special_balls.png" # As they look in play, with the pale rim of every ball
const SAVE_PATH := "user://items.cfg"
const ICON_SIZE := 16
const BALL_SIZE := 18
const SLOTS := ["ball", "repair"]

## `carry` is the most the player can own. `boss_damage` is added when the ball hits the boss.
## Stage 1 pays for the items with scrap and gold, and stage 2 for the ones with crystal.
## None costs brass, so an item never competes with the strongest gear for the rarest material.
##
## A ball starts out weak. `upgrade` is what changes once its skill is learned: the skill adds to the
## stat "<id>_ball" (see skills.gd). Before using an item, pass it through improve(), as get_selected() does.
const ITEMS := {
	"ball": [
		{"id": "explosive", "name": "Explosive ball", "frame": 0, "carry": 3, "color": "ff7828",
			"info": "Hits all around the first brick for 1\nCracks cobalt, best for thick walls\nHits a boss for 4 more",
			"hits": 1, "blast_damage": 1, "blast_radius": 40.0, "boss_damage": 4,
			"upgrade": {"info": "Hits a big circle for 2\nBreaks cobalt, best for thick walls\nHits a boss for 6 more",
				"blast_damage": 2, "blast_radius": 52.0, "boss_damage": 6},
			"cost": {"scrap": 6, "gold": 4}},
		{"id": "saw", "name": "Saw ball", "frame": 1, "carry": 3, "color": "dfe7f2",
			"info": "Cuts the bricks next to it, 2 times\nBest for loose rows\nHits a boss for 2 more each time",
			"hits": 2, "saw_damage": 1, "boss_damage": 2,
			"upgrade": {"info": "Cuts the bricks next to it, 4 times\nBest for loose rows\nHits a boss for 2 more each time",
				"hits": 4},
			"cost": {"scrap": 4, "crystal": 2, "gold": 4}},
		{"id": "sniper", "name": "Sniper ball", "frame": 2, "carry": 3, "color": "4cc9f0",
			"info": "A fast line shot, through 3 bricks\nBest for gear bricks\nHits a boss for 6 more",
			"hits": 1, "passes": 3, "boss_damage": 6,
			"upgrade": {"info": "A fast line shot, through every brick\nBest for gear bricks\nHits a boss for 10 more",
				"passes": 999, "boss_damage": 10},
			"cost": {"crystal": 4, "gold": 6}},
		{"id": "thermal", "name": "Thermal ball", "frame": 5, "ball_frame": 4, "carry": 3, "color": "ff7828",
			"info": "Melts the first brick and its sides\nBest for frozen walls\nHits a boss for 4 more",
			"hits": 1, "melt_radius": 34.0, "boss_damage": 4,
			"upgrade": {"info": "Melts frost far around the first hit\nBest for frozen walls\nHits a boss for 6 more",
				"melt_radius": 80.0, "melts_boss": true, "boss_damage": 6},
			"cost": {"ice": 6, "copper": 2, "gold": 4}},
	],
	"repair": [
		{"id": "patch", "name": "Patch kit", "frame": 3, "carry": 2, "color": "ff7a7a",
			"info": "Gives back 1 heart during a stage", "hearts": 1,
			"cost": {"scrap": 6, "gold": 4}},
		{"id": "overhaul", "name": "Overhaul kit", "frame": 4, "carry": 1, "color": "5fd38d",
			"info": "Gives back every heart\nNothing can hurt the robot for 2 seconds", "hearts": 99, "safe_time": 2.0,
			"cost": {"crystal": 6, "gold": 10}},
	],
}

## Items in the treasure chest of each stage, every time it is cleared
const GIFTS := {1: ["explosive", "patch"], 2: ["saw"], 3: ["sniper"], 4: ["overhaul"], 5: ["explosive"], 6: ["thermal"], 7: ["sniper", "patch"], 8: ["overhaul"]}

static var counts := {} # How many of each item the player owns, by id
static var selected := {"ball": 0, "repair": 0}
static var found := {} # The slots the player has ever had an item for. The others stay hidden in a stage.

# --- Looking things up ---

static func icon(frame: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = load(SHEET_PATH)
	texture.region = Rect2(frame * ICON_SIZE, 0, ICON_SIZE, ICON_SIZE)
	return texture

static func ball_texture(frame: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = load(BALLS_PATH)
	texture.region = Rect2(frame * BALL_SIZE, 0, BALL_SIZE, BALL_SIZE)
	return texture

static func get_selected(slot: String) -> Dictionary:
	return improve(ITEMS[slot][selected[slot]])

## The item as it is now, with its upgrade if the robot has learned it. An upgraded one has a + in its name.
static func improve(item: Dictionary) -> Dictionary:
	if not item.has("upgrade") or Skills.improve(item["id"] + "_ball", 0) == 0:
		return item
	var better := item.merged(item["upgrade"], true)
	better["name"] += "+"
	return better

## How many the player has
static func amount(id: String) -> int:
	return counts.get(id, 0)

static func has_any() -> bool:
	return SLOTS.any(func(slot): return amount(get_selected(slot)["id"]) > 0)

static func get_item(id: String) -> Dictionary:
	var place := _find(id)
	return ITEMS[place[0]][place[1]]

static func _find(id: String) -> Array: # [slot, index]
	for slot in SLOTS:
		for index in ITEMS[slot].size():
			if ITEMS[slot][index]["id"] == id:
				return [slot, index]
	return []

static func get_slot(id: String) -> String:
	return _find(id)[0]

# --- Getting items ---

static func select(slot: String, index: int) -> void:
	selected[slot] = index
	save_progress()

static func _add(slot: String, id: String) -> void:
	counts[id] = amount(id) + 1
	found[slot] = true

static func is_full(item: Dictionary) -> bool:
	return amount(item["id"]) >= item["carry"]

static func can_craft(item: Dictionary) -> bool:
	return not is_full(item) and Inventory.can_afford(item["cost"])

static func craft(item: Dictionary) -> bool:
	if not can_craft(item):
		return false
	Inventory.pay(item["cost"])
	Inventory.save_progress()
	_add(_find(item["id"])[0], item["id"])
	save_progress()
	return true

## The items of a stage's chest that the player has no room for. Ask before opening it.
static func find_full(stage: int) -> Array[Dictionary]:
	var full: Array[Dictionary] = []
	for id in GIFTS.get(stage, []):
		var place := _find(id)
		var item := improve(ITEMS[place[0]][place[1]])
		if is_full(item):
			full.append(item)
	return full

## Adds the items of a stage's chest and returns the ones there was room for.
static func open_chest(stage: int) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	for id in GIFTS.get(stage, []):
		var place := _find(id)
		var item := improve(ITEMS[place[0]][place[1]])
		if is_full(item):
			continue
		_add(place[0], id)
		got.append(item)
		if amount(get_selected(place[0])["id"]) == 0: # Ready for the next stage
			selected[place[0]] = place[1]
	save_progress()
	return got

# --- Using items ---

## Saved at once, so an item is gone for good however the stage ends.
static func use(id: String) -> void:
	counts[id] = amount(id) - 1
	save_progress()

# --- Saving ---

static func clear() -> void:
	counts = {}
	found = {}
	selected = {"ball": 0, "repair": 0}

static func save_progress() -> void:
	if not Inventory.saving_enabled:
		return
	var file := ConfigFile.new()
	file.set_value("items", "counts", counts)
	file.set_value("items", "selected", selected)
	file.set_value("items", "found", found)
	file.save(SAVE_PATH)

static func load_progress() -> void:
	clear()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	var saved: Dictionary = file.get_value("items", "counts", {})
	var chosen: Dictionary = file.get_value("items", "selected", {})
	found = file.get_value("items", "found", {})
	for slot in SLOTS:
		selected[slot] = clampi(int(chosen.get(slot, 0)), 0, ITEMS[slot].size() - 1)
		for item in ITEMS[slot]: # Skips items that no longer exist
			counts[item["id"]] = clampi(int(saved.get(item["id"], 0)), 0, item["carry"])
			if counts[item["id"]] > 0: # Saves from before `found` existed
				found[slot] = true
