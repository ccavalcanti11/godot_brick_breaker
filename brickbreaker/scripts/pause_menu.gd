extends CanvasLayer

func _ready() -> void:
	$Center/VBoxContainer/ResumeButton.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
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

func _on_main_menu_button_pressed() -> void:
	GameManager.go_to_main_menu()
