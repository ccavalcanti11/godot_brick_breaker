extends Control
## One button and one verb, such as the picture of the F key and "Hit" (rule V40). The middle is at its position.

const Kit = preload("res://scripts/menu_kit.gd")
const Controls = preload("res://scripts/controls.gd")
const GAP := 6.0

var _action := ""
var _verb := ""

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group("hints")

func show_action(action: String, verb: String) -> void:
	_action = action
	_verb = verb
	visible = verb != ""
	queue_redraw()

func refresh_hints() -> void:
	queue_redraw()

func _draw() -> void:
	if _verb == "":
		return
	var key := Controls.fill("{%s}" % _action)
	var is_icon := Controls.kind != "" and Controls.kind != Controls.TOUCH # A controller's icon is a picture already
	var key_width := Kit.get_width(key) + (0.0 if is_icon else 9.0)
	var x := roundf(-(key_width + GAP + Kit.get_width(_verb, Kit.SENTENCE)) / 2.0)
	if not is_icon:
		draw_rect(Rect2(x, -8, key_width, 17), Kit.EDGE)
		draw_rect(Rect2(x + 1, -7, key_width - 2, 15), Kit.DIM)
		draw_rect(Rect2(x + 1, -7, key_width - 2, 13), Kit.TEXT)
	Kit.write(self, Vector2(x + (0.0 if is_icon else 5.0), 0), key, Kit.TEXT if is_icon else Kit.EDGE)
	Kit.write(self, Vector2(x + key_width + GAP, 0), _verb, Kit.TEXT, Kit.SENTENCE)
