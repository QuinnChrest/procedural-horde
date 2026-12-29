extends GutTest
## The game's side of the shared leaderboards, against the real server.

const PORT := 24917
const URL := "http://127.0.0.1:24917"
const DB := "res://.godot/test_logs/online.db"

var _server := -1


func before_each() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute("res://.godot/test_logs")


func after_each() -> void:
	_stop_server()
	_clean()


func _clean() -> void:
	for suffix: String in ["", "-wal", "-shm"]:
		# A server that was just stopped can hold its files a moment longer.
		for i in 200:
			if not FileAccess.file_exists(DB + suffix) or DirAccess.remove_absolute(DB + suffix) == OK:
				break
			OS.delay_msec(10)
	for who: String in ["a", "b"]:
		for suffix: String in ["_key.txt", "_unsent.json"]:
			DirAccess.remove_absolute("user://test_online_%s%s" % [who, suffix])


func _start_server() -> void:
	OS.set_environment("HOST", "127.0.0.1")
	OS.set_environment("PORT", str(PORT))
	OS.set_environment("DB", ProjectSettings.globalize_path(DB))
	# "node" can be a version manager's launcher; stopping that leaves node running.
	var found := []
	OS.execute("node", ["-p", "process.execPath"], found)
	_server = OS.create_process(found[0].strip_edges(), [ProjectSettings.globalize_path("res://server/server.js")])
	assert_gt(_server, 0, "node should start")
	for i in 50:
		var peer := StreamPeerTCP.new()
		peer.connect_to_host("127.0.0.1", PORT)
		await wait_seconds(0.1)
		peer.poll()
		if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			return
	fail_test("The server did not start")


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = -1


func _client(who: String, url := URL) -> OnlineBoard:
	var online := OnlineBoard.new()
	online.setup(url, "user://test_online_%s.json" % who)
	add_child_autofree(online)
	return online


func _entry(player_name: String, round_number: int, date := Daily.today()) -> Dictionary:
	var player := PlayerState.new()
	player.name = player_name
	player.earned = round_number * 100
	return Leaderboard.entry_for(date, player, round_number, 1)


## Refreshes and returns what the client reported.
func _boards(online: OnlineBoard) -> Dictionary:
	watch_signals(online)
	online.refresh(Daily.today())
	await wait_for_signal(online.answered, 12)
	return get_signal_parameters(online, "answered")[1]


func test_two_players_with_one_name_see_each_other() -> void:
	await _start_server()
	var a := _client("a")
	var b := _client("b")
	a.submit(_entry("Survivor", 4))
	b.submit(_entry("Survivor", 6))
	await _boards(a)
	var boards := await _boards(b)
	assert_eq(boards.round.map(func(e: Dictionary) -> int: return int(e.round)), [6, 4])
	assert_eq(a.unsent(), [])


func test_runs_wait_for_the_server_and_a_relaunch() -> void:
	var before := _client("a")
	before.submit(_entry("A", 3))
	before.submit(_entry("A", 5))
	assert_eq(await _boards(before), {}, "nothing to show while the server is down")
	assert_eq(before.unsent().size(), 2)
	await _start_server()
	var relaunched := _client("a")
	var boards := await _boards(relaunched)
	assert_eq(boards.round.size(), 1, "both runs belong to the same player")
	assert_eq(int(boards.round[0].round), 5)
	assert_eq(relaunched.unsent(), [])


func test_a_refused_run_does_not_block_later_ones() -> void:
	await _start_server()
	var a := _client("a")
	a.submit(_entry("A", 9, "2001-01-01"))
	a.submit(_entry("A", 2))
	var boards := await _boards(a)
	assert_eq(boards.round.size(), 1)
	assert_eq(a.unsent(), [])


func test_a_wrong_address_keeps_the_run() -> void:
	await _start_server()
	var a := _client("a", URL + "/wrong")
	a.submit(_entry("A", 2))
	assert_eq(await _boards(a), {})
	assert_eq(a.unsent().size(), 1)


func test_no_address_means_local_only() -> void:
	var a := _client("a", "")
	a.submit(_entry("A", 2))
	a.refresh(Daily.today())
	assert_false(a.is_enabled())
	assert_false(FileAccess.file_exists("user://test_online_a_unsent.json"))
	assert_false(FileAccess.file_exists("user://test_online_a_key.txt"))


func test_the_view_switches_from_local_to_everyone() -> void:
	await _start_server()
	var board := Leaderboard.new("user://test_online_a.json")
	var a := _client("a")
	a.submit(_entry("Friend", 8))
	var view := BoardsView.new()
	add_child_autofree(view)
	view.show_day(board, a, Daily.today())
	assert_string_contains(view._source.text, "this PC")
	await wait_for_signal(a.answered, 12)
	await wait_process_frames(2)
	assert_string_contains(view._source.text, "Everyone")
	var texts := view.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(texts, "1.  Friend")
	assert_has(texts, "8")
