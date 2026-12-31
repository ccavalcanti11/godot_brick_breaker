extends Control
## The stages of each world and its boss. Clearing one opens the next, and all of them can be replayed.
## The plate at the right says what the chosen stage is about, what can be found there and what that unlocks.

const Inventory = preload("res://scripts/inventory.gd")
const Items = preload("res://scripts/items.gd")
const Skills = preload("res://scripts/skills.gd")
const Controls = preload("res://scripts/controls.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const GearArt = preload("res://scripts/gear_art.gd")
const MenuTabs = preload("res://scripts/tab_bar.gd")

const STAGE_INFO := {
	1: "Mostly scrap bricks. Bombs clear a whole wall.",
	2: "Crystal bricks take two hits. Look for the way around.",
	3: "Gear bricks give brass. A row of bricks slides.",
	4: "Craft a weapon first. It hurts the boss much more.",
	5: "Frost only cracks from a ball you swing at.",
	6: "Cobalt has steel below. Get the ball behind the wall.",
	7: "Freezers bring the frost back. Break them first.",
	8: "It uses all three lessons. A Heated bat hurts it most.",
}
## What is special about the bosses. The other stages have the ores of their world. Gold is in all of them.
const BOSS_FINDS := {4: ["boss_part"], 8: ["cobalt", "valve"]}
const WORLDS := [["WORLD 1: SCRAPYARD", 1, 42.0], ["WORLD 2: COOLING PLANT", Inventory.WORLD_2_STAGE, 178.0]] # Title, first stage and top
const STAGES_IN_WORLD := 4
const STAGE_SIZE := Vector2(80, 72)
const STAGE_LEFT := 20.0
const STAGE_STEP := 98.0
const DETAILS := Rect2(412, 42, 222, 222)
const PLAY_PLACE := Rect2(412, 274, 222, 48)

static var _last_stage := 0 # The one looked at last, unless a new one opened since (rule U4)
static var _newest_seen := 0

var _stage := 1
var _buttons := {}
var _play: Button

func _ready() -> void:
	add_to_group("hints")
	add_child(MenuTabs.new())
	for stage in range(1, GameManager.STAGE_COUNT + 1):
		var button := Button.new()
		button.name = "Level%dButton" % stage
		button.position = _get_place(stage)
		button.size = STAGE_SIZE
		button.disabled = not Inventory.is_unlocked(stage)
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.pressed.connect(_on_stage_pressed.bind(stage))
		button.focus_entered.connect(_select.bind(stage))
		button.draw.connect(_draw_stage.bind(button, stage))
		add_child(button)
		_buttons[stage] = button
	_play = Kit.add_button(self, "PlayButton", "PLAY", PLAY_PLACE, func(): play(_stage), Kit.TITLE)
	_link_stages()
	var newest := mini(Inventory.stages_cleared + 1, GameManager.STAGE_COUNT)
	if newest != _newest_seen or not Inventory.is_unlocked(_last_stage):
		_last_stage = newest
	_newest_seen = newest
	_buttons[_last_stage].grab_focus()
	_select(_last_stage)

func refresh_hints() -> void:
	for stage in _buttons:
		_buttons[stage].queue_redraw()
	$TabBar.queue_redraw()
	queue_redraw()

func _get_place(stage: int) -> Vector2:
	var world := (stage - 1) / STAGES_IN_WORLD
	return Vector2(STAGE_LEFT + (stage - 1) % STAGES_IN_WORLD * STAGE_STEP, WORLDS[world][2] + 28.0)

## Sideways goes through the stages in order, and then to the play button. Up and down change the world.
func _link_stages() -> void:
	for stage in _buttons:
		var button: Button = _buttons[stage]
		var sides := {SIDE_LEFT: stage - 1, SIDE_RIGHT: stage + 1, SIDE_TOP: stage - STAGES_IN_WORLD, SIDE_BOTTOM: stage + STAGES_IN_WORLD}
		for side in sides:
			var to: Button = button
			if _buttons.has(sides[side]) and Inventory.is_unlocked(sides[side]):
				to = _buttons[sides[side]]
			elif side == SIDE_RIGHT or side == SIDE_BOTTOM:
				to = _play
			button.set_focus_neighbor(side, button.get_path_to(to))

func _select(stage: int) -> void:
	_stage = stage
	_last_stage = stage
	for side in [SIDE_LEFT, SIDE_TOP]:
		_play.set_focus_neighbor(side, _play.get_path_to(_buttons[stage]))
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		_play.set_focus_neighbor(side, _play.get_path_to(_play))
	_play.text = "FIGHT" if stage in GameManager.BOSS_STAGES else "PLAY"
	refresh_hints()

## A finger first looks at a stage, and the large button starts it.
func _on_stage_pressed(stage: int) -> void:
	if Controls.kind != Controls.TOUCH:
		play(stage)

func play(stage: int) -> void:
	GameManager.reset_game()
	GameManager.load_level(stage)

## The materials of a stage, from its bricks and its chest. The rare ore shows once it can appear there.
static func get_finds(stage: int) -> Array:
	return BOSS_FINDS.get(stage, Inventory.get_ores(stage).filter(Inventory.can_appear))

static func get_title(stage: int) -> String:
	return "BOSS" if stage in GameManager.BOSS_STAGES else "STAGE %d" % stage

func get_exp_text(stage: int) -> String:
	if Skills.level() == Skills.MAX_LEVEL:
		return "Highest robot level"
	return "No more EXP here" if Skills.is_mastered(stage) else "EXP until robot level %d" % Skills.stage_max_level(stage)

## The gear that the first piece of a material from this stage unlocks
func get_unlocks(stage: int) -> Array[String]:
	var keys: Array[String] = []
	var found := get_finds(stage)
	for slot in RobotParts.SLOTS + Items.SLOTS:
		for key in RobotParts._get_priced_keys(slot):
			var finds := Inventory.missing_finds(RobotParts.get_unlock_part(key)["cost"])
			if not finds.is_empty() and finds.all(func(material): return material == "gold" or material in found):
				keys.append(key)
	return keys

func _draw() -> void:
	Kit.draw_wall(self)
	for world in WORLDS:
		var open: bool = Inventory.is_unlocked(world[1])
		var top: float = world[2]
		var width := Kit.write(self, Vector2(STAGE_LEFT, top + 12), world[0], Kit.TEXT if open else Kit.DIM, Kit.TITLE)
		if not open:
			Kit.draw_lock(self, Vector2(STAGE_LEFT + width + 8, top + 5), Kit.DIM)
		draw_rect(Rect2(STAGE_LEFT + 40, top + 62, STAGE_STEP * 3, 4), Kit.EDGE)
		draw_rect(Rect2(STAGE_LEFT + 40, top + 63, STAGE_STEP * 3, 2), Kit.RIM if open else Kit.METAL)
	_draw_details()
	Kit.write_hints(self, Vector2(20, 341), [["{menu_move}", "choose"], ["{accept}", "play"], ["{tab_previous} / {tab_next}", "screen"], ["{cancel}", "back"]])

func _draw_stage(button: Button, stage: int) -> void:
	var middle := STAGE_SIZE.x / 2.0
	var is_boss: bool = stage in GameManager.BOSS_STAGES
	var cleared: bool = stage <= Inventory.stages_cleared
	var color := Kit.DIM if button.disabled else (Kit.TEXT if cleared else Kit.GOLD)
	Kit.write(button, Vector2(middle, 20), "BOSS" if is_boss else str(stage), color, Kit.TITLE if is_boss else Kit.BIG, Kit.CENTER)
	if stage == _stage and not button.disabled:
		button.draw_rect(Rect2(1, 1, STAGE_SIZE.x - 2, 3), Kit.GOLD)
	if button.disabled:
		Kit.draw_lock(button, Vector2(middle - 5, 42), Kit.DIM)
		return
	if cleared:
		Kit.draw_check(button, Vector2(STAGE_SIZE.x - 14, 7))
	var finds := get_finds(stage)
	for index in finds.size():
		Kit.draw_material(button, finds[index], Vector2(middle - finds.size() * 8.0 + 2 + index * 16.0, 46))

func _draw_details() -> void:
	Kit.draw_plate(self, DETAILS)
	var left := DETAILS.position.x + 12.0
	Kit.write(self, Vector2(left, 61), get_title(_stage), Color.WHITE, Kit.TITLE)
	Kit.write_lines(self, Vector2(left, 80), 200.0, STAGE_INFO[_stage])
	draw_rect(Rect2(left - 2, 120, 202, 1), Kit.METAL)
	Kit.write(self, Vector2(left, 130), "YOU CAN FIND", Kit.HELP)
	var finds := get_finds(_stage) + ["gold"]
	var step := minf(50.0, 200.0 / finds.size())
	for index in finds.size():
		Kit.draw_material(self, finds[index], Vector2(left + index * step, 138), 2)
		if not Inventory.has_found(finds[index]):
			Kit.draw_tag(self, Vector2(left + index * step + minf(46.0, step), 139), "NEW")
		elif finds[index] == Inventory.get_ores(_stage)[2] and not _stage in GameManager.BOSS_STAGES:
			Kit.draw_tag(self, Vector2(left + index * step + minf(46.0, step), 139), "RARE", Kit.CYAN)
	draw_rect(Rect2(left - 2, 168, 202, 1), Kit.METAL)
	var unlocks := get_unlocks(_stage)
	if unlocks.is_empty():
		Kit.write(self, Vector2(left, 192), "All its gear is unlocked", Kit.HELP, Kit.SENTENCE)
	else:
		var names := unlocks.filter(func(key): return key.begins_with("weapon/"))
		var shown: String = names[0] if names else unlocks[0]
		var slot := shown.get_slice("/", 0)
		var index: int = Items.ITEMS[slot].find(Items.get_item(shown.get_slice("/", 1))) if slot in Items.SLOTS else int(shown.get_slice("/", 1))
		var picture := GearArt.get_picture(slot, index, true)
		if picture:
			var room := picture.get_size().min(Vector2(44, 44))
			draw_texture_rect_region(picture, Rect2(Vector2(left, 172), room), Rect2(Vector2.ZERO, room))
		Kit.write(self, Vector2(left + 52, 182), "UNLOCKS", Kit.HELP)
		var text: String = "A new weapon" if names.size() == 1 else ("%d new weapons" % names.size() if names else "%d new part%s" % [unlocks.size(), "" if unlocks.size() == 1 else "s"])
		Kit.write(self, Vector2(left + 52, 197), text, Kit.TEXT, Kit.SENTENCE)
		if names and unlocks.size() > names.size():
			Kit.write(self, Vector2(left + 52, 212), "and %d more" % (unlocks.size() - names.size()), Kit.TEXT, Kit.SENTENCE)
	draw_rect(Rect2(left - 2, 222, 202, 1), Kit.METAL)
	Kit.write(self, Vector2(left, 232), "ROBOT LEVEL %d" % Skills.level(), Kit.CYAN)
	Kit.draw_bar(self, Rect2(left + 120, 228, 78, 8), Skills.progress(), Kit.CYAN)
	Kit.write(self, Vector2(left, 249), get_exp_text(_stage), Kit.HELP, Kit.SENTENCE)
