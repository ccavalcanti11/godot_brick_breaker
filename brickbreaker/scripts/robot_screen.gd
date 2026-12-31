extends Control
## The workshop. The robot stands between its slots. A slot opens the shelf with everything that fits in it, as cards.
## A card shows its details in one plate: effects, comparison, price and one button that names what it does.
## Choosing never spends anything (rule U12). A weapon slot needs a skill or the weapon rack.

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const Skills = preload("res://scripts/skills.gd")
const Settings = preload("res://scripts/settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const Card = preload("res://scripts/menu_card.gd")
const GearArt = preload("res://scripts/gear_art.gd")
const MenuTabs = preload("res://scripts/tab_bar.gd")

## The rows of the carried weapons, in the order of their places
const WEAPON_SLOTS := ["weapon", "weapon2", "weapon3"]
## Node name, label, title of the shelf and corner of each slot
const SLOTS := {
	"weapon": ["WeaponButton", "WEAPON", "WEAPONS", Vector2(8, 42)],
	"weapon2": ["Weapon2Button", "SLOT 2", "SECOND WEAPON", Vector2(8, 100)],
	"weapon3": ["Weapon3Button", "SLOT 3", "THIRD WEAPON", Vector2(8, 158)],
	"ball": ["BallButton", "BALL", "SPECIAL BALLS", Vector2(8, 216)],
	"repair": ["RepairButton", "REPAIR", "REPAIR KITS", Vector2(8, 274)],
	"back": ["RackButton", "BACK", "BACK", Vector2(108, 246)],
	"head": ["HeadButton", "HEAD", "HEADS", Vector2(208, 42)],
	"armour": ["ArmourButton", "ARMOUR", "ARMOUR", Vector2(208, 100)],
	"arms": ["ArmsButton", "ARMS", "ARMS", Vector2(208, 158)],
	"legs": ["LegsButton", "LEGS", "LEGS", Vector2(208, 216)],
	"core": ["CoreButton", "CORE", "CORES", Vector2(208, 274)],
}
const SLOT_SIZE := Vector2(48, 45)
const ROBOT_PLATE := Rect2(62, 42, 140, 196)
const SHELF := Vector2(268, 56)
const CARD_SIZE := Vector2(56, 68)
const CARD_STEP := 62.0
const DETAILS := Rect2(264, 134, 372, 188)
const UPGRADE_PLACE := Rect2(534, 166, 90, 46) # Balls are made here, but they get stronger with skills
const ACTION_PLACE := Rect2(534, 258, 90, 48)

## What to compare with the gear the robot wears: label, stat, what a full bar is worth, and how to write it
const COMPARED := {
	"weapon": [["BOSS", "boss", 6.0, "x%d"], ["BRICKS", "weapon_damage", 2.0, "x%d"], ["REACH", "weapon_reach", 1.4, "%%"]],
	"armour": [["HEARTS", "hearts", 4.0, "%d"], ["SAFE", "safe_time", 2.0, "%ds"]],
	"head": [["PARRY", "parry_window", 0.1, "ms"], ["JUNK", "junk_damage", 5.0, "x%d"]],
	"arms": [["REACH", "swing_reach", 1.4, "%%"], ["SWINGS", "swing_cooldown", 4.0, "/s"]],
	"legs": [["SPEED", "max_speed", 420.0, "%d"], ["GRIP", "acceleration", 3200.0, "%d"]],
	"core": [["CHARGE", "charge_rate", 1.5, "%%"]],
	"back": [["WEAPONS", "weapon_slots", 3.0, "%d"]],
}
const ACT_NAMES := {"craft": "CRAFT", "more": "ONE MORE", "make": "MAKE ONE", "repair": "REPAIR", "equip": "EQUIP"}

static var _last_slot := "weapon" # The workshop opens where the player left it (rule U4)

var details := {} # What the plate shows, from _describe()

var _slot := "weapon"
var _pick := 0 # The card whose details show
var _slots := {}
var _cards: Array[Card] = []
var _new_key := "" # The new item being looked at, which stays marked until the player moves on
var _upgrade: Button
var _action: Button

func _ready() -> void:
	add_to_group("hints")
	var tabs := MenuTabs.new()
	tabs.open = 1
	add_child(tabs)
	RobotParts.find_unlocks()
	for slot in SLOTS:
		var button := Card.new()
		button.name = SLOTS[slot][0]
		button.position = SLOTS[slot][3]
		button.size = SLOT_SIZE
		button.tag_outside = false # The label of the slot above is there
		button.focus_entered.connect(_open.bind(slot))
		button.pressed.connect(_on_slot_pressed)
		add_child(button)
		_slots[slot] = button
	_action = Kit.add_button(self, "ActionButton", "", ACTION_PLACE, act)
	_upgrade = Kit.add_button(self, "UpgradeButton", "UPGRADE", UPGRADE_PLACE, func(): GameManager.open_skill_tree(_get_upgrade()))
	_link_slots()
	var asked: String = GameManager.workshop_item
	GameManager.workshop_item = ""
	_open(asked.get_slice("/", 0) if asked != "" else _last_slot)
	if asked != "":
		_pick = _find_index(asked)
		_refresh()
		_cards[_pick].grab_focus()
	else:
		_slots[_slot].grab_focus()

func refresh_hints() -> void:
	_refresh()

func _find_index(key: String) -> int:
	if _slot in Items.SLOTS:
		return Items.ITEMS[_slot].find(Items.get_item(key.get_slice("/", 1)))
	return int(key.get_slice("/", 1))

# --- Moving around ---

func _link_slots() -> void:
	var left := WEAPON_SLOTS + Items.SLOTS
	var right := ["head", "armour", "arms", "legs", "core"]
	for column in [left, right]:
		for row in column.size():
			_link(_slots[column[row]], SIDE_TOP, _slots[column[row - 1]])
			_link(_slots[column[row]], SIDE_BOTTOM, _slots[column[(row + 1) % column.size()]])
	for row in left.size():
		_link(_slots[left[row]], SIDE_RIGHT, _slots["back"] if row > 2 else _slots[right[row]])
		_link(_slots[right[row]], SIDE_LEFT, _slots["back"] if row > 2 else _slots[left[row]])
		_link(_slots[left[row]], SIDE_LEFT, _slots[left[row]])
	_link(_slots["back"], SIDE_LEFT, _slots["ball"])
	_link(_slots["back"], SIDE_RIGHT, _slots["legs"])
	_link(_slots["back"], SIDE_TOP, _slots["weapon3"])
	_link(_slots["back"], SIDE_BOTTOM, _slots["back"])

func _link(from: Control, side: Side, to: Control) -> void:
	from.set_focus_neighbor(side, from.get_path_to(to))

## From the right column to the shelf and back to the slot it belongs to, and from a card down to the button
func _link_shelf() -> void:
	var first: Control = _action if _cards.is_empty() else _cards[_pick]
	for slot in ["head", "armour", "arms", "legs", "core"]:
		_link(_slots[slot], SIDE_RIGHT, first)
	for index in _cards.size():
		_link(_cards[index], SIDE_LEFT, _slots[_slot] if index == 0 else _cards[index - 1])
		_link(_cards[index], SIDE_RIGHT, _cards[mini(index + 1, _cards.size() - 1)])
		_link(_cards[index], SIDE_TOP, _cards[index])
		_link(_cards[index], SIDE_BOTTOM, _action if not _action.disabled else (_upgrade if _upgrade.visible else _cards[index]))
	for side in [SIDE_TOP, SIDE_LEFT]:
		_link(_action, side, _slots[_slot] if _cards.is_empty() else _cards[_pick])
		_link(_upgrade, side, _slots[_slot] if _cards.is_empty() else _cards[_pick])
	if _upgrade.visible:
		_link(_action, SIDE_TOP, _upgrade)
	for side in [SIDE_BOTTOM, SIDE_RIGHT]:
		_link(_action, side, _action)
		_link(_upgrade, side, _upgrade if _action.disabled else _action)

## Fills the shelf with what fits in a slot, and shows what is in it now.
func _open(slot: String) -> void:
	_slot = slot
	_last_slot = slot
	for card in _cards:
		remove_child(card)
		card.queue_free()
	_cards.clear()
	_pick = 0
	for index in _get_options().size():
		var card := Card.new()
		card.name = "Card%d" % index
		card.position = SHELF + Vector2(index * CARD_STEP, 0)
		card.size = CARD_SIZE
		card.focus_entered.connect(_look_at_card.bind(index))
		card.pressed.connect(_on_card_pressed)
		add_child(card)
		_cards.append(card)
		if _describe(slot, index)["state"] == Card.State.WEARING:
			_pick = index
	_refresh()

func _look_at_card(index: int) -> void:
	_pick = index
	_refresh()

## The arrows can reach the shelf too. Accept is the short way.
func _on_slot_pressed() -> void:
	if Controls.kind != Controls.TOUCH:
		(_action if _cards.is_empty() else _cards[_pick]).grab_focus()

## What is free happens at once. Something with a price only leads to the button that pays.
func _on_card_pressed() -> void:
	if Controls.kind == Controls.TOUCH:
		return
	if details["act"] == "equip":
		act()
	elif _action.disabled:
		Sfx.play("clank")
	else:
		_action.grab_focus()

# --- What can be chosen ---

func _get_options() -> Array:
	if _slot in Items.SLOTS:
		return Items.ITEMS[_slot]
	if _slot in WEAPON_SLOTS:
		return RobotParts.PARTS["weapon"] if WEAPON_SLOTS.find(_slot) < RobotParts.get_slot_count() else []
	return RobotParts.PARTS[_slot]

## Everything a card and the plate show about one thing in a slot
func _describe(slot: String, index: int) -> Dictionary:
	if slot in Items.SLOTS:
		return _describe_item(slot, index)
	var kind_slot := "weapon" if slot in WEAPON_SLOTS else slot
	var part: Dictionary = RobotParts.PARTS[kind_slot][index]
	var about := {"name": part["name"], "info": part["info"], "key": "%s/%d" % [kind_slot, index], "wear": -1.0, "count": 0,
			"cost": {}, "note": "", "copy": ""}
	var wearing: bool
	var owned: bool
	if kind_slot == "weapon":
		var place := WEAPON_SLOTS.find(slot)
		var offer: Dictionary = RobotParts.get_offer(place, index)
		about["copy"] = offer["key"]
		about["act"] = offer["act"]
		wearing = RobotParts.get_kind(RobotParts.loadout[place]) == index
		var copies: Array[String] = RobotParts.get_copies(index)
		owned = index == 0 or not copies.is_empty()
		about["count"] = copies.size() if copies.size() > 1 else 0
		if index > 0 and owned:
			var shown: String = RobotParts.loadout[place] if wearing else (copies[0] if offer["act"] == "more" else offer["key"])
			about["wear"] = float(RobotParts.get_weapon_uses(shown)) / part["uses"]
			about["note"] = "%d of %d hits left" % [RobotParts.get_weapon_uses(shown), part["uses"]]
			if not wearing and shown in RobotParts.loadout:
				about["note"] = "In another slot"
		if about["act"] == "repair":
			about["cost"] = part["repair"]
		elif about["act"] in ["craft", "more"]:
			about["cost"] = part["cost"]
	else:
		wearing = RobotParts.equipped[slot] == index
		owned = RobotParts.is_owned(slot, index)
		about["act"] = "" if wearing else ("equip" if owned else "craft")
		if not owned:
			about["cost"] = part["cost"]
	if about["act"] == "" and about["note"] == "":
		about["note"] = "The robot has it now"
	_add_state(about, wearing, owned)
	return about

## The robot carries every item it has of the chosen kind.
func _describe_item(slot: String, index: int) -> Dictionary:
	var item := Items.improve(Items.ITEMS[slot][index])
	var amount := Items.amount(item["id"])
	var chosen: bool = Items.selected[slot] == index and amount > 0
	var about := {"name": item["name"], "info": item["info"], "key": "%s/%s" % [slot, item["id"]], "wear": -1.0, "count": amount,
			"cost": {}, "note": "", "act": "make"}
	if amount > 0 and not chosen:
		about["act"] = "equip"
		about["note"] = "Take it to the next stage"
	elif Items.is_full(item):
		about["act"] = ""
		about["note"] = "You carry the most, %d" % amount
	else:
		about["cost"] = item["cost"]
	_add_state(about, chosen, amount > 0)
	return about

func _add_state(about: Dictionary, wearing: bool, owned: bool) -> void:
	var cost: Dictionary = about["cost"]
	about["can_act"] = about["act"] != "" and Inventory.can_afford(cost)
	about["missing"] = ""
	var state := Card.State.CAN_MAKE
	if wearing:
		state = Card.State.WEARING
	elif owned:
		state = Card.State.YOURS
	elif not Inventory.missing_finds(cost).is_empty():
		state = Card.State.LOCKED
	elif not about["can_act"]:
		state = Card.State.NEED_MORE
	about["state"] = state
	about["is_new"] = Inventory.unlocked.get(about["key"], true) == false or about["key"] == _new_key
	if not cost.is_empty():
		about["note"] = "You have enough" if about["can_act"] else _tell_missing(about)

## Why something cannot be made, and where to find what it needs (rules U8 and U11)
func _tell_missing(about: Dictionary) -> String:
	var cost: Dictionary = about["cost"]
	var finds := Inventory.missing_finds(cost)
	if finds.is_empty():
		var short: Array = cost.keys().filter(func(material): return Inventory.amount(material) < cost[material])
		about["missing"] = short[0]
		return "You need %d more %s" % [cost[short[0]] - Inventory.amount(short[0]), Inventory.NAMES[short[0]].to_lower()]
	var material := RobotParts.get_main_material(cost)
	if material not in finds:
		material = finds[0]
	about["missing"] = material
	var stage: int = Inventory.FOUND_IN[material]
	if material in Inventory.BOSS_PARTS:
		return "Beat the boss of stage %d" % stage
	return "Find %s in stage %d" % [Inventory.NAMES[material].to_lower(), stage]

# --- The button ---

func act() -> void:
	if _cards.is_empty():
		GameManager.open_skill_tree("holster")
		return
	if not details["can_act"]:
		Sfx.play("clank")
		return
	var act_name: String = details["act"]
	if _slot in Items.SLOTS:
		if act_name == "make":
			Items.craft(Items.ITEMS[_slot][_pick])
		Items.select(_slot, _pick)
	elif _slot in WEAPON_SLOTS:
		var place := WEAPON_SLOTS.find(_slot)
		if act_name == "equip":
			RobotParts.carry_weapon(place, details["copy"])
		else:
			RobotParts.craft_weapon(details["copy"], place)
	elif act_name == "equip":
		RobotParts.equip(_slot, _pick)
	else:
		RobotParts.craft(_slot, _pick)
	Sfx.play("block" if act_name == "equip" else "craft")
	_cards[_pick].grab_focus()
	_refresh()

# --- Showing it all ---

func _refresh() -> void:
	if not _upgrade:
		return
	if _cards.size() != _get_options().size(): # The rack or a skill changed how many slots there are
		_open(_slot)
		return
	if not _cards.is_empty():
		_mark_as_seen(_describe(_slot, _pick)["key"])
	for index in _cards.size():
		var about := _describe(_slot, index)
		var card := _cards[index]
		card.picture = GearArt.get_picture("weapon" if _slot in WEAPON_SLOTS else _slot, index, about["state"] == Card.State.LOCKED)
		card.state = about["state"]
		card.missing = about["missing"]
		card.count = about["count"]
		card.wear = about["wear"]
		card.is_new = about["is_new"]
		card.is_open = index == _pick
		card.queue_redraw()
		if index == _pick:
			details = about
	if _cards.is_empty():
		details = {"name": SLOTS[_slot][1], "info": "Carry one more weapon\nSwap weapons during a stage", "key": "", "cost": {}, "act": "",
				"note": "Learn the Side holster" if Skills.rank("holster") == 0 else "Craft the Weapon rack",
				"state": Card.State.LOCKED, "can_act": true, "is_new": false}
	_refresh_action()
	for slot in SLOTS:
		_refresh_slot(slot)
	_link_shelf()
	_preview()
	get_node("TabBar").queue_redraw()
	queue_redraw()

## The skill that makes the shown ball stronger, or nothing if the robot has learned it
func _get_upgrade() -> String:
	if _slot not in Items.SLOTS:
		return ""
	var id: String = Items.ITEMS[_slot][_pick]["id"] + "_ball"
	var known: bool = Skills.TREE["balls"].any(func(skill): return skill["id"] == id and Skills.is_known(skill))
	return id if known and Skills.rank(id) == 0 else ""

func _refresh_action() -> void:
	_upgrade.visible = _get_upgrade() != ""
	_action.disabled = not details["can_act"]
	if _cards.is_empty():
		_action.text = "SKILLS"
	elif details["state"] == Card.State.LOCKED:
		_action.text = "LOCKED"
	elif details["act"] == "":
		_action.text = "FULL" if _slot in Items.SLOTS else "EQUIPPED"
	else:
		_action.text = ACT_NAMES[details["act"]]

func _refresh_slot(slot: String) -> void:
	var button: Card = _slots[slot]
	var place := WEAPON_SLOTS.find(slot)
	button.is_open = slot == _slot
	button.is_new = RobotParts.has_news(slot)
	button.count = 0
	button.wear = -1.0
	button.state = Card.State.YOURS
	if place >= RobotParts.get_slot_count():
		button.state = Card.State.LOCKED
		button.picture = null
	elif place >= 0:
		var key: String = RobotParts.loadout[place]
		button.picture = GearArt.get_picture("weapon", RobotParts.get_kind(key))
		if key != "":
			button.wear = float(RobotParts.get_weapon_uses(key)) / RobotParts.get_weapon(key)["uses"]
	elif slot in Items.SLOTS:
		button.count = Items.amount(Items.get_selected(slot)["id"])
		button.picture = GearArt.get_picture(slot, Items.selected[slot]) if button.count > 0 else null
	else:
		button.picture = GearArt.get_picture(slot, RobotParts.equipped[slot])
	button.queue_redraw()

func _mark_as_seen(key: String) -> void:
	if RobotParts.see(key):
		_new_key = key
	elif key != _new_key:
		_new_key = ""

## The robot tries on what the plate shows.
func _preview() -> void:
	var wearing: Dictionary = RobotParts.equipped.duplicate()
	wearing["weapon"] = RobotParts.get_kind(RobotParts.loadout[0])
	if _slot in WEAPON_SLOTS and not _cards.is_empty():
		wearing["weapon"] = _pick
	elif _slot in RobotParts.SLOTS:
		wearing[_slot] = _pick
	$RobotVisual.refresh(wearing)

func _draw() -> void:
	Kit.draw_wall(self)
	Kit.draw_plate(self, ROBOT_PLATE, Kit.RIM, Kit.WALL)
	draw_rect(Rect2(ROBOT_PLATE.position + Vector2(4, 164), Vector2(ROBOT_PLATE.size.x - 8, 28)), Kit.SCREEN)
	for slot in SLOTS:
		var button: Card = _slots[slot]
		var color := Kit.GOLD if slot == _slot else (Kit.DIM if button.state == Card.State.LOCKED else Kit.HELP)
		Kit.write(self, button.position + Vector2(SLOT_SIZE.x / 2.0, SLOT_SIZE.y + 7), SLOTS[slot][1], color, Kit.SMALL, Kit.CENTER)
	Kit.write(self, Vector2(268, 47), SLOTS[_slot][2])
	if not _cards.is_empty():
		var yours := _cards.filter(func(card): return card.state <= Card.State.YOURS).size()
		Kit.write(self, Vector2(632, 47), "%d OF %d" % [yours, _cards.size()], Kit.HELP, Kit.SMALL, Kit.RIGHT)
	_draw_details()
	var hints := [["{menu_move}", "choose"], ["{accept}", "use"], ["{tab_previous} / {tab_next}", "screen"], ["{cancel}", "back"]]
	Kit.write_hints(self, Vector2(270, 341), hints)

func _draw_details() -> void:
	Kit.draw_plate(self, DETAILS)
	Kit.write(self, Vector2(276, 151), details["name"].to_upper(), Color.WHITE, Kit.TITLE)
	if details["state"] == Card.State.LOCKED:
		Kit.draw_tag(self, Vector2(626, 144), "LOCKED", Kit.HELP)
	elif details["is_new"]:
		Kit.draw_tag(self, Vector2(626, 144), "NEW")
	var y := 170.0
	for line: String in details["info"].split("\n"):
		var sign_text := line.left(1) if line.left(2) in ["+ ", "- "] else ""
		Kit.write(self, Vector2(276, y), sign_text, Kit.GREEN if sign_text == "+" else Kit.RED, Kit.SENTENCE)
		Kit.write(self, Vector2(276 if sign_text == "" else 287, y), line.trim_prefix(sign_text + " "), Kit.TEXT, Kit.SENTENCE)
		y += Kit.LINE_HEIGHT
	draw_rect(Rect2(274, 218, 352, 1), Kit.METAL)
	_draw_comparison()
	draw_rect(Rect2(274, 248, 352, 1), Kit.METAL)
	var x := 276.0
	for material in details["cost"]:
		var enough: bool = Inventory.amount(material) >= details["cost"][material]
		Kit.draw_material(self, material, Vector2(x - 2, 253), 2)
		var price := "%d/%d" % [Inventory.amount(material), details["cost"][material]]
		Kit.write(self, Vector2(x, 283) if Settings.large_text else Vector2(x + 24, 261), price, Kit.TEXT if enough else Kit.RED)
		if enough:
			Kit.draw_check(self, Vector2(x + 25, 261 if Settings.large_text else 268))
		if not Settings.large_text: # There the price takes the place of the name
			Kit.write(self, Vector2(x, 283), Inventory.NAMES[material].get_slice(" ", Inventory.NAMES[material].get_slice_count(" ") - 1).to_upper(), Kit.HELP)
		x += 64.0
	Kit.write(self, Vector2(276, 304), details["note"], Kit.HELP if details["can_act"] or details["cost"].is_empty() else Kit.GOLD, Kit.SENTENCE)

## Bars beside those of the gear the robot has now (rule U9)
func _draw_comparison() -> void:
	var slot := "weapon" if _slot in WEAPON_SLOTS else _slot
	var x := 276.0
	if _slot in Items.SLOTS:
		var item: Dictionary = Items.ITEMS[_slot][_pick]
		_draw_stat(x, "YOU HAVE", "%d OF %d" % [Items.amount(item["id"]), item["carry"]], 0.0, float(Items.amount(item["id"])) / item["carry"], Kit.TEXT)
		return
	if _cards.is_empty():
		return
	var worn: int = RobotParts.get_kind(RobotParts.loadout[WEAPON_SLOTS.find(_slot)]) if slot == "weapon" else RobotParts.equipped[slot]
	for row in COMPARED[slot]:
		var before := _get_value(slot, worn, row[1])
		var after := _get_value(slot, _pick, row[1])
		var text := _write_value(after, row[3])
		if before != after:
			var both := "%s>%s" % [_write_value(before, row[3]), text]
			if Kit.get_width(row[0]) + Kit.get_width(both) < 100.0: # Else the bar shows the difference
				text = both
		_draw_stat(x, row[0], text, before / row[2], after / row[2], Kit.TEXT if before == after else (Kit.GREEN if after > before else Kit.RED))
		x += 122.0

func _draw_stat(x: float, label: String, text: String, before: float, after: float, color: Color) -> void:
	Kit.write(self, Vector2(x, 227), label, Kit.HELP)
	Kit.write(self, Vector2(x + 104, 227), text, color, Kit.SMALL, Kit.RIGHT)
	Kit.draw_bar(self, Rect2(x, 235, 104, 7), maxf(before, after), Kit.CYAN if before == after or before == 0.0 else color)
	if before != after and before > 0.0:
		draw_rect(Rect2(x + 1, 237, roundf(102.0 * minf(before, after)), 4), Kit.CYAN)

## What a part itself gives, without the other parts and the skills
func _get_value(slot: String, index: int, stat: String) -> float:
	var stats: Dictionary = RobotParts.PARTS[slot][index]["stats"]
	var get_own := func(name_of_stat): return stats.get(name_of_stat, RobotParts.BASE[name_of_stat])
	if stat == "boss":
		return maxf(get_own.call("boss_damage"), get_own.call("away_damage")) * get_own.call("weapon_damage")
	return 1.0 / get_own.call(stat) if stat == "swing_cooldown" else float(get_own.call(stat))

func _write_value(value: float, format: String) -> String:
	match format:
		"%%": return "%d%%" % roundi(value * 100.0)
		"ms": return "%dms" % roundi(value * 1000.0)
		"/s": return "%.1f/s" % value
	return format % roundi(value)
