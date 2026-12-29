extends GutTest
## Choosing a map, and which runs may reach the leaderboards.

const BOARD := "user://test_seeds_board.json"
## Not the real one, so this can run beside a game or the co-op test.
const PORT := 47194
const SETTINGS := "user://test_seeds_settings.cfg"

var main: Main
var _real_settings := ""


func before_each() -> void:
	_real_settings = Settings.path
	Settings.path = SETTINGS
	_clean()


func after_each() -> void:
	if main != null:
		main.leave()
		main.free()
		main = null
	Settings.path = _real_settings
	_clean()


func _clean() -> void:
	for path: String in [BOARD, SETTINGS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _open() -> void:
	main = Main.new()
	main.leaderboard = Leaderboard.new(BOARD)
	main._bot = true
	main.port = PORT
	add_child(main)


func _finish_run() -> void:
	main.game.state.tick(100.0)
	main.game.state.damage_player(1, 9999.0)
	assert_true(main.game.state.is_over())


func _saved() -> int:
	return main.leaderboard.top(Leaderboard.Board.ROUND, Daily.today()).size()


func test_every_seed_shown_can_be_typed_back_in() -> void:
	for map_seed: int in [0, 7, Seeds.MASK, Daily.seed_for("2027-01-01"), Seeds.random()]:
		assert_eq(Seeds.parse(str(map_seed)), map_seed)
		assert_eq(Seeds.parse("  %d " % map_seed), map_seed)


func test_words_are_seeds_too() -> void:
	assert_eq(Seeds.parse("Old Barn"), Seeds.parse(" old barn"))
	assert_ne(Seeds.parse("old barn"), Seeds.parse("new barn"))
	for text: String in ["-5", "4294967296", "99999999999999999999", "1.5", "é", "12a"]:
		assert_between(Seeds.parse(text), 0, Seeds.MASK, text)
		assert_eq(Seeds.parse(text), Seeds.parse(text), text)


func test_no_seed_means_a_different_map_each_time() -> void:
	var seen := {}
	for i in 20:
		seen[Seeds.parse(" ")] = true
	assert_gt(seen.size(), 15)


func test_the_type_of_a_custom_map_can_be_chosen() -> void:
	for theme in MapGenerator.THEMES:
		for map_seed: int in [0, 7, Seeds.MASK]:
			var found := Seeds.with_theme(map_seed, theme)
			assert_between(found, 0, Seeds.MASK)
			assert_eq(MapGenerator.generate(found).theme, theme)
			assert_eq(Seeds.with_theme(found, theme), found, "the seed shown in play gives the same map")
	assert_eq(Seeds.with_theme(7, &""), 7)
	_open()
	for theme in MapGenerator.THEMES:
		main.menu.picker.choose_custom("", theme)
		assert_eq(MapGenerator.theme_of(main.menu.picker.chosen_seed()), theme)
		assert_string_contains(main.menu.picker.summary(), String(theme))
	main._start_alone()
	assert_eq(main.game.layout.theme, MapGenerator.THEMES[-1])
	assert_false(main.game.config.daily)
	for i in 5:
		_finish_run()
		main.panel.new_map_pressed.emit()
		assert_eq(main.game.layout.theme, MapGenerator.THEMES[-1], "a new map is still of that type")
	main.menu.picker._daily.button_pressed = true
	main._start_alone()
	assert_eq(main.game.config.seed, Daily.seed_for(main.game.config.date), "the type never changes the daily map")


func test_the_daily_map_is_the_default_and_counts() -> void:
	_open()
	main._start_alone()
	assert_true(main.game.config.daily)
	assert_eq(main.game.config.seed, Daily.seed_for(main.game.config.date))
	_finish_run()
	assert_eq(_saved(), 1)


func test_a_custom_run_never_counts_even_on_the_daily_seed() -> void:
	_open()
	main.menu.picker.choose_custom(str(Daily.seed_for(Daily.today())))
	main._start_alone()
	assert_eq(main.game.layout.fingerprint(), MapGenerator.generate(Daily.seed_for(Daily.today())).fingerprint())
	_finish_run()
	assert_eq(_saved(), 0)


func test_play_again_keeps_a_custom_map_and_new_map_changes_it() -> void:
	_open()
	main.menu.picker.choose_custom("")
	main._start_alone()
	var first: int = main.game.config.seed
	_finish_run()
	assert_string_contains(main.panel._seed.text, str(first))
	main.panel.again_pressed.emit()
	assert_eq(main.game.config.seed, first)
	assert_false(main.game.config.daily)
	_finish_run()
	main.panel.new_map_pressed.emit()
	assert_ne(main.game.config.seed, first)
	assert_false(main.game.config.daily)


func test_the_host_can_choose_in_the_lobby() -> void:
	_open()
	main.host()
	assert_true(main.menu.picker.visible)
	assert_string_contains(main._map_text, "Today")
	main.menu.picker.choose_custom("barn dance")
	assert_string_contains(main._map_text, "barn dance")
	main.menu.start_pressed.emit()
	assert_eq(main.game.config.seed, Seeds.parse("barn dance"))
	assert_false(main.game.config.daily)
