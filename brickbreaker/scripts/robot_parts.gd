extends Node
## The robot's equipment: which weapons, armour and parts exist, what they cost to craft,
## which are equipped, and the stats they add up to.
## Every part trades one stat for another. Only weapons wear out.

signal changed

const Inventory = preload("res://scripts/inventory.gd")
const SAVE_PATH := "user://robot.cfg"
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
	"swing_up": false, # Swinging without moving aims straight up
}

## Each item lists only the stats it changes. Its place in the list is also its sprite frame.
## The first item of each slot is free. `uses` is how many swings that hit a ball a weapon lasts.
const PARTS := {
	"weapon": [
		{"name": "Starting bat", "info": "Never breaks\n- No bonus against the boss", "stats": {}},
		{"name": "Heavy hammer", "info": "+ Ball deals 2 damage, x2 to the boss\n- Slower to swing again",
			"stats": {"weapon_damage": 2, "boss_damage": 2, "weapon_cooldown": 1.4}, "uses": 60,
			"cost": {"scrap": 30, "crystal": 12, "brass": 4, "gold": 60}},
		{"name": "Long blade", "info": "+ Wider swing, x3 damage to the boss\n+ Stand still to aim straight up\n- Wears out sooner",
			"stats": {"boss_damage": 3, "weapon_reach": 1.3, "swing_up": true}, "uses": 40,
			"cost": {"scrap": 30, "crystal": 8, "gold": 40}},
	],
	"armour": [
		{"name": "None", "info": "2 hearts", "stats": {}},
		{"name": "Scrap plating", "info": "3 hearts", "stats": {"hearts": 3},
			"cost": {"scrap": 30, "gold": 30}},
		{"name": "Brass plating", "info": "4 hearts", "stats": {"hearts": 4},
			"cost": {"scrap": 30, "crystal": 15, "brass": 8, "gold": 60}},
	],
	"head": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Focus visor", "info": "+ Longer parry window\n- Weaker swing boost",
			"stats": {"parry_window": 0.09, "swing_boost": 1.3},
			"cost": {"scrap": 20, "crystal": 8, "gold": 30}},
		{"name": "Brute helm", "info": "+ Stronger swing boost\n- Shorter parry window",
			"stats": {"parry_window": 0.03, "swing_boost": 1.75},
			"cost": {"scrap": 20, "crystal": 8, "gold": 30}},
	],
	"arms": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Long arms", "info": "+ Wider swing\n- Slower to swing again",
			"stats": {"swing_reach": 1.3, "swing_cooldown": 0.65},
			"cost": {"scrap": 20, "crystal": 8, "gold": 30}},
		{"name": "Quick arms", "info": "+ Swings again sooner\n- Narrower swing",
			"stats": {"swing_reach": 0.8, "swing_cooldown": 0.35},
			"cost": {"scrap": 20, "crystal": 8, "gold": 30}},
	],
	"legs": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Wheels", "info": "+ Higher top speed\n- Slower to start and turn",
			"stats": {"max_speed": 400.0, "acceleration": 900.0},
			"cost": {"scrap": 20, "crystal": 8, "gold": 30}},
		{"name": "Treads", "info": "+ Starts and turns at once\n- Lower top speed",
			"stats": {"max_speed": 270.0, "acceleration": 3200.0},
			"cost": {"scrap": 20, "crystal": 8, "gold": 30}},
	],
	"core": [
		{"name": "Rage core", "info": "Rage: throws 5 extra balls", "stats": {}},
		{"name": "Pierce core", "info": "Pierce: ball smashes through bricks\n- Bar fills slower",
			"stats": {"special": "pierce", "charge_rate": 0.8},
			"cost": {"scrap": 20, "crystal": 10, "brass": 3, "gold": 40}},
		{"name": "Turbo core", "info": "+ Bar fills faster\n- Rage throws only 3 balls",
			"stats": {"rage_balls": 3, "charge_rate": 1.5},
			"cost": {"scrap": 20, "crystal": 10, "brass": 3, "gold": 40}},
	],
}

var equipped := {"weapon": 0, "armour": 0, "head": 0, "arms": 0, "legs": 0, "core": 0}
var saving_enabled := true # The automatic checks turn this off to protect the player's robot

func _ready() -> void:
	Inventory.load_progress()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		for slot in SLOTS:
			var index := clampi(int(file.get_value("equipped", slot, 0)), 0, PARTS[slot].size() - 1)
			equipped[slot] = index if is_owned(slot, index) else 0

func get_part(slot: String) -> Dictionary:
	return PARTS[slot][equipped[slot]]

func get_stat(stat: String) -> Variant:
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
		for each in SLOTS:
			file.set_value("equipped", each, equipped[each])
		file.save(SAVE_PATH)

# --- Crafting ---

func is_owned(slot: String, index: int) -> bool:
	return index == 0 or Inventory.crafted.has(_key(slot, index))

## Uses left before the item breaks, or -1 if it never does
func get_uses(slot: String, index: int) -> int:
	return Inventory.crafted.get(_key(slot, index), -1)

## A new item can be crafted, and so can a fresh copy of a worn weapon.
func can_craft(slot: String, index: int) -> bool:
	var part: Dictionary = PARTS[slot][index]
	var worn: bool = get_uses(slot, index) < part.get("uses", -1)
	return index > 0 and (worn or not is_owned(slot, index)) and Inventory.can_afford(part["cost"])

## Pays for an item and equips it.
func craft(slot: String, index: int) -> bool:
	if not can_craft(slot, index):
		return false
	var part: Dictionary = PARTS[slot][index]
	Inventory.pay(part["cost"])
	Inventory.crafted[_key(slot, index)] = part.get("uses", -1)
	Inventory.save_progress()
	equip(slot, index)
	return true

## Uses up one hit of the equipped weapon. Returns true if that broke it,
## which puts the starting bat back in the robot's hands.
func wear_weapon() -> bool:
	var key := _key("weapon", equipped["weapon"])
	if Inventory.crafted.get(key, -1) < 0:
		return false
	Inventory.crafted[key] -= 1
	if Inventory.crafted[key] > 0:
		return false
	Inventory.crafted.erase(key)
	equip("weapon", 0)
	return true

func _key(slot: String, index: int) -> String:
	return "%s/%d" % [slot, index]
