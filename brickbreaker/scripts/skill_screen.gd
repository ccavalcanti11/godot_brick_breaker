extends Control
## The skill tree screen. It is built from Skills.TREE, so a new skill shows up by itself.

const Skills = preload("res://scripts/skills.gd")
const PhoneScreen = preload("res://scripts/phone_screen.gd")
const Controls = preload("res://scripts/controls.gd")
const NODE_SIZE := Vector2(120, 38)
const COLUMN_GAP := 126.0
const ROW_GAP := 46.0
const TREE_TOP := 86.0
const COLORS := {"lives": Color("ff7a7a"), "speed": Color("4cc9f0"), "abilities": Color("ffd166"), "weapons": Color("a88cff"), "balls": Color("ff7828")}

@onready var _points: Label = $Points
@onready var _info: Label = $Info
@onready var _action: Label = $Action

var _buttons := {} # "branch/index" -> Button
var _branch := "lives"
var _index := 0

func _ready() -> void:
	add_to_group("hints")
	var branches := Skills.TREE.keys()
	for column in branches.size():
		var branch: String = branches[column]
		var center := size.x / 2.0 + (column - (branches.size() - 1) / 2.0) * COLUMN_GAP
		var title := Label.new()
		title.text = branch.to_upper()
		title.modulate = COLORS[branch]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.position = Vector2(center - NODE_SIZE.x / 2.0, TREE_TOP - 14.0)
		title.size.x = NODE_SIZE.x
		add_child(title)
		for index in Skills.TREE[branch].size():
			var button := Button.new()
			button.name = "%s%d" % [branch.capitalize(), index + 1]
			button.position = Vector2(center - NODE_SIZE.x / 2.0, TREE_TOP + index * ROW_GAP)
			button.size = NODE_SIZE
			button.visible = Skills.is_known(Skills.TREE[branch][index])
			button.pressed.connect(_on_skill_pressed.bind(branch, index))
			button.focus_entered.connect(_select.bind(branch, index))
			add_child(button)
			_buttons["%s/%d" % [branch, index]] = button
	PhoneScreen.add_button(self, "OK", Rect2(540, 306, 88, 46), func(): _learn(_branch, _index))
	move_child($ResetButton, -1) # After the skills when going through the buttons in order
	move_child($BackButton, -1)
	_refresh()
	_buttons["lives/0"].grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()

func refresh_hints() -> void:
	_refresh()

func _select(branch: String, index: int) -> void:
	_branch = branch
	_index = index
	_refresh()

## A finger can only look at a skill by pressing it, so learning has its own button there.
func _on_skill_pressed(branch: String, index: int) -> void:
	if Controls.kind != Controls.TOUCH:
		_learn(branch, index)

func _learn(branch: String, index: int) -> void:
	Sfx.play("craft" if Skills.learn(branch, index) else "clank")
	_refresh()

func _refresh() -> void:
	_points.text = "Level %d   Skill points: %d" % [Skills.level(), Skills.free_points()]
	_points.modulate = Color("ffe066") if Skills.free_points() > 0 else Color.WHITE
	$ProgressLabel.text = Skills.progress_text()
	for branch in Skills.TREE:
		for index in Skills.TREE[branch].size():
			var skill: Dictionary = Skills.TREE[branch][index]
			var learned := Skills.rank(skill["id"])
			var button: Button = _buttons["%s/%d" % [branch, index]]
			button.text = "%s\n%d / %d" % [skill["name"], learned, skill["ranks"]]
			button.modulate = COLORS[branch] if learned > 0 else (Color.WHITE if Skills.is_open(branch, index) else Color(1, 1, 1, 0.4))
	_show_selected()
	$ResetButton.modulate.a = 1.0 if Skills.spent_points() > 0 else 0.4
	queue_redraw()

func _show_selected() -> void:
	var skill: Dictionary = Skills.TREE[_branch][_index]
	_info.text = Controls.fill(skill["info"])
	if Skills.rank(skill["id"]) == skill["ranks"]:
		_action.text = "Learned"
	elif not Skills.is_open(_branch, _index):
		_action.text = "Learn %s first" % Skills.TREE[_branch][_index - 1]["name"]
	else:
		var price := "%d point%s" % [skill["cost"], "" if skill["cost"] == 1 else "s"]
		_action.text = Controls.fill("{accept}: learn for %s" if Skills.can_learn(_branch, _index) else "Needs %s") % price

## The lines between the skills light up once the lower one is open.
func _draw() -> void:
	for branch in Skills.TREE:
		if branch in Skills.OPEN_BRANCHES:
			continue
		for index in range(1, Skills.TREE[branch].size()):
			var below: Button = _buttons["%s/%d" % [branch, index]]
			var x := below.position.x + NODE_SIZE.x / 2.0
			var from := Vector2(x, below.position.y - ROW_GAP + NODE_SIZE.y)
			draw_line(from, Vector2(x, below.position.y), COLORS[branch] if Skills.is_open(branch, index) else Color("2b3350"), 4.0)

func _on_reset_button_pressed() -> void:
	Skills.reset()
	Sfx.play("block")
	_refresh()

func _on_back_button_pressed() -> void:
	GameManager.leave_workshop()
