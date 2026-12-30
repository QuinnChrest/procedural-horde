class_name DisplayMode
extends RefCounted
## Whether the game fills the screen. Saved whenever the player changes it.

enum Mode { FULLSCREEN, BORDERLESS, WINDOWED }

const TITLES: Array[String] = ["Fullscreen", "Borderless window", "Windowed"]
const SECTION := "view"
const KEY := "display"
const WINDOW_MODES: Array[DisplayServer.WindowMode] = [
	DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_WINDOWED]

static var mode := Mode.WINDOWED


static func apply_saved() -> void:
	var saved: Variant = Settings.read(SECTION, KEY, Mode.WINDOWED)
	mode = clampi(saved, 0, TITLES.size() - 1) as Mode if saved is int else Mode.WINDOWED
	_apply()


static func choose(wanted: Mode) -> void:
	mode = wanted
	Settings.write(SECTION, KEY, mode)
	_apply()


static func _apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var now := DisplayServer.window_get_mode()
	# A window that the player has maximised is still a window: leave it be.
	if mode == Mode.WINDOWED and now not in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]:
		return
	if now != WINDOW_MODES[mode]:
		DisplayServer.window_set_mode(WINDOW_MODES[mode])
