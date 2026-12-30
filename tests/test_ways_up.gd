extends GutTest
## Zombies climbing up to windows upstairs, so that no one can hold out there.

var game: GameMatch


func after_each() -> void:
	if game != null:
		game.free()
		game = null


func _begin(map_seed: int) -> void:
	if game != null:
		game.free()
	game = GameMatch.new()
	game.show_hud = false
	game.setup({seed = map_seed, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	game.state.rng.seed = map_seed
	add_child(game)
	game.state.tick(100.0)
	game._to_spawn = 0


func _upper_windows() -> Array:
	return range(game.layout.windows.size()).filter(func(i: int) -> bool: return MapLayout.is_upstairs(game.layout.windows[i].inside))


func _stand_upstairs(window: int) -> void:
	game.local_player().teleport(game.layout.stand_point(game.layout.windows[window].inside))


## The first map of each floor plan.
func _seeds() -> Dictionary[StringName, int]:
	var seeds: Dictionary[StringName, int] = {}
	var map_seed := 0
	while seeds.size() < 9:
		seeds.get_or_add(MapGenerator.generate(map_seed).plot, map_seed)
		map_seed += 1
	return seeds


## With every door shut, the ways up are the only ones to someone upstairs.
func test_a_crowd_climbs_up_and_in_on_every_floor_plan() -> void:
	var seeds := _seeds()
	for plot in seeds:
		_begin(seeds[plot])
		for id: int in _upper_windows():
			await _climb_in(id, "%s, window %d" % [plot, id])


## Sends a crowd up one of them, to someone standing at the top of it.
func _climb_in(id: int, what: String) -> void:
	_stand_upstairs(id)
	for speed: float in [1.2, 1.2, 2.0, 3.0, 4.5]:
		game.spawn_zombie(id).speed = speed
	var worst := 0.0
	var closest := 10.0
	var began := Engine.get_physics_frames()
	while not game.zombies.is_empty() and Engine.get_physics_frames() - began < 60 * 60:
		await wait_physics_frames(1)
		game.state.players[1].hp = 1e9
		for zombie_id: int in game.zombies.keys():
			var zombie := game.zombies[zombie_id]
			var at := zombie.global_position
			if zombie.ramp != -1:
				worst = maxf(worst, at.distance_to(game.ramp_point(zombie.ramp, game.window_offset(zombie.ramp, at).x)))
				for other: Zombie in game.zombies.values():
					if other != zombie and other.ramp == zombie.ramp:
						closest = minf(closest, absf(game.window_offset(zombie.ramp, other.global_position).x - game.window_offset(zombie.ramp, at).x))
			elif at.y >= MapLayout.STOREY and game.layout.room_at(game.layout.cell_at(at)) == MapLayout.OUTSIDE:
				if game.ramp_at(at) == -1:
					fail_test("%s: walks on air" % what)
			elif at.y >= MapLayout.STOREY and game.frame_at(at) == -1:
				# Only the way in matters here, not the crush around the player.
				game._kill_zombie.rpc(zombie_id)
	assert_eq(game.zombies.size(), 0, "%s: all get in" % what)
	assert_eq(game.relocations, 0, "%s: none give up" % what)
	assert_eq(game.state.windows[id], 0, "%s: the boards are gone" % what)
	assert_lt(worst, 0.01, "%s: they keep to the slope" % what)
	assert_gt(closest, Zombie.RAMP_GAP - 0.2, "%s: one behind the other" % what)


func test_someone_upstairs_gets_zombies_there_first() -> void:
	_begin(3)
	for i in game.layout.doors.size():
		game.state.doors_open[i] = true
	var windows := _upper_windows()
	_stand_upstairs(windows[0])
	var above := 0
	for i in 400:
		if game._pick_window() in windows:
			above += 1
	assert_almost_eq(above / 400.0, windows.size() / 4.0, 0.1)


func test_no_way_up_is_used_while_the_upper_floor_is_shut() -> void:
	_begin(3)
	for i in 100:
		assert_false(game._pick_window() in _upper_windows())


func test_the_dead_lie_on_the_slope() -> void:
	_begin(3)
	var id: int = _upper_windows()[0]
	for along: float in [-3.0, -0.8]:
		var zombie := game.spawn_zombie(id)
		zombie.set_physics_process(false)
		zombie.place(game.ramp_point(id, along))
		var body := zombie._body
		game._kill_zombie.rpc(zombie.zombie_id)
		await wait_seconds(0.8)
		assert_almost_eq(body.global_position.y, game.ramp_point(id, along).y + 0.12, 0.02)


## The boards can be put back from inside, but not through the floor.
func test_a_window_upstairs_can_be_boarded_up() -> void:
	_begin(3)
	var id: int = _upper_windows()[0]
	game.state.windows[id] = 0
	var inside := game.layout.stand_point(game.layout.windows[id].inside)
	game.state.players[1].position = inside
	assert_true(game.state._in_reach(1, &"window", id))
	game.state.players[1].position = inside + Vector3.DOWN * MapLayout.STOREY
	assert_false(game.state._in_reach(1, &"window", id))
