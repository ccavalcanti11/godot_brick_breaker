extends Node
## Fits the game to phones and tablets. MenuNavigation adds this node when the game starts, and it does
## nothing on a computer. The field keeps its size, and a longer screen gets wider sides (rule V45).
## Everything is still placed on the 640×360 screen, which sits in the middle of the real one.
## Nodes in the "screen" group get a call to fit_screen() when the size changes.

const Inventory = preload("res://scripts/inventory.gd")
const Skills = preload("res://scripts/skills.gd")
const BASE := Vector2(640, 360)
const CHECK_TIME := 0.5 # Seconds between two looks at the camera hole, which changes sides when the phone turns

## The part of the screen without camera holes and round corners, in pixels of the game
static var safe_area := Rect2(Vector2.ZERO, BASE)
static var screen_size := BASE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	safe_area = Rect2(Vector2.ZERO, BASE)
	screen_size = BASE
	get_tree().node_added.connect(_on_node_added)
	if OS.has_feature("mobile"):
		start()
		get_tree().quit_on_go_back = false
		var timer := Timer.new()
		timer.wait_time = CHECK_TIME
		timer.timeout.connect(fit)
		add_child(timer)
		timer.start()

func start() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().size_changed.connect(fit)
	fit()

## Where the corner of the 640×360 screen is. The camera hole moves the middle a little.
static func get_offset() -> Vector2:
	return Vector2(safe_area.get_center().x - BASE.x / 2.0, (screen_size.y - BASE.y) / 2.0).round()

## The safe area as the stage and the menus see it
static func get_area() -> Rect2:
	return Rect2(safe_area.position - get_offset(), safe_area.size)

func fit() -> void:
	var size := get_window().get_visible_rect().size
	var safe := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var free := DisplayServer.get_display_safe_area()
		if free.has_area():
			safe = safe.intersection(get_window().get_final_transform().affine_inverse() * Rect2(free))
			safe = Rect2(safe.position.x, 0, safe.size.x, size.y) # Only the sides matter
	if safe.size.x < BASE.x: # An odd shape. The field matters more than the hole.
		safe = Rect2(Vector2.ZERO, size)
	if size == screen_size and safe == safe_area:
		return
	screen_size = size
	safe_area = safe
	if get_tree().current_scene is Control:
		_center(get_tree().current_scene)
	get_tree().call_group("screen", "fit_screen")

func _center(menu: Control) -> void:
	menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	menu.offset_left = get_offset().x
	menu.offset_top = get_offset().y
	menu.offset_right = menu.offset_left + BASE.x
	menu.offset_bottom = menu.offset_top + BASE.y

func _on_node_added(node: Node) -> void:
	if node is Control and node.get_parent() == get_tree().root and screen_size != BASE:
		_center(node)

# --- What only a phone does ---

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"):
		leave()

## Another app came to the front. Android may close the game without a word, so save now.
func leave() -> void:
	get_tree().call_group("stage", "pause")
	Skills.save_progress()
	Inventory.save_progress()

## The back button or gesture of Android
func go_back() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene.name == "MainMenu":
		get_tree().quit()
		return
	var action := "pause" if scene.is_in_group("stage") and scene.state != scene.State.ENDED else "ui_cancel"
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
