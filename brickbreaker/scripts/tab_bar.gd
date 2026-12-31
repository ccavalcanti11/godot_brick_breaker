extends Control
## The bar at the top of the three screens between two stages: where the player is, a way back, and the other
## screens one press away (rules U1 and U2).

const Kit = preload("res://scripts/menu_kit.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const TABS := ["STAGES", "WORKSHOP", "SKILLS"]
const HEIGHT := 34.0
const TOUCH_HEIGHT := 42.0 # Fingers may press a little below the bar (rule U17)
const TAB_LEFT := 50.0
const TAB_WIDTH := 94.0
const TAB_STEP := 100.0

var open := 0 # The tab of this screen

func _ready() -> void:
	name = "TabBar"
	size = Vector2(640, HEIGHT)
	mouse_filter = MOUSE_FILTER_IGNORE
	Kit.add_area(self, "BackButton", Rect2(0, 0, 48, TOUCH_HEIGHT), go_back)
	for tab in TABS.size():
		Kit.add_area(self, TABS[tab].capitalize() + "Tab", Rect2(TAB_LEFT + tab * TAB_STEP - 1, 0, TAB_WIDTH + 2, TOUCH_HEIGHT), show_tab.bind(tab))

func show_tab(tab: int) -> void:
	if tab == open:
		return
	Sfx.play("block")
	match tab:
		0: GameManager.go_to_stage_select()
		1: GameManager.open_workshop()
		2: GameManager.open_skill_tree()

## One step up: from the workshop and the skills to the stages, and from there to the title
func go_back() -> void:
	if open == 0:
		GameManager.go_to_main_menu()
	else:
		GameManager.go_to_stage_select()

func get_tag(tab: int) -> String:
	if tab == 1 and RobotParts.has_news():
		return "NEW"
	return str(Skills.free_points()) if tab == 2 and Skills.free_points() > 0 else ""

func _unhandled_input(event: InputEvent) -> void:
	var step := int(event.is_action_pressed("tab_next")) - int(event.is_action_pressed("tab_previous"))
	if step != 0:
		get_viewport().set_input_as_handled()
		show_tab(wrapi(open + step, 0, TABS.size()))
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()

func _draw() -> void:
	draw_rect(Rect2(-640, -360, 1920, 360 + HEIGHT), Kit.SCREEN)
	draw_rect(Rect2(-640, HEIGHT - 1, 1920, 1), Kit.RIM)
	draw_rect(Rect2(-640, HEIGHT, 1920, 1), Kit.EDGE)
	draw_rect(Rect2(6, 5, 36, 24), Kit.EDGE)
	draw_rect(Rect2(7, 6, 34, 22), Kit.METAL)
	draw_rect(Rect2(7, 6, 34, 1), Kit.RIM)
	Kit.write(self, Vector2(24, 17), "<", Kit.TEXT, Kit.TITLE, Kit.CENTER)
	for tab in TABS.size():
		var x := TAB_LEFT + tab * TAB_STEP
		if tab == open:
			draw_rect(Rect2(x, 4, TAB_WIDTH, HEIGHT - 3), Kit.EDGE)
			draw_rect(Rect2(x + 1, 5, TAB_WIDTH - 2, HEIGHT - 4), Kit.WALL)
			draw_rect(Rect2(x + 1, 5, TAB_WIDTH - 2, 2), Kit.GOLD)
		Kit.write(self, Vector2(x + TAB_WIDTH / 2.0, 19), TABS[tab], Kit.GOLD if tab == open else Kit.HELP, Kit.SMALL, Kit.CENTER)
		if get_tag(tab) != "":
			Kit.draw_tag(self, Vector2(x + TAB_WIDTH, 2), get_tag(tab))
	if open == 2:
		_draw_points() # The skills cost points, not materials
		return
	# A boss's part only shows in the prices that need it
	var x := 632.0
	var known := Inventory.known_materials().filter(func(material): return material not in Inventory.BOSS_PARTS)
	known.reverse()
	for material in known:
		x -= Kit.write(self, Vector2(x, 17), str(Inventory.amount(material)), Kit.TEXT, Kit.SMALL, Kit.RIGHT) + 14.0
		Kit.draw_material(self, material, Vector2(x, 11))
		x -= 7.0

func _draw_points() -> void:
	var points := Skills.free_points()
	Kit.write(self, Vector2(632, 11), "%d POINT%s TO SPEND" % [points, "" if points == 1 else "S"], Kit.GOLD if points > 0 else Kit.HELP, Kit.SMALL, Kit.RIGHT)
	Kit.write(self, Vector2(546, 25), "ROBOT LEVEL %d" % Skills.level(), Kit.CYAN, Kit.SMALL, Kit.RIGHT)
	Kit.draw_bar(self, Rect2(552, 21, 80, 8), Skills.progress(), Kit.CYAN)
