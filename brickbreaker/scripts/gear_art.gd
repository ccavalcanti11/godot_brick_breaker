extends RefCounted
## The picture of each piece of gear for its card, cut out of the robot's sheets without the empty space around it.
## A locked piece only shows its shape.

const Items = preload("res://scripts/items.gd")
const Eyes = preload("res://assets/sprites/robot_eyes.png")
const SHEETS := {
	"weapon": preload("res://assets/sprites/robot_weapon.png"), "arms": preload("res://assets/sprites/robot_arms.png"),
	"armour": preload("res://assets/sprites/robot_core.png"), "core": preload("res://assets/sprites/robot_core.png"),
	"head": preload("res://assets/sprites/robot_head.png"), "legs": preload("res://assets/sprites/robot_legs.png"),
	"back": preload("res://assets/sprites/robot_back.png"),
}
const SHAPE := Color("2b3350")

static var _pictures := {}

static func get_picture(slot: String, index: int, only_shape := false) -> Texture2D:
	var key := "%s/%d/%s" % [slot, index, only_shape]
	if not _pictures.has(key):
		_pictures[key] = _cut(slot, index, only_shape)
	return _pictures[key]

static func _cut(slot: String, index: int, only_shape: bool) -> Texture2D:
	var sheet: Texture2D = load(Items.SHEET_PATH) if slot in Items.SLOTS else SHEETS[slot]
	var picture := sheet.get_image()
	if picture == null:
		return null
	picture = picture.get_region(_get_place(slot, index))
	picture.convert(Image.FORMAT_RGBA8)
	if slot == "head":
		var eyes := Eyes.get_image()
		eyes.convert(Image.FORMAT_RGBA8)
		picture.blend_rect(eyes, Rect2i(0, 0, 30, 9), Vector2i(17, 16))
	var used := picture.get_used_rect()
	if not used.has_area():
		return null # Such as the empty back
	picture = picture.get_region(used)
	if slot in Items.SLOTS:
		picture.resize(picture.get_width() * 2, picture.get_height() * 2, Image.INTERPOLATE_NEAREST)
	if only_shape:
		for x in picture.get_width():
			for y in picture.get_height():
				if picture.get_pixel(x, y).a > 0.0:
					picture.set_pixel(x, y, SHAPE)
	return ImageTexture.create_from_image(picture)

static func _get_place(slot: String, index: int) -> Rect2i:
	match slot:
		"weapon": return Rect2i(index * 48, 0, 48, 64)
		"arms": return Rect2i(index * 64 + 32, 0, 32, 64)
		"armour": return Rect2i(0, index * 64, 64, 64)
		"ball", "repair": return Rect2i(Items.ITEMS[slot][index]["frame"] * Items.ICON_SIZE, 0, Items.ICON_SIZE, Items.ICON_SIZE)
	return Rect2i(index * 64, 0, 64, 64)
