extends GutTest

const PATH := "user://test_leaderboard.json"

var board: Leaderboard


func before_each() -> void:
	after_each()
	board = Leaderboard.new(PATH)


func after_each() -> void:
	for suffix: String in ["", ".damaged", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)


func _add(player_name: String, round_number: int, score: int, date := "2027-01-01") -> void:
	var player := PlayerState.new()
	player.name = player_name
	player.earned = score
	board.submit(Leaderboard.entry_for(date, player, round_number, 1))


func _names(kind: Leaderboard.Board, date := "2027-01-01") -> Array:
	return board.top(kind, date).map(func(entry: Dictionary) -> String: return entry.name)


func test_the_two_boards_rank_differently() -> void:
	_add("Runner", 12, 4000)
	_add("Shooter", 9, 15000)
	assert_eq(_names(Leaderboard.Board.ROUND), ["Runner", "Shooter"])
	assert_eq(_names(Leaderboard.Board.SCORE), ["Shooter", "Runner"])


func test_days_are_separate_and_names_appear_once() -> void:
	_add("A", 5, 100)
	_add("A", 7, 50)
	_add("B", 9, 10, "2027-01-02")
	assert_eq(_names(Leaderboard.Board.ROUND), ["A"])
	assert_eq(int(board.top(Leaderboard.Board.ROUND, "2027-01-01")[0].round), 7)
	assert_eq(int(board.top(Leaderboard.Board.SCORE, "2027-01-01")[0].score), 100)


func test_other_generator_versions_are_hidden() -> void:
	var entry := Leaderboard.entry_for("2027-01-01", PlayerState.new(), 5, 1)
	entry.version += 1
	board.submit(entry)
	assert_eq(_names(Leaderboard.Board.ROUND), [])


func test_damaged_file_is_set_aside() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("not a list {")
	file.close()
	assert_eq(_names(Leaderboard.Board.ROUND), [])
	_add("A", 1, 1)
	assert_eq(_names(Leaderboard.Board.ROUND), ["A"])
	assert_true(FileAccess.file_exists(PATH + ".damaged"))
