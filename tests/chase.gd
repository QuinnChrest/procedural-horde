extends GutTest
## Lets hordes loose on the floor plans of a theme: zombies must find their way past
## everything in them. The test_chase files each use this for one theme, so that
## they can run at the same time. Run with --fixed-fps to go fast.

const MAPS := 2
## Steps on foot that count as having arrived. Straight distance would not do, as a
## hedge may stand between.
const NEAR := 5


func _chase(plot: StringName) -> void:
	var map_seed := -1
	for n in MAPS:
		map_seed += 1
		while MapGenerator.generate(map_seed).plot != plot:
			map_seed += 1
		await _chase_on(map_seed)


## Lets a horde in, then moves its prey from room to room.
func _chase_on(map_seed: int) -> void:
	var game := GameMatch.new()
	game.show_hud = false
	game.setup({seed = map_seed, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	game.state.rng.seed = map_seed
	add_child(game)
	game.state.tick(100.0)
	game._to_spawn = 0
	for i in game.layout.doors.size():
		game.state.doors_open[i] = true
		game.state.door_opened.emit(i)
	for i in game.layout.windows.size():
		game.state.windows[i] = 0
		game.state.window_changed.emit(i)
		game.spawn_zombie(i).speed = 3.0
	var player := game.local_player()
	var blocked := game.layout.blocked_cells()
	for room in game.layout.rooms.size():
		# The last free cell of the last part: the hardest place to get to.
		var part: Rect2i = game.layout.parts(room)[-1]
		var cell := part.position
		for i in part.get_area():
			var next := part.position + Vector2i(i % part.size.x, i / part.size.x)
			if not blocked.has(next) and not game.layout.is_stair(next) and game.layout.room_at(next) == room:
				cell = next
		player.teleport(MapLayout.cell_center(cell))
		var arrived := func() -> bool:
			game.state.players[1].hp = 1e9
			return game.zombies.values().all(func(zombie: Zombie) -> bool:
				var steps := game.nav.find_path(game.layout.cell_at(zombie.global_position), cell).size()
				return steps > 0 and steps <= NEAR)
		await wait_until(arrived, 60.0)
		assert_true(arrived.call(), "seed %d, %s" % [map_seed, game.layout.kinds[room]])
	assert_eq(game.relocations, 0, "zombies got stuck on seed %d" % map_seed)
	game.free()
