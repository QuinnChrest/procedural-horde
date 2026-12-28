class_name Settings
extends RefCounted
## The player's choices, saved on this computer.

## Overridden by tests, so they never touch real settings.
static var path := "user://settings.cfg"


static func read(section: String, key: String, default: Variant) -> Variant:
	var file := ConfigFile.new()
	file.load(path)
	return file.get_value(section, key, default)


static func write(section: String, key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	# Loaded first, so the other settings are kept.
	file.load(path)
	file.set_value(section, key, value)
	file.save(path)
