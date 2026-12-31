extends Node
## Every action of the game, with its keys and controller buttons, and how to show them on screen.
## MenuNavigation adds this node when the game starts. The rest is static, so any script can use it
## after preloading this file.
##
## Text on screen names an action in braces: Controls.fill("{launch_ball}: launch") gives
## "SPACE: launch" on a keyboard, the icon of the right button on a controller, and the word on the
## button of a touch screen (see touch_controls.gd).
## Nodes in the "hints" group get a call to refresh_hints() when the player changes device.

## Godot names buttons by where they are, as on an Xbox controller: A is always the bottom one.
const STICK_ICON := 26 # Places in the icon font. 24 and 25 are the triggers.
const DPAD_ICON := 27

## `name` is what a keyboard player reads. The first button is the one shown on screen.
## `touch` is the word on the button of a touch screen. The special's button lights up with
## its own name, so the bar under the robot only says that it is ready.
## `keys` are only for actions that are not in the Input Map of the project settings.
## During a stage the D-pad is a cross of quick slots, and the HUD has the same shape (see
## quick_slots.gd): weapons to the sides, the repair above and the special ball below. The left and
## right arrow keys move the robot, so on the keyboard up and down swap weapons.
const ACTIONS := {
	"launch_ball": {"name": "SPACE", "touch": "LAUNCH", "buttons": [JOY_BUTTON_A]},
	"player_hit": {"name": "F", "touch": "SWING", "buttons": [JOY_BUTTON_X], "trigger": JOY_AXIS_TRIGGER_RIGHT},
	"special_attack": {"name": "R", "touch": "READY", "buttons": [JOY_BUTTON_Y]},
	"dash": {"name": "SHIFT", "touch": "DASH", "keys": [KEY_SHIFT], "buttons": [JOY_BUTTON_B], "trigger": JOY_AXIS_TRIGGER_LEFT},
	"use_ball": {"name": "Q", "touch": "its button", "keys": [KEY_Q], "buttons": [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_LEFT_SHOULDER]},
	"use_repair": {"name": "E", "touch": "its button", "keys": [KEY_E], "buttons": [JOY_BUTTON_DPAD_UP, JOY_BUTTON_RIGHT_SHOULDER]},
	"weapon_previous": {"name": "Down", "keys": [KEY_DOWN], "buttons": [JOY_BUTTON_DPAD_LEFT]},
	"weapon_next": {"name": "Up", "keys": [KEY_UP], "buttons": [JOY_BUTTON_DPAD_RIGHT]},
	"weapon_1": {"name": "1", "keys": [KEY_1, KEY_KP_1], "buttons": []},
	"weapon_2": {"name": "2", "keys": [KEY_2, KEY_KP_2], "buttons": []},
	"weapon_3": {"name": "3", "keys": [KEY_3, KEY_KP_3], "buttons": []},
	"tab_previous": {"name": "Q", "keys": [KEY_Q], "buttons": [JOY_BUTTON_LEFT_SHOULDER]}, # Between the stages, the workshop and the skills
	"tab_next": {"name": "E", "keys": [KEY_E], "buttons": [JOY_BUTTON_RIGHT_SHOULDER]},
	"pause": {"name": "Esc", "buttons": [JOY_BUTTON_START]},
}

## Hints that are not one action: what the keyboard shows, and the icons on a controller. A touch screen needs none.
const OTHER_HINTS := {
	"move": ["A / D or arrows", [STICK_ICON]],
	"weapon_swap": ["Up / down", [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]],
	"menu_move": ["Arrows", [DPAD_ICON]],
}

const ICON_FONT := "res://assets/fonts/button_icons.fnt"
const FONTS := ["res://assets/fonts/silkscreen.res", "res://assets/fonts/jersey_10.ttf"]
const FIRST_ICON := 0xE000 # Each kind of controller has 32 places in the icon font
const KINDS := ["xbox", "playstation", "nintendo"]
const TOUCH := "touch"
const PHONE_KEYS := [KEY_BACK, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE] # Not a keyboard
const VENDORS := {"1118": "xbox", "1356": "playstation", "1406": "nintendo"} # USB ids: 045e, 054c, 057e
const NAMES := { # Android only tells the name. Looked up in this order.
	"xbox": ["xbox"],
	"playstation": ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"],
	"nintendo": ["nintendo", "switch", "joy-con", "pro controller"],
}

const STICK_ON := 0.6 # How far the stick goes before it moves the highlight in a menu
const STICK_OFF := 0.4
const REPEAT_DELAY := 0.4 # Seconds a direction is held before it repeats
const REPEAT_GAP := 0.12

static var kind := "" # What the player is using: one of KINDS, TOUCH, or empty for the keyboard

var _pads := {} # Kind of each connected controller, by device number
var _device := -1 # The controller in use
var _held := "" # Direction held in a menu
var _repeats := false
var _repeat_wait := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # The pause menu needs it too
	kind = _get_own_kind()
	Input.ignore_joypad_on_unfocused_application = true
	for font: Font in FONTS.map(func(path): return load(path)):
		font.fallbacks = [load(ICON_FONT)] as Array[Font]
	_create_actions()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for device in Input.get_connected_joypads():
		_on_joy_connection_changed(device, true)

# --- Text on screen ---

static func fill(text: String) -> String:
	if kind == TOUCH:
		return text.format(_get_touch_hints())
	var hints := {"accept": "Enter", "cancel": "Esc"}
	if kind != "":
		hints["accept"] = _icon(_accept_button(kind))
		hints["cancel"] = _icon(_cancel_button(kind))
	for action in ACTIONS:
		var buttons: Array = ACTIONS[action]["buttons"] # The number keys have none
		hints[action] = ACTIONS[action]["name"] if kind == "" or buttons.is_empty() else _icon(buttons[0])
	for hint in OTHER_HINTS:
		hints[hint] = OTHER_HINTS[hint][0] if kind == "" else "".join(OTHER_HINTS[hint][1].map(_icon))
	return text.format(hints)

static func _get_touch_hints() -> Dictionary:
	var hints := {"accept": "OK", "cancel": "BACK"}
	for action in ACTIONS:
		if not hints.has(action):
			hints[action] = ACTIONS[action].get("touch", "")
	for hint in OTHER_HINTS:
		hints[hint] = ""
	return hints

static func _icon(place: int) -> String:
	return String.chr(FIRST_ICON + KINDS.find(kind) * 32 + place)

## Nintendo players confirm with A, which is on the right. On the others it is the bottom button.
static func _accept_button(pad_kind: String) -> JoyButton:
	return JOY_BUTTON_B if pad_kind == "nintendo" else JOY_BUTTON_A

static func _cancel_button(pad_kind: String) -> JoyButton:
	return JOY_BUTTON_A if pad_kind == "nintendo" else JOY_BUTTON_B

# --- Controllers ---

## An unknown controller counts as an Xbox one, the most copied layout.
static func find_kind(pad_name: String, vendor := "") -> String:
	if VENDORS.has(vendor):
		return VENDORS[vendor]
	pad_name = pad_name.to_lower()
	if pad_name == "wireless controller": # What a PS4 controller calls itself
		return "playstation"
	for pad_kind in NAMES:
		if NAMES[pad_kind].any(func(part): return part in pad_name):
			return pad_kind
	return "xbox"

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		add_pad(device, find_kind(Input.get_joy_name(device), str(Input.get_joy_info(device).get("vendor_id", ""))))
	else:
		remove_pad(device)

func add_pad(device: int, pad_kind: String) -> void:
	_pads[device] = pad_kind
	_update_menu_buttons()

## Losing the controller in use, such as to an empty battery, pauses the stage.
func remove_pad(device: int) -> void:
	_pads.erase(device)
	_update_menu_buttons()
	if device == _device:
		_device = -1
		_set_kind(_get_own_kind())
		get_tree().call_group("stage", "pause")

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed \
			or event is InputEventJoypadMotion and absf(event.axis_value) > STICK_ON:
		_use(event.device)
	elif event is InputEventScreenTouch:
		_device = -1
		_set_kind(TOUCH)
	elif event is InputEventKey and event.pressed and not event.keycode in PHONE_KEYS \
			or event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION: # Not a touch
		_use(-1)

func _use(device: int) -> void:
	_device = device
	_set_kind("" if device == -1 else _pads.get(device, "xbox"))

## What the device itself has, without a controller
func _get_own_kind() -> String:
	return TOUCH if OS.has_feature("mobile") else ""

func _set_kind(new_kind: String) -> void:
	if new_kind != kind:
		kind = new_kind
		get_tree().call_group("hints", "refresh_hints")

# --- Actions ---

func _create_actions() -> void:
	for action in ACTIONS:
		var bindings: Dictionary = ACTIONS[action]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in bindings.get("keys", []):
			var key := InputEventKey.new()
			key.physical_keycode = code
			InputMap.action_add_event(action, key)
		for button in bindings["buttons"]:
			_add_button(action, button)
		if bindings.has("trigger"):
			_add_axis(action, bindings["trigger"], 1.0)
	_add_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	# Godot's own stick events would move the highlight again with every small motion of the
	# stick. _process() moves it once instead. The D-pad stays as Godot has it.
	for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		_erase_events(action, func(event): return event is InputEventJoypadMotion)

func _add_button(action: String, button: JoyButton, device := -1) -> void: # -1 is every controller
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = device
	InputMap.action_add_event(action, event)

func _add_axis(action: String, axis: JoyAxis, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = direction
	event.device = -1
	InputMap.action_add_event(action, event)

func _erase_events(action: String, matches: Callable) -> void:
	for event in InputMap.action_get_events(action).filter(matches):
		InputMap.action_erase_event(action, event)

## Which button confirms depends on the controller, and several can be connected at once.
func _update_menu_buttons() -> void:
	for action in ["ui_accept", "ui_cancel"]:
		_erase_events(action, func(event): return event is InputEventJoypadButton)
	for device in _pads:
		_add_button("ui_accept", _accept_button(_pads[device]), device)
		_add_button("ui_cancel", _cancel_button(_pads[device]), device)

# --- The stick in menus, and holding a direction ---

func _process(delta: float) -> void:
	var stick := _stick_direction()
	var direction := stick if stick != "" else _dpad_direction()
	if direction != _held:
		_held = direction
		_repeat_wait = REPEAT_DELAY
		# A direction still held from playing does not run through the menu that opens
		_repeats = get_viewport().gui_get_focus_owner() != null
		if stick != "":
			_step()
	elif _held != "" and _repeats:
		_repeat_wait -= delta
		if _repeat_wait <= 0.0:
			_repeat_wait = REPEAT_GAP
			_step()

func _stick_direction() -> String:
	for device in _pads:
		var tilt := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		var sideways := absf(tilt.x) > absf(tilt.y)
		var amount := tilt.x if sideways else tilt.y
		var direction: String = (["ui_left", "ui_right"] if sideways else ["ui_up", "ui_down"])[int(amount > 0.0)]
		if absf(amount) > (STICK_OFF if direction == _held else STICK_ON):
			return direction
	return ""

func _dpad_direction() -> String:
	var buttons := {JOY_BUTTON_DPAD_UP: "ui_up", JOY_BUTTON_DPAD_DOWN: "ui_down", JOY_BUTTON_DPAD_LEFT: "ui_left", JOY_BUTTON_DPAD_RIGHT: "ui_right"}
	for device in _pads:
		for button in buttons:
			if Input.is_joy_button_pressed(device, button):
				return buttons[button]
	return ""

func _step() -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = _held
		event.pressed = pressed
		Input.parse_input_event(event)
