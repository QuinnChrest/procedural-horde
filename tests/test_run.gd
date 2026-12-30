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


## Zombies in a line in front of the player, with a gun aimed at all their heads.
func _line_up(gun: StringName, count: int, hp: float) -> Array[Zombie]:
	_begin(3)
	await wait_physics_frames(2)
	game.state.tick(100.0)
	game._to_spawn = 0
	var player := game.local_player()
	player.bot = StillBot.new()
	player.state().weapons = [Shop.new_weapon(gun)]
	var result: Array[Zombie] = []
	for i in count:
		var zombie := game.spawn_zombie(0)
		zombie.speed = 0.0
		zombie.hp = hp
		zombie.place(player.global_position + Vector3(0, 0, -1.6 - 0.7 * i))
		result.append(zombie)
	player.command.look_along(result[-1].global_position + Vector3.UP * 1.47 - player.eye_position())
	await wait_physics_frames(3)
	return result


func test_high_calibers_go_through_zombies_and_lose_force() -> void:
	for gun: StringName in [&"pistol", &"soldier", &"winter", &"goodbye"]:
		var line := await _line_up(gun, 6, 1e6)
		game.pull_trigger(true)
		var force: float = Shop.WEAPONS[gun].damage * GameMatch.HEADSHOT_MULTIPLIER
		for i in line.size():
			var expected := force * pow(GameMatch.PIERCED, i) if i < Shop.pierce(gun) else 0.0
			assert_almost_eq(1e6 - line[i].hp, expected, 0.1, "%s, zombie %d" % [gun, i])


func test_bullets_that_go_through_zombies_still_stop_at_walls() -> void:
	var line := await _line_up(&"goodbye", 3, 1e6)
	var wall := Shapes.body(game, Vector3(2, 3, 0.1), (line[0].global_position + line[1].global_position) / 2 + Vector3.UP * 1.5, Layers.WORLD)
	await wait_physics_frames(3)
	game.pull_trigger(true)
	assert_lt(line[0].hp, 1e6)
	assert_eq(line[1].hp, 1e6)
	wall.free()


func test_only_a_killing_headshot_opens_the_head() -> void:
	for case: Array in [["head", 1.47, 50.0, true], ["body", 1.0, 20.0, false], ["melee", 1.47, 50.0, false]]:
		var zombie: Zombie = (await _line_up(&"pistol", 1, case[2]))[0]
		var player := game.local_player()
		player.command.look_along(zombie.global_position + Vector3.UP * case[1] - player.eye_position())
		var body := zombie._body
		if case[0] == "melee":
			game.swing()
		else:
			game.pull_trigger(true)
		assert_eq(game.zombies.size(), 0, case[0])
		assert_eq(body.is_split, case[3], case[0])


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


func test_crouching_is_lower_and_slower_and_never_runs() -> void:
	_begin(3)
	var player := game.local_player()
	var start := player.global_position
	assert_almost_eq(player.eye_position().y - start.y, Player.EYE, 0.01)
	_key(KEY_CTRL, true)
	_key(KEY_CTRL, false)
	await wait_physics_frames(30)
	assert_true(player.is_crouching())
	assert_almost_eq(player.eye_position().y - start.y, Player.CROUCHED_EYE, 0.01)
	player._place_camera(1.0)
	assert_almost_eq(player.camera.global_position.y - start.y, Player.CROUCHED_EYE, 0.05)
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	await wait_physics_frames(60)
	assert_false(player.is_running())
	var gone := player.global_position.distance_to(start)
	assert_between(gone, 1.2, Player.CROUCHED * 1.1)
	game.pull_trigger(true)
	assert_eq(player.state().weapon().mag, Shop.new_weapon(player.state().weapon().id).mag - 1, "can shoot")
	_key(KEY_CTRL, true)
	_key(KEY_CTRL, false)
	await wait_physics_frames(3)
	assert_true(player.is_running(), "runs on once up")
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	await wait_physics_frames(30)
	assert_almost_eq(player.eye_position().y - player.global_position.y, Player.EYE, 0.01)
	_key(KEY_C, true)
	_key(KEY_C, false)
	await wait_physics_frames(3)
	assert_true(player.is_crouching())
	player.state().life = PlayerState.Life.DOWNED
	await wait_physics_frames(3)
	player.state().life = PlayerState.Life.UP
	await wait_physics_frames(3)
	assert_false(player.is_crouching(), "revived standing")


## A reload that is broken off by a blow must not leave the gun out of place.
func test_the_gun_comes_back_to_rest_after_a_blow() -> void:
	_begin(3)
	var player := game.local_player()
	player.bot = StillBot.new()
	await wait_physics_frames(60)
	var rest := player._gun.transform
	game.pull_trigger(true)
	game.request(&"reload")
	await wait_physics_frames(40)
	assert_gt(player._gun.loading(), 0.5, "reloading")
	game.swing()
	assert_true(player.state().action.is_empty(), "the blow breaks it off")
	await wait_physics_frames(6)
	assert_gt(player._gun.striking, 0.0)
	await wait_physics_frames(90)
	assert_lt(player._gun.striking, 0.0)
	assert_lt(player._gun.position.distance_to(rest.origin), 0.01)
	assert_almost_eq(player._gun.basis.z, rest.basis.z, Vector3.ONE * 0.02)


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
