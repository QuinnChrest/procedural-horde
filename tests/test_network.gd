extends GutTest
## Two peers in one process, talking over a real localhost connection.

const PORT := 47193

var host: GameMatch
var client: GameMatch
var client_id := 0


func before_each() -> void:
	var host_peer := ENetMultiplayerPeer.new()
	host_peer.set_bind_ip("127.0.0.1")
	assert_eq(host_peer.create_server(PORT, 3), OK)
	var client_peer := ENetMultiplayerPeer.new()
	assert_eq(client_peer.create_client("127.0.0.1", PORT), OK)
	var host_side := _add_side("HostSide", host_peer)
	var client_side := _add_side("ClientSide", client_peer)
	await wait_until(func() -> bool: return client_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED \
			and not host_side.multiplayer.get_peers().is_empty(), 5.0)
	client_id = client_peer.get_unique_id()
	host = _add_game(host_side)
	client = _add_game(client_side)
	await wait_until(func() -> bool: return host.is_everyone_ready(), 5.0)


func after_each() -> void:
	for game: GameMatch in [host, client]:
		var side := game.get_parent()
		var path := side.get_path()
		game.multiplayer.multiplayer_peer.close()
		side.free()
		get_tree().set_multiplayer(null, path)


## Each side has its own physics world, as it would on a separate machine.
func _add_side(side_name: String, peer: MultiplayerPeer) -> SubViewport:
	var side := SubViewport.new()
	side.name = side_name
	side.own_world_3d = true
	add_child(side)
	var api := SceneMultiplayer.new()
	get_tree().set_multiplayer(api, side.get_path())
	api.multiplayer_peer = peer
	return side


func _add_game(side: SubViewport) -> GameMatch:
	var game := GameMatch.new()
	game.name = "Match"
	game.show_hud = false
	game.setup({seed = 3, date = "2027-01-01", daily = true, names = {1: "Host", client_id: "Client"}})
	side.add_child(game)
	return game


func test_both_sides_have_the_same_map_and_players() -> void:
	assert_true(host.is_everyone_ready())
	assert_eq(client.layout.fingerprint(), host.layout.fingerprint())
	assert_eq(client.players.size(), 2)


func test_client_walks_at_once_and_agrees_with_the_host() -> void:
	var mine := client.local_player()
	var theirs := host.players[client_id]
	var start := mine.global_position
	mine.bot = WalkingBot.new()
	await wait_seconds(1.0)
	assert_gt(start.distance_to(mine.global_position), 1.0)
	mine.bot = null
	await wait_seconds(0.6)
	assert_lt(mine.global_position.distance_to(theirs.global_position), 0.1)


## Both sides work out the height of a body for themselves, but zombies' is sent.
func test_client_agrees_with_the_host_upstairs() -> void:
	host.state.tick(100.0)
	host._to_spawn = 0
	var flight := host.layout.stairs[0]
	for i in host.layout.doors.size():
		host.state.doors_open[i] = true
		host.state.door_opened.emit(i)
	var zombie := host.spawn_zombie(0)
	await wait_seconds(0.3)
	zombie.set_physics_process(false)
	zombie.place(host.layout.stand_point(flight.landing))
	host.state.players[1].hp = 1e9
	host.players[client_id].teleport(host.layout.stand_point(flight.foot))
	client.local_player().teleport(host.layout.stand_point(flight.foot))
	await wait_seconds(Zombie.RISE_TIME + 0.5)
	assert_almost_eq(client.zombies[zombie.zombie_id].global_position.y, MapLayout.STOREY, 0.05)
	host._kill_zombie.rpc(zombie.zombie_id)
	var walker := ClimbingBot.new()
	walker.goal = host.layout.stand_point(flight.landing)
	client.local_player().bot = walker
	await wait_seconds(3.0)
	assert_almost_eq(client.local_player().global_position.y, MapLayout.STOREY, 0.01)
	assert_lt(client.local_player().global_position.distance_to(host.players[client_id].global_position), 0.2)


func test_client_sees_zombies_move_and_can_kill_them() -> void:
	host.state.tick(100.0)
	host._to_spawn = 0
	var zombie := host.spawn_zombie(0)
	await wait_seconds(0.3)
	assert_eq(client.zombies.size(), 1)
	var copy := client.zombies[zombie.zombie_id]
	assert_true(copy.is_rising() and zombie.is_rising(), "comes out of the ground on both sides")
	await wait_until(func() -> bool: return not copy.is_rising() and not zombie.is_rising(), 3.0)
	var from := copy.global_position
	await wait_seconds(1.5)
	assert_gt(from.distance_to(copy.global_position), 0.5)
	assert_lt(copy.global_position.distance_to(zombie.global_position), 0.5)
	zombie.speed = 0.0
	zombie.hp = 40.0
	var shooter := client.local_player()
	zombie.place(host.players[client_id].global_position + Vector3(0, 0, -2.0))
	await wait_seconds(0.5)
	shooter.command.look_along(copy.global_position + Vector3.UP * 1.47 - shooter.eye_position())
	await wait_physics_frames(3)
	client.pull_trigger(true)
	await wait_seconds(0.4)
	assert_eq(host.zombies.size(), 0)
	assert_eq(client.zombies.size(), 0)
	assert_eq(client.state.players[client_id].kills, 1)
	assert_eq(host.state.players[client_id].kills, 1)


func test_impossible_hits_are_rejected() -> void:
	host.state.tick(100.0)
	host._to_spawn = 0
	var zombie := host.spawn_zombie(0)
	await wait_seconds(0.2)
	var away := zombie.global_position - host.players[client_id].global_position
	client._receive_shot.rpc_id(1, atan2(away.x, away.z), 0.0, [[zombie.zombie_id, true]])
	client._receive_shot.rpc_id(1, 0.0, 0.0, ["junk", [1], [999, true]])
	await wait_seconds(0.4)
	assert_eq(zombie.hp, GameState.zombie_hp(1))


func test_a_client_shoots_through_a_line_and_both_see_heads_open() -> void:
	host.state.tick(100.0)
	host._to_spawn = 0
	var line: Array[Zombie] = []
	for i in 2:
		line.append(host.spawn_zombie(0))
	await wait_until(func() -> bool: return client.zombies.size() == 2 and client.zombies.values().all(func(z: Zombie) -> bool: return not z.is_rising()), 4.0)
	host.state.players[client_id].weapons = [Shop.new_weapon(&"winter")]
	host.state.player_changed.emit(client_id)
	var shooter := client.local_player()
	for i in 2:
		line[i].speed = 0.0
		line[i].hp = 200.0
		line[i].place(host.players[client_id].global_position + Vector3(0, 0, -1.8 - 0.8 * i))
	await wait_seconds(0.5)
	var bodies: Array[Figure] = []
	for zombie in line:
		bodies.append(zombie._body)
		bodies.append(client.zombies[zombie.zombie_id]._body)
	shooter.command.look_along(client.zombies[line[1].zombie_id].global_position + Vector3.UP * 1.47 - shooter.eye_position())
	await wait_physics_frames(3)
	client.pull_trigger(true)
	await wait_seconds(0.4)
	assert_eq(host.zombies.size(), 0, "one bullet, two zombies")
	assert_eq(client.zombies.size(), 0)
	assert_eq(host.state.players[client_id].headshots, 2)
	for body in bodies:
		assert_true(body.is_split)


## A bullet hits each zombie once, and no more of them than its gun allows.
func test_claims_of_more_than_a_bullet_can_do_are_cut_short() -> void:
	host.state.tick(100.0)
	host._to_spawn = 0
	var crowd: Array[Zombie] = []
	for i in 4:
		var zombie := host.spawn_zombie(0)
		zombie.speed = 0.0
		zombie.hp = 1e6
		zombie.place(host.players[client_id].global_position + Vector3(0, 0, -1.5 - 0.7 * i))
		crowd.append(zombie)
	host.state.players[client_id].weapons = [Shop.new_weapon(&"soldier")]
	await wait_seconds(0.2)
	var damage: float = Shop.WEAPONS[&"soldier"].damage
	client._receive_shot.rpc_id(1, 0.0, 0.0, [[crowd[0].zombie_id, false], [crowd[0].zombie_id, false]])
	await wait_seconds(0.5)
	assert_almost_eq(1e6 - crowd[0].hp, damage, 0.1, "once each")
	client._receive_shot.rpc_id(1, 0.0, 0.0, crowd.map(func(z: Zombie) -> Array: return [z.zombie_id, false]))
	await wait_seconds(0.3)
	assert_almost_eq(1e6 - crowd[1].hp, damage * GameMatch.PIERCED, 0.1)
	assert_eq(crowd[2].hp, 1e6, "no further than its gun allows")


func test_a_running_client_cannot_shoot_and_is_seen_running() -> void:
	host.state.tick(100.0)
	host._to_spawn = 0
	var runner := client.local_player()
	var theirs := host.state.players[client_id]
	runner.bot = WalkingBot.new()
	runner.command.sprint = true
	await wait_seconds(0.6)
	assert_true(theirs.is_running)
	var mag: int = theirs.weapon().mag
	client.pull_trigger(true)
	# As a cheat would, without asking its own copy first.
	client._receive_shot.rpc_id(1, 0.0, 0.0, [])
	await wait_seconds(0.3)
	assert_eq(theirs.weapon().mag, mag)
	runner.command.sprint = false
	await wait_seconds(0.5)
	client.pull_trigger(true)
	await wait_seconds(0.3)
	assert_eq(theirs.weapon().mag, mag - 1)
	# And the other way: the host's own gun goes down on the client's screen.
	host.local_player().bot = WalkingBot.new()
	host.local_player().command.sprint = true
	await wait_seconds(0.6)
	assert_true(client.players[1].is_running())
	assert_eq(client.state.players[1].lowered, 1.0)


func test_crouching_is_seen_by_the_other_side_and_both_agree_where() -> void:
	var mine := client.local_player()
	var theirs := host.players[client_id]
	var start := mine.global_position
	mine.bot = CrouchingBot.new()
	host.local_player().bot = CrouchingBot.new()
	await wait_seconds(1.0)
	assert_true(theirs.is_crouching(), "the host sees it")
	assert_true(client.players[1].is_crouching(), "the client sees the host")
	assert_false(theirs.is_running())
	assert_almost_eq(theirs.eye_position().y, mine.eye_position().y, 0.02)
	assert_between(start.distance_to(mine.global_position), 1.0, Player.CROUCHED * 1.3)
	mine.bot = StillBot.new()
	mine.command.set_from(Vector2.ZERO, 0.0, 0.0, false)
	await wait_seconds(0.6)
	assert_false(theirs.is_crouching(), "up again")
	assert_lt(mine.global_position.distance_to(theirs.global_position), 0.1)


func test_each_side_sees_the_other_strike() -> void:
	for pair: Array in [[client, host, client_id], [host, client, 1]]:
		var striker: GameMatch = pair[0]
		var watcher: GameMatch = pair[1]
		striker.swing()
		assert_lt(striker.local_player()._since_strike, 0.1, "at once")
		await wait_until(func() -> bool: return watcher.players[pair[2]]._since_strike < GunMotion.STRIKE_TIME, 2.0)
		assert_lt(watcher.players[pair[2]]._since_strike, GunMotion.STRIKE_TIME, "%d is seen striking" % pair[2])


## Teammates see an empty gun reloaded differently from a part-full one.
func test_each_side_sees_whether_a_reload_is_of_an_empty_gun() -> void:
	for pair: Array in [[host, client, 1], [client, host, client_id]]:
		var shooter: GameMatch = pair[0]
		var watcher: GameMatch = pair[1]
		for is_dry: bool in [false, true]:
			shooter.local_player().command.pitch = 1.0
			var shots: int = shooter.local_player().state().weapon().mag if is_dry else 2
			for i in shots:
				shooter.pull_trigger(true)
				await wait_seconds(0.2)
			if shooter.local_player().state().action.get("kind") != &"reload":
				shooter.request(&"reload")
			var seen: Player = watcher.players[pair[2]]
			await wait_until(func() -> bool: return seen._gun.reloading > 0.0, 2.0)
			assert_gt(seen._gun.reloading, 0.0, "seen reloading")
			assert_eq(seen._gun.is_dry, is_dry, "%d" % pair[2])
			await wait_until(func() -> bool: return seen._gun.reloading < 0.0 and shooter.local_player().state().action.is_empty(), 4.0)


func test_client_purchase_reaches_everyone() -> void:
	var door := host.layout.doors[0]
	var side := 0 if door.rooms[0] == host.layout.start_room else 1
	var at := MapLayout.cell_center(door.cells[side])
	host.players[client_id].teleport(at)
	client.local_player().teleport(at)
	host.state.players[client_id].points = 5000
	await wait_seconds(0.3)
	client.request(&"door", 0)
	await wait_seconds(0.4)
	assert_true(host.state.doors_open[0])
	assert_true(client.state.doors_open[0])
	assert_eq(client.state.players[client_id].points, 5000 - door.cost)


func test_client_hears_the_run() -> void:
	var heard := []
	client.get_node("Sounds").played.connect(func(sound: StringName, _at: Vector3) -> void: heard.append(sound))
	host.state.tick(100.0)
	host._to_spawn = 0
	var zombie := host.spawn_zombie(0)
	host.state.tear_board(0)
	host.state.doors_open[0] = true
	host.state.door_opened.emit(0)
	host.state.damage_player(client_id, 10.0)
	await wait_seconds(0.8)
	host._kill_zombie.rpc(zombie.zombie_id)
	await wait_seconds(0.3)
	for sound: StringName in [&"round_start", &"board_break", &"door_open", &"hurt"]:
		assert_eq(heard.count(sound), 1, sound)
	assert_eq(heard.count(&"zombie_death"), 1)


func test_leaving_client_is_removed_from_the_run() -> void:
	# The real game closes the run along with the connection.
	client.process_mode = Node.PROCESS_MODE_DISABLED
	client.multiplayer.multiplayer_peer.close()
	await wait_until(func() -> bool: return host.players.size() == 1, 5.0)
	assert_eq(host.state.players.size(), 1)
	assert_false(host.state.is_over())


class WalkingBot extends Bot:
	func think(player: Player, _game: GameMatch) -> void:
		player.command.move = Vector2(0, -1)


class ClimbingBot extends Bot:
	var goal := Vector3.ZERO

	func think(player: Player, game: GameMatch) -> void:
		player.command.move = Vector2.ZERO
		_walk(player, game, goal)


class CrouchingBot extends Bot:
	func think(player: Player, _game: GameMatch) -> void:
		player.command.set_from(Vector2(0, -1), 0.0, 0.0, true, true)


class StillBot extends Bot:
	func think(_player: Player, _game: GameMatch) -> void:
		pass
