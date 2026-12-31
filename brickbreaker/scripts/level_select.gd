extends Control
## The stages of each world and its boss. Clearing one opens the next, and all of them can be replayed.
## The second world stays hidden until the first boss is beaten.

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const STAGE_INFO := {
	1: "Mostly scrap bricks, which give scrap",
	2: "Scrap bricks, and crystal bricks for crystal",
	3: "Crystal bricks, and gear bricks for brass",
	4: "Craft a weapon first: it makes the ball hurt the boss much more",
	5: "Ice bricks for ice. Frost only cracks from a ball you swing at",
	6: "Cobalt under steel plates: get the ball behind the wall",
	7: "Freezers bring the frost back. Break them first",
	8: "It uses all three lessons. A Heated bat hurts it the most",
}
## How far the rest of the screen moves, up and down, to make room for the second world
const ROOM_ABOVE := 36.0
const ROOM_BELOW := 42.0

func _ready() -> void:
	if Inventory.is_unlocked(GameManager.WORLD_2_STAGE):
		_show_second_world()
	$Materials.show_owned()
	$WorkshopButton.text = "WORKSHOP: NEW GEAR" if RobotParts.has_news() else "WORKSHOP"
	$SkillsButton.text = Skills.button_text()
	$RobotLevel.text = "Robot level %d" % Skills.level()
	$ExpLabel.text = Skills.progress_text()
	for stage in range(1, GameManager.STAGE_COUNT + 1):
		var button: Button = _get_button(stage)
		var state := "Cleared" if stage <= Inventory.stages_cleared else ("Open" if Inventory.is_unlocked(stage) else "Locked")
		button.text = "%s\n%s" % ["BOSS" if stage in GameManager.BOSS_STAGES else "STAGE %d" % stage, state]
		if Inventory.is_unlocked(stage):
			button.text += "\nNo more EXP" if Skills.is_mastered(stage) else "\nEXP to LV %d" % Skills.stage_max_level(stage)
		button.disabled = not Inventory.is_unlocked(stage)
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.pressed.connect(_on_level_button_pressed.bind(stage))
		button.focus_entered.connect(func(): $Info.text = "%s\n%s" % [STAGE_INFO[stage], _exp_info(stage)])
	var newest := mini(Inventory.stages_cleared + 1, GameManager.STAGE_COUNT)
	_get_button(newest).grab_focus()

func _get_button(stage: int) -> Button:
	return ($Stages2 if stage >= GameManager.WORLD_2_STAGE else $Stages).get_node("Level%dButton" % stage)

func _show_second_world() -> void:
	$Title2.show()
	$Stages2.show()
	for node: Control in [$Title, $RobotLevel, $ExpBar, $ExpLabel, $Stages]:
		node.position.y -= ROOM_ABOVE
	for node: Control in [$Info, $WorkshopButton, $SkillsButton, $Materials]:
		node.position.y += ROOM_BELOW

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
