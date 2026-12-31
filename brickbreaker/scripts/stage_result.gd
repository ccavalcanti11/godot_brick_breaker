extends CanvasLayer
## Shown when a stage is won or lost.

const Skills = preload("res://scripts/skills.gd")
const UnlockPanel = preload("res://scripts/unlock_panel.gd")

var _news: UnlockPanel # On top of the results until the player closes it
var _ready_to_leave := false # Not yet while a button may still be held from playing

@onready var _title: Label = $Center/VBoxContainer/Title
@onready var _stats: Label = $Center/VBoxContainer/Stats
@onready var _found: HBoxContainer = $Center/VBoxContainer/Found
@onready var _chest: HBoxContainer = $Center/VBoxContainer/Chest
@onready var _next: Button = $Center/VBoxContainer/NextButton
@onready var _retry: Button = $Center/VBoxContainer/RetryButton
@onready var _stages: Button = $Center/VBoxContainer/StagesButton

func show_result(won: bool, seconds: float, swings: int, parries: int, found: Dictionary, chest: Dictionary, items: Array[Dictionary] = []) -> void:
	var has_next := won and GameManager.has_next_level()
	if not won:
		_title.text = "GAME OVER"
	elif GameManager.current_level in GameManager.BOSS_STAGES:
		_title.text = "BOSS DEFEATED!"
	else:
		_title.text = "STAGE CLEAR!"
	_stats.text = "Score: %d   Time: %d:%02d\nSwing hits: %d (%d parries)" % [
		GameManager.current_score, int(seconds) / 60, int(seconds) % 60, swings, parries]
	_show_loot(_found, $Center/VBoxContainer/FoundTitle, found)
	_show_loot(_chest, $Center/VBoxContainer/ChestTitle, chest)
	for item in items:
		$Center/VBoxContainer/ChestTitle.text += "   +1 %s" % item["name"]
	$Center/VBoxContainer/WorkshopButton.text = "WORKSHOP: CRAFT SOMETHING NEW!" if RobotParts.can_craft_new() else ("WORKSHOP: NEW GEAR" if RobotParts.has_news() else "WORKSHOP")
	_next.visible = has_next
	$Center/VBoxContainer/SkillsButton.text = Skills.button_text()
	match GameManager.current_level + 1:
		var next when next in GameManager.BOSS_STAGES: _next.text = "FIGHT THE BOSS"
		GameManager.WORLD_2_STAGE: _next.text = "ENTER THE COOLING PLANT"
		_: _next.text = "NEXT STAGE"
	# A short wait, so a key still held from playing does not press a button
	await get_tree().create_timer(0.4).timeout
	if _news:
		await _news.closed
		_news = null
		$Center.show()
	_ready_to_leave = true
	(_next if has_next else (_stages if won else _retry)).grab_focus()

## What the materials of this stage unlocked in the workshop comes before the results. Call it before show_result().
func show_unlocks(keys: Array[String]) -> void:
	$Center.hide()
	_news = UnlockPanel.new()
	add_child(_news)
	_news.show_keys(keys)

func show_exp(gained: int, level_before: int) -> void:
	var stage := GameManager.current_level
	var text := "EXP: +%d   Level: %d" % [gained, Skills.level()]
	if Skills.level() > level_before:
		text = "EXP: +%d   LEVEL UP: %d to %d" % [gained, level_before, Skills.level()]
	if Skills.is_mastered(stage) and Skills.level() < Skills.MAX_LEVEL:
		text += "   (this stage has no more)"
	$Center/VBoxContainer/Exp.text = text

func _show_loot(bar: HBoxContainer, title: Label, loot: Dictionary) -> void:
	bar.visible = not loot.is_empty()
	title.visible = bar.visible
	var texts := {}
	for material in loot:
		texts[material] = "+%d" % loot[material]
	bar.show_texts(texts)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _ready_to_leave:
		get_viewport().set_input_as_handled()
		_on_stages_button_pressed()

func _on_next_button_pressed() -> void:
	GameManager.load_level(GameManager.current_level + 1)

func _on_retry_button_pressed() -> void:
	GameManager.retry_level()

func _on_workshop_button_pressed() -> void:
	GameManager.open_workshop()

func _on_skills_button_pressed() -> void:
	GameManager.open_skill_tree()

func _on_stages_button_pressed() -> void:
	GameManager.go_to_stage_select()
