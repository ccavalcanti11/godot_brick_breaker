extends Control
## The cross of quick slots, laid out like the D-pad: the weapon in the robot's hands in the
## middle, the ones a press away on its sides, the repair above and the special ball below.

const Items = preload("res://scripts/items.gd")
const Controls = preload("res://scripts/controls.gd")
const WeaponSheet = preload("res://assets/sprites/robot_weapon.png")
const WEAPON_FRAME := Vector2(48, 64)
const CELL := 30.0
const GAP := 2.0
const ITEM_CELLS := {"repair": Vector2(1, 0), "ball": Vector2(1, 2)}
const BACK := Color(0.05, 0.07, 0.125, 0.8)
const LOW := Color("ff7a7a")
const GOOD := Color("5fd38d")
const LIT := Color("ffe066")
const LOW_USES := 10

var ball_loaded := false
var _held := {} # What to show for each item slot while the chest is closed, or empty
var _item_sheet: Texture2D = load(Items.SHEET_PATH)

## Keeps showing the items as they are now. A stage's chest counts as soon as the stage is won,
## and the player should only see that when it opens.
func hold_items() -> void:
	for slot in Items.SLOTS:
		_held[slot] = _get_item(slot)

func release_items() -> void:
	_held.clear()
	queue_redraw()

## The chosen item of a slot, how many there are, and whether the player knows such items yet
func _get_item(slot: String) -> Array:
	var item := Items.get_selected(slot)
	return _held.get(slot, [item, Items.amount(item["id"]), Items.found.has(slot)])

## The middle of an item's picture, from the corner of this cross
func get_item_place(slot: String) -> Vector2:
	return _cell(ITEM_CELLS[slot]).position + Vector2(15, 12)

func _draw() -> void:
	_draw_item("repair", ITEM_CELLS["repair"], false)
	_draw_item("ball", ITEM_CELLS["ball"], ball_loaded)
	var places := RobotParts.get_usable_places()
	_draw_weapon(RobotParts.in_hand, Vector2(1, 1), true)
	if RobotParts.get_slot_count() == 1:
		return # Nothing to swap to until the player earns another slot
	# With only two weapons both buttons lead to the other one, so it is drawn once
	_draw_weapon(RobotParts.get_next_place(RobotParts.in_hand, 1) if places.size() > 1 else -2, Vector2(2, 1), false)
	_draw_weapon(RobotParts.get_next_place(RobotParts.in_hand, -1) if places.size() > 2 else -2, Vector2(0, 1), false)

func _cell(at: Vector2) -> Rect2:
	return Rect2(at * (CELL + GAP), Vector2(CELL, CELL))

## `place` is -1 for the starting bat when every weapon is broken, and -2 for an empty cell.
func _draw_weapon(place: int, at: Vector2, held: bool) -> void:
	var cell := _cell(at)
	draw_rect(cell, BACK)
	if place == -2:
		return
	var key: String = RobotParts.loadout[place] if place >= 0 else ""
	var size := WEAPON_FRAME / 2.0
	var from := Rect2(Vector2(RobotParts.get_kind(key) * WEAPON_FRAME.x, 0), WEAPON_FRAME)
	draw_texture_rect_region(WeaponSheet, Rect2(cell.get_center() - size / 2.0 + Vector2(2, -1), size), from, Color(1, 1, 1, 1.0 if held else 0.6))
	if place >= 0 and Controls.kind == "" and RobotParts.get_slot_count() > 1: # The number key that picks it
		_write(str(place + 1), cell.position + Vector2(2, 8), Color(1, 1, 1, 0.7))
	var full: int = RobotParts.get_weapon(key).get("uses", -1)
	if full > 0:
		var left := RobotParts.get_weapon_uses(key)
		var bar := Rect2(cell.position + Vector2(3, CELL - 4), Vector2(CELL - 6, 2))
		draw_rect(bar, Color(0.2, 0.24, 0.36))
		draw_rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * left / full), bar.size.y)), LOW if left <= LOW_USES else GOOD)
	if held:
		draw_rect(cell.grow(-0.5), LIT, false, 1.0)

func _draw_item(slot: String, at: Vector2, lit: bool) -> void:
	var cell := _cell(at)
	var shown := _get_item(slot)
	if not shown[2]:
		return # A new game starts with only the bat
	var item: Dictionary = shown[0]
	var left: int = shown[1]
	var fade := Color(1, 1, 1, 1.0 if left > 0 else 0.35)
	draw_rect(cell, BACK)
	var icon := Vector2.ONE * Items.ICON_SIZE
	draw_texture_rect_region(_item_sheet, Rect2(cell.position + Vector2(7, 4), icon), Rect2(Vector2(item["frame"] * Items.ICON_SIZE, 0), icon), fade)
	_write(Controls.fill("{use_%s}" % slot), cell.position + Vector2(-15, 19), LIT if lit else fade) # In the free corner of the cross
	_write("x%d" % left, cell.position + Vector2(17, CELL - 2), LIT if lit else fade)
	if lit:
		draw_rect(cell.grow(-0.5), LIT, false, 1.0)

func _write(text: String, at: Vector2, color: Color) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size(), color)
