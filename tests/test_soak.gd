extends GutTest
## Plays whole runs, for as long as they last. Apart from test_run, so that both can run at
## the same time. Run with --fixed-fps to go fast.

var game: GameMatch


func _begin(map_seed: int) -> void:
	if game != null:
		game.free()
	game = GameMatch.new()
	game.show_hud = false
	game.setup({seed = map_seed, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	game.state.rng.seed = map_seed
	add_child(game)


func after_each() -> void:
	if game != null:
		game.free()
		game = null


## Zombies must break in and reach someone who stands still, on every map.
func test_idle_player_is_killed_on_many_maps() -> void:
	for map_seed in 12:
		_begin(map_seed)
		await wait_until(func() -> bool: return game.state.is_over(), 150.0)
		assert_true(game.state.is_over(), "seed %d" % map_seed)
		assert_eq(game.relocations, 0, "zombies got stuck on seed %d" % map_seed)


## An unkillable bot: every round must finish and the next one begin.
func test_rounds_never_stall() -> void:
	var stuck := 0
	for map_seed in range(100, 104):
		_begin(map_seed)
		game.local_player().bot = Bot.new()
		game.state.players[1].points = 4000
		var reached := func() -> bool:
			var player := game.state.players[1]
			player.hp = 100.0
			player.weapon().reserve = 200
			return game.state.round_number >= 6
		await wait_until(reached, 900.0)
		assert_eq(game.state.round_number, 6, "seed %d" % map_seed)
		assert_true(game.state.doors_open.has(true), "bot never opened a door")
		stuck += game.relocations
	gut.p("zombies relocated: %d" % stuck)
	assert_lt(stuck, 6)
