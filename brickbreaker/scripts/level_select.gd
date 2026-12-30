extends Control
## The stages of a level and its boss. Clearing one opens the next, and all of them can be replayed.

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const STAGE_INFO := {
	1: "Mostly red bricks, which give scrap",
	2: "Red bricks give scrap, purple ones give crystal",
	3: "Purple bricks give crystal, golden ones sometimes give brass",
	4: "Craft a weapon first: it makes the ball hurt the boss much more",
}

func _ready() -> void:
	$Materials.show_owned()
	$SkillsButton.text = Skills.button_text()
	$RobotLevel.text = "Robot level %d" % Skills.level()
	$ExpLabel.text = Skills.progress_text()
	for stage in range(1, GameManager.STAGE_COUNT + 1):
		var button: Button = $Stages.get_node("Level%dButton" % stage)
		var state := "Cleared" if stage <= Inventory.stages_cleared else ("Open" if Inventory.is_unlocked(stage) else "Locked")
		button.text = "%s\n%s" % ["BOSS" if stage == GameManager.BOSS_STAGE else "STAGE %d" % stage, state]
		if Inventory.is_unlocked(stage):
			button.text += "\nNo more EXP" if Skills.is_mastered(stage) else "\nEXP to LV %d" % Skills.stage_max_level(stage)
		button.disabled = not Inventory.is_unlocked(stage)
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.pressed.connect(_on_level_button_pressed.bind(stage))
		button.focus_entered.connect(func(): $Info.text = "%s\n%s" % [STAGE_INFO[stage], _exp_info(stage)])
	var newest := mini(Inventory.stages_cleared + 1, GameManager.STAGE_COUNT)
	$Stages.get_node("Level%dButton" % newest).grab_focus()

func _exp_info(stage: int) -> String:
	if not Skills.is_mastered(stage):
		return "Gives EXP until robot level %d" % Skills.stage_max_level(stage)
	return "The robot has the highest level" if Skills.level() == Skills.MAX_LEVEL \
			else "Your robot is too strong to gain EXP here. Harder stages still give it"

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()

func _on_level_button_pressed(level_number: int) -> void:
	GameManager.reset_game()
	GameManager.load_level(level_number)

func _on_workshop_button_pressed() -> void:
	GameManager.open_workshop()

func _on_skills_button_pressed() -> void:
	GameManager.open_skill_tree()

func _on_back_button_pressed() -> void:
	GameManager.go_to_main_menu()
