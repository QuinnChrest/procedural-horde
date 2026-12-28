class_name Leaderboard
extends RefCounted
## Today's two boards, saved on this computer. Shown when OnlineBoard has no
## server or cannot reach it.

enum Board { ROUND, SCORE }

const DEFAULT_PATH := "user://leaderboard.json"
const FIELDS := {"date": TYPE_STRING, "name": TYPE_STRING, "version": TYPE_FLOAT, "round": TYPE_FLOAT,
		"score": TYPE_FLOAT, "kills": TYPE_FLOAT, "squad": TYPE_FLOAT, "at": TYPE_FLOAT}

var path: String


func _init(at: String = DEFAULT_PATH) -> void:
	path = at


static func entry_for(date: String, player: PlayerState, round_number: int, squad: int) -> Dictionary:
	return {date = date, version = MapGenerator.VERSION, name = player.name, round = round_number,
			score = player.earned, kills = player.kills, squad = squad, at = int(Time.get_unix_time_from_system())}


func submit(entry: Dictionary) -> void:
	# Read again first: another copy of the game may have saved since.
	var entries := _load()
	entries.append(entry)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Could not save the leaderboard: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(entries, "\t"))
	file.close()
	# Swapping a finished file in means a crash cannot leave a half-written board.
	DirAccess.rename_absolute(path + ".tmp", path)


## Best run per player name for one day's map, best first.
func top(board: Board, date: String, limit: int = 10) -> Array:
	var entries := _load().filter(func(entry: Dictionary) -> bool:
		return entry.date == date and int(entry.version) == MapGenerator.VERSION)
	var keys: Array = ["round", "score"] if board == Board.ROUND else ["score", "round"]
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		for key: String in keys:
			if a[key] != b[key]:
				return a[key] > b[key]
		return a.at < b.at)
	var seen := {}
	var best := []
	for entry: Dictionary in entries:
		if not seen.has(entry.name) and best.size() < limit:
			seen[entry.name] = true
			best.append(entry)
	return best


func _load() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK or json.data is not Array:
		# Keep the damaged file for rescue instead of overwriting it.
		DirAccess.rename_absolute(path, path + ".damaged")
		return []
	return json.data.filter(_is_valid)


func _is_valid(entry: Variant) -> bool:
	if entry is not Dictionary:
		return false
	for field: String in FIELDS:
		if typeof(entry.get(field)) != FIELDS[field]:
			return false
	return true
