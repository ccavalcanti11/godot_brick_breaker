extends CanvasLayer
## Shown when a stage is won or lost: what the player got, how the robot grew, and one large button for what comes
## next (rule U3). The other ways out are smaller, in one row below it.

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const Skills = preload("res://scripts/skills.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const UnlockPanel = preload("res://scripts/unlock_panel.gd")
const RobotVisual = preload("res://scenes/RobotVisual.tscn")
const LOOT := Rect2(16, 56, 296, 160)
const ROBOT := Rect2(328, 56, 296, 160)
const LOOT_PLACES := 6 # Pictures of loot that fit
const EMPTY_TIP := "Break bricks to find materials"

var title := ""
var _news: UnlockPanel # On top of the results until the player closes it
var _ready_to_leave := false # Not yet while a button may still be held from playing
var _won := false
var _stats: Array[String] = []
var _loot := {} # Of the bricks and the chest together
var _items: Array[Dictionary] = []
var _exp_gained := 0
var _level_before := 1
var _board := Control.new()
var _main: Button

func _ready() -> void:
	add_to_group("screen")
	add_to_group("hints")
	_board.name = "Board"
	_board.size = PhoneScreen.BASE
	_board.draw.connect(_draw_board)
	add_child(_board)
	fit_screen()

func fit_screen() -> void:
	_board.position = PhoneScreen.get_offset()

func refresh_hints() -> void:
	_board.queue_redraw()

func show_result(won: bool, seconds: float, swings: int, parries: int, found: Dictionary, chest: Dictionary, items: Array[Dictionary] = []) -> void:
	_won = won
	if not won:
		title = "GAME OVER"
	elif GameManager.current_level in GameManager.BOSS_STAGES:
		title = "BOSS DEFEATED!"
	else:
		title = "STAGE CLEAR!"
	_stats = ["TIME %d:%02d   SCORE %d" % [int(seconds) / 60, int(seconds) % 60, GameManager.current_score], "HITS %d   PARRIES %d" % [swings, parries]]
	for part in [found, chest]:
		for material in part:
			_loot[material] = _loot.get(material, 0) + part[material]
	_items = items
	_add_buttons()
	_add_robot()
	_board.queue_redraw()
	# A short wait, so a key still held from playing does not press a button
	await get_tree().create_timer(0.4).timeout
	if _news:
		await _news.closed
		_news = null
		_board.show()
	_ready_to_leave = true
	_main.grab_focus()

func _add_buttons() -> void:
	var others := [["WorkshopButton", "WORKSHOP", GameManager.open_workshop], ["SkillsButton", "SKILLS", GameManager.open_skill_tree]]
	var place := Rect2(16, 230, 608, 48)
	if _won and GameManager.has_next_level():
		_main = Kit.add_button(_board, "NextButton", _get_next_text(), place, _on_next_button_pressed, Kit.TITLE)
		others.append(["RetryButton", "PLAY AGAIN", _on_retry_button_pressed])
	elif _won:
		_main = Kit.add_button(_board, "RetryButton", "PLAY AGAIN", place, _on_retry_button_pressed, Kit.TITLE)
	else:
		_main = Kit.add_button(_board, "RetryButton", "TRY AGAIN", place, _on_retry_button_pressed, Kit.TITLE)
	others.append(["StagesButton", "STAGES", _on_stages_button_pressed])
	var step := (608.0 + 8.0) / others.size()
	for index in others.size():
		var button := Kit.add_button(_board, others[index][0], others[index][1], Rect2(16 + index * step, 292, step - 8, 48), others[index][2])
		button.focus_neighbor_top = button.get_path_to(_main)
	_main.focus_neighbor_bottom = _main.get_path_to(_board.get_node("WorkshopButton"))
	Kit.set_tag(_board.get_node("WorkshopButton"), "NEW" if RobotParts.has_news() else ("CAN CRAFT" if RobotParts.can_craft_new() else ""))
	Kit.set_tag(_board.get_node("SkillsButton"), str(Skills.free_points()) if Skills.free_points() > 0 else "")

func _get_next_text() -> String:
	match GameManager.current_level + 1:
		var next when next in GameManager.BOSS_STAGES: return "NEXT: FIGHT THE BOSS"
		GameManager.WORLD_2_STAGE: return "NEXT: THE COOLING PLANT"
	return "NEXT STAGE"

func _add_robot() -> void:
	var robot := RobotVisual.instantiate()
	robot.holds_weapon = true
	robot.position = Vector2(372, 176)
	_board.add_child(robot)
	robot.mood = robot.Mood.WIN if _won else robot.Mood.WORN_OUT

## What the materials of this stage unlocked in the workshop comes before the results. Call it before show_result().
func show_unlocks(keys: Array[String]) -> void:
	_board.hide()
	_news = UnlockPanel.new()
	add_child(_news)
	_news.show_keys(keys)

func show_exp(gained: int, level_before: int) -> void:
	_exp_gained = gained
	_level_before = level_before

func get_exp_text() -> String:
	if Skills.level() > _level_before:
		return "Robot level %d to %d" % [_level_before, Skills.level()]
	if Skills.is_mastered(GameManager.current_level) and Skills.level() < Skills.MAX_LEVEL:
		return "No more EXP in this stage"
	return "Robot level %d" % Skills.level()

func _draw_board() -> void:
	Kit.draw_wall(_board)
	Kit.write(_board, Vector2(320, 29), title, Kit.GOLD if _won else Kit.RED, Kit.HUGE, Kit.CENTER)
	Kit.draw_plate(_board, LOOT)
	Kit.write(_board, LOOT.position + Vector2(12, 14), "YOU GOT", Kit.HELP)
	var shown := Inventory.MATERIALS.filter(func(material): return _loot.get(material, 0) > 0).slice(0, LOOT_PLACES)
	var step := 34.0 if shown.size() <= 4 else 27.0
	for index in shown.size():
		var at := LOOT.position + Vector2(12 + index % 2 * 140, 26 + index / 2 * step)
		Kit.draw_material(_board, shown[index], at, 2)
		Kit.write(_board, at + Vector2(30, 13), "+%d" % _loot[shown[index]], Kit.GREEN, Kit.TITLE)
	if shown.is_empty() and _items.is_empty():
		Kit.write(_board, LOOT.position + Vector2(12, 40), EMPTY_TIP, Kit.TEXT, Kit.SENTENCE)
	_board.draw_rect(Rect2(LOOT.position + Vector2(10, 112), Vector2(276, 1)), Kit.METAL)
	for index in _items.size():
		var at := LOOT.position + Vector2(12 + index * 140, 122)
		_board.draw_texture_rect(Items.icon(_items[index]["frame"]), Rect2(at + Vector2(0, 4), Vector2(16, 16)), false)
		Kit.write(_board, at + Vector2(20, 12), "+1 " + _items[index]["name"], Kit.TEXT, Kit.SENTENCE)
	Kit.draw_plate(_board, ROBOT)
	Kit.write(_board, ROBOT.position + Vector2(12, 14), "YOUR ROBOT", Kit.HELP)
	var x := ROBOT.position.x + 104.0
	var level_up := Skills.level() > _level_before
	Kit.write(_board, Vector2(x, 90), "LEVEL UP!" if level_up else "+%d EXP" % _exp_gained, Kit.GOLD if level_up else Kit.CYAN, Kit.TITLE)
	Kit.write(_board, Vector2(x, 111), get_exp_text(), Kit.TEXT, Kit.SENTENCE)
	if level_up:
		Kit.write(_board, Vector2(x, 128), "You have a new skill point", Kit.TEXT, Kit.SENTENCE)
	Kit.draw_bar(_board, Rect2(x, 140, 180, 8), Skills.progress(), Kit.CYAN)
	for index in _stats.size():
		Kit.write(_board, Vector2(x, 168 + index * 16), _stats[index], Kit.HELP)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _ready_to_leave:
		get_viewport().set_input_as_handled()
		_on_stages_button_pressed()

func _on_next_button_pressed() -> void:
	GameManager.load_level(GameManager.current_level + 1)

func _on_retry_button_pressed() -> void:
	GameManager.retry_level()

func _on_stages_button_pressed() -> void:
	GameManager.go_to_stage_select()
