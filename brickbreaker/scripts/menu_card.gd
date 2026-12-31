extends Button
## A thing to choose from, as a card with its picture (rule U6). Each state has its own mark as well as its colour
## (rule U7): a tick, a bright frame, a plus, the missing material or a lock.

const Kit = preload("res://scripts/menu_kit.gd")

enum State { WEARING, YOURS, CAN_MAKE, NEED_MORE, LOCKED }

var state := State.YOURS
var picture: Texture2D
var missing := "" # The material to show when more is needed
var count := 0 # How many the player has, if that matters
var wear := -1.0 # Share of its hits that a weapon has left, or -1 if it never breaks
var is_new := false
var tag_outside := true
var is_open := false # Its details show, while the gold frame is somewhere else

func _ready() -> void:
	for style in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Kit.EDGE)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Kit.RIM if state <= State.YOURS else Kit.METAL)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-2), Kit.WALL if state == State.LOCKED else Kit.SCREEN)
	if picture:
		var room := (size - Vector2(6, 6)).min(picture.get_size())
		draw_texture_rect_region(picture, Rect2(((size - room) / 2.0).floor(), room), Rect2(((picture.get_size() - room) / 2.0).floor(), room))
	elif state != State.LOCKED:
		Kit.write(self, size / 2.0, "NONE", Kit.DIM, Kit.SMALL, Kit.CENTER)
	var corner := size - Vector2(14, 16)
	if state <= State.YOURS and (wear >= 0.0 or state == State.WEARING):
		var full := size.x - 4.0
		draw_rect(Rect2(2, size.y - 5, full, 3), Kit.METAL)
		var color := Kit.GREEN if state == State.WEARING else Kit.HELP
		draw_rect(Rect2(2, size.y - 5, ceilf(full * (wear if wear >= 0.0 else 1.0)), 3), Kit.RED if wear >= 0.0 and wear <= 0.2 else color)
	match state:
		State.WEARING:
			Kit.draw_check(self, corner + Vector2(1, 1))
		State.CAN_MAKE:
			draw_rect(Rect2(size - Vector2(13, 13), Vector2(11, 11)), Kit.EDGE)
			draw_rect(Rect2(size - Vector2(12, 12), Vector2(9, 9)), Kit.GOLD)
			draw_rect(Rect2(size - Vector2(10, 8), Vector2(5, 1)), Kit.EDGE)
			draw_rect(Rect2(size - Vector2(8, 10), Vector2(1, 5)), Kit.EDGE)
		State.NEED_MORE:
			draw_rect(Rect2(size - Vector2(17, 17), Vector2(15, 15)), Kit.EDGE)
			Kit.draw_material(self, missing, size - Vector2(16, 16))
		State.LOCKED:
			Kit.draw_lock(self, corner if picture else (size - Vector2(10, 13)) / 2.0)
	if is_open:
		draw_rect(Rect2(1, 1, size.x - 2, 3), Kit.GOLD)
	if count > 0:
		var text := "x%d" % count
		draw_rect(Rect2(2, 4, Kit.get_width(text) + 5.0, 13), Kit.EDGE) # The picture can be as light as the letters
		Kit.write(self, Vector2(5, 10), text)
	if is_new:
		Kit.draw_tag(self, Vector2(size.x + 3.0, -3.0) if tag_outside else Vector2(size.x - 1.0, 1.0), "NEW")
