extends Control
## The alarm before a boss (rule X16): a band with WARNING in flashing letters and the boss's name, a siren,
## and red lights on the walls. Only the letters and the thin lights flash, twice a second, which stays
## far below the limit of rule V27.

signal finished

const Kit = preload("res://scripts/menu_kit.gd")
const Settings = preload("res://scripts/settings.gd")
const BAND := Rect2(128, 186, 384, 82) # From wall to wall, below the bricks and above the robot
const LIGHTS := [Rect2(120, 24, 8, 336), Rect2(512, 24, 8, 336)] # The walls of the room
const STRIPES := 8.0 # Height of the hazard stripes at both edges
const STRIPE_WIDTH := 12.0
const STRIPE_SPEED := 36.0
const OPEN_TIME := 0.1 # Seconds to open, and to close
const TITLE := "WARNING"
const TITLE_SIZE := 56
const DARK := Color("0c0810")
const GOLD := Color("ffcc5c")
const RED := Color("f04030")
const DARK_RED := Color("990030")
const WHITE := Color("ffffff")

@export var flashes := 4
@export var flash_time := 0.5 # Seconds from one flash to the next
@export var lit_share := 0.65 # Share of that time when the letters are lit

var _time := 0.0
var _boss_name := ""

func _ready() -> void:
	set_process(false)

func start(boss_name: String) -> void:
	_boss_name = boss_name.to_upper()
	_time = 0.0
	show()
	set_process(true)
	Sfx.play("siren", 0.0)

func stop() -> void:
	if not visible:
		return
	hide()
	set_process(false)
	finished.emit()

func _process(delta: float) -> void:
	var flash := int(_time / flash_time)
	_time += delta
	if _time >= flashes * flash_time:
		stop()
		return
	if int(_time / flash_time) > flash:
		Sfx.play("siren", 0.0) # One call for each flash, so it ends together with the band
	queue_redraw()

func _is_lit() -> bool:
	return not Settings.flashes or fmod(_time, flash_time) < flash_time * lit_share

func _draw() -> void:
	for light in LIGHTS:
		draw_rect(light, RED if _is_lit() else DARK_RED)
	var open := clampf(minf(_time, flashes * flash_time - _time) / OPEN_TIME, 0.0, 1.0)
	var height := roundf(BAND.size.y * open / 2.0) * 2.0
	var band := Rect2(BAND.position.x, BAND.get_center().y - height / 2.0, BAND.size.x, height)
	draw_rect(band, DARK)
	if height < BAND.size.y:
		return
	_draw_stripes(band.position.y + 1.0, 1.0)
	_draw_stripes(band.end.y - STRIPES - 1.0, -1.0)
	var font := Kit.Silkscreen
	_draw_line(font, TITLE, TITLE_SIZE, band.position.y + 50.0, RED if _is_lit() else DARK_RED)
	_draw_line(Kit.get_font(Kit.SMALL), _boss_name, Kit.get_size(Kit.SMALL), band.position.y + (67.0 if Settings.large_text else 65.0), WHITE)

func _draw_line(font: Font, text: String, font_size: int, base: float, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(roundf(BAND.get_center().x - width / 2.0), base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

## Slanted hazard stripes that slide along the band, drawn row by row so their edges stay hard
func _draw_stripes(top: float, way: float) -> void:
	var shift := floorf(_time * STRIPE_SPEED) * way
	for row in int(STRIPES):
		var x := BAND.position.x + fposmod(shift - row, STRIPE_WIDTH * 2.0) - STRIPE_WIDTH * 2.0
		while x < BAND.end.x:
			var from := maxf(x, BAND.position.x)
			var to := minf(x + STRIPE_WIDTH, BAND.end.x)
			if to > from:
				draw_rect(Rect2(from, top + row, to - from, 1), GOLD)
			x += STRIPE_WIDTH * 2.0
