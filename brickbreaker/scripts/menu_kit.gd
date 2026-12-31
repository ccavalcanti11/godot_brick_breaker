extends RefCounted
## What every menu is made of: colours, plates, texts, bars and marks, drawn on the 640×360 screen.
## The look comes from the style guide (V34 to V46) and the rules U1 to U18 of the menu guide.
## Everything is static. The drawing functions are for a node's _draw().

const Settings = preload("res://scripts/settings.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Controls = preload("res://scripts/controls.gd")
const Silkscreen = preload("res://assets/fonts/silkscreen.res")
const Jersey = preload("res://assets/fonts/jersey_10.ttf")
const Materials = preload("res://assets/sprites/materials.png")

const EDGE := Color("0c0810")
const WALL := Color("121726")
const SCREEN := Color("1a1f33")
const METAL := Color("2b3350")
const RIM := Color("434c60")
const DIM := Color("6a7488")
const HELP := Color("a8b2c6")
const TEXT := Color("dfe7f2")
const GOLD := Color("ffcc5c")
const GREEN := Color("5fd38d")
const RED := Color("ff7a7a")
const CYAN := Color("4cc9f0")

## SMALL is for labels of one to three words, SENTENCE for sentences and the others for titles (rule V38).
enum { SMALL, SENTENCE, TITLE, BIG, HUGE }
enum { LEFT, CENTER, RIGHT }

## Font size and height of a capital letter. Both fonts are only sharp at these sizes. With large text, the labels
## change to the font of the sentences, which is twice as tall and only a little wider.
const SIZES := {SMALL: [8, 5], SENTENCE: [19, 10], TITLE: [16, 10], BIG: [24, 15], HUGE: [32, 20]}
const LARGE_SMALL := [19, 10]
const LINE_HEIGHT := 16.0 # Of sentences
const TAG_FONT := 8
const ICON_SIZE := 12
const CHECK := [Vector2(0, 3), Vector2(1, 4), Vector2(2, 5), Vector2(3, 4), Vector2(4, 3), Vector2(5, 2), Vector2(6, 1)]

# --- Text ---

static func get_font(style: int) -> Font:
	return Jersey if style == SENTENCE or style == SMALL and Settings.large_text else Silkscreen

static func _get_sizes(style: int) -> Array:
	return LARGE_SMALL if style == SMALL and Settings.large_text else SIZES[style]

static func get_size(style: int) -> int:
	return _get_sizes(style)[0]

static func get_width(text: String, style := SMALL) -> float:
	return ceilf(get_font(style).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _get_sizes(style)[0]).x)

## Writes one line and returns its width. `at.y` is the middle of the capital letters, so a line stays in place in
## both text sizes.
static func write(on: CanvasItem, at: Vector2, text: String, color := TEXT, style := SMALL, side := LEFT) -> float:
	var width := get_width(text, style)
	var sizes := _get_sizes(style)
	var x: float = at.x - [0.0, width / 2.0, width][side]
	on.draw_string(get_font(style), Vector2(roundf(x), roundf(at.y) + ceilf(sizes[1] / 2.0)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[0], color)
	return width

## Splits a sentence into lines that fit
static func split_lines(text: String, width: float, style := SENTENCE) -> PackedStringArray:
	var lines := PackedStringArray()
	for part in text.split("\n"):
		var line := ""
		for word in part.split(" "):
			var longer := word if line == "" else line + " " + word
			if line != "" and get_width(longer, style) > width:
				lines.append(line)
				longer = word
			line = longer
		lines.append(line)
	return lines

## Writes a sentence over as many lines as it needs and returns where the next line would go.
static func write_lines(on: CanvasItem, at: Vector2, width: float, text: String, color := TEXT, side := LEFT) -> float:
	for line in split_lines(text, width):
		write(on, at, line, color, SENTENCE, side)
		at.y += LINE_HEIGHT
	return at.y

## Which buttons do what, such as [["{accept}", "craft"]]. Fingers need no such line.
static func write_hints(on: CanvasItem, at: Vector2, hints: Array) -> void:
	if Controls.kind == Controls.TOUCH:
		return
	for hint in hints:
		var key := Controls.fill(hint[0])
		var width := get_width(key) + 7.0
		if Controls.kind == "":
			on.draw_rect(Rect2(at.x, at.y - 7, width, 14), EDGE)
			on.draw_rect(Rect2(at.x + 1, at.y - 6, width - 2, 12), METAL)
		write(on, at + Vector2(4, 0), key)
		at.x += width + 4.0
		at.x += write(on, at, hint[1], HELP, SENTENCE) + 10.0

# --- Shapes ---

## The wall behind a menu, also at the sides of a long phone
static func draw_wall(on: CanvasItem) -> void:
	on.draw_rect(Rect2(-640, -360, 1920, 1080), WALL)

## The plate of rule V35: dark edge, metal frame, four bolts and a dark screen
static func draw_plate(on: CanvasItem, place: Rect2, rim := RIM, fill := SCREEN) -> void:
	on.draw_rect(place, EDGE)
	on.draw_rect(place.grow(-1), rim)
	on.draw_rect(place.grow(-3), EDGE)
	on.draw_rect(place.grow(-4), fill)
	for corner in [Vector2(6, 6), Vector2(place.size.x - 8, 6), Vector2(6, place.size.y - 8), place.size - Vector2(8, 8)]:
		on.draw_rect(Rect2(place.position + corner, Vector2(2, 2)), HELP)

static func draw_bar(on: CanvasItem, place: Rect2, share: float, color: Color) -> void:
	on.draw_rect(place, EDGE)
	on.draw_rect(place.grow(-1), METAL)
	var full := Rect2(place.position + Vector2.ONE, Vector2(roundf((place.size.x - 2.0) * clampf(share, 0.0, 1.0)), place.size.y - 2.0))
	on.draw_rect(full, color)
	on.draw_rect(Rect2(full.position, Vector2(full.size.x, 1)), Color.WHITE)

static func draw_check(on: CanvasItem, at: Vector2, color := GREEN) -> void:
	for spot in CHECK:
		on.draw_rect(Rect2(at + spot, Vector2(2, 2)), color)

static func draw_lock(on: CanvasItem, at: Vector2, color := HELP) -> void:
	on.draw_rect(Rect2(at + Vector2(2, 0), Vector2(6, 2)), color)
	on.draw_rect(Rect2(at + Vector2(1, 1), Vector2(2, 5)), color)
	on.draw_rect(Rect2(at + Vector2(7, 1), Vector2(2, 5)), color)
	on.draw_rect(Rect2(at + Vector2(0, 5), Vector2(10, 8)), color)
	on.draw_rect(Rect2(at + Vector2(4, 8), Vector2(2, 3)), EDGE)

## A small label with a filled background, the same with large text, because it must not hide what it marks. `at` is its top right corner.
static func draw_tag(on: CanvasItem, at: Vector2, text: String, color := GOLD) -> void:
	var width := ceilf(Silkscreen.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT).x) + 5.0
	on.draw_rect(Rect2(at.x - width, at.y, width, 11), EDGE)
	on.draw_rect(Rect2(at.x - width + 1, at.y + 1, width - 2, 9), color)
	on.draw_string(Silkscreen, Vector2(at.x - width + 3, at.y + 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT, EDGE)

static func draw_material(on: CanvasItem, material: String, at: Vector2, times := 1) -> void:
	on.draw_texture_rect_region(Materials, Rect2(at, Vector2.ONE * ICON_SIZE * times),
			Rect2(Inventory.MATERIALS.find(material) * ICON_SIZE, 0, ICON_SIZE, ICON_SIZE))

# --- Buttons ---

## A button of the theme (rule V36). Big ones have the title font.
static func add_button(to: Node, label: String, text: String, place: Rect2, action: Callable, style := SMALL) -> Button:
	var button := Button.new()
	button.name = label
	button.text = text
	button.position = place.position
	button.size = place.size
	if style != SMALL:
		button.add_theme_font_override("font", Silkscreen)
		button.add_theme_font_size_override("font_size", SIZES[style][0])
	button.pressed.connect(action)
	to.add_child(button)
	return button

## A button that only listens. Another node draws what it looks like.
static func add_area(to: Node, label: String, place: Rect2, action: Callable) -> Button:
	var button := add_button(to, label, "", place, action)
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	return button

## Puts a tag at the top right corner of a button, or takes it away with an empty text.
static func set_tag(button: Button, text: String) -> void:
	var tag: Control = button.get_node_or_null("Tag")
	if tag == null:
		tag = Control.new()
		tag.name = "Tag"
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.draw.connect(func(): draw_tag(tag, Vector2(button.size.x + 3.0, -4.0), tag.get_meta("text")))
		button.add_child(tag)
	tag.set_meta("text", text)
	tag.visible = text != ""
	tag.queue_redraw()

## The text size of everything that has no font of its own, such as buttons and the counters of a stage
static func apply_text_size() -> void:
	var theme := ThemeDB.get_project_theme()
	theme.default_font = get_font(SMALL)
	theme.default_font_size = _get_sizes(SMALL)[0]
