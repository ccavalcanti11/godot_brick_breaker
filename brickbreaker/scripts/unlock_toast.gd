extends Control
## The short note during a stage that something new can be made. It sits beside the field, under the
## material counters, so the eyes can stay on the ball (rule A7). The results tell the rest.

const Kit = preload("res://scripts/menu_kit.gd")
const SIZE := Vector2(104, 38)
const TIME := 4.0 # Seconds on screen

var _key := ""

func show_key(key: String) -> void:
	size = SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	_key = key
	Sfx.play("special_ready")
	await get_tree().create_timer(TIME, false).timeout
	queue_free()

func _draw() -> void:
	Kit.draw_plate(self, Rect2(Vector2.ZERO, SIZE), Kit.GOLD)
	Kit.write(self, Vector2(SIZE.x / 2.0, 13), "NEW WEAPON" if _key.begins_with("weapon/") else "NEW GEAR", Kit.GOLD, Kit.SMALL, Kit.CENTER)
	Kit.write(self, Vector2(SIZE.x / 2.0, 26), RobotParts.get_unlock_part(_key)["name"], Kit.TEXT, Kit.SENTENCE, Kit.CENTER)
