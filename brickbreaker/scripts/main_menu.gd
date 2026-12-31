extends Control

func _ready() -> void:
	if RobotParts.has_news():
		$VBoxContainer/VBoxContainer/RobotButton.text = "WORKSHOP: NEW GEAR"
	$VBoxContainer/VBoxContainer/StartButton.grab_focus()

func _on_start_button_pressed() -> void:
	GameManager.go_to_stage_select()

func _on_robot_button_pressed() -> void:
	GameManager.open_workshop()

func _on_quit_button_pressed() -> void:
	get_tree().quit()
