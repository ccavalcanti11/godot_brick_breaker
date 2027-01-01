extends Control
## The controls on the screen of a phone or tablet: a pad to move on the left, and buttons on the right.
## The HUD holds it, and it only shows while the player uses the touch screen. Fingers stay beside the
## field (rule V45). Every button presses the same action as its key, so the stage does not know the difference.

const Controls = preload("res://scripts/controls.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const Items = preload("res://scripts/items.gd")
const WeaponSheet = preload("res://assets/sprites/robot_weapon.png")
const WEAPON_FRAME := Vector2(48, 64)

const FIELD_LEFT := 120.0 # The outer edges of the walls
const FIELD_RIGHT := 520.0
const EDGE := 6.0 # From the buttons to the edge of the screen
const SMALL := 24.0 # Radius
const LARGE := 45.0
const REACH := 14.0 # A finger this far outside a button still presses it
const PAD_HEIGHT := 140.0
const PAUSE_PLACE := Rect2(0, 100, 60, 34) # From the left edge

## Where the middle of each button is, from the bottom right corner. Phones have room for an arc
## around the swing, where the thumb turns. Tablets are less wide and get two columns.
const ARC := {
	"swing": Vector2(-50, -52), "dash": Vector2(-127, -30), "special": Vector2(-118, -94),
	"repair": Vector2(-73, -130), "ball": Vector2(-24, -155), "swap": Vector2(-79, -187),
}
const COLUMNS := {
	"swing": Vector2(-46, -50), "special": Vector2(-80, -128), "dash": Vector2(-24, -128),
	"repair": Vector2(-80, -184), "ball": Vector2(-24, -184), "swap": Vector2(-24, -240),
}
const ARC_WIDTH := 152.0

const ACTIONS := {"dash": "dash", "special": "special_attack", "repair": "use_repair", "ball": "use_ball", "swap": "weapon_next"}

# The pad
const FULL_SPEED := 16.0 # Pixels the thumb slides for full speed
const STILL := 3.0 # Smaller moves are only a trembling thumb
const MIDDLE := 10.0 # Touching this close to the middle line does not move the robot yet

const OUTLINE := Color("0c0810")
const BACK := Color("2b3350")
const RIM := Color("6a7488")
const LIGHT := Color("dfe7f2")
const FILL := Color("0b7a9c")
const GOLD_FILL := Color("d68e22")
const READY := Color("4cc9f0")
const GOLD := Color("ffcc5c")
const SWING := Color("73275c")
const LOW := Color("ff7a7a")
const GOOD := Color("5fd38d")

var game: Node2D

var _places := {} # Middle of each button that shows
var _pad := Rect2()
var _pause := Rect2()
var _fingers := {} # Finger number -> the button it holds, "move" or "pause"
var _held := {} # Button -> the action it pressed
var _anchor := 0.0 # Where the thumb would stand still
var _way := 0.0 # -1 to 1

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group("hints")
	add_to_group("screen")
	refresh_hints()

func _exit_tree() -> void:
	_let_go()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_let_go()

func refresh_hints() -> void:
	visible = Controls.kind == Controls.TOUCH
	if not visible:
		_let_go()
	fit_screen()

func fit_screen() -> void:
	var area := PhoneScreen.get_area()
	var corner := area.end - Vector2(EDGE, EDGE)
	var left := area.position.x + EDGE
	_pad = Rect2(left, corner.y - PAD_HEIGHT, FIELD_LEFT - EDGE - left, PAD_HEIGHT)
	_pause = Rect2(PAUSE_PLACE.position + Vector2(left, 0), PAUSE_PLACE.size)
	var plan: Dictionary = ARC if corner.x - FIELD_RIGHT - EDGE >= ARC_WIDTH else COLUMNS
	_places.clear()
	for button in plan:
		_places[button] = (corner + plan[button]).round()

## A button shows only once the player has something for it (rule A5).
func is_shown(button: String) -> bool:
	match button:
		"dash": return RobotParts.get_stat("dash") > 0
		"swap": return RobotParts.get_usable_places().size() > 1
		"repair", "ball": return game.ui.get_item(button)[2]
	return true

func get_place(button: String) -> Vector2:
	return _places[button]

# --- Fingers ---

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var at: Vector2 = event.position - get_canvas_transform().origin
	if event is InputEventScreenDrag:
		if _fingers.get(event.index, "") == "move":
			_slide(at.x)
	elif event.pressed and not event.canceled:
		_touch(event.index, at)
	else:
		_lift(event.index)

func _touch(finger: int, at: Vector2) -> void:
	if game.state == game.State.ENDED:
		return
	# Android repeats the first press when a finger rests for about half a second (a long press), without
	# lifting it. Starting over then would empty the strength bar and move the middle of the pad.
	if finger in _fingers and _fingers[finger] == ("move" if at.x < FIELD_LEFT else _find_button(at)):
		return
	_lift(finger)
	if at.x < FIELD_LEFT:
		if _pause.grow(EDGE).has_point(at):
			game.pause()
		elif at.y > _pause.end.y + EDGE and not "move" in _fingers.values():
			_fingers[finger] = "move"
			var from_middle := at.x - _pad.get_center().x
			# A tap on an arrow moves at once. After that, sliding a little back turns around.
			_anchor = at.x - (signf(from_middle) * FULL_SPEED if absf(from_middle) > MIDDLE else 0.0)
			_slide(at.x)
		return
	var button := _find_button(at)
	if button == "" or button in _held:
		return
	_fingers[finger] = button
	var action: String = ACTIONS.get(button, "player_hit")
	_held[button] = action
	Input.action_press(action)

func _find_button(at: Vector2) -> String:
	var found := ""
	var nearest := REACH
	for button in _places:
		var gap: float = at.distance_to(_places[button]) - _get_radius(button)
		if gap < nearest and is_shown(button):
			nearest = gap
			found = button
	return found

func _lift(finger: int) -> void:
	var what: String = _fingers.get(finger, "")
	_fingers.erase(finger)
	if what == "move":
		_move(0.0)
	elif what in _held:
		Input.action_release(_held[what])
		_held.erase(what)

func _let_go() -> void:
	for finger in _fingers.keys():
		_lift(finger)

## The point where the robot stands still follows the thumb, so turning around never takes a long way back.
func _slide(x: float) -> void:
	_anchor = clampf(_anchor, x - FULL_SPEED, x + FULL_SPEED)
	var tilt := x - _anchor
	_move(tilt / FULL_SPEED if absf(tilt) > STILL else 0.0)

func _move(way: float) -> void:
	_way = way
	for side in [["move_left", -way], ["move_right", way]]:
		if side[1] > 0.0:
			Input.action_press(side[0], side[1])
		elif Input.is_action_pressed(side[0]):
			Input.action_release(side[0])

# --- Drawing ---

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _get_radius(button: String) -> float:
	return LARGE if button == "swing" else SMALL

func _draw() -> void:
	if game.state == game.State.ENDED:
		return
	_draw_pad()
	_draw_box(_pause)
	for x in [-6.0, 2.0]:
		draw_rect(Rect2(_pause.get_center() + Vector2(x, -7), Vector2(4, 14)), LIGHT)
	for button in _places:
		if is_shown(button):
			_draw_button(button)

func _draw_pad() -> void:
	_draw_box(_pad)
	var middle := _pad.get_center()
	draw_rect(Rect2(middle.x - 1, _pad.position.y + 30, 2, _pad.size.y - 60), RIM)
	for side in [-1.0, 1.0]:
		var tip := middle + Vector2(side * (_pad.size.x / 2.0 - 12.0), 0)
		var color := GOLD if _way * side > 0.0 else LIGHT
		for column in 22: # Drawn in columns, so the edge stays hard
			draw_rect(Rect2(tip.x - side * column - (1.0 if side > 0.0 else 0.0), tip.y - column, 1, column * 2 + 1), color)

func _draw_box(box: Rect2) -> void:
	draw_rect(box.grow(2), OUTLINE)
	draw_rect(box, RIM)
	draw_rect(box.grow(-1), Color("121726"))

func _draw_button(button: String) -> void:
	var at: Vector2 = _places[button]
	var radius := _get_radius(button)
	var pressed: bool = button in _held
	var share := _get_share(button)
	draw_circle(at, radius + 2.0, OUTLINE)
	draw_circle(at, radius, GOLD if pressed else (READY if share >= 1.0 else RIM))
	draw_circle(at, radius - 1.5, SWING if button == "swing" else BACK)
	if share > 0.0:
		_draw_fill(at, radius - 1.5, minf(share, 1.0), GOLD_FILL if button == "swing" and game.player.is_power_ready() else FILL)
	var label := button.to_upper()
	match button:
		"swing":
			_draw_weapon(RobotParts.get_held(), at + Vector2(0, -6), 1.0)
			_draw_uses(at + Vector2(0, 30))
		"swap":
			var next := RobotParts.get_next_place(RobotParts.in_hand, 1)
			_draw_weapon(RobotParts.loadout[next] if next >= 0 else "", at + Vector2(0, -5), 0.5)
		"special":
			label = String(RobotParts.get_stat("special")).to_upper()
		"ball", "repair":
			var shown: Array = game.ui.get_item(button)
			var tint := Color(1, 1, 1, 1.0 if shown[1] > 0 else 0.35)
			var icon := Vector2.ONE * Items.ICON_SIZE
			draw_texture_rect_region(load(Items.SHEET_PATH), Rect2(at - icon / 2.0 - Vector2(0, 5), icon),
					Rect2(Vector2(shown[0]["frame"] * Items.ICON_SIZE, 0), icon), tint)
			label = "x%d" % shown[1]
			if button == "ball" and not game.loaded.is_empty():
				draw_arc(at, radius - 3.0, 0.0, TAU, 32, GOLD, 2.0)
	var low := 23.0 if button == "swing" else (15.0 if button in ["ball", "repair", "swap"] else 3.0)
	_write(label, at + Vector2(0, low))

## How full a button is: the special bar, or the dash on its way back (rule K8), or the strength bar. Below 0 it has nothing to fill.
func _get_share(button: String) -> float:
	match button:
		"special": return game.special_bar.value
		"dash": return game.player.get_dash_share()
		"swing": return minf(game.player.get_power_share(), 0.99) if game.player.is_winding_up() else -1.0
	return -1.0

## The circle fills up from below, row by row.
func _draw_fill(at: Vector2, radius: float, share: float, color: Color) -> void:
	for row in range(ceili(radius - radius * 2.0 * share), floori(radius)):
		var half := floorf(sqrt(maxf(0.0, radius * radius - row * row)))
		draw_rect(Rect2(at.x - half, at.y + row, half * 2.0, 1), color)

func _draw_weapon(key: String, at: Vector2, size: float) -> void:
	var box := WEAPON_FRAME * size
	draw_texture_rect_region(WeaponSheet, Rect2((at - box / 2.0).round(), box), Rect2(Vector2(RobotParts.get_kind(key) * WEAPON_FRAME.x, 0), WEAPON_FRAME))

## How many hits the weapon has left, as in the quick slots
func _draw_uses(at: Vector2) -> void:
	var key: String = RobotParts.get_held()
	var full: int = RobotParts.get_weapon(key).get("uses", -1)
	if full <= 0:
		return
	var left := RobotParts.get_weapon_uses(key)
	var bar := Rect2(at - Vector2(16, 1), Vector2(32, 3))
	draw_rect(bar.grow(1), OUTLINE)
	draw_rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * left / full), bar.size.y)), LOW if left <= 10 else GOOD)

func _write(text: String, at: Vector2) -> void:
	var font := get_theme_default_font()
	var letters := get_theme_default_font_size()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var from := Vector2(roundf(at.x - width / 2.0), at.y + floorf(letters / 8.0) * 2.0 - 2.0)
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 4, OUTLINE)
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, LIGHT)
