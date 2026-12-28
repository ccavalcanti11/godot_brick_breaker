extends CanvasLayer
## Shown when a stage is won or lost.

@onready var _title: Label = $Center/VBoxContainer/Title
@onready var _stats: Label = $Center/VBoxContainer/Stats
@onready var _next: Button = $Center/VBoxContainer/NextButton
@onready var _retry: Button = $Center/VBoxContainer/RetryButton

func show_result(won: bool, seconds: float, swings: int, parries: int, blocks: int) -> void:
	var has_next := won and GameManager.has_next_level()
	if not won:
		_title.text = "GAME OVER"
	elif has_next:
		_title.text = "STAGE CLEAR!"
	else:
		_title.text = "ALL STAGES CLEAR!"
	_stats.text = "Score: %d\nTime: %d:%02d\nSwing hits: %d (%d parries)\nBlocks: %d" % [
		GameManager.current_score, int(seconds) / 60, int(seconds) % 60, swings, parries, blocks]
	_next.visible = has_next
	# A short wait, so a key still held from playing does not press a button
	await get_tree().create_timer(0.4).timeout
	(_next if has_next else _retry).grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_main_menu_button_pressed()

func _on_next_button_pressed() -> void:
	GameManager.load_level(GameManager.current_level + 1)

func _on_retry_button_pressed() -> void:
	GameManager.retry_level()

func _on_main_menu_button_pressed() -> void:
	GameManager.go_to_main_menu()
