class_name Daily
extends RefCounted
## Turns a calendar day into the seed everyone plays that day.
##
## Days are UTC, so the map changes at the same moment for everyone. The
## generator version is part of the seed: changing the generator changes the
## map, so scores from different versions must never share a board.


static func today() -> String:
	return Time.get_date_string_from_system(true)


static func seconds_until_next() -> int:
	return 86400 - int(Time.get_unix_time_from_system()) % 86400


static func seed_for(date: String, version: int = MapGenerator.VERSION) -> int:
	return Seeds.from_text("procedural-horde|%d|%s" % [version, date])
