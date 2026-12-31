extends CenterContainer
## Tells the player what a new material unlocked: a large picture of the first item, on the robot, and how
## many more there are. It covers the results of a stage until it is closed.

signal closed

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const MaterialBar = preload("res://scripts/material_bar.gd")
const UnlockToast = preload("res://scripts/unlock_toast.gd")
const RobotVisual = preload("res://scenes/RobotVisual.tscn")
const SIZE := Vector2(460, 236)
const TEXT_LEFT := 176.0
const READY_TIME := 0.4 # Seconds before a button can be pressed, since one may still be held from playing
const MOST_NAMES := 3 # More than this are only counted

var _key := ""
var _board := Control.new()
var _continue: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.custom_minimum_size = SIZE
	_board.draw.connect(func(): UnlockToast.draw_plate(_board, Rect2(Vector2.ZERO, SIZE)))
	add_child(_board)

## `keys` comes from RobotParts.find_unlocks(). The first weapon gets the picture, or else the first key.
func show_keys(keys: Array[String]) -> void:
	_key = keys[0]
	for key in keys:
		if key.begins_with("weapon/"):
			_key = key
			break
	var part := RobotParts.get_unlock_part(_key)
	var material := RobotParts.get_main_material(part["cost"])
	_add_label("NEW %s UNLOCKED!" % get_type(_key), Rect2(0, 14, SIZE.x, 24), 24, UnlockToast.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_label("You found %s" % Inventory.NAMES[material].to_lower(), Rect2(0, 44, SIZE.x, 12), 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_add_picture(part)
	_add_label(part["name"], Rect2(TEXT_LEFT, 66, 270, 18), 16)
	_add_label(part["info"], Rect2(TEXT_LEFT, 90, 280, 28))
	var cost := HBoxContainer.new()
	cost.set_script(MaterialBar)
	cost.add_theme_constant_override("separation", 3)
	cost.position = Vector2(TEXT_LEFT, 122)
	_board.add_child(cost)
	cost.show_cost(part["cost"])
	_add_label(_get_rest(keys.filter(func(key): return key != _key)), Rect2(TEXT_LEFT, 142, 280, 24), 8, Color("5fd38d"))
	var buttons := VBoxContainer.new()
	buttons.position = Vector2(TEXT_LEFT, 168)
	buttons.custom_minimum_size.x = 220.0
	_board.add_child(buttons)
	var visit := Button.new()
	visit.text = "SEE IT IN THE WORKSHOP"
	visit.pressed.connect(func(): GameManager.open_workshop(_key))
	_continue = Button.new()
	_continue.text = "CONTINUE"
	_continue.pressed.connect(close)
	buttons.add_child(visit)
	buttons.add_child(_continue)
	Sfx.play("special_ready", 0.0)
	for button in [visit, _continue]:
		button.disabled = true
	await get_tree().create_timer(READY_TIME).timeout
	for button in [visit, _continue]:
		button.disabled = false
	visit.grab_focus()

static func get_type(key: String) -> String:
	match key.get_slice("/", 0):
		"weapon": return "WEAPON"
		"ball": return "BALL"
		"repair": return "REPAIR KIT"
	return "ROBOT PART"

func close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _continue and not _continue.disabled:
			close()

## The robot holds the new weapon or wears the new part.
func _add_picture(part: Dictionary) -> void:
	var slot := _key.get_slice("/", 0)
	if slot in Items.SLOTS:
		var icon := TextureRect.new()
		icon.texture = Items.icon(part["frame"])
		icon.position = Vector2(56, 90)
		icon.scale = Vector2(4, 4)
		_board.add_child(icon)
		return
	var robot := RobotVisual.instantiate()
	robot.holds_weapon = true
	robot.position = Vector2(78, 212)
	robot.scale = Vector2(2, 2)
	_board.add_child(robot)
	var wearing := RobotParts.equipped.duplicate()
	wearing[slot] = int(_key.get_slice("/", 1))
	robot.refresh(wearing)
	robot.mood = robot.Mood.WIN

func _get_rest(keys: Array) -> String:
	if keys.is_empty():
		return ""
	var names := func(key): return RobotParts.get_unlock_part(key)["name"]
	if keys.size() <= MOST_NAMES:
		return "Also new: " + ", ".join(keys.map(names))
	var weapons := keys.filter(func(key): return key.begins_with("weapon/"))
	var items := keys.filter(func(key): return key.get_slice("/", 0) in Items.SLOTS).size()
	var texts := weapons.map(names)
	for each in [[keys.size() - weapons.size() - items, "robot part"], [items, "item"]]:
		if each[0] > 0:
			texts.append("%d %s%s" % [each[0], each[1], "" if each[0] == 1 else "s"])
	return "Also new: " + ", ".join(texts)

func _add_label(text: String, place: Rect2, font_size := 8, color := Color.WHITE, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var label := Label.new()
	label.text = text
	label.position = place.position
	label.size = place.size
	label.modulate = color
	label.horizontal_alignment = side
	label.add_theme_font_size_override("font_size", font_size)
	_board.add_child(label)
