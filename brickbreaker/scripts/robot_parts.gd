extends Node
## The robot's equipment: which weapons, armour and parts exist, what they cost to craft,
## which are equipped, and the stats they add up to.
## Every part trades one stat for another. Only weapons wear out.

signal changed

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const Items = preload("res://scripts/items.gd")
const SAVE_PATH := "user://robot.cfg"
const MOVED_WEAPONS := {1: 3, 2: 2} # Places of the hammer and blade in saves from before the spiked bat
const SLOTS := ["weapon", "armour", "head", "arms", "legs", "core"]

## The robot's stats with only standard parts
const BASE := {
	"parry_window": 0.05, # Seconds
	"swing_boost": 1.5, # Ball speed multiplier
	"swing_reach": 1.0, # Multiplier
	"swing_cooldown": 0.5, # Seconds
	"max_speed": 320.0, # Pixels per second
	"acceleration": 1600.0,
	"charge_rate": 1.0, # Multiplier for everything that fills the special bar
	"special": "rage",
	"rage_balls": 5,
	"hearts": 2, # Hits the robot can take before it loses a life
	"weapon_damage": 1, # Damage of the ball after a swing
	"boss_damage": 1, # Multiplier against the boss after a swing
	"weapon_reach": 1.0, # Multiplies swing_reach
	"weapon_cooldown": 1.0, # Multiplies swing_cooldown
	"safe_time": 1.0, # Seconds after a hit when nothing can hurt the robot
	"junk_damage": 1, # Damage of boss junk sent back by a parry
	"radar": false, # Marks where the ball will land
	# Only skills change these (see skills.gd)
	"lives": 3, # Tries in each stage
	"safety_nets": 0, # Falling balls saved in each stage
	"dash": 0, # 1 if the robot can dash
	"special_time": 1.0, # Multiplies how long a special lasts
	"parry_damage": 1, # Damage a parry adds to the next hit
}

## Each item lists only the stats it changes. Its place in the list is also its sprite frame.
## The first item of each slot is free. `uses` is how many swings that hit a ball a weapon lasts,
## and `repair` is what it costs to make it like new.
##
## Each item answers one problem of the boss fight. The costs set the order: scrap comes from
## stage 1, crystal from stage 2 and brass from stage 3.
const PARTS := {
	"weapon": [
		{"name": "Starting bat", "info": "Fine for bricks\n- No bonus against the boss", "stats": {}},
		{"name": "Spiked bat", "info": "+ x3 damage to the boss\nA cheap first weapon",
			"stats": {"boss_damage": 3}, "uses": 50,
			"cost": {"scrap": 25, "gold": 20}, "repair": {"scrap": 8, "gold": 5}},
		{"name": "Long blade", "info": "+ x4 damage to the boss\n+ Wider swing, so the ball is easier to hit",
			"stats": {"boss_damage": 4, "weapon_reach": 1.35}, "uses": 50,
			"cost": {"scrap": 20, "crystal": 10, "gold": 35}, "repair": {"scrap": 8, "crystal": 3, "gold": 10}},
		{"name": "Heavy hammer", "info": "+ x6 damage to the boss, x2 to bricks\n- Slow again after a miss",
			"stats": {"weapon_damage": 2, "boss_damage": 3, "weapon_cooldown": 1.4}, "uses": 50,
			"cost": {"scrap": 20, "crystal": 10, "brass": 4, "gold": 50}, "repair": {"scrap": 8, "crystal": 4, "gold": 15}},
	],
	"armour": [
		{"name": "None", "info": "2 hearts", "stats": {}},
		{"name": "Scrap plating", "info": "+ 3 hearts\nCheap protection from the ball and the junk", "stats": {"hearts": 3},
			"cost": {"scrap": 25, "gold": 20}},
		{"name": "Brass plating", "info": "+ 4 hearts\n+ Safe for twice as long after a hit",
			"stats": {"hearts": 4, "safe_time": 2.0},
			"cost": {"scrap": 20, "crystal": 8, "brass": 5, "gold": 50}},
	],
	"head": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Focus visor", "info": "+ Easier to parry\n+ Junk sent back deals 5 damage to the boss",
			"stats": {"parry_window": 0.09, "junk_damage": 5},
			"cost": {"scrap": 10, "crystal": 8, "gold": 25}},
		{"name": "Radar helm", "info": "+ Shows where the ball will land",
			"stats": {"radar": true},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
	],
	"arms": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Long arms", "info": "+ Wider swing\n- Slower to swing again",
			"stats": {"swing_reach": 1.3, "swing_cooldown": 0.6},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
		{"name": "Quick arms", "info": "+ Swings again much sooner\n- Narrower swing",
			"stats": {"swing_reach": 0.85, "swing_cooldown": 0.3},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
	],
	"legs": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Wheels", "info": "+ Higher top speed, to reach far balls\n- Slower to start and turn",
			"stats": {"max_speed": 420.0, "acceleration": 1200.0},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
		{"name": "Treads", "info": "+ Starts and turns at once, to dodge junk\n- Lower top speed",
			"stats": {"max_speed": 285.0, "acceleration": 3200.0},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
	],
	"core": [
		{"name": "Rage core", "info": "Rage: throws 5 extra balls\nand nothing can hurt the robot", "stats": {}},
		{"name": "Pierce core", "info": "Pierce: ball smashes through bricks\n+ and deals double damage to the boss",
			"stats": {"special": "pierce"},
			"cost": {"scrap": 10, "crystal": 8, "brass": 3, "gold": 30}},
		{"name": "Turbo core", "info": "+ Bar fills faster\n- Rage throws only 3 balls",
			"stats": {"rage_balls": 3, "charge_rate": 1.5},
			"cost": {"scrap": 10, "crystal": 8, "brass": 3, "gold": 30}},
	],
}

var equipped := {"weapon": 0, "armour": 0, "head": 0, "arms": 0, "legs": 0, "core": 0}
var saving_enabled := true # The automatic checks turn this off to protect the player's robot

func _ready() -> void:
	Inventory.load_progress()
	Skills.load_progress()
	Items.load_progress()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		for slot in SLOTS:
			var index := int(file.get_value("equipped", slot, 0))
			if slot == "weapon" and not file.has_section_key("equipped", "version"):
				index = MOVED_WEAPONS.get(index, 0)
			index = clampi(index, 0, PARTS[slot].size() - 1)
			equipped[slot] = index if is_ready(slot, index) else 0

func get_part(slot: String) -> Dictionary:
	return PARTS[slot][equipped[slot]]

## The equipped parts set a stat, and the learned skills improve it.
func get_stat(stat: String) -> Variant:
	return Skills.improve(stat, _get_equipped_stat(stat))

func _get_equipped_stat(stat: String) -> Variant:
	for slot in SLOTS:
		var stats: Dictionary = get_part(slot)["stats"]
		if stats.has(stat):
			return stats[stat]
	return BASE[stat]

func equip(slot: String, index: int) -> void:
	equipped[slot] = index
	changed.emit()
	if saving_enabled:
		var file := ConfigFile.new()
		file.set_value("equipped", "version", 2)
		for each in SLOTS:
			file.set_value("equipped", each, equipped[each])
		file.save(SAVE_PATH)

# --- Crafting ---

func is_owned(slot: String, index: int) -> bool:
	return index == 0 or Inventory.crafted.has(_key(slot, index))

## Owned and not broken
func is_ready(slot: String, index: int) -> bool:
	return is_owned(slot, index) and get_uses(slot, index) != 0

## Uses left before the item breaks (0 = broken), or -1 if it never does
func get_uses(slot: String, index: int) -> int:
	return Inventory.crafted.get(_key(slot, index), -1)

func is_worn(slot: String, index: int) -> bool:
	return is_owned(slot, index) and get_uses(slot, index) < PARTS[slot][index].get("uses", -1)

## What the workshop asks for: the price of a new item, or of repairing a worn weapon.
## Empty if there is nothing to pay for.
func get_cost(slot: String, index: int) -> Dictionary:
	var part: Dictionary = PARTS[slot][index]
	if not is_owned(slot, index):
		return part["cost"]
	return part["repair"] if is_worn(slot, index) else {}

## Is there anything new the player can pay for right now?
func can_craft_new() -> bool:
	for slot in SLOTS:
		for index in PARTS[slot].size():
			if not is_owned(slot, index) and can_craft(slot, index):
				return true
	return false

## A new item can be crafted, and a worn weapon can be repaired.
func can_craft(slot: String, index: int) -> bool:
	var cost := get_cost(slot, index)
	return not cost.is_empty() and Inventory.can_afford(cost)

## Pays for an item or its repair, and equips it.
func craft(slot: String, index: int) -> bool:
	if not can_craft(slot, index):
		return false
	Inventory.pay(get_cost(slot, index))
	Inventory.crafted[_key(slot, index)] = PARTS[slot][index].get("uses", -1)
	Inventory.save_progress()
	equip(slot, index)
	return true

## Uses up one hit of the equipped weapon. Returns true if that broke it,
## which puts the starting bat in the robot's hands until the weapon is repaired.
func wear_weapon() -> bool:
	var key := _key("weapon", equipped["weapon"])
	if Inventory.crafted.get(key, -1) < 0:
		return false
	Inventory.crafted[key] -= 1
	if Inventory.crafted[key] > 0:
		return false
	equip("weapon", 0)
	return true

func _key(slot: String, index: int) -> String:
	return "%s/%d" % [slot, index]
