extends Node
## Keyboard and controller support shared by every menu. It also holds the nodes for controllers and phones. Godot already moves between buttons
## with the arrow keys and the D-pad. This adds W/A/S/D, going around from the last button to the first,
## and picking a button again when none is highlighted.

const Controls = preload("res://scripts/controls.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const Settings = preload("res://scripts/settings.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const EXTRA_KEYS := {"ui_up": KEY_W, "ui_down": KEY_S, "ui_left": KEY_A, "ui_right": KEY_D}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # The pause menu needs it too
	Settings.load_settings()
	Kit.apply_text_size()
	Sfx.refresh_volume()
	add_child(Controls.new())
	add_child(PhoneScreen.new())
	for action in EXTRA_KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = EXTRA_KEYS[action]
		InputMap.action_add_event(action, key)

## Only gets the key presses that did not already move the highlight.
func _unhandled_input(event: InputEvent) -> void:
	var forward := event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right")
	var back := event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left")
	if not forward and not back:
		return
	var buttons := _get_buttons()
	if buttons.is_empty():
		return
	var nothing_selected := get_viewport().gui_get_focus_owner() == null
	if not nothing_selected and get_tree().current_scene.has_node("TabBar"):
		return # These screens are wide, so going around would jump across them
	buttons[0 if forward or nothing_selected else -1].grab_focus()
	get_viewport().set_input_as_handled()

func _get_buttons() -> Array:
	if get_tree().current_scene == null:
		return []
	return get_tree().current_scene.find_children("*", "Button", true, false).filter(
		func(button: Button): return button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE)
