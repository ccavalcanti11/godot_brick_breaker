extends Node
## Keeps what has to survive a scene change: score, lives and current stage.

const STAGE_COUNT := 8
const BOSS_STAGES := [4, 8]
const WORLD_2_STAGE := preload("res://scripts/inventory.gd").WORLD_2_STAGE
const STAGE_SELECT := "res://scenes/LevelSelect.tscn"

var current_score := 0
var current_lives := 0 # Filled when a stage starts
var current_level := 1

var _score_at_stage_start := 0
var workshop_item := "" # What the workshop shows first, such as "weapon/2"
var _workshop_exit := STAGE_SELECT

signal score_updated(new_score)
signal lives_updated(new_lives)

func reset_game() -> void:
	current_score = 0
	_score_at_stage_start = 0
	current_level = 1
	_refill_lives()
	score_updated.emit(current_score)

func lose_life() -> void:
	current_lives -= 1
	lives_updated.emit(current_lives)

func add_score(amount: int) -> void:
	current_score += amount
	score_updated.emit(current_score)

func has_next_level() -> bool:
	return current_level < STAGE_COUNT

## Starts a stage with full lives. The score carries over from the previous one.
func load_level(level_num: int) -> void:
	current_level = level_num
	_score_at_stage_start = current_score
	_open_game()

## Plays the same stage again, without the points earned in the failed or finished try.
func retry_level() -> void:
	current_score = _score_at_stage_start
	_open_game()

func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func go_to_stage_select() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(STAGE_SELECT)

func open_workshop(item := "") -> void:
	workshop_item = item
	_open_side_menu("res://scenes/RobotScreen.tscn")

func open_skill_tree() -> void:
	_open_side_menu("res://scenes/SkillScreen.tscn")

## Leaving the workshop or the skill tree leads back to the menu it was opened from,
## or to the stages after a stage.
func _open_side_menu(scene: String) -> void:
	var from := get_tree().current_scene.scene_file_path
	_workshop_exit = STAGE_SELECT if from.ends_with("Game.tscn") else from
	get_tree().change_scene_to_file(scene)

func leave_workshop() -> void:
	get_tree().change_scene_to_file(_workshop_exit)

func _open_game() -> void:
	_refill_lives()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _refill_lives() -> void:
	current_lives = RobotParts.get_stat("lives")
	lives_updated.emit(current_lives)
