extends Control
## The settings, opened from the title and from pause (rule U18). Accept changes a setting, and left and right do too.

signal closed

const Controls = preload("res://scripts/controls.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const Settings = preload("res://scripts/settings.gd")
const SIZE := Vector2(300, 316)
const ROW := Rect2(12, 42, 276, 46)
const ROW_STEP := 54.0
const CHOICES := Rect2(116, 7, 152, 32) # In a row
const ROWS := [["TextSize", "Text size"], ["Shake", "Screen shake"], ["Flashes", "Flashes"], ["Sound", "Sound"]]
const SOUND := 3

var _rows: Array[Button] = []

func _ready() -> void:
	add_to_group("hints")
	size = SIZE
	for index in ROWS.size():
		var row := Kit.add_button(self, ROWS[index][0] + "Button", "", Rect2(ROW.position + Vector2(0, index * ROW_STEP), ROW.size), _on_row_pressed.bind(index))
		row.draw.connect(_draw_row.bind(row, index))
		row.gui_input.connect(_on_row_input.bind(index))
		_rows.append(row)
	_rows.append(Kit.add_button(self, "DoneButton", "DONE", Rect2(ROW.position.x, 260, ROW.size.x, 44), close))
	for index in _rows.size():
		_rows[index].focus_neighbor_top = _rows[index].get_path_to(_rows[index - 1])
		_rows[index].focus_neighbor_bottom = _rows[index].get_path_to(_rows[(index + 1) % _rows.size()])
		for side in [SIDE_LEFT, SIDE_RIGHT]:
			_rows[index].set_focus_neighbor(side, _rows[index].get_path_to(_rows[index]))
	_rows[0].grab_focus()

func close() -> void:
	closed.emit()
	queue_free()

func refresh_hints() -> void:
	queue_redraw()
	for row in _rows:
		row.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action("ui_accept"):
		return # Enter pauses too, but here it presses a button
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()

## Left and right on a row
func _on_row_input(event: InputEvent, index: int) -> void:
	var step := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if step == 0:
		return
	_rows[index].accept_event()
	change(index, step)

## A press on the sound bar sets it to that place. The rest have two choices, so a press takes the other one.
func _on_row_pressed(index: int) -> void:
	if index != SOUND:
		change(index, -1 if _is_on(index) else 1)
		return
	var x := _rows[SOUND].get_local_mouse_position().x - CHOICES.position.x
	if Controls.kind == Controls.TOUCH and x >= -12.0:
		_set_volume(roundi(x / CHOICES.size.x * Settings.MAX_VOLUME))
	else: # With a key it goes up, and then starts again from silence
		_set_volume(wrapi(Settings.volume + 1, 0, Settings.MAX_VOLUME + 1))

func change(index: int, step: int) -> void:
	match index:
		0: Settings.large_text = step > 0
		1: Settings.shake = step > 0
		2: Settings.flashes = step > 0
		SOUND:
			_set_volume(Settings.volume + step)
			return
	Sfx.play("block")
	_finish()

func _set_volume(volume: int) -> void:
	Settings.volume = clampi(volume, 0, Settings.MAX_VOLUME)
	Sfx.refresh_volume()
	Sfx.play("swing_hit")
	_finish()

func _finish() -> void:
	Settings.save_settings()
	Kit.apply_text_size()
	get_tree().call_group("hints", "refresh_hints")

func _is_on(index: int) -> bool:
	return [Settings.large_text, Settings.shake, Settings.flashes][index]

func _draw() -> void:
	Kit.draw_plate(self, Rect2(Vector2.ZERO, SIZE))
	Kit.write(self, Vector2(SIZE.x / 2.0, 23), "SETTINGS", Color.WHITE, Kit.BIG, Kit.CENTER)

func _draw_row(row: Button, index: int) -> void:
	Kit.write(row, Vector2(10, ROW.size.y / 2.0), ROWS[index][1], Kit.TEXT, Kit.SENTENCE)
	if index == SOUND:
		Kit.draw_bar(row, Rect2(CHOICES.position + Vector2(0, 8), Vector2(CHOICES.size.x, 16)), float(Settings.volume) / Settings.MAX_VOLUME, Kit.HELP)
		return
	var names := ["NORMAL", "LARGE"] if index == 0 else ["OFF", "ON"]
	for choice in 2:
		var place := Rect2(CHOICES.position + Vector2(choice * 78, 0), Vector2(74, CHOICES.size.y))
		var chosen := int(_is_on(index)) == choice
		row.draw_rect(place, Kit.EDGE)
		row.draw_rect(place.grow(-1), Kit.HELP if chosen else Kit.WALL)
		Kit.write(row, place.get_center(), names[choice], Kit.EDGE if chosen else Kit.HELP, Kit.SMALL, Kit.CENTER)
