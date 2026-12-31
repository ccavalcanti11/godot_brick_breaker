extends Control
## Tells the player what a new material unlocked: a large picture of the first item, on the robot, and how
## many more there are. It covers the results of a stage until it is closed (rules U13 and U15).

signal closed

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const RobotVisual = preload("res://scenes/RobotVisual.tscn")
const PLATE := Rect2(70, 24, 500, 312)
const TEXT_LEFT := 256.0
const TEXT_WIDTH := 300.0
const READY_TIME := 0.4 # Seconds before a button can be pressed, since one may still be held from playing
const MOST_NAMES := 2 # More than this are only counted

var _key := ""
var _rest := ""
var _visit: Button
var _continue: Button

func _ready() -> void:
	size = PhoneScreen.BASE
	position = PhoneScreen.get_offset()

## `keys` comes from RobotParts.find_unlocks(). The first weapon gets the picture, or else the first key.
func show_keys(keys: Array[String]) -> void:
	_key = keys[0]
	for key in keys:
		if key.begins_with("weapon/"):
			_key = key
			break
	_rest = _get_rest(keys.filter(func(key): return key != _key))
	_add_picture(RobotParts.get_unlock_part(_key))
	_visit = Kit.add_button(self, "VisitButton", "SEE IT IN THE WORKSHOP", Rect2(90, 276, 290, 48), func(): GameManager.open_workshop(_key))
	_continue = Kit.add_button(self, "ContinueButton", "CONTINUE", Rect2(392, 276, 158, 48), close)
	queue_redraw()
	Sfx.play("special_ready", 0.0)
	for button in [_visit, _continue]:
		button.disabled = true
	await get_tree().create_timer(READY_TIME).timeout
	for button in [_visit, _continue]:
		button.disabled = false
	_visit.grab_focus()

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
		icon.position = Vector2(132, 130)
		icon.scale = Vector2(4, 4)
		add_child(icon)
		return
	var robot := RobotVisual.instantiate()
	robot.holds_weapon = true
	robot.position = Vector2(154, 248)
	robot.scale = Vector2(2, 2)
	add_child(robot)
	var wearing := RobotParts.equipped.duplicate()
	wearing[slot] = int(_key.get_slice("/", 1))
	robot.refresh(wearing)
	robot.mood = robot.Mood.WIN

func _draw() -> void:
	Kit.draw_wall(self)
	if _key == "":
		return
	Kit.draw_plate(self, PLATE, Kit.GOLD)
	var part := RobotParts.get_unlock_part(_key)
	Kit.write(self, Vector2(320, 48), "NEW %s UNLOCKED!" % get_type(_key), Kit.GOLD, Kit.BIG, Kit.CENTER)
	Kit.write(self, Vector2(320, 70), "You found %s" % Inventory.NAMES[RobotParts.get_main_material(part["cost"])].to_lower(), Kit.TEXT, Kit.SENTENCE, Kit.CENTER)
	Kit.write(self, Vector2(TEXT_LEFT, 102), part["name"].to_upper(), Color.WHITE, Kit.TITLE)
	var y := 124.0
	for line: String in part["info"].split("\n"):
		var sign_text := line.left(1) if line.left(2) in ["+ ", "- "] else ""
		Kit.write(self, Vector2(TEXT_LEFT, y), sign_text, Kit.GREEN if sign_text == "+" else Kit.RED, Kit.SENTENCE)
		y = Kit.write_lines(self, Vector2(TEXT_LEFT + (0.0 if sign_text == "" else 11.0), y), TEXT_WIDTH - 11.0, line.trim_prefix(sign_text + " "))
	var x := TEXT_LEFT
	for material in part["cost"]:
		var enough: bool = Inventory.amount(material) >= part["cost"][material]
		Kit.draw_material(self, material, Vector2(x - 2, 188), 2)
		Kit.write(self, Vector2(x + 24, 201), "%d/%d" % [Inventory.amount(material), part["cost"][material]], Kit.TEXT if enough else Kit.RED)
		x += 72.0
	Kit.write_lines(self, Vector2(TEXT_LEFT, 230), TEXT_WIDTH, _rest, Kit.GREEN)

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
