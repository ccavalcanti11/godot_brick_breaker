extends Control
## The workshop. Left and right look through the items of a slot. An item the player owns
## is equipped at once. Confirming crafts one they don't, or repairs a worn weapon.
## The first rows are the weapons to carry, one for each slot the player has. They also offer one more of each kind.
## The last two rows are the consumables to carry (see items.gd). Confirming makes one more.

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const Controls = preload("res://scripts/controls.gd")

## The rows of the carried weapons, in the order of their places
const WEAPON_ROWS := ["weapon", "weapon2", "weapon3"]

@onready var _rows := {
	"weapon": $Rows/WeaponButton, "weapon2": $Rows/Weapon2Button, "weapon3": $Rows/Weapon3Button, "armour": $Rows/ArmourButton,
	"head": $Rows/HeadButton, "arms": $Rows/ArmsButton,
	"legs": $Rows/LegsButton, "core": $Rows/CoreButton, "back": $Rows/RackButton,
	"ball": $Rows/BallButton, "repair": $Rows/RepairButton,
}
@onready var _info: Label = $Info
@onready var _cost: HBoxContainer = $Cost
@onready var _action: Label = $Action
@onready var _item_icon: TextureRect = $ItemIcon
@onready var _durability: Label = $Durability
@onready var _durability_bar: ColorRect = $DurabilityBar

var _slot := "weapon"
var _weapon_row := "weapon" # The one whose weapon the robot holds up
var _new_key := "" # The new item being looked at, until the player moves on
var _shown := {} # The item each row is showing, which may not be crafted yet. Weapon rows hold a weapon's key.

func _ready() -> void:
	add_to_group("hints")
	_shown = RobotParts.equipped.duplicate()
	_shown.merge(Items.selected)
	_show_carried_weapons()
	for slot in _rows:
		_rows[slot].pressed.connect(_on_row_pressed.bind(slot))
		_rows[slot].focus_entered.connect(_select.bind(slot))
	PhoneScreen.add_button(self, "<", Rect2(576, 54, 60, 52), func(): _change(_slot, -1))
	PhoneScreen.add_button(self, ">", Rect2(576, 114, 60, 52), func(): _change(_slot, 1))
	PhoneScreen.add_button(self, "OK", Rect2(576, 174, 60, 52), func(): _craft(_slot))
	RobotParts.find_unlocks()
	_create_new_marks()
	var first := _show_first_item()
	_rows[first].grab_focus()
	_select(first)

## The word NEW at the end of each row with something the player has not looked at yet
func _create_new_marks() -> void:
	for slot in _rows:
		var mark := Label.new()
		mark.name = "New"
		mark.text = "NEW"
		mark.modulate = Color("ffcc5c")
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
		_rows[slot].add_child(mark)

## Goes to the item another screen asked for, and returns its row
func _show_first_item() -> String:
	var key: String = GameManager.workshop_item
	GameManager.workshop_item = ""
	if key == "":
		return "weapon"
	var slot := key.get_slice("/", 0)
	if slot in Items.SLOTS:
		_shown[slot] = Items.ITEMS[slot].find(Items.get_item(key.get_slice("/", 1)))
		Items.select(slot, _shown[slot])
	else:
		_shown[slot] = key if slot == "weapon" else int(key.get_slice("/", 1))
	return slot

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()

func _input(event: InputEvent) -> void:
	if not _rows[_slot].has_focus():
		return
	var step := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if step != 0:
		_change(_slot, step)
		get_viewport().set_input_as_handled()

func refresh_hints() -> void:
	_refresh()

func _select(slot: String) -> void:
	_slot = slot
	if slot in WEAPON_ROWS:
		_weapon_row = slot
	_refresh()

func _show_carried_weapons() -> void:
	for place in WEAPON_ROWS.size():
		_shown[WEAPON_ROWS[place]] = RobotParts.loadout[place]

func _change(slot: String, step: int) -> void:
	if slot in Items.SLOTS:
		_shown[slot] = Items.get_next(slot, _shown[slot], step)
		Items.select(slot, _shown[slot])
		Sfx.play("block")
		_refresh()
		return
	if slot in WEAPON_ROWS:
		var place := WEAPON_ROWS.find(slot)
		var choices := RobotParts.get_choices(place)
		_shown[slot] = choices[wrapi(choices.find(_shown[slot]) + step, 0, choices.size())]
		if _is_weapon_ready(_shown[slot]):
			RobotParts.carry_weapon(place, _shown[slot])
		Sfx.play("block")
		_refresh()
		return
	_shown[slot] = wrapi(_shown[slot] + step, 0, RobotParts.PARTS[slot].size())
	if RobotParts.is_ready(slot, _shown[slot]):
		RobotParts.equip(slot, _shown[slot])
	Sfx.play("block")
	_refresh()

## A finger can only choose a row by pressing it, so crafting has its own button there.
func _on_row_pressed(slot: String) -> void:
	if Controls.kind != Controls.TOUCH:
		_craft(slot)

func _craft(slot: String) -> void:
	var done: bool
	if slot in Items.SLOTS:
		done = Items.craft(Items.get_selected(slot))
	elif slot in WEAPON_ROWS:
		done = RobotParts.craft_weapon(_shown[slot], WEAPON_ROWS.find(slot))
		if done:
			_show_carried_weapons() # A new weapon can move another one
	else:
		done = RobotParts.craft(slot, _shown[slot])
	Sfx.play("craft" if done else "clank")
	_refresh()

func _refresh() -> void:
	if WEAPON_ROWS.find(_weapon_row) >= RobotParts.get_slot_count():
		_weapon_row = "weapon"
	for place in WEAPON_ROWS.size():
		_rows[WEAPON_ROWS[place]].visible = place < RobotParts.get_slot_count()
		_refresh_weapon_row(_rows[WEAPON_ROWS[place]], place, _shown[WEAPON_ROWS[place]])
	for slot in RobotParts.SLOTS.slice(1): # All but the weapon
		var item: Dictionary = RobotParts.PARTS[slot][_shown[slot]]
		_rows[slot].text = "%s: < %s >" % [slot, item["name"]]
		_rows[slot].modulate = Color.WHITE if RobotParts.is_owned(slot, _shown[slot]) else Color(1, 1, 1, 0.6)
	for slot in Items.SLOTS:
		var item := Items.get_selected(slot)
		_rows[slot].text = "%s: < %s x%d >" % [slot, item["name"], Items.amount(item["id"])]
		_rows[slot].modulate = Color.WHITE if Items.amount(item["id"]) > 0 else Color(1, 1, 1, 0.6)
	_item_icon.visible = _slot in Items.SLOTS
	if _slot in Items.SLOTS:
		_show_item(Items.get_selected(_slot))
	elif _slot in WEAPON_ROWS:
		_show_weapon(_shown[_slot])
	else:
		_show_part()
	_look_at(_get_shown_key())
	_action.text = Controls.fill(_action.text)
	for slot in _rows:
		_rows[slot].get_node("New").visible = RobotParts.has_news(slot)
	_show_durability()
	$Materials.show_owned()
	var visible_parts := _shown.duplicate()
	visible_parts["weapon"] = RobotParts.get_kind(_shown[_weapon_row])
	$RobotVisual.refresh(visible_parts)

## The key of the item of the chosen row, as in Inventory.unlocked
func _get_shown_key() -> String:
	if _slot in Items.SLOTS:
		return "%s/%s" % [_slot, Items.get_selected(_slot)["id"]]
	return "weapon/%d" % RobotParts.get_kind(_shown[_slot]) if _slot in WEAPON_ROWS else "%s/%d" % [_slot, _shown[_slot]]

func _look_at(key: String) -> void:
	if RobotParts.see(key):
		_new_key = key
	elif key != _new_key:
		_new_key = ""
	if key == _new_key:
		_action.text = "NEW! " + _action.text

## Why an item cannot be made, and where to find what it needs
func _missing(cost: Dictionary) -> String:
	var finds := Inventory.missing_finds(cost)
	if finds.is_empty():
		return "Not enough materials"
	var material := RobotParts.get_main_material(cost)
	if material not in finds:
		material = finds[0]
	return "Locked: find %s in stage %d" % [Inventory.NAMES[material].to_lower(), Inventory.FOUND_IN[material]]

func _is_weapon_ready(key: String) -> bool:
	return key == "" or RobotParts.get_weapon_uses(key) > 0

func _refresh_weapon_row(row: Button, place: int, key: String) -> void:
	var is_owned := key == "" or Inventory.crafted.has(key)
	var state := ""
	if key != "" and is_owned:
		state = " %d" % RobotParts.get_weapon_uses(key)
	elif not is_owned and not RobotParts.get_copies(RobotParts.get_kind(key)).is_empty():
		state = " (one more)"
	var number := " %d" % (place + 1) if RobotParts.get_slot_count() > 1 else ""
	row.text = "weapon%s: < %s%s >" % [number, RobotParts.get_weapon(key)["name"], state]
	row.modulate = Color.WHITE if is_owned else Color(1, 1, 1, 0.6)

func _show_item(item: Dictionary) -> void:
	_item_icon.texture = Items.icon(item["frame"])
	_info.text = item["info"]
	_cost.show_cost(item["cost"])
	_action.text = "Carrying %d of %d. " % [Items.amount(item["id"]), item["carry"]]
	if Items.is_full(item):
		_action.text += "In a stage: {use_%s}" % _slot
	else:
		_action.text += "{accept}: make one" if Items.can_craft(item) else _missing(item["cost"])

func _show_part() -> void:
	var index: int = _shown[_slot]
	var part: Dictionary = RobotParts.PARTS[_slot][index]
	_info.text = part["info"]
	_cost.show_cost(RobotParts.get_cost(_slot, index))
	if RobotParts.is_owned(_slot, index):
		_action.text = "Equipped"
	else:
		_action.text = "{accept}: craft" if RobotParts.can_craft(_slot, index) else _missing(part["cost"])

func _show_weapon(key: String) -> void:
	_info.text = RobotParts.get_weapon(key)["info"]
	_cost.show_cost(RobotParts.get_key_cost(key))
	var can_pay := RobotParts.can_make(key)
	if key != "" and not Inventory.crafted.has(key):
		_action.text = "{accept}: craft" if can_pay else _missing(RobotParts.get_key_cost(key))
	else:
		_action.text = "Equipped" if _is_weapon_ready(key) else "Broken"
		if RobotParts.is_worn(key):
			_action.text += ". {accept}: repair" if can_pay else ". Not enough materials to repair it"

## How many hits the weapon in the robot's hands has left. One not crafted yet shows a full bar.
func _show_durability() -> void:
	var key: String = _shown[_weapon_row]
	var full: int = RobotParts.get_weapon(key).get("uses", -1)
	_durability_bar.visible = full > 0
	if full < 0:
		_durability.text = "Durability: never breaks"
		return
	var owned := Inventory.crafted.has(key)
	var left := RobotParts.get_weapon_uses(key) if owned else full
	_durability.text = ("Durability: %d / %d hits" % [left, full] if left > 0 else "Durability: broken") if owned else "Durability: %d hits when new" % full
	var fill: ColorRect = $DurabilityBar/Fill
	fill.size.x = (_durability_bar.size.x - 2.0) * left / full
	fill.color = Color("ff7a7a") if left <= 10 else Color("5fd38d") # Red like the weapon label during a stage
	_durability_bar.modulate.a = 1.0 if owned else 0.4

func _on_back_button_pressed() -> void:
	GameManager.leave_workshop()
