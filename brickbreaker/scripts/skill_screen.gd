extends Control
## The skill tree. It is built from Skills.TREE, so a new skill shows up by itself.
## Choosing a skill shows its details, and a button spends the points (rule U12).

const Skills = preload("res://scripts/skills.gd")
const Controls = preload("res://scripts/controls.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const MenuTabs = preload("res://scripts/tab_bar.gd")
const NODE_SIZE := Vector2(120, 42)
const MOST_GAP := 156.0 # Between the middles of two branches
const ROW_GAP := 46.0
const TREE_TOP := 62.0
const DETAILS := Rect2(8, 252, 624, 70)
const COLORS := {"lives": Color("ff7a7a"), "speed": Color("4cc9f0"), "abilities": Color("ffcc5c"), "weapons": Color("a88cff"), "balls": Color("ff7828")}

static var _last := "lives/0" # Rule U4

var _buttons := {} # "branch/index" -> Button
var _branch := "lives"
var _index := 0
var _learn_button: Button
var _reset_button: Button

func _ready() -> void:
	add_to_group("hints")
	var tabs := MenuTabs.new()
	tabs.open = 2
	add_child(tabs)
	var branches := Skills.TREE.keys()
	for column in branches.size():
		for index in Skills.TREE[branches[column]].size():
			var branch: String = branches[column]
			var button := Button.new()
			button.name = "%s%d" % [branch.capitalize(), index + 1]
			button.position = Vector2(_get_middle(column) - NODE_SIZE.x / 2.0, TREE_TOP + index * ROW_GAP)
			button.size = NODE_SIZE
			button.visible = Skills.is_known(Skills.TREE[branch][index])
			button.pressed.connect(_on_skill_pressed)
			button.focus_entered.connect(_select.bind(branch, index))
			button.draw.connect(_draw_skill.bind(button, branch, index))
			add_child(button)
			_buttons["%s/%d" % [branch, index]] = button
	_learn_button = Kit.add_button(self, "LearnButton", "LEARN", Rect2(530, 263, 90, 48), learn)
	_reset_button = Kit.add_button(self, "ResetButton", "RESET", Rect2(440, 263, 78, 48), _on_reset_button_pressed)
	if GameManager.shown_skill != "":
		_last = _find(GameManager.shown_skill)
		GameManager.shown_skill = ""
	_refresh()
	_buttons[_last if _buttons.has(_last) and _buttons[_last].visible else "lives/0"].grab_focus()

func _find(id: String) -> String:
	for branch in Skills.TREE:
		for index in Skills.TREE[branch].size():
			if Skills.TREE[branch][index]["id"] == id:
				return "%s/%d" % [branch, index]
	return _last

func refresh_hints() -> void:
	_refresh()

func _get_middle(column: int) -> float:
	var count := Skills.TREE.size()
	return size.x / 2.0 + (column - (count - 1) / 2.0) * minf(MOST_GAP, 624.0 / count)

func _select(branch: String, index: int) -> void:
	_branch = branch
	_index = index
	_last = "%s/%d" % [branch, index]
	_refresh()

func _get_chosen() -> Button:
	return _buttons["%s/%d" % [_branch, _index]]

func _on_skill_pressed() -> void:
	if Controls.kind == Controls.TOUCH:
		return
	if _learn_button.disabled:
		Sfx.play("clank")
	else:
		_learn_button.grab_focus()

func learn() -> void:
	Sfx.play("craft" if Skills.learn(_branch, _index) else "clank")
	_get_chosen().grab_focus()
	_refresh()

func _refresh() -> void:
	if not _reset_button:
		return
	_learn_button.disabled = not Skills.can_learn(_branch, _index)
	_reset_button.disabled = Skills.spent_points() == 0
	_reset_button.focus_mode = Control.FOCUS_NONE if _reset_button.disabled else Control.FOCUS_ALL
	for button in [_learn_button, _reset_button]:
		button.set_focus_neighbor(SIDE_TOP, button.get_path_to(_get_chosen()))
	for key in _buttons:
		var branch: String = key.get_slice("/", 0)
		if int(key.get_slice("/", 1)) == Skills.TREE[branch].filter(Skills.is_known).size() - 1: # The lowest of each branch leads to the buttons
			var below := _get_chosen() if _reset_button.disabled and _learn_button.disabled else (_reset_button if _learn_button.disabled else _learn_button)
			_buttons[key].set_focus_neighbor(SIDE_BOTTOM, _buttons[key].get_path_to(below))
		_buttons[key].queue_redraw()
	$TabBar.queue_redraw()
	queue_redraw()

## What a press would do, or why it cannot
func get_note() -> String:
	var skill: Dictionary = Skills.TREE[_branch][_index]
	if Skills.rank(skill["id"]) == skill["ranks"]:
		return "Learned"
	if not Skills.is_open(_branch, _index):
		return "Learn %s first" % Skills.TREE[_branch][_index - 1]["name"]
	var price := "%d point%s" % [skill["cost"], "" if skill["cost"] == 1 else "s"]
	return "Costs %s" % price if Skills.can_learn(_branch, _index) else "Needs %s, you have %d" % [price, Skills.free_points()]

func _draw() -> void:
	Kit.draw_wall(self)
	var branches := Skills.TREE.keys()
	for column in branches.size():
		var branch: String = branches[column]
		var x := _get_middle(column)
		Kit.write(self, Vector2(x, 49), branch.to_upper(), COLORS[branch], Kit.SMALL, Kit.CENTER)
		if branch in Skills.OPEN_BRANCHES:
			continue
		for index in range(1, Skills.TREE[branch].size()): # A line lights up once the skill below it is open
			draw_rect(Rect2(x - 2, TREE_TOP + index * ROW_GAP - ROW_GAP + NODE_SIZE.y, 4, ROW_GAP - NODE_SIZE.y), COLORS[branch] if Skills.is_open(branch, index) else Kit.METAL)
	var skill: Dictionary = Skills.TREE[_branch][_index]
	Kit.draw_plate(self, DETAILS)
	Kit.write(self, Vector2(20, 268), skill["name"].to_upper(), Color.WHITE, Kit.TITLE)
	Kit.write(self, Vector2(20, 287), Controls.fill(skill["info"]), Kit.TEXT, Kit.SENTENCE)
	Kit.write(self, Vector2(20, 306), get_note(), Kit.HELP if not _learn_button.disabled or Skills.rank(skill["id"]) == skill["ranks"] else Kit.GOLD, Kit.SENTENCE)
	Kit.write_hints(self, Vector2(20, 341), [["{menu_move}", "choose"], ["{accept}", "learn"], ["{tab_previous} / {tab_next}", "screen"], ["{cancel}", "back"]])

func _draw_skill(button: Button, branch: String, index: int) -> void:
	var skill: Dictionary = Skills.TREE[branch][index]
	var learned := Skills.rank(skill["id"])
	var is_open := Skills.is_open(branch, index)
	Kit.write(button, Vector2(8, 14), skill["name"].to_upper(), COLORS[branch] if learned > 0 else (Kit.TEXT if is_open else Kit.DIM))
	for rank in skill["ranks"]:
		button.draw_rect(Rect2(8 + rank * 16, 25, 13, 7), Kit.EDGE)
		button.draw_rect(Rect2(9 + rank * 16, 26, 11, 5), COLORS[branch] if rank < learned else Kit.SCREEN)
	if learned == skill["ranks"]:
		Kit.draw_check(button, Vector2(NODE_SIZE.x - 14, 25))
	elif not is_open:
		Kit.draw_lock(button, Vector2(NODE_SIZE.x - 16, 23), Kit.DIM)
	elif Skills.can_learn(branch, index):
		Kit.write(button, Vector2(NODE_SIZE.x - 8, 29), "%d PT" % skill["cost"], Kit.GOLD, Kit.SMALL, Kit.RIGHT)
	else:
		Kit.write(button, Vector2(NODE_SIZE.x - 8, 29), "%d PT" % skill["cost"], Kit.DIM, Kit.SMALL, Kit.RIGHT)
	if branch == _branch and index == _index:
		button.draw_rect(Rect2(1, 1, NODE_SIZE.x - 2, 3), Kit.GOLD)

func _on_reset_button_pressed() -> void:
	Skills.reset()
	Sfx.play("block")
	_get_chosen().grab_focus()
	_refresh()
