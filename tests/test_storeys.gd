extends GutTest
## Upper floors: what is on one must not reach, hit or push what is on the other.


func test_floors_keep_apart() -> void:
	for map_seed in 12:
		var layout := MapGenerator.generate(map_seed)
		var nav := NavGrid.new(layout)
		var blocked := layout.blocked_cells()
		var never := func(_edge: Vector3i) -> bool: return false
		for cell in layout.indoor_cells():
			if not MapLayout.is_upstairs(cell) or blocked.has(cell):
				continue
			var above := layout.stand_point(cell)
			var below := layout.stand_point(MapLayout.flat(cell))
			assert_almost_eq(above.y, MapLayout.STOREY, 0.001)
			assert_eq(layout.cell_at(above), cell)
			assert_eq(layout.cell_at(below), MapLayout.flat(cell))
			assert_false(nav.can_touch(above, below, never) or nav.can_touch(below, above, never), "through the floor")
			assert_false(nav.is_clear(above, below, 0.3))


func test_the_floor_rises_evenly_along_stairs() -> void:
	for map_seed in 12:
		var layout := MapGenerator.generate(map_seed)
		for flight in layout.stairs:
			var from := layout.stand_point(flight.foot)
			var to := layout.stand_point(flight.landing)
			var at := from
			for i in 101:
				var next := from.lerp(to, i / 100.0)
				# As a body does it: the height comes from where it was.
				next.y = at.y
				next.y = layout.floor_at(next)
				assert_between(next.y - at.y, -0.0001, 0.06)
				at = next
			assert_almost_eq(at.y, MapLayout.STOREY, 0.001)
			assert_eq(layout.cell_at(at), flight.landing)


# --- With bodies ---

const SEEDS := [3, 5, 16]

var game: GameMatch


## Walks to a point, finding its own way.
class Walker extends Bot:
	var goal := Vector3.ZERO

	func think(player: Player, at_game: GameMatch) -> void:
		player.command.move = Vector2.ZERO
		_walk(player, at_game, goal)


func after_each() -> void:
	if game != null:
		game.free()
		game = null


func _begin(map_seed: int) -> void:
	if game != null:
		game.free()
	game = GameMatch.new()
	game.show_hud = false
	game.setup({seed = map_seed, date = "2027-01-01", daily = false, names = {1: "Tester", 2: "Friend"}})
	add_child(game)
	game.state.tick(100.0)
	game._to_spawn = 0
	game.set_physics_process(false)


func _still_zombie(at: Vector3) -> Zombie:
	var zombie := game.spawn_zombie(0)
	zombie.set_physics_process(false)
	zombie.place(at)
	return zombie


func test_players_walk_up_and_down_each_flight() -> void:
	for map_seed: int in SEEDS:
		_begin(map_seed)
		for i in game.layout.doors.size():
			game.state.doors_open[i] = true
			game.state.door_opened.emit(i)
		var player := game.local_player()
		var walker := Walker.new()
		player.bot = walker
		for flight in game.layout.stairs:
			player.teleport(game.layout.stand_point(flight.foot))
			for end: Vector2i in [flight.landing, flight.foot]:
				walker.goal = game.layout.stand_point(end)
				var arrived := func() -> bool: return player.global_position.distance_to(walker.goal) < 0.3
				await wait_until(arrived, 6.0)
				assert_true(arrived.call(), "seed %d, %s" % [map_seed, "up" if end == flight.landing else "down"])


func test_shots_pass_along_stairs_but_not_through_floors() -> void:
	for map_seed: int in SEEDS:
		_begin(map_seed)
		for flight in game.layout.stairs:
			for i in game.layout.doors.size():
				if game.layout.doors[i].rooms == flight.rooms and not game.state.doors_open[i]:
					game.state.doors_open[i] = true
					game.state.door_opened.emit(i)
			var player := game.local_player()
			var foot := game.layout.stand_point(flight.foot)
			var zombie := _still_zombie(foot + Vector3.UP * MapLayout.STOREY)
			player.teleport(foot)
			await wait_physics_frames(2)
			var hits := []
			game._trace(player, Vector3.UP, 20.0, hits)
			assert_eq(hits, [], "seed %d, through the ceiling" % map_seed)
			zombie.place(game.layout.stand_point(flight.landing))
			await wait_physics_frames(2)
			game._trace(player, zombie.head_point() - player.eye_position(), 1.2, hits)
			assert_eq(hits.size(), 1, "seed %d, up the stairs" % map_seed)
			game._kill_zombie.rpc(zombie.zombie_id)


func test_a_crowd_upstairs_leaves_those_below_alone() -> void:
	_begin(3)
	var below := game.layout.stand_point(game.layout.stairs[0].foot)
	var lower := _still_zombie(below)
	var upper := _still_zombie(below + Vector3(0.1, MapLayout.STOREY, 0))
	assert_eq(game.crowd_push(lower), Vector3.ZERO)
	assert_eq(game.crowd_push(upper), Vector3.ZERO)
	for i in game.layout.windows.size():
		game.state.windows[i] = 0
		var at := MapLayout.edge_center(game.layout.windows[i].edge)
		assert_eq(game.frame_at(at), i)
		assert_eq(game.window_near(at), i)
		var other := at + Vector3.UP * (-MapLayout.STOREY if at.y > 0.0 else MapLayout.STOREY)
		assert_ne(game.frame_at(other), i)
		assert_ne(game.window_near(other), i)


## The host must not believe a peer who reaches through the floor.
func test_nothing_is_in_reach_through_a_floor() -> void:
	_begin(3)
	var foot := game.layout.stand_point(game.layout.stairs[0].foot)
	game.state.players[1].position = foot
	game.state.players[2].position = foot
	assert_true(game.state._in_reach(1, &"player", 2))
	game.state.players[2].position = foot + Vector3.UP * MapLayout.STOREY
	assert_false(game.state._in_reach(1, &"player", 2))
	var checked := 0
	for map_seed in 40:
		var state := GameState.new(MapGenerator.generate(map_seed))
		state.add_player(1, "Tester")
		for i in state.layout.stations.size():
			var station := state.layout.stations[i]
			if MapLayout.is_upstairs(station.cell):
				checked += 1
				var front := MapLayout.cell_center(station.cell - station.wall_dir)
				state.players[1].position = front
				assert_true(state._in_reach(1, &"station", i))
				state.players[1].position = front + Vector3.DOWN * MapLayout.STOREY
				assert_false(state._in_reach(1, &"station", i))
	assert_gt(checked, 10, "goods are sold upstairs too")


func test_the_dead_lie_on_their_own_floor() -> void:
	_begin(3)
	var zombie := _still_zombie(game.layout.stand_point(game.layout.stairs[0].landing))
	var body := zombie._body
	game._kill_zombie.rpc(zombie.zombie_id)
	await wait_seconds(0.6)
	assert_almost_eq(body.global_position.y, MapLayout.STOREY + 0.12, 0.02)


## Two places one above the other, both free to stand in.
func _stacked() -> Vector3:
	var blocked := game.layout.blocked_cells()
	for i in game.layout.rooms.size():
		for part in game.layout.parts(i):
			for x in range(part.position.x, part.end.x):
				for y in range(part.position.y, part.end.y):
					var cell := Vector2i(x, y)
					var under := MapLayout.flat(cell)
					if MapLayout.is_upstairs(cell) and not blocked.has(cell) and not blocked.has(under) \
							and not game.layout.is_stair(under) and game.layout.room_at(under) != MapLayout.OUTSIDE:
						return game.layout.stand_point(under)
	fail_test("no such place")
	return Vector3.ZERO


func test_zombies_only_hit_players_on_their_own_floor() -> void:
	for map_seed: int in SEEDS:
		_begin(map_seed)
		var below := _stacked()
		var above := below + Vector3.UP * MapLayout.STOREY
		for case: Array in [[below, above, false], [above, below, false], [below, below, true], [above, above, true]]:
			for id: int in game.players:
				game.players[id].teleport(case[1])
				game.state.players[id].hp = 1000.0
			var zombie := _still_zombie(case[0])
			zombie.speed = 0.0
			for i in 60:
				zombie._think(0.05)
			var is_hurt := game.state.players.values().any(func(player: Variant) -> bool: return player.hp < 1000.0)
			assert_eq(is_hurt, case[2], "seed %d, zombie at %.1f, player at %.1f" % [map_seed, case[0].y, case[1].y])
			game._kill_zombie.rpc(zombie.zombie_id)


func test_blows_do_not_go_through_floors() -> void:
	for map_seed: int in SEEDS:
		_begin(map_seed)
		var below := _stacked()
		var above := below + Vector3.UP * MapLayout.STOREY
		var player := game.local_player()
		for case: Array in [[below, above, false], [above, below, false], [above, above + Vector3(0.9, 0, 0), true]]:
			player.teleport(case[0])
			game.state.players[1].cooldown = 0.0
			var zombie := _still_zombie(case[1])
			zombie.hp = 1000.0
			await wait_physics_frames(2)
			player.command.look_along(zombie.global_position + Vector3.UP * 1.2 - player.eye_position() + Vector3(0.001, 0, 0))
			game.swing()
			assert_eq(zombie.hp < 1000.0, case[2], "seed %d, from %.1f to %.1f" % [map_seed, case[0].y, case[1].y])
			game._kill_zombie.rpc(zombie.zombie_id)


## Two surfaces at one height flicker through each other, as walls upstairs once did
## through the ceilings below them.
func test_nothing_flickers_through_a_ceiling() -> void:
	for map_seed in 12:
		var builder := MapBuilder.new()
		add_child(builder)
		builder.setup(GameState.new(MapGenerator.generate(map_seed)))
		var others: Array[AABB] = []
		var ceilings: Array[AABB] = []
		for mesh: MeshInstance3D in builder.find_children("*", "MeshInstance3D", true, false):
			var box := mesh.global_transform * mesh.mesh.get_aabb()
			if mesh.mesh is not BoxMesh or absf(box.position.y - MapBuilder.HEIGHT) > 0.15:
				continue
			if box.size.y <= 0.2 and minf(box.size.x, box.size.z) > 1.0:
				ceilings.append(box)
			else:
				others.append(box)
		assert_gt(ceilings.size(), 3)
		var bad := 0
		for ceiling in ceilings:
			for box in others:
				var shared := Rect2(ceiling.position.x, ceiling.position.z, ceiling.size.x, ceiling.size.z).intersection(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
				if absf(ceiling.position.y - box.position.y) < 0.005 and shared.get_area() > 0.005:
					bad += 1
		assert_eq(bad, 0, "seed %d" % map_seed)
		builder.free()
