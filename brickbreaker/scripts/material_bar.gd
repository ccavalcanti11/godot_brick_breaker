extends Container
## Material icons with a number next to each, in a row or a grid.

const Inventory = preload("res://scripts/inventory.gd")
const Icons = preload("res://assets/sprites/materials.png")
const ICON_SIZE := 12

var _labels := {}

static func icon(material: String) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = Icons
	texture.region = Rect2(Inventory.MATERIALS.find(material) * ICON_SIZE, 0, ICON_SIZE, ICON_SIZE)
	return texture

## `texts` has a material as each key and what to write next to its icon as the value.
func show_texts(texts: Dictionary) -> void:
	for child in get_children():
		child.free()
	_labels.clear()
	for material in Inventory.MATERIALS:
		if texts.has(material):
			_add(material, str(texts[material]))

func show_owned(materials: Array = Inventory.known_materials()) -> void:
	var texts := {}
	for material in materials:
		texts[material] = Inventory.amount(material)
	show_texts(texts)

## Each material as owned / needed, red when there is not enough
func show_cost(cost: Dictionary) -> void:
	var texts := {}
	for material in cost:
		texts[material] = "%d/%d" % [Inventory.amount(material), cost[material]]
	show_texts(texts)
	for material in cost:
		if Inventory.amount(material) < cost[material]:
			_labels[material].modulate = Color("ff7a7a")

## Where the icon of a material is on screen
func get_icon_position(material: String) -> Vector2:
	return _labels[material].global_position + Vector2(-8, 5)

func _add(material: String, text: String) -> void:
	var picture := TextureRect.new()
	picture.texture = icon(material)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	add_child(picture)
	var label := Label.new()
	label.text = text + " "
	add_child(label)
	_labels[material] = label
