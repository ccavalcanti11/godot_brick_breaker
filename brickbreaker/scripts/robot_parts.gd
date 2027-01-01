extends Node
## The robot's equipment: which weapons, armour and parts exist, what they cost to craft,
## which are equipped, and the stats they add up to.
## Every part trades one stat for another. Only weapons wear out.
##
## The robot starts with one weapon slot. A skill and the weapon rack add one each, and then
## it carries several weapons and holds one of them. The player can own several of
## the same kind. Each is a key in Inventory.crafted with its own uses left: "weapon/1" is the
## first spiked bat, "weapon/1/2" the second. No key ("") is the starting bat, which is free.

signal changed

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const Items = preload("res://scripts/items.gd")
const SAVE_PATH := "user://robot.cfg"
const MOVED_WEAPONS := {1: 3, 2: 2} # Places of the hammer and blade in saves from before the spiked bat
const CARRIED_WEAPONS := 3 # The most slots there can be. With three, the previous and next buttons reach every weapon in one press
const MAX_COPIES := 3 # Of each kind of weapon
const SLOTS := ["weapon", "armour", "head", "arms", "legs", "core", "back"]

## The robot's stats with only standard parts
const BASE := {
	"parry_window": 0.05, # Seconds
	"swing_boost": 1.5, # Ball speed multiplier
	"power_window": 0.24, # Share of the strength bar that is gold, where letting go gives a power hit
	"power_boost": 1.35, # Multiplies the speed of a power hit
	"overheld_boost": 1.15, # The same when the button is held past the gold
	"power_damage": 1, # Damage a power hit adds to the next hit
	"swing_reach": 1.0, # Multiplier
	"swing_cooldown": 0.5, # Seconds
	"max_speed": 320.0, # Pixels per second
	"acceleration": 1600.0,
	"charge_rate": 1.0, # Multiplier for everything that fills the special bar
	"special": "rage",
	"rage_balls": 5,
	"hearts": 2, # Hits the robot can take before it loses a life
	"weapon_damage": 1, # Damage of the ball after a swing
	"boss_damage": 1, # Multiplier against the boss of the world the weapon comes from, after a swing
	"away_damage": 1, # The same against the bosses of other worlds (rule G10)
	"machine_damage": 0, # Extra damage to small machines after a swing, and when the bat itself hits one
	"home": 1, # The world a weapon comes from
	"brick_power": 0, # After a swing, the ball goes through bricks that need this much power or less (see brick.gd)
	"melts_frost": false, # After a swing, the ball cracks frost and still hits the brick below
	"smashes_ice": false, # After a swing, the ball hits a boss through its frost and breaks its thick ice in one go
	"weapon_reach": 1.0, # Multiplies swing_reach
	"weapon_cooldown": 1.0, # Multiplies swing_cooldown
	"safe_time": 1.0, # Seconds after a hit when nothing can hurt the robot
	"junk_damage": 1, # Damage of boss junk sent back by a parry
	"frost_coat": false, # The first hit of each life costs no heart
	"weapon_slots": 1, # Weapons the robot carries, up to CARRIED_WEAPONS
	"radar": false, # Marks where the ball will land
	# Only skills change these (see skills.gd)
	"lives": 3, # Tries in each stage
	"safety_nets": 0, # Falling balls saved in each stage
	"dash": 0, # 1 if the robot can dash
	"special_time": 1.0, # Multiplies how long a special lasts
	"parry_damage": 1, # Damage a parry adds to the next hit
	"explosive_ball": 0, # 1 if this special ball is upgraded (see items.gd)
	"saw_ball": 0,
	"sniper_ball": 0,
	"thermal_ball": 0,
}

## Each item lists only the stats it changes. Its place in the list is also its sprite frame.
## The first item of each slot is free. `uses` is how many swings that hit a ball a weapon lasts,
## and `repair` is what it costs to make it like new.
##
## Each item answers one problem of the boss fight. The costs set the order: scrap comes from
## stage 1, crystal from stage 2 and brass from stage 3. The boss part makes the Crusher's jaw into
## a weapon that does something no other one can.
const PARTS := {
	"weapon": [
		{"name": "Starting bat", "info": "Never breaks\n- No bonus against bosses", "stats": {}},
		{"name": "Spiked bat", "info": "+ Hits every boss x2\n+ Hits small machines x2\n+ Goes through scrap bricks",
			"stats": {"boss_damage": 2, "away_damage": 2, "machine_damage": 1, "brick_power": 1}, "uses": 50,
			"cost": {"scrap": 35, "gold": 25}, "repair": {"scrap": 8, "gold": 5}},
		{"name": "Long blade", "info": "+ Hits every boss x2\n+ Goes through scrap bricks\n+ Wider swing",
			"stats": {"boss_damage": 2, "away_damage": 2, "brick_power": 1, "weapon_reach": 1.35}, "uses": 50,
			"cost": {"scrap": 40, "crystal": 20, "gold": 50}, "repair": {"scrap": 8, "crystal": 3, "gold": 10}},
		{"name": "Heavy hammer", "info": "+ Hits every boss x6, even through frost\n+ Hits bricks x2, goes through scrap\n- Slow to swing again after a miss",
			"stats": {"weapon_damage": 2, "boss_damage": 3, "away_damage": 3, "brick_power": 1, "weapon_cooldown": 1.4, "smashes_ice": true}, "uses": 50,
			"cost": {"scrap": 50, "crystal": 30, "brass": 26, "gold": 100}, "repair": {"scrap": 8, "brass": 2, "gold": 15}},
		{"name": "Crusher maul", "info": "+ Goes through scrap and crystal bricks\n+ Hits every boss x4\n- Slow to swing again after a miss",
			"stats": {"boss_damage": 4, "away_damage": 4, "brick_power": 2, "weapon_cooldown": 1.4}, "uses": 50,
			"cost": {"boss_part": 1, "scrap": 40, "brass": 14, "gold": 60}, "repair": {"scrap": 8, "brass": 2, "gold": 15}},
		{"name": "Heated bat", "info": "+ Melts frost and hits the brick below\n+ Goes through scrap and ice bricks\n+ Hits the Pipe Snake x6, others x3",
			"stats": {"home": 2, "boss_damage": 6, "away_damage": 3, "brick_power": 1, "melts_frost": true}, "uses": 50,
			"cost": {"ice": 45, "copper": 10, "gold": 40}, "repair": {"ice": 12, "gold": 10}},
	],
	"armour": [
		{"name": "None", "info": "No protection, but 2 hearts", "stats": {}},
		{"name": "Scrap plating", "info": "+ 3 hearts instead of 2", "stats": {"hearts": 3},
			"cost": {"scrap": 35, "gold": 25}},
		{"name": "Brass plating", "info": "+ 4 hearts instead of 2\n+ Safe for twice as long after a hit",
			"stats": {"hearts": 4, "safe_time": 2.0},
			"cost": {"scrap": 50, "crystal": 26, "brass": 20, "gold": 90}},
		{"name": "Cobalt plating", "info": "+ 4 hearts instead of 2\n+ Frost takes the first hit of each life",
			"stats": {"hearts": 4, "frost_coat": true},
			"cost": {"ice": 40, "cobalt": 8, "gold": 60}},
	],
	"head": [
		{"name": "Standard", "info": "No bonus and no downside", "stats": {}},
		{"name": "Focus visor", "info": "+ Easier to parry\n+ Junk sent back hurts the boss x5",
			"stats": {"parry_window": 0.09, "junk_damage": 5},
			"cost": {"scrap": 10, "crystal": 8, "gold": 25}},
		{"name": "Radar helm", "info": "+ Shows where the ball will land",
			"stats": {"radar": true},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
	],
	"arms": [
		{"name": "Standard", "info": "No bonus and no downside", "stats": {}},
		{"name": "Long arms", "info": "+ Wider swing\n- Slower to swing again",
			"stats": {"swing_reach": 1.3, "swing_cooldown": 0.6},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
		{"name": "Quick arms", "info": "+ Swings again much sooner\n- Narrower swing",
			"stats": {"swing_reach": 0.85, "swing_cooldown": 0.3},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
	],
	"legs": [
		{"name": "Standard", "info": "No bonus and no downside", "stats": {}},
		{"name": "Wheels", "info": "+ Higher top speed, to reach far balls\n- Slower to start and turn",
			"stats": {"max_speed": 420.0, "acceleration": 1200.0},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
		{"name": "Treads", "info": "+ Starts and turns at once, to dodge junk\n- Lower top speed",
			"stats": {"max_speed": 285.0, "acceleration": 3200.0},
			"cost": {"scrap": 10, "crystal": 6, "gold": 20}},
	],
	"core": [
		{"name": "Rage core", "info": "Rage: throws 5 extra balls\nNothing can hurt the robot meanwhile", "stats": {}},
		{"name": "Pierce core", "info": "Pierce: the ball smashes through bricks\n+ Double damage to bosses",
			"stats": {"special": "pierce"},
			"cost": {"scrap": 10, "crystal": 8, "brass": 5, "gold": 30}},
		{"name": "Turbo core", "info": "+ Bar fills faster\n- Rage throws only 3 balls",
			"stats": {"rage_balls": 3, "charge_rate": 1.5},
			"cost": {"scrap": 10, "crystal": 8, "brass": 5, "gold": 30}},
		{"name": "Freeze core", "info": "Freeze: slows the ball for 3 seconds\n+ A boss stands still and cannot attack",
			"stats": {"special": "freeze"},
			"cost": {"valve": 1, "cobalt": 8, "gold": 60}},
	],
	"back": [
		{"name": "None", "info": "Room for a weapon rack", "stats": {}},
		{"name": "Weapon rack", "info": "+ One more weapon slot\n+ Swap weapons during a stage",
			"stats": {"weapon_slots": 2},
			"cost": {"scrap": 15, "crystal": 8, "gold": 25}},
	],
}

## The weapon carried in each place, or "" for the starting bat. A place without a slot keeps
## its weapon for when the slot comes back, but the robot cannot use it.
var loadout: Array[String] = ["", "", ""]
var in_hand := 0 # The place of the weapon being held, or -1 for the starting bat when all of them are broken
## The item in each slot. "weapon" is the kind being held, which follows `loadout` and `in_hand`.
var equipped := {"weapon": 0, "armour": 0, "head": 0, "arms": 0, "legs": 0, "core": 0, "back": 0}
var saving_enabled := true # The automatic checks turn this off to protect the player's robot

func _ready() -> void:
	Inventory.load_progress()
	Skills.load_progress()
	Items.load_progress()
	_skip_old_news()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		for slot in SLOTS:
			var index := int(file.get_value("equipped", slot, 0))
			if slot == "weapon" and not file.has_section_key("equipped", "version"):
				index = MOVED_WEAPONS.get(index, 0)
			index = clampi(index, 0, PARTS[slot].size() - 1)
			equipped[slot] = index if is_ready(slot, index) else 0
		_load_loadout(file.get_value("equipped", "loadout", []))

func get_part(slot: String) -> Dictionary:
	return PARTS[slot][equipped[slot]]

## The held weapon's multiplier against the boss of the world being played
func get_boss_damage() -> int:
	var world := 2 if GameManager.current_level >= GameManager.WORLD_2_STAGE else 1
	return get_stat("boss_damage" if get_stat("home") == world else "away_damage")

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
	if slot == "weapon":
		carry_weapon(maxi(in_hand, 0), _key(slot, index) if index > 0 else "")
		return
	equipped[slot] = index
	hold_first_weapon() # The rack changes how many there are
	_save()

func _save() -> void:
	changed.emit()
	if saving_enabled:
		var file := ConfigFile.new()
		file.set_value("equipped", "version", 2)
		for each in SLOTS:
			file.set_value("equipped", each, equipped[each])
		file.set_value("equipped", "loadout", loadout)
		file.save(SAVE_PATH)

# --- Carried weapons ---

## How many weapons the robot can carry now
func get_slot_count() -> int:
	return clampi(get_stat("weapon_slots"), 1, CARRIED_WEAPONS)

func _find_free_place() -> int:
	var place := loadout.find("")
	return place if place < get_slot_count() else -1

func get_kind(key: String) -> int:
	return int(key.get_slice("/", 1)) if key != "" else 0

func get_weapon(key: String) -> Dictionary:
	return PARTS["weapon"][get_kind(key)]

## Hits left before it breaks (0 = broken), or -1 if it never does
func get_weapon_uses(key: String) -> int:
	return Inventory.crafted.get(key, -1)

## The key of the weapon being held
func get_held() -> String:
	return loadout[in_hand] if in_hand >= 0 else ""

## Every weapon of a kind the player owns
func get_copies(kind: int) -> Array[String]:
	var keys: Array[String] = []
	for number in range(1, MAX_COPIES + 1):
		if Inventory.crafted.has(_copy_key(kind, number)):
			keys.append(_copy_key(kind, number))
	return keys

## The key the next weapon of a kind will get, or "" if the player has the most allowed
func get_new_copy(kind: int) -> String:
	for number in range(1, MAX_COPIES + 1):
		if not Inventory.crafted.has(_copy_key(kind, number)):
			return _copy_key(kind, number)
	return ""

## What the workshop can do for a kind of weapon in a place, and with which one of them: "equip", "repair", "craft",
## "more" for one more of the same, or nothing. A weapon in another place only moves when no more can be made.
func get_offer(place: int, kind: int) -> Dictionary:
	if kind == 0:
		return {"key": "", "act": "" if loadout[place] == "" else "equip"}
	var copies := get_copies(kind)
	var spare := ""
	for key in copies:
		var elsewhere := loadout.find(key)
		if (elsewhere == -1 or elsewhere >= get_slot_count()) and (spare == "" or get_weapon_uses(key) > get_weapon_uses(spare)):
			spare = key
	var here := loadout[place]
	if here in copies and not (get_weapon_uses(here) == 0 and get_weapon_uses(spare) > 0):
		if is_worn(here):
			return {"key": here, "act": "repair"}
		return {"key": get_new_copy(kind), "act": "more"} if get_new_copy(kind) != "" else {"key": here, "act": ""}
	if spare != "":
		return {"key": spare, "act": "equip" if get_weapon_uses(spare) != 0 else "repair"}
	if copies.is_empty():
		return {"key": get_new_copy(kind), "act": "craft"}
	return {"key": get_new_copy(kind), "act": "more"} if get_new_copy(kind) != "" else {"key": copies[0], "act": "equip"}

func carry_weapon(place: int, key: String) -> void:
	var elsewhere := loadout.find(key)
	if key != "" and elsewhere != -1:
		loadout[elsewhere] = ""
	loadout[place] = key
	hold_first_weapon()
	_save()

## The places the player can swap to: not the broken ones, and the starting bat only once.
func get_usable_places() -> Array[int]:
	var places: Array[int] = []
	for place in get_slot_count():
		if get_weapon_uses(loadout[place]) != 0 and not (loadout[place] == "" and loadout.find("") < place):
			places.append(place)
	return places

## The usable place a number of steps after another, going around
func get_next_place(from: int, step: int) -> int:
	var places := get_usable_places()
	return places[wrapi(places.find(from) + step, 0, places.size())] if places else -1

func hold_weapon(place: int) -> void:
	in_hand = place
	equipped["weapon"] = get_kind(get_held())
	changed.emit()

## Every stage starts with the first weapon that is not broken.
func hold_first_weapon() -> void:
	var places := get_usable_places()
	hold_weapon(places[0] if places else -1)

## Saves from before there were several places carry the equipped weapon and the others the player owns.
func _load_loadout(saved: Array) -> void:
	var keys := saved.duplicate()
	if saved.is_empty():
		keys = [_key("weapon", equipped["weapon"])] if equipped["weapon"] > 0 else []
		for kind in range(1, PARTS["weapon"].size()):
			keys += get_copies(kind).filter(func(key): return key not in keys and get_weapon_uses(key) != 0)
	loadout.fill("")
	for place in CARRIED_WEAPONS:
		var key := str(keys[place]) if place < keys.size() else ""
		loadout[place] = key if Inventory.crafted.has(key) and get_kind(key) < PARTS["weapon"].size() and key not in loadout else ""
	hold_first_weapon()

# --- Unlocking ---

## A save from before unlocks were announced. What it can make already is not news.
func _skip_old_news() -> void:
	if Inventory.unlocked.is_empty():
		for key in find_unlocks():
			Inventory.unlocked[key] = true

## Something can be made once the player has found every material in its price. Returns what became
## possible since the last call, weapons first. New gear and items need nothing else to be announced.
func find_unlocks() -> Array[String]:
	var keys: Array[String] = []
	for slot in SLOTS + Items.SLOTS:
		for key in _get_priced_keys(slot):
			if not Inventory.unlocked.has(key) and Inventory.missing_finds(get_unlock_part(key)["cost"]).is_empty():
				Inventory.unlocked[key] = false
				keys.append(key)
	return keys

func _get_priced_keys(slot: String) -> Array:
	if slot in Items.SLOTS:
		return Items.ITEMS[slot].map(func(item): return "%s/%s" % [slot, item["id"]])
	return range(1, PARTS[slot].size()).map(func(index): return _key(slot, index))

## The part or item of an unlock key, such as "weapon/2" or "ball/saw"
func get_unlock_part(key: String) -> Dictionary:
	var slot := key.get_slice("/", 0)
	if slot in Items.SLOTS:
		return Items.get_item(key.get_slice("/", 1))
	return _get_part_of(key)

## The rarest material of a price, which is the one that unlocked it
func get_main_material(cost: Dictionary) -> String:
	var materials := Inventory.MATERIALS.filter(func(material): return material != "gold" and cost.has(material))
	return materials.back() if materials else "gold"

## Is there anything the player has not looked at in the workshop yet, in one slot or in all of them?
func has_news(slot := "") -> bool:
	find_unlocks()
	return Inventory.unlocked.keys().any(func(key): return not Inventory.unlocked[key] and (slot == "" or key.get_slice("/", 0) == slot))

## The player looked at it. Returns true the first time.
func see(key: String) -> bool:
	if Inventory.unlocked.get(key, true):
		return false
	Inventory.unlocked[key] = true
	Inventory.save_progress()
	return true

# --- Crafting ---

func is_owned(slot: String, index: int) -> bool:
	return index == 0 or Inventory.crafted.has(_key(slot, index))

## Owned and not broken
func is_ready(slot: String, index: int) -> bool:
	return is_owned(slot, index) and get_uses(slot, index) != 0

## Uses left before the item breaks (0 = broken), or -1 if it never does
func get_uses(slot: String, index: int) -> int:
	return Inventory.crafted.get(_key(slot, index), -1)

## What the workshop asks for: the price of a new item, or of repairing a worn weapon.
## Empty if there is nothing to pay for.
func get_cost(slot: String, index: int) -> Dictionary:
	return get_key_cost(_key(slot, index))

func get_key_cost(key: String) -> Dictionary:
	var part := _get_part_of(key)
	if not Inventory.crafted.has(key):
		return part.get("cost", {}) # The first item of each slot has none
	return part["repair"] if is_worn(key) else {}

func is_worn(key: String) -> bool:
	return Inventory.crafted.has(key) and Inventory.crafted[key] < _get_part_of(key).get("uses", -1)

## Is there anything new the player can pay for right now?
func can_craft_new() -> bool:
	for slot in SLOTS:
		for index in PARTS[slot].size():
			if not is_owned(slot, index) and can_craft(slot, index):
				return true
	return false

## A new item can be crafted, and a worn weapon can be repaired.
func can_craft(slot: String, index: int) -> bool:
	return can_make(_key(slot, index))

func can_make(key: String) -> bool:
	var cost := get_key_cost(key)
	return not cost.is_empty() and Inventory.can_afford(cost)

## Pays for an item or its repair, and equips it.
func craft(slot: String, index: int) -> bool:
	if slot == "weapon":
		return craft_weapon(_key(slot, index), maxi(in_hand, 0))
	if not _make(_key(slot, index)):
		return false
	equip(slot, index)
	return true

## Pays for a weapon or its repair, and carries it in a place. A new weapon moves
## the one it replaces to a free place, so crafting never takes a weapon away.
func craft_weapon(key: String, place: int) -> bool:
	var is_new := not Inventory.crafted.has(key)
	if not _make(key):
		return false
	var replaced := loadout[place]
	carry_weapon(place, key)
	if is_new and replaced != "" and _find_free_place() != -1:
		carry_weapon(_find_free_place(), replaced)
	return true

func _make(key: String) -> bool:
	if not can_make(key):
		return false
	Inventory.pay(get_key_cost(key))
	Inventory.crafted[key] = _get_part_of(key).get("uses", -1)
	Inventory.save_progress()
	return true

## Uses up one hit of the weapon in the robot's hands. Returns true if that broke it. The next
## crafted weapon takes over, or the starting bat if there is none, until it is repaired.
func wear_weapon() -> bool:
	var key := get_held()
	if get_weapon_uses(key) < 0:
		return false
	Inventory.crafted[key] -= 1
	if Inventory.crafted[key] > 0:
		return false
	var next := _find_free_place()
	for step in range(1, get_slot_count()):
		var place := (in_hand + step) % get_slot_count()
		if get_weapon_uses(loadout[place]) > 0:
			next = place
			break
	hold_weapon(next)
	return true

func _key(slot: String, index: int) -> String:
	return "%s/%d" % [slot, index]

func _copy_key(kind: int, number: int) -> String:
	return _key("weapon", kind) + ("/%d" % number if number > 1 else "")

func _get_part_of(key: String) -> Dictionary:
	return PARTS[key.get_slice("/", 0)][int(key.get_slice("/", 1))] if key != "" else PARTS["weapon"][0]
