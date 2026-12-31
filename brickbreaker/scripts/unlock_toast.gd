extends Control
## The short note during a stage that something new can be made. It sits beside the field, under the
## material counters, so the eyes can stay on the ball (rule A7). The results tell the rest.

const SIZE := Vector2(104, 38)
const TIME := 4.0 # Seconds on screen
const GOLD := Color("ffcc5c")

## The plate of rule V35: dark edge, metal frame, four bolts and a dark screen
static func draw_plate(on: CanvasItem, place: Rect2) -> void:
	on.draw_rect(place, Color("0c0810"))
	on.draw_rect(place.grow(-1), GOLD)
	on.draw_rect(place.grow(-3), Color("0c0810"))
	on.draw_rect(place.grow(-4), Color("1a1f33"))
	for corner in [Vector2(6, 6), Vector2(place.size.x - 8, 6), Vector2(6, place.size.y - 8), place.size - Vector2(8, 8)]:
		on.draw_rect(Rect2(place.position + corner, Vector2(2, 2)), Color("a8b2c6"))

func show_key(key: String) -> void:
	size = SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = "NEW %s\n%s" % ["WEAPON" if key.begins_with("weapon/") else "GEAR", RobotParts.get_unlock_part(key)["name"]]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.modulate = GOLD
	label.position = Vector2(0, 7)
	label.size = Vector2(SIZE.x, 24)
	add_child(label)
	Sfx.play("special_ready")
	await get_tree().create_timer(TIME, false).timeout
	queue_free()

func _draw() -> void:
	draw_plate(self, Rect2(Vector2.ZERO, SIZE))
