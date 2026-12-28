class_name OnlineBoard
extends Node
## The leaderboards everyone shares, kept by the server in server/.
##
## Runs are written to a file before they are sent, and stay there until the
## server confirms them, so quitting or losing the connection loses nothing.
## With no server address this does nothing, and the game shows local scores.

## `boards` has a list for "round" and one for "score", best run first. It is
## empty when the server could not be reached.
signal answered(date: String, boards: Dictionary)

const URL_SETTING := "leaderboard/server_url"
const TIMEOUT := 8.0
const FIELDS := {"name": TYPE_STRING, "round": TYPE_FLOAT, "score": TYPE_FLOAT, "kills": TYPE_FLOAT, "squad": TYPE_FLOAT}

var _url := ""
var _key_path: String
var _unsent_path: String
var _http: HTTPRequest
var _wanted := ""
var _is_busy := false


## The files sit beside the local leaderboard, so test games never share them.
func setup(url: String, board_path: String) -> void:
	_url = url.strip_edges().trim_suffix("/")
	_key_path = board_path.get_basename() + "_key.txt"
	_unsent_path = board_path.get_basename() + "_unsent.json"


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = TIMEOUT
	_http.body_size_limit = 262144
	add_child(_http)


func is_enabled() -> bool:
	return _url != ""


## Queues a run. Call refresh() afterwards to send it.
func submit(entry: Dictionary) -> void:
	if not is_enabled():
		return
	var run := {run = _random_id(), player = _player_key()}
	for field: String in ["name", "date", "version", "round", "score", "kills", "squad"]:
		run[field] = entry[field]
	_save_unsent(unsent() + [run])


## Sends any waiting runs, then fetches a day's boards. `answered` follows.
func refresh(date: String) -> void:
	if not is_enabled():
		return
	_wanted = date
	if _is_busy:
		return
	_is_busy = true
	while _wanted != "":
		var day := _wanted
		_wanted = ""
		var boards := {}
		if await _send_unsent():
			boards = await _fetch(day)
		answered.emit(day, boards)
	_is_busy = false


func unsent() -> Array:
	if not FileAccess.file_exists(_unsent_path):
		return []
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_unsent_path)) != OK or json.data is not Array:
		return []
	return json.data.filter(func(run: Variant) -> bool: return run is Dictionary and run.get("run") is String)


## True when nothing is left waiting.
func _send_unsent() -> bool:
	for run: Dictionary in unsent():
		var reply := await _request("/scores", HTTPClient.METHOD_POST, JSON.stringify(run))
		# 400 means this run will never be accepted. Anything else may pass later.
		if reply.code != 400 and reply.data.get("saved") != true:
			return false
		# Read again: another run may have been queued while this one was sent.
		_save_unsent(unsent().filter(func(other: Dictionary) -> bool: return other.run != run.run))
	return true


func _fetch(date: String) -> Dictionary:
	var reply := await _request("/boards?date=%s&version=%d" % [date, MapGenerator.VERSION], HTTPClient.METHOD_GET)
	var boards := {}
	for board: String in ["round", "score"]:
		if reply.data.get(board) is not Array or not reply.data[board].all(_is_valid):
			return {}
		boards[board] = reply.data[board]
	return boards


func _is_valid(entry: Variant) -> bool:
	return entry is Dictionary and FIELDS.keys().all(func(field: String) -> bool:
		return typeof(entry.get(field)) == FIELDS[field])


## Returns {code, data}. `data` is empty unless the reply was a JSON object, so
## a Wi-Fi sign-in page is never mistaken for the server.
func _request(path: String, method: HTTPClient.Method, body: String = "") -> Dictionary:
	if _http.request(_url + path, ["Content-Type: application/json"], method, body) != OK:
		return {code = 0, data = {}}
	var result: Array = await _http.request_completed
	if result[0] != HTTPRequest.RESULT_SUCCESS:
		return {code = 0, data = {}}
	var json := JSON.new()
	var is_object: bool = json.parse(result[3].get_string_from_utf8()) == OK and json.data is Dictionary
	return {code = result[1] if is_object else 0, data = json.data if is_object else {}}


func _save_unsent(runs: Array) -> void:
	_write(_unsent_path, JSON.stringify(runs, "\t"))


## A private random key that tells players apart, because names are not unique.
func _player_key() -> String:
	var key := FileAccess.get_file_as_string(_key_path).strip_edges() if FileAccess.file_exists(_key_path) else ""
	if key.length() != 32 or not key.is_valid_hex_number():
		key = _random_id()
		_write(_key_path, key)
	return key


func _random_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Could not save %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(text)
	file.close()
	DirAccess.rename_absolute(path + ".tmp", path)
