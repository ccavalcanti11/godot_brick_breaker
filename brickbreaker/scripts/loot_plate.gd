extends Node2D
## The picture and name of something special from the chest, on a small plate below it, clear of the other loot.

const Kit = preload("res://scripts/menu_kit.gd")
const HEIGHT := 26.0
const PICTURE := 16.0
const SIDE := 9.0
const GAP := 6.0

var _picture: Texture2D
var _text := ""
var _color := Kit.TEXT

func show_loot(picture: Texture2D, text: String, color := Kit.TEXT) -> void:
	_picture = picture
	_text = text
	_color = color
	z_index = 6 # Over the loot that falls past it
	queue_redraw()

func get_picture_place() -> Vector2:
	return position + Vector2(-_get_width() / 2.0 + SIDE + PICTURE / 2.0, 0)

func _get_width() -> float:
	return ceilf((SIDE * 2.0 + PICTURE + GAP + Kit.get_width(_text, Kit.SENTENCE)) / 2.0) * 2.0

func _draw() -> void:
	var width := _get_width()
	Kit.draw_plate(self, Rect2(-width / 2.0, -HEIGHT / 2.0, width, HEIGHT))
	var size := _picture.get_size()
	draw_texture(_picture, Vector2(-width / 2.0 + SIDE + PICTURE / 2.0, 0) - (size / 2.0).floor())
	Kit.write(self, Vector2(-width / 2.0 + SIDE + PICTURE + GAP, 0), _text, _color, Kit.SENTENCE)
