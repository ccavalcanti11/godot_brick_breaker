extends Control
## Lets the player choose a part for each slot.
## Enter or right picks the next part, left the previous one.

@onready var _rows := {
	"head": $Rows/HeadButton, "arms": $Rows/ArmsButton,
	"legs": $Rows/LegsButton, "core": $Rows/CoreButton,
}
@onready var _info: Label = $Info

var _slot := "head"

func _ready() -> void:
	for slot in _rows:
		_rows[slot].pressed.connect(_change.bind(slot, 1))
		_rows[slot].focus_entered.connect(_select.bind(slot))
	_refresh()
	_rows["head"].grab_focus()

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

func _select(slot: String) -> void:
	_slot = slot
	_refresh()

func _change(slot: String, step: int) -> void:
	_slot = slot
	RobotParts.equip(slot, RobotParts.equipped[slot] + step)
	Sfx.play("block")
	_refresh()

func _refresh() -> void:
	for slot in _rows:
		_rows[slot].text = "%s: < %s >" % [slot, RobotParts.get_part(slot)["name"]]
	_info.text = RobotParts.get_part(_slot)["info"]

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
