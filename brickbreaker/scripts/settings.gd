extends RefCounted
## What the player can set for comfort (rule U18): text size, screen shake, flashes and sound.
## Everything is static, so any script can use it after preloading this file.

const Inventory = preload("res://scripts/inventory.gd")
const SAVE_PATH := "user://settings.cfg"
const MAX_VOLUME := 10
const FLASH_LEFT := 0.25 # Share of a flash that stays with flashes off, so a hit can still be seen

static var large_text := false
static var shake := true
static var flashes := true
static var volume := MAX_VOLUME

## A bright colour that covers something for a moment. With flashes off it is only a little lighter.
static func flash(color: Color) -> Color:
	return color if flashes else Color.WHITE.lerp(color, FLASH_LEFT)

## Added to the volume of every sound
static func get_volume_db() -> float:
	return linear_to_db(float(volume) / MAX_VOLUME) if volume > 0 else -80.0

## A phone's screen is small, so its text starts large.
static func clear() -> void:
	large_text = OS.has_feature("mobile")
	shake = true
	flashes = true
	volume = MAX_VOLUME

static func save_settings() -> void:
	if not Inventory.saving_enabled:
		return
	var file := ConfigFile.new()
	file.set_value("settings", "large_text", large_text)
	file.set_value("settings", "shake", shake)
	file.set_value("settings", "flashes", flashes)
	file.set_value("settings", "volume", volume)
	file.save(SAVE_PATH)

static func load_settings() -> void:
	clear()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	large_text = file.get_value("settings", "large_text", large_text)
	shake = file.get_value("settings", "shake", true)
	flashes = file.get_value("settings", "flashes", true)
	volume = clampi(int(file.get_value("settings", "volume", MAX_VOLUME)), 0, MAX_VOLUME)
