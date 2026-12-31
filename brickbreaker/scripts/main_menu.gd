extends Control
## The title. Everything between two stages is one press behind PLAY, as three tabs.

const Kit = preload("res://scripts/menu_kit.gd")
const SettingsPanel = preload("res://scripts/settings_panel.gd")
const BUTTON_LEFT := 210.0
const BUTTON_SIZE := Vector2(220, 48)

var _buttons := Control.new()

func _ready() -> void:
	add_to_group("hints")
	_buttons.name = "Buttons"
	add_child(_buttons)
	var play := Kit.add_button(_buttons, "PlayButton", "PLAY", Rect2(Vector2(BUTTON_LEFT, 150), BUTTON_SIZE), GameManager.go_to_stage_select, Kit.TITLE)
	Kit.add_button(_buttons, "SettingsButton", "SETTINGS", Rect2(Vector2(BUTTON_LEFT, 208), BUTTON_SIZE), _on_settings_button_pressed)
	Kit.add_button(_buttons, "QuitButton", "QUIT", Rect2(Vector2(BUTTON_LEFT, 266), BUTTON_SIZE), get_tree().quit)
	Kit.set_tag(play, "NEW GEAR" if RobotParts.has_news() else "")
	play.grab_focus()

func refresh_hints() -> void:
	queue_redraw()

func _on_settings_button_pressed() -> void:
	var panel := SettingsPanel.new()
	_buttons.hide()
	add_child(panel)
	panel.position = Vector2(170, 22)
	panel.closed.connect(func():
		_buttons.show()
		_buttons.get_node("SettingsButton").grab_focus()
		queue_redraw())
	queue_redraw()

func _draw() -> void:
	Kit.draw_wall(self)
	if not _buttons.visible:
		return
	Kit.write(self, Vector2(320, 90), "ROBOT BRICK BREAKER", Color.WHITE, Kit.HUGE, Kit.CENTER)
	Kit.write_hints(self, Vector2(250, 341), [["{menu_move}", "move"], ["{accept}", "select"]])
