extends CanvasLayer
## Pause: go on, start again, the settings, or leave the stage.

const Kit = preload("res://scripts/menu_kit.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const SettingsPanel = preload("res://scripts/settings_panel.gd")
const SIZE := Vector2(280, 316)
const ALONE := Vector2(180, 22)
const BESIDE := Vector2(20, 22) # While the settings are open
const SETTINGS_PLACE := Vector2(320, 22)

var _board := Control.new()
var _settings: SettingsPanel

func _ready() -> void:
	add_to_group("screen")
	add_to_group("hints")
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_board.name = "Board"
	_board.size = SIZE
	_board.draw.connect(_draw_board)
	add_child(_board)
	var rows := [["ResumeButton", "RESUME", _on_resume_button_pressed], ["RetryButton", "START AGAIN", GameManager.retry_level],
			["SettingsButton", "SETTINGS", _on_settings_button_pressed], ["LeaveButton", "LEAVE STAGE", _on_leave_button_pressed]]
	for index in rows.size():
		Kit.add_button(_board, rows[index][0], rows[index][1], Rect2(20, 48 + index * 56, 240, 48), rows[index][2])
	fit_screen()
	_board.get_node("ResumeButton").grab_focus()

func fit_screen() -> void:
	_board.position = PhoneScreen.get_offset() + (BESIDE if _settings else ALONE)
	if _settings:
		_settings.position = PhoneScreen.get_offset() + SETTINGS_PLACE

func refresh_hints() -> void:
	_board.queue_redraw()

func _draw_board() -> void:
	Kit.draw_plate(_board, Rect2(Vector2.ZERO, SIZE))
	Kit.write(_board, Vector2(SIZE.x / 2.0, 25), "PAUSED", Color.WHITE, Kit.BIG, Kit.CENTER)
	Kit.write(_board, Vector2(SIZE.x / 2.0, 290), "You keep what you found", Kit.HELP, Kit.SENTENCE, Kit.CENTER)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action("ui_accept"):
		return # Enter pauses too, but here it presses a button
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_resume_button_pressed()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		for i in 2: # The same button dashes, so the stage must not see this press
			await get_tree().physics_frame
		_on_resume_button_pressed()

func _on_resume_button_pressed() -> void:
	get_tree().paused = false
	queue_free()

func _on_settings_button_pressed() -> void:
	if _settings:
		return
	_settings = SettingsPanel.new()
	_settings.closed.connect(func():
		_settings = null
		fit_screen()
		_board.get_node("SettingsButton").grab_focus())
	add_child(_settings)
	fit_screen()

func _on_leave_button_pressed() -> void:
	GameManager.go_to_stage_select()
