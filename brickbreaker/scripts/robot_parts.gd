extends Node
## The robot's part slots: which parts exist, which are equipped, and the stats they add up to.
## Every part trades one stat for another. Parts never break.

signal changed

const SAVE_PATH := "user://robot.cfg"
const SLOTS := ["head", "arms", "legs", "core"]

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
}

## Each part lists only the stats it changes. Its place in the list is also its sprite frame.
const PARTS := {
	"head": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Focus visor", "info": "+ Longer parry window\n- Weaker swing boost",
			"stats": {"parry_window": 0.09, "swing_boost": 1.3}},
		{"name": "Brute helm", "info": "+ Stronger swing boost\n- Shorter parry window",
			"stats": {"parry_window": 0.03, "swing_boost": 1.75}},
	],
	"arms": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Long arms", "info": "+ Wider swing\n- Slower to swing again",
			"stats": {"swing_reach": 1.3, "swing_cooldown": 0.65}},
		{"name": "Quick arms", "info": "+ Swings again sooner\n- Narrower swing",
			"stats": {"swing_reach": 0.8, "swing_cooldown": 0.35}},
	],
	"legs": [
		{"name": "Standard", "info": "Balanced", "stats": {}},
		{"name": "Wheels", "info": "+ Higher top speed\n- Slower to start and turn",
			"stats": {"max_speed": 400.0, "acceleration": 900.0}},
		{"name": "Treads", "info": "+ Starts and turns at once\n- Lower top speed",
			"stats": {"max_speed": 270.0, "acceleration": 3200.0}},
	],
	"core": [
		{"name": "Rage core", "info": "Rage: throws 5 extra balls", "stats": {}},
		{"name": "Pierce core", "info": "Pierce: ball smashes through bricks\n- Bar fills slower",
			"stats": {"special": "pierce", "charge_rate": 0.8}},
		{"name": "Turbo core", "info": "+ Bar fills faster\n- Rage throws only 3 balls",
			"stats": {"rage_balls": 3, "charge_rate": 1.5}},
	],
}

var equipped := {"head": 0, "arms": 0, "legs": 0, "core": 0}
var saving_enabled := true # The automatic checks turn this off to protect the player's robot

func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		for slot in SLOTS:
			equipped[slot] = clampi(int(file.get_value("equipped", slot, 0)), 0, PARTS[slot].size() - 1)

func get_part(slot: String) -> Dictionary:
	return PARTS[slot][equipped[slot]]

func get_stat(stat: String) -> Variant:
	for slot in SLOTS:
		var stats: Dictionary = get_part(slot)["stats"]
		if stats.has(stat):
			return stats[stat]
	return BASE[stat]

func equip(slot: String, index: int) -> void:
	equipped[slot] = wrapi(index, 0, PARTS[slot].size())
	changed.emit()
	if saving_enabled:
		var file := ConfigFile.new()
		for each in SLOTS:
			file.set_value("equipped", each, equipped[each])
		file.save(SAVE_PATH)
