extends GutTest
## Plays real runs in the physics world. Run with --fixed-fps to go fast.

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


func test_zombies_use_every_window_with_all_doors_open() -> void:
	for map_seed in range(200, 206):
		_begin(map_seed)
		game.state.tick(100.0)
		game._to_spawn = 0
		for i in game.layout.doors.size():
			game.state.doors_open[i] = true
			game.state.door_opened.emit(i)
		for i in game.layout.windows.size():
			game.spawn_zombie(i)
		game.state.players[1].hp = 1e9
		var all_in := func() -> bool: return game.zombies.values().all(func(z: Zombie) -> bool:
			return z.global_position.distance_to(game.local_player().global_position) < 5.0)
		await wait_until(all_in, 120.0)
		assert_true(all_in.call(), "seed %d" % map_seed)


func test_shot_damages_and_pays_then_kills() -> void:
	_begin(3)
	await wait_physics_frames(2)
	game.state.tick(100.0)
	game._to_spawn = 0
	var zombie := game.spawn_zombie(0)
	zombie.speed = 0.0
	zombie.hp = 100.0
	var player := game.local_player()
	zombie.place(player.global_position + Vector3(0, 0, -1.9))
	player.command.look_along(zombie.global_position + Vector3.UP * 1.0 - player.eye_position())
	await wait_physics_frames(3)
	game.pull_trigger(true)
	assert_eq(zombie.hp, 65.0)
	assert_eq(game.state.players[1].earned, GameState.POINTS_HIT)
	await wait_physics_frames(15)
	player.command.look_along(zombie.global_position + Vector3.UP * 1.47 - player.eye_position())
	game.pull_trigger(true)
	assert_eq(game.zombies.size(), 0)
	assert_eq(game.state.players[1].headshots, 1)


func test_the_gun_goes_down_to_run_and_a_click_waits_for_it() -> void:
	_begin(3)
	var player := game.local_player()
	# Its command stays as set here.
	player.bot = StillBot.new()
	await wait_physics_frames(30)
	var mag: int = player.state().weapon().mag
	var up := player._gun.position
	for move: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2.ZERO]:
		player.command.set_from(move, 0.0, 0.0, true)
		assert_false(player.is_running(), "only forwards")
	player.command.set_from(Vector2(0, -1), 0.0, 0.0, true)
	assert_true(player.is_running())
	player.hold_trigger(true, true)
	player.hold_trigger(false, false)
	await wait_physics_frames(40)
	assert_gt(player._gun.position.distance_to(up), 0.06, "gun is down")
	game.pull_trigger(true)
	assert_eq(player.state().weapon().mag, mag, "no shots while running")
	player.command.set_from(Vector2.ZERO, 0.0, 0.0, true)
	player.hold_trigger(false, false)
	await wait_physics_frames(2)
	player.hold_trigger(true, true)
	player.hold_trigger(false, false)
	assert_eq(player.state().weapon().mag, mag, "not up yet")
	await wait_physics_frames(15)
	player.hold_trigger(false, false)
	assert_eq(player.state().weapon().mag, mag - 1, "the click was kept")
	player.hold_trigger(false, false)
	assert_eq(player.state().weapon().mag, mag - 1, "once")


## Sway is for show: shots must still land where the crosshair points.
func test_sway_grows_with_speed_and_never_turns_the_aim() -> void:
	_begin(3)
	var player := game.local_player()
	player.bot = StillBot.new()
	var strides := {}
	for sprint: bool in [false, true]:
		player.teleport(MapLayout.cell_center(game.layout.spawn_cell))
		var most := 0.0
		for i in 60:
			# Back and forth over the same floor.
			if i % 20 == 0:
				player.command.set_from(Vector2(0, -1), PI * (i / 20), 0.1, sprint)
			await wait_physics_frames(1)
			# It moves once a frame, which may not have come round yet.
			player._place_camera(0.0)
			most = maxf(most, player._effort)
			assert_almost_eq(-player.camera.global_basis.z, -player.command.aim_basis().z, Vector3.ONE * 0.001)
			assert_lt(player.camera.global_position.distance_to(player.get_global_transform_interpolated().origin + Vector3.UP * Player.EYE), 0.06)
		strides[sprint] = most
	assert_gt(strides[false], 0.6)
	assert_gt(strides[true], strides[false] * 1.6)
	player.command.set_from(Vector2.ZERO, 0.0, 0.0, false)
	await wait_physics_frames(60)
	assert_lt(player._effort, 0.02, "still when standing")


func test_keyboard_walks_and_buys_a_door() -> void:
	_begin(3)
	var door := game.layout.doors[0]
	var side := 0 if door.rooms[0] == game.layout.start_room else 1
	var player := game.local_player()
	player.teleport(MapLayout.cell_center(door.cells[side]))
	player.command.look_along(MapLayout.edge_center(door.edge) - player.global_position)
	game.state.players[1].points = 5000
	_key(KEY_W, true)
	await wait_physics_frames(60)
	assert_eq(game.layout.room_at(MapLayout.world_to_cell(player.global_position)), game.layout.start_room, "shut door blocks")
	_key(KEY_E, true)
	_key(KEY_E, false)
	await wait_physics_frames(60)
	_key(KEY_W, false)
	assert_true(game.state.doors_open[0])
	assert_ne(game.layout.room_at(MapLayout.world_to_cell(player.global_position)), game.layout.start_room, "open door lets you pass")


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Hugging a machine must not be a safe spot.
func test_player_pressed_against_a_station_is_killed() -> void:
	for map_seed in range(300, 304):
		_begin(map_seed)
		for i in game.layout.doors.size():
			game.state.doors_open[i] = true
			game.state.door_opened.emit(i)
		for station in game.layout.stations:
			if not Shop.is_solid(station.kind):
				continue
			var player := game.local_player()
			var rules := game.state.players[1]
			player.teleport(MapLayout.cell_center(station.cell - station.wall_dir))
			player.command.look_along(Vector3(station.wall_dir.x, 0, station.wall_dir.y))
			player.bot = PressingBot.new()
			game.relocations = 0
			rules.hp = 100.0
			# A lone zombie: a crowd would shove one another into reach.
			game.state.phase = GameState.Phase.ROUND
			game._to_spawn = 0
			game._spawned_round = game.state.round_number
			for id in game.zombies.keys():
				game._kill_zombie.rpc(id)
			game.spawn_zombie(game._pick_window()).speed = 3.0
			await wait_until(func() -> bool: return rules.hp < 100.0, 60.0)
			assert_lt(rules.hp, 100.0, "seed %d, %s %s" % [map_seed, station.kind, station.item])
			assert_eq(game.relocations, 0, "seed %d, %s %s" % [map_seed, station.kind, station.item])


func test_aiming_at_any_visible_part_of_the_head_is_a_headshot() -> void:
	_begin(3)
	await wait_physics_frames(2)
	game.state.tick(100.0)
	game._to_spawn = 0
	var zombie := game.spawn_zombie(0)
	zombie.speed = 0.0
	var player := game.local_player()
	zombie.place(player.global_position + Vector3(0, 0, -1.9))
	await wait_physics_frames(3)
	zombie.set_process(false)
	var head := zombie._body.head
	var middle := head.global_transform * head.mesh.get_aabb().get_center()
	for offset: float in [-0.1, 0.0, 0.05, 0.1]:
		player.command.look_along(middle + Vector3.UP * offset - player.eye_position())
		var hits := []
		game._trace(player, -player.command.aim_basis().z, 10.0, hits)
		assert_eq(hits, [[zombie.zombie_id, true]], "offset %.2f" % offset)


class StillBot extends Bot:
	func think(_player: Player, _game: GameMatch) -> void:
		pass


class PressingBot extends Bot:
	func think(player: Player, _game: GameMatch) -> void:
		player.command.move = Vector2(0, -1)
